#!/usr/bin/env python3
"""Qualify the actual Tower commit index in a clean copy with the Linux Jenkins recipe.

The pre-commit hook starts it, in a container where the computer is not Linux x64."""
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import subprocess
import tempfile
import time
import sys


def git(*args, cwd=None, env=None):
    return subprocess.check_output(["git", *args], text=True, cwd=cwd, env=env).strip()


# This verification-only key signs successful full Tower Jenkins presubmits.
SIGNER = "jenkins-tower ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJaaK+1aeR+CJZh3ej79aDnIJHPXqef4ZkQ3za3W6kPF"
# The local monitor requires continuing progress inside the old time windows.
# Keep a separate absolute limit for a spinning command that emits output.
LOCAL_BUDGET_SECONDS = 4 * 15 * 60


def check_jenkins_receipt(path, base, tree):
    message = path.read_bytes()
    with tempfile.TemporaryDirectory(prefix="tower-verifier-") as tmp:
        signers = Path(tmp) / "allowed_signers"
        signers.write_text(SIGNER + "\n")
        subprocess.run(["ssh-keygen", "-Y", "verify", "-f", signers, "-I", "jenkins-tower",
                        "-n", "kinmen-tower-jenkins", "-s", str(path) + ".sig"], input=message, check=True)
    result = json.loads(message)
    if type(result.get("runtimeMs")) is not int or not 0 < result["runtimeMs"] <= 1_200_000:
        raise SystemExit("Tower Jenkins did not certify a complete build within 20 minutes.")
    expected = {"repository": "TrevorSundberg/tower", "base": base, "tree": tree, "result": "SUCCESS",
                "job": "tower-release-check-" + tree[:10]}
    if any(result.get(key) != value for key, value in expected.items()) or not isinstance(result.get("build"), int) or result["build"] < 1 or not re.fullmatch("[0-9a-f]{64}", result.get("archiveSha256", "")):
        raise SystemExit("Jenkins receipt does not cover this exact Tower tree and base.")

    # A tree that supports distributed execution requires the trusted signer's joined evidence.
    if git("ls-tree", tree, "--", "playground/scripts/check-release-browser.sh"):
        recipe = git("show", tree + ":playground/scripts/release-browser-spec.sha256")
        hashes = ("canonicalPipelineSha256", "candidatePipelineSha256", "browserInventorySha256", "browserProofSha256")
        if (not re.fullmatch("[0-9a-f]{64}", recipe) or result.get("recipeSha256") != recipe or
                result.get("archiveReadbackSha256") != result["archiveSha256"] or
                result.get("browserMode") not in ("local", "peer") or
                type(result.get("browserCases")) is not int or result["browserCases"] < 2 or
                any(not re.fullmatch("[0-9a-f]{64}", str(result.get(field, ""))) for field in hashes)):
            raise SystemExit("Jenkins did not certify the approved browser recipe, complete inventory and archived bytes.")


def checkout_candidate(root, source, remote_url, base, tree, env):
    # Some packaging stages check out HEAD again in a child clone. Give
    # them a revision for the candidate in this disposable repository only.
    git("clone", "-q", "--shared", "--no-checkout", str(root), str(source), env=env)
    git("remote", "set-url", "origin", remote_url, cwd=source, env=env)
    if git("rev-parse", "--is-shallow-repository", cwd=source, env=env) == "true":
        git("fetch", "--unshallow", "--no-tags", "origin", cwd=source, env=env)
    revision = git("-c", "user.name=Tower presubmit", "-c", "user.email=presubmit@localhost",
                   "commit-tree", tree, "-p", base, "-m", "Tower staged-tree qualification",
                   cwd=source, env=env)
    git("checkout", "-q", "--detach", revision, cwd=source, env=env)
    if git("rev-parse", "HEAD^{tree}", cwd=source, env=env) != tree or git("write-tree", cwd=source, env=env) != tree:
        raise SystemExit("Failed to materialize the intended Tower tree at HEAD and in the index.")
    return revision


def main():
    if sys.argv[1:2] == ["--reduced"]:
        raise SystemExit("Tower commits require the complete recipe.")
    root = Path(git("rev-parse", "--show-toplevel"))
    remote = "kinmen" if "kinmen" in git("remote").splitlines() else "origin"

    def upstream():
        return git("ls-remote", "--exit-code", remote, "refs/heads/main").split()[0]

    base = upstream()
    common = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    if sys.argv[1:] and sys.argv[1] == "--push":
        destination = sys.argv[3]
        actual = git("ls-remote", "--exit-code", destination, "refs/heads/main").split()[0]
        if actual != base:
            raise SystemExit("The push destination has a different main. Fetch and reconcile.")
        revisions = set()
        for update in sys.stdin:
            local_ref, tip, remote_ref, previous = update.split()
            if not tip.strip("0"):
                if remote_ref == "refs/heads/main":
                    raise SystemExit("Tower main must advance by fast-forward.")
                continue
            head = git("rev-parse", "--verify", tip + "^{commit}")
            if remote_ref == "refs/heads/main":
                if previous != base:
                    raise SystemExit("Remote main changed before the push.")
                subprocess.run(["git", "merge-base", "--is-ancestor", base, head], check=True)
            if subprocess.run(["git", "merge-base", "--is-ancestor", head, base]).returncode == 0:
                continue
            subprocess.run(["git", "merge-base", "--is-ancestor", base, head], check=True)
            revisions.update(git("rev-list", head, "^" + base).splitlines())
        for tree in sorted({git("rev-parse", oid + "^{tree}") for oid in revisions}):
            qualify(root, remote, common, base, tree, pushing=True)
        if upstream() != base or git("ls-remote", "--exit-code", destination, "refs/heads/main").split()[0] != base:
            raise SystemExit("Tower main changed during the push check.")
        return
    tree = git("write-tree")
    parents = [git("rev-parse", "HEAD")]
    merge = Path(git("rev-parse", "--git-path", "MERGE_HEAD"))
    if merge.is_file():
        parents.extend(merge.read_text().splitlines())
    if not any(subprocess.run(["git", "merge-base", "--is-ancestor", base, parent]).returncode == 0 for parent in parents):
        raise SystemExit("Fetch and reconcile Tower main before committing.")
    qualify(root, remote, common, base, tree)
    if tree != git("write-tree") or base != upstream():
        raise SystemExit("The index or remote main changed. Reconcile and rerun.")


def check_repository_size(base, tree):
    """Bound checkout growth and prevent new packages from accumulating in history."""
    mib = 1024 * 1024

    def files(revision):
        data = subprocess.check_output(["git", "ls-tree", "-rlz", revision])
        for entry in data.split(b"\0"):
            if not entry:
                continue
            meta, name = entry.split(b"\t", 1)
            _, kind, oid, size = meta.split()
            if kind == b"blob":
                yield os.fsdecode(name), (oid, int(size))

    before = dict(files(base))
    after = dict(files(tree))
    # The two pinned bootstraps changed only their Git paths. A copy or a
    # different blob must still pass the same binary and size checks.
    for old, new in (("bootstrap/linux-x64/towerc", "bootstrap/linux-x64/tower"),
                     ("bootstrap/windows-x64/towerc.exe", "bootstrap/windows-x64/tower.exe")):
        if old in before and old not in after and new not in before:
            before[new] = before[old]
    total = 0
    for path, (oid, size) in after.items():
        total += size
        previous = before.get(path)
        if previous and previous[0] == oid:
            continue
        if path.lower().endswith((".zip", ".7z", ".gz", ".tar", ".xz", ".bz2", ".zst",
                                  ".bundle", ".pack", ".wasm", ".exe", ".dll", ".so", ".a")):
            raise SystemExit(f"{path}: publish binary outputs as release assets, outside Git.")
        if size > mib:
            # Existing large text journals can grow within the aggregate budget.
            if not (previous and previous[1] > mib and path.endswith(".md") and size <= 24 * mib):
                raise SystemExit(f"{path}: new or changed files over 1 MiB must be split or published separately.")
    if total > 180 * mib:
        raise SystemExit(f"Tower checkout is {total:,} bytes. The tracked file limit is 180 MiB.")


def build_local_helper(root, directory, llvm, env):
    obj, helper = directory / "qualification.o", directory / "qualification"
    subprocess.run([root / "bootstrap/linux-x64/tower", root / ".githooks/local_qualification.tower",
                    "--library", "--emit", "object", "--target", "x86_64-pc-linux-gnu", "--jobs", "1",
                    "-o", obj], check=True, env=env, timeout=300)
    subprocess.run([llvm / "clang", obj, "-o", helper], check=True, env=env, timeout=300)
    return helper


def run_watched(command, helper, source, env, remaining):
    # GNU timeout owns the process group. Always drain it on observer failure.
    deadline = time.monotonic() + remaining + 10
    with subprocess.Popen(command, cwd=source, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, start_new_session=True) as process:
        try:
            result = subprocess.run([helper, "--watch"], stdin=process.stdout, env=env,
                                    timeout=remaining + 10)
            if result.returncode == 0:
                process.wait(timeout=max(0, deadline - time.monotonic()))
        finally:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    os.killpg(process.pid, signal.SIGKILL)
                    process.wait()
            process.stdout.close()
        if process.returncode:
            raise subprocess.CalledProcessError(process.returncode, command)
        result.check_returncode()


def qualify(root, remote, common, base, tree, pushing=False):
    check_repository_size(base, tree)
    receipts = common / "tower-presubmit"
    receipt = receipts / base / (tree + ".json")
    if receipt.is_file():
        check_jenkins_receipt(receipt, base, tree)
        print(f"Verified Jenkins presubmit for {tree} against {base}", flush=True)
        return
    started = time.monotonic()
    recipe = ["bash", "internal.sh"]
    node = Path("/opt/node-v22.23.5-linux-x64/bin")
    llvm = Path("/usr/lib/llvm-19/bin")
    if platform.system() == "Windows":
        action = "push" if pushing else "commit"
        raise SystemExit(f"Tower {action} blocked. Run the hook with Docker configured for Linux containers "
                         f"or supply the signed Jenkins receipt at {receipt} and its adjacent .sig file.")
    if platform.system() != "Linux" or platform.machine() != "x86_64":
        raise SystemExit("Tower needs the complete recipe. Use a Linux x64 Docker executor or a signed Jenkins presubmit for this tree.")
    import fcntl
    if not (node / "node").is_file() or not (llvm / "llvm-nm").is_file():
        raise SystemExit("Tower commit blocked. Run this staged tree on a Linux x86-64 executor with Jenkins' LLVM 19 and Node 22.23.5 toolchain.")
    if subprocess.check_output([node / "node", "--version"], text=True).strip() != "v22.23.5":
        raise SystemExit("Tower commit blocked. The installed Node does not match Jenkins.")

    env = os.environ.copy()
    for key in git("rev-parse", "--local-env-vars").splitlines():
        env.pop(key, None)
    # Keep build/test switches and cached binaries from the caller out of the qualification run.
    for key in list(env):
        if key.startswith(("TOWER_", "CTEST_", "PLAYWRIGHT_")) or key in ("NODE_OPTIONS","GIT_PREFIX"):
            env.pop(key)
    env.update(TOWER_BUILD_JOBS="14", TOWER_EDITOR_NODE_BIN=str(node),
               PATH=f"{llvm}:/usr/local/bin:" + env["PATH"])
    # The qualification workspace keeps a stable path so its CMake caches stay
    # valid, and retains its own build directories between runs the way the
    # Jenkins workspace does. The source tree is a fresh clone of the exact
    # staged tree every time, and the caller's own build caches are never used.
    workspace = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "tower" / "precommit"
    workspace.mkdir(parents=True, exist_ok=True)
    with open(workspace / "lock", "w") as lock, ExitStack() as cleanup:
        fcntl.flock(lock, fcntl.LOCK_EX)
        scratch = workspace
        source = scratch / "source"
        artifact = scratch / "site.tar.gz"
        # The full staged tree identifies every recipe input. Also bind this local
        # result to the executing hook, machine and Git common directory.
        cache = common / "tower-local-qualification"
        enabled = git("config", "--local", "--bool", "--default", "false", "--get",
                      "tower.reuseLocalQualification") == "true"
        if enabled:
            paths = (".githooks/pre-commit", ".githooks/local_qualification.tower", "bootstrap/linux-x64/tower")
            blobs = dict((line.split("\t")[1], line.split()[2]) for line in
                         git("ls-tree", tree, "--", *paths).splitlines())
            enabled = all(blobs.get(path) == git("hash-object", str(root / path)) for path in paths)
        if enabled:
            cache.mkdir(mode=0o700, exist_ok=True)
            if cache.is_symlink() or cache.stat().st_uid != os.getuid() or cache.stat().st_mode & 0o077:
                raise SystemExit("The Tower local qualification directory must be private to its owner.")
            identity = " ".join((Path("/etc/machine-id").read_text().strip(), base, tree, git("hash-object", __file__)))
            record = cache / "last-pass"
            if pushing and record.is_file() and artifact.is_file():
                digest = subprocess.check_output(["sha256sum", artifact], text=True).split()[0]
                with tempfile.TemporaryDirectory(dir=cache) as temp, record.open("rb") as stream:
                    helper = build_local_helper(root, Path(temp), llvm, env)
                    verified = subprocess.run([helper, identity, digest], stdin=stream)
                if verified.returncode == 0:
                    print(f"Verified previous complete local recipe for {tree}, main {base}, archive {digest}", flush=True)
                    return
            record.unlink(missing_ok=True)
        if artifact.exists():
            artifact.unlink()
        previous = None
        with tempfile.TemporaryDirectory(dir=scratch) as directory:
            staging = Path(directory)
            fresh = staging / "checkout"
            candidate = checkout_candidate(root, fresh, git("remote", "get-url", remote), base, tree, env)
            rsync = shutil.which("rsync", path=env["PATH"])
            retention_source = fresh / "scaffolding/tools/qualification_inputs.tower"
            if rsync and retention_source.is_file() and (source / ".git").is_dir():
                helper = staging / "retain-inputs"
                subprocess.run([fresh / "bootstrap/linux-x64/tower", retention_source,
                                "--library", "--emit", "object", "-o", staging / "inputs.o"], check=True, env=env)
                subprocess.run([llvm / "clang", staging / "inputs.o", "-o", helper], check=True, env=env)
                subprocess.run([helper, source, staging, rsync, str(source / "build/browser-wasi") + "/",
                                str(source / "build/browser-wasi-threads") + "/"], cwd=staging, env=env, check=True)
                hydrated = staging / "inputs"
                if hydrated.is_dir():
                    (fresh / ".git").rename(hydrated / ".git")
                    git("diff", "--quiet", "HEAD", "--", cwd=hydrated, env=env)
                    fresh = hydrated
                    print("Retained verified build inputs for the fresh checkout.", flush=True)
                retained = subprocess.run([helper, "--submodules", source, fresh, staging], cwd=staging, env=env)
                if retained.returncode != 2:  # Older staged trees only support the six-argument input check.
                    retained.check_returncode()
            if source.exists():
                # This disposable checkout has no readers after retention.
                # Keep its deletion off the fresh submodule checkout's I/O path.
                previous = Path(cleanup.enter_context(tempfile.TemporaryDirectory(dir=scratch))) / "source"
                source.rename(previous)
            fresh.rename(source)
        env.update(WORKSPACE=str(scratch), REVISION=candidate, ARTIFACT=str(artifact))
        for key, directory in (("NATIVE_BUILD","native"), ("TOOLS_BUILD","tools"), ("CORE_TEST_BUILD","core"),
                               ("HOST_WASI_TEST_BUILD","host-wasi"), ("LLVM_HOST_BUILD","llvm-host"),
                               ("LLVM_WASM_BUILD","llvm-wasi")):
            env["TOWER_" + key] = str(scratch / "builds" / directory)
        print(f"Running the full Tower Jenkins recipe on tree {tree}, main {base}", flush=True)
        git("submodule", "update", "--init", "--recursive", "--depth", "1", cwd=source, env=env)
        print(f"Checkout and submodules ready in {time.monotonic() - started:.2f}s", flush=True)
        retired = None
        if previous is not None:
            worker = cleanup.enter_context(ThreadPoolExecutor(max_workers=1))
            retired = worker.submit(shutil.rmtree, previous)
            cleanup.callback(retired.result)
        # The monitor comes from the exact checkout under test. Earlier
        # outgoing commits run internal.sh under its original fixed limit.
        watched = "--local-progress" in (source / "internal.sh").read_text()
        if watched:
            directory = cleanup.enter_context(tempfile.TemporaryDirectory(dir=scratch))
            helper = build_local_helper(source, Path(directory), llvm, env)
            recipe.append("--local-progress")
        limit = LOCAL_BUDGET_SECONDS if watched else 900
        remaining = limit - (time.monotonic() - started)
        if remaining <= 0:
            raise SystemExit("Tower checkout exhausted the local safety limit.")
        command = ["timeout", "--kill-after=5s", f"{remaining:.3f}s", *recipe]
        if watched:
            run_watched(command, helper, source, env, remaining)
        else:
            subprocess.run(command, cwd=source, env=env, check=True)
        if retired is not None:
            retired.result()
        dist = source / "playground/dist"
        if not (dist / ".nojekyll").is_file() or (dist / "CNAME").stat().st_size == 0:
            raise SystemExit("Incomplete site output.")
        subprocess.run(["tar", "-czf", env["ARTIFACT"], "-C", dist, "."], check=True)
        if Path(env["ARTIFACT"]).stat().st_size == 0:
            raise SystemExit("Empty site archive.")
        checksum = subprocess.check_output(["sha256sum","site.tar.gz"], cwd=scratch, text=True).strip()
        print(checksum)
        cleanup.close()
        if enabled:
            elapsed_ms = int((time.monotonic() - started) * 1000) + 1
            if elapsed_ms > limit * 1000:
                raise SystemExit("The full Tower recipe exceeded the local safety limit.")
            with tempfile.NamedTemporaryFile(dir=cache, mode="w", delete=False) as temp:
                try:
                    print(identity, checksum.split()[0], elapsed_ms, sep="\n", file=temp)
                    temp.flush()
                    os.replace(temp.name, record)
                finally:
                    Path(temp.name).unlink(missing_ok=True)
        if time.monotonic() - started > limit:
            if enabled:
                record.unlink(missing_ok=True)
            raise SystemExit("The full Tower recipe exceeded the local safety limit.")
    print(f"Tower Jenkins recipe passed on tree {tree}, main {base}", flush=True)


if __name__ == "__main__":
    main()
