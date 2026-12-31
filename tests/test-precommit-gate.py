"""Exercise Git's real commit index with a disposable presubmit signer."""
import json
import os
import shutil
import runpy
from pathlib import Path
import subprocess
import tempfile
import unittest

HOOK = Path(__file__).resolve().parents[1] / ".githooks/pre-commit"
QUALIFY = HOOK.with_name("qualify.py")


def signed_by(signer):
    """The qualification with a disposable signer in place of Jenkins."""
    return "".join("SIGNER = " + repr(signer) + "\n" if line.startswith("SIGNER = ") else line
                   for line in QUALIFY.read_text().splitlines(True))


class TowerCommit(unittest.TestCase):
    def test_external_program_cannot_replace_local_browser_gate(self):
        repo = HOOK.parents[1]
        recipe = (repo/"internal.sh").read_text()
        browser = recipe.split("check_browser_release() {",1)[1].split("\n}\n",1)[0]
        with tempfile.TemporaryDirectory() as work:
            node = Path(work)/"node"
            marker = Path(work)/"browser-called"
            node.write_bytes(b"#!/bin/bash\nset -eu\ntest \"$*\" = 'scripts/check-browser.mjs --set full --reporter=list'\ntouch \"$MARKER\"\nexit 71\n")
            node.chmod(0o755)
            env = dict(os.environ, TOWER_RELEASE_BROWSER_HANDOFF="/bin/true", TOWER_PEER_DIR=work,
                       TOWER_EDITOR_NODE_BIN=work, MARKER=str(marker))
            bash = "bash"
            if os.name == "nt":
                # Use Git for Windows for both the outer shell and the recipe's nested bash.
                exec_path = Path(subprocess.check_output(["git", "--exec-path"], text=True).strip())
                bash = exec_path.parents[2] / "bin" / "bash.exe"
                env["PATH"] = str(bash.parent) + os.pathsep + env["PATH"]
            script = "set -eu -o pipefail\nrelease_phase_boundary() { :; }\n" + browser
            run = subprocess.run([bash,"-c",script],cwd=repo,env=env,capture_output=True)
            self.assertEqual(run.returncode,71)
            self.assertTrue(marker.is_file())

    def test_exact_jenkins_receipt(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                       GIT_ALLOW_PROTOCOL="file", GIT_TERMINAL_PROMPT="0")
            for key in ("GIT_INDEX_FILE","GIT_DIR","GIT_WORK_TREE"):
                env.pop(key,None)
            def run(*args, check=True):
                return subprocess.run(args, cwd=root, env=env, text=True, capture_output=True, check=check)
            def git(*args):
                return run("git", *args).stdout.strip()
            git("init", "-q", "-b", "main")
            git("config", "user.name", "Fixture")
            git("config", "user.email", "fixture@example.invalid")
            git("init", "--bare", "-q", "upstream.git")
            git("remote", "add", "origin", str(root/"upstream.git"))
            (root/"input").write_text("old")
            (root/"other").write_text("old")
            contract = root/"playground/scripts"
            contract.mkdir(parents=True)
            (contract/"check-release-browser.sh").write_text("true\n")
            (contract/"release-browser-spec.sha256").write_text("2"*64+"\n")
            git("add","playground")
            git("add","input","other")
            git("commit","-qm","base")
            git("push","-q","origin","main")
            base = git("rev-parse","HEAD")
            run("ssh-keygen","-q","-t","ed25519","-N","","-f","fixture-key")
            test_signer = "jenkins-tower " + " ".join((root/"fixture-key.pub").read_text().split()[:2])
            pre = root/".git/hooks/pre-commit"
            shutil.copy2(HOOK,pre)
            pre.with_name("qualify.py").write_text(signed_by(test_signer))
            shutil.copy2(HOOK.with_name("pre-merge-commit"),pre.with_name("pre-merge-commit"))
            # Check the real index even if the operator has shrunk the worktree file.
            for name, count, reason in (("capture.zip", 64, "release assets"),
                                        ("data.bin", 1048577, "1 MiB")):
                (root/name).write_bytes(b"x"*count)
                git("add", name)
                (root/name).write_bytes(b"")
                rejected = run("git","commit","-qm","reject package",check=False)
                self.assertNotEqual(rejected.returncode,0)
                self.assertIn(reason,rejected.stderr)
                git("restore","--staged","--",name)
                (root/name).unlink()
            # Deduplicating blob ids does not reduce checkout space.
            blob = subprocess.check_output(["git","hash-object","-w","--stdin"], input=b"z"*1048576,
                                           cwd=root,env=env).decode().strip()
            repeated = "".join(f"100644 {blob}\tdata/{i}\n" for i in range(181))
            subprocess.run(["git","update-index","--index-info"],input=repeated,
                           text=True,cwd=root,env=env,check=True)
            rejected = run("git","commit","-qm","reject oversized checkout",check=False)
            self.assertIn("180 MiB",rejected.stderr)
            self.assertNotEqual(rejected.returncode,0)
            git("restore","--staged","--","data")
            (root/"input").write_text("staged")
            git("add","input")
            tree = git("write-tree")
            receipt = root/".git/tower-presubmit"/base/(tree+".json")
            receipt.parent.mkdir(parents=True)
            data = dict(repository="TrevorSundberg/tower",base=base,tree=tree,result="SUCCESS",
                        job="tower-release-check-"+tree[:10],build=1,runtimeMs=555000,archiveSha256="1"*64)
            data.update(recipeSha256="2"*64,canonicalPipelineSha256="3"*64,candidatePipelineSha256="4"*64,
                        browserInventorySha256="5"*64,browserProofSha256="6"*64,browserCases=221,browserMode="peer",
                        archiveReadbackSha256=data["archiveSha256"])
            def sign(record):
                sig = Path(str(receipt)+".sig")
                sig.unlink(missing_ok=True)
                receipt.write_text(json.dumps(record)+"\n")
                run("ssh-keygen","-Y","sign","-f","fixture-key","-n","kinmen-tower-jenkins",str(receipt))
            # The worktree has a fix, but Git is about to commit the failing index.
            (root/"input").write_text("fixed")
            # Reproduce the platform packager's nested checkout of HEAD.
            with tempfile.TemporaryDirectory() as scratch:
                scratch = Path(scratch)
                checkout = runpy.run_path(str(QUALIFY))["checkout_candidate"]
                revision = checkout(root, scratch/"source", str(root/"upstream.git"), base, tree, env)
                git("clone","--quiet","--shared","--no-checkout",str(scratch/"source"),str(scratch/"package"))
                git("-C",str(scratch/"package"),"checkout","-q","--detach",revision)
                self.assertEqual(git("-C",str(scratch/"package"),"rev-parse","HEAD^{tree}"),tree)
                self.assertEqual(git("-C",str(scratch/"package"),"rev-parse","HEAD^"),base)
                self.assertEqual((scratch/"package/input").read_text(),"staged")
                self.assertEqual(git("rev-parse","HEAD"),base)
            for elapsed in (None, -1, True, 1200001):
                record = dict(data, runtimeMs=elapsed)
                if elapsed is None:
                    del record["runtimeMs"]
                sign(record)
                rejected = run("git","commit","-qm","invalid runtime",check=False)
                self.assertNotEqual(rejected.returncode,0)
                self.assertIn("within 20 minutes",rejected.stderr)
            for field in ("browserProofSha256","browserInventorySha256","recipeSha256","archiveReadbackSha256"):
                record=dict(data)
                del record[field]
                sign(record)
                self.assertNotEqual(run("git","commit","-qm","incomplete release proof",check=False).returncode,0)
            sign(dict(data,recipeSha256="9"*64))
            self.assertNotEqual(run("git","commit","-qm","wrong recipe",check=False).returncode,0)
            sign(dict(data,result="FAILURE"))
            self.assertNotEqual(run("git","commit","-qm","failed Jenkins",check=False).returncode,0)
            rejected = run("git","hook","run","pre-merge-commit",check=False)
            self.assertNotEqual(rejected.returncode,0)
            self.assertIn("does not cover this exact Tower tree",rejected.stderr)
            self.assertEqual(git("show",":input"),"staged")
            self.assertEqual((root/"input").read_text(),"fixed")
            sign(dict(data,result="ABORTED"))
            self.assertNotEqual(run("git","commit","-qm","interrupted Jenkins",check=False).returncode,0)
            sign(dict(data,base="0"*40))
            self.assertNotEqual(run("git","commit","-qm","wrong base",check=False).returncode,0)
            sign(dict(data,tree="0"*40))
            self.assertNotEqual(run("git","commit","-qm","wrong tree",check=False).returncode,0)
            receipt.write_text(json.dumps(data))
            self.assertNotEqual(run("git","commit","-qm","tampered",check=False).returncode,0)
            self.assertEqual(git("rev-parse","HEAD"),base)
            sign(data)
            # A real index change after qualification must invalidate the success.
            (root/"input").write_text("changed")
            git("add","input")
            new_tree = git("write-tree")
            self.assertNotEqual(new_tree,tree)
            stale = receipt.with_name(new_tree+".json")
            shutil.copyfile(receipt,stale)
            shutil.copyfile(str(receipt)+".sig",str(stale)+".sig")
            rejected = run("git","commit","-qm","changed index",check=False)
            self.assertNotEqual(rejected.returncode,0)
            self.assertIn("does not cover this exact Tower tree",rejected.stderr)
            self.assertEqual(git("rev-parse","HEAD"),base)
            (root/"input").write_text("staged")
            git("add","input")
            (root/"input").write_text("unstaged")
            verified = run("git","hook","run","pre-merge-commit")
            self.assertIn("Verified Jenkins presubmit",verified.stdout + verified.stderr)
            git("commit","-qm","verified staged tree")
            self.assertEqual(git("rev-parse","HEAD^{tree}"),tree)
            self.assertEqual(git("show","HEAD:input"),"staged")

            # A path-limited commit has its own effective index. The unrelated
            # staged file must stay staged and cannot be part of the receipt.
            (root/"input").write_text("partial")
            git("add","input")
            partial = git("write-tree")
            receipt = receipt.with_name(partial+".json")
            sign(dict(data,tree=partial,job="tower-release-check-"+partial[:10]))
            (root/"other").write_text("later")
            git("add","other")
            self.assertNotEqual(git("write-tree"),partial)
            git("commit","-qm","verified path","--","input")
            self.assertEqual(git("rev-parse","HEAD^{tree}"),partial)
            self.assertEqual(git("diff","--cached","--name-only"),"other")

            # Push the two tested commits to a second local remote with the same base.
            mirror = root/"publish.git"
            git("clone","--bare","-q",str(root/"upstream.git"),str(mirror))
            shutil.copy2(HOOK.with_name("pre-push"),pre.with_name("pre-push"))
            sign(dict(data,tree=partial,job="tower-release-check-"+partial[:10],result="FAILURE"))
            rejected = run("git","push",str(mirror),"main",check=False)
            self.assertNotEqual(rejected.returncode,0)
            self.assertIn("does not cover this exact Tower tree",rejected.stderr)
            self.assertEqual(git("ls-remote",str(mirror),"refs/heads/main").split()[0],base)
            bad=dict(data,tree=partial,job="tower-release-check-"+partial[:10])
            del bad["browserProofSha256"]
            sign(bad)
            self.assertNotEqual(run("git","push",str(mirror),"main",check=False).returncode,0)
            self.assertEqual(git("ls-remote",str(mirror),"refs/heads/main").split()[0],base)
            sign(dict(data,tree=partial,job="tower-release-check-"+partial[:10],runtimeMs=1200000))
            # The tip is qualified. Its first outgoing parent must qualify too,
            # even when the push only creates a branch or a tag at the tip.
            receipt = receipt.with_name(tree+".json")
            sign(dict(data,result="FAILURE"))
            git("tag","-a","annotated","-m","annotated fixture")
            git("tag","lightweight")
            refs = ["HEAD:refs/heads/review","refs/tags/annotated","refs/tags/lightweight"]
            original_refs = git("ls-remote",str(mirror))
            for ref in refs:
                with self.subTest(ref=ref):
                    rejected = run("git","push",str(mirror),ref,check=False)
                    self.assertNotEqual(rejected.returncode,0)
                    self.assertIn("does not cover this exact Tower tree",rejected.stderr)
                    self.assertEqual(git("ls-remote",str(mirror)),original_refs)
            sign(data)
            git("push","--atomic",str(mirror),*refs)
            self.assertEqual(git("--git-dir",str(mirror),"rev-parse","refs/heads/review"),git("rev-parse","HEAD"))
            for tag in ("annotated","lightweight"):
                self.assertEqual(git("--git-dir",str(mirror),"rev-parse",f"refs/tags/{tag}^{{commit}}"),git("rev-parse","HEAD"))
            git("push",str(mirror),"main")
            self.assertEqual(git("ls-remote",str(mirror),"refs/heads/main").split()[0],git("rev-parse","HEAD"))

            # Advance upstream on a different path. Both rebase backends must
            # qualify each replay, including the first commit in the sequence.
            tip = git("rev-parse","HEAD")
            git("restore","--staged","--worktree","other")
            work = root/"peer"
            git("clone","-qb","main",str(root/"upstream.git"),str(work))
            git("-C",str(work),"config","user.name","Fixture")
            git("-C",str(work),"config","user.email","fixture@example.invalid")
            (work/"other").write_text("concurrent")
            git("-C",str(work),"commit","-qam","upstream change")
            git("-C",str(work),"push","-q","origin","main")
            upstream = git("-C",str(work),"rev-parse","HEAD")
            git("fetch","-q","origin")
            published_refs = git("ls-remote","origin")
            for ref in ("HEAD:refs/heads/review", "refs/tags/annotated", "+"+base+":refs/heads/main", ":refs/heads/main"):
                with self.subTest(advanced_target=ref):
                    rejected = run("git","push","origin",ref,check=False)
                    self.assertNotEqual(rejected.returncode,0)
                    self.assertEqual(git("ls-remote","origin"),published_refs)
            hooks = pre.parent
            shutil.copy2(HOOK.with_name("prepare-commit-msg"),hooks/"prepare-commit-msg")
            shutil.copy2(HOOK.with_name("pre-applypatch"),hooks/"pre-applypatch")
            replay = {}
            for value in ("staged","partial"):
                (work/"input").write_text(value)
                git("-C",str(work),"add","input")
                replay[value] = git("-C",str(work),"write-tree")
            for mode in ("--merge","--apply"):
                with self.subTest(mode=mode):
                    replay_tree = replay["staged"]
                    receipt = root/".git/tower-presubmit"/upstream/(replay_tree+".json")
                    receipt.parent.mkdir(exist_ok=True)
                    sign(dict(data,base=upstream,tree=replay_tree,job="tower-release-check-"+replay_tree[:10],result="FAILURE"))
                    rejected = run("git","rebase",mode,upstream,check=False)
                    self.assertNotEqual(rejected.returncode,0)
                    self.assertIn("does not cover this exact Tower tree",rejected.stderr)
                    self.assertEqual(git("rev-parse","HEAD"),upstream)
                    git("rebase","--abort")
                    self.assertEqual(git("rev-parse","HEAD"),tip)
                    for replay_tree in replay.values():
                        receipt = receipt.with_name(replay_tree+".json")
                        sign(dict(data,base=upstream,tree=replay_tree,job="tower-release-check-"+replay_tree[:10]))
                    git("rebase",mode,upstream)
                    self.assertEqual(git("rev-parse","HEAD~2"),upstream)
                    self.assertEqual(git("rev-parse","HEAD~1^{tree}"),replay["staged"])
                    self.assertEqual(git("rev-parse","HEAD^{tree}"),replay["partial"])
                    git("checkout","-q","--detach",tip)

    def test_other_computers_use_a_container_and_their_own_checks(self):
        """A faked Windows and Mac: docker runs the container's command here, check.sh is a stub."""
        with tempfile.TemporaryDirectory() as tmp:
            root, tools, home = (Path(tmp)/name for name in ("clone","tools","container/tower"))
            log = Path(tmp)/"direct.log"
            for directory in (root, tools, home):
                directory.mkdir(parents=True)
            env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1", CONTAINER_HOME=str(home),
                       XDG_CACHE_HOME=str(Path(tmp)/"cache"), PATH=str(tools)+":"+os.environ["PATH"], DIRECT_LOG=str(log),
                       TOWER_LEAK="1", MACHINE="MINGW64_NT-10.0-26200 x86_64")
            for key in ("GIT_INDEX_FILE","GIT_DIR","GIT_WORK_TREE"):
                env.pop(key,None)
            def run(*args, check=True, **more):
                result = subprocess.run(args, cwd=root, env=dict(env,**more), text=True, capture_output=True)
                if check:
                    self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                return result
            def git(*args):
                return run("git",*args).stdout.strip()
            def tool(path, text):
                path.write_text("#!/usr/bin/env bash\n"+text)
                path.chmod(0o755)
            tool(tools/"uname",'echo "$MACHINE"\n')
            tool(tools/"docker",'''case $1 in
  info) exit "${DOCKER_STOPPED:-0}" ;;
  build) tar -tf - | grep -qx Dockerfile ;;
  run) while [[ $1 != bash ]]; do shift; done
       unset XDG_CACHE_HOME
       HOME=$CONTAINER_HOME exec "$@" ;;
esac
''')
            git("init","-q","-b","main")
            git("config","user.name","Fixture")
            git("config","user.email","fixture@example.invalid")
            git("init","--bare","-q",str(root/"../upstream.git"))
            git("remote","add","origin",str(Path(tmp)/"upstream.git"))
            run("ssh-keygen","-q","-t","ed25519","-N","","-f","../fixture-key")
            signer = "jenkins-tower " + " ".join((Path(tmp)/"fixture-key.pub").read_text().split()[:2])
            for directory in (".githooks","docker"):
                (root/directory).mkdir()
            (root/".githooks/qualify.py").write_text(signed_by(signer))
            for name in ("pre-commit","pre-push"):
                shutil.copy2(HOOK.with_name(name),root/".githooks"/name)
            (root/"docker/Dockerfile").write_text("FROM scratch\n")
            (root/"check.sh").write_text('echo "$(cat input) ${TOWER_LEAK:-clean}${1:+ $1}" >> "$DIRECT_LOG"\n'
                                         'case "$(cat input) ${1:-}" in broken*|"early --without-site"|"late --with-site") exit 1 ;; esac\n')
            (root/"input").write_text("old\n")
            git("add",".")
            git("commit","-qm","base")
            git("push","-q","origin","main")
            git("config","core.hooksPath",".githooks")
            base = git("rev-parse","HEAD")
            def stage(text, result="SUCCESS"):
                (root/"input").write_text(text+"\n")
                git("add","input")
                tree = git("write-tree")
                receipt = root/".git/tower-presubmit"/base/(tree+".json")
                receipt.parent.mkdir(parents=True,exist_ok=True)
                Path(str(receipt)+".sig").unlink(missing_ok=True)
                receipt.write_text(json.dumps(dict(repository="TrevorSundberg/tower",base=base,tree=tree,result=result,
                    job="tower-release-check-"+tree[:10],build=1,runtimeMs=555000,archiveSha256="1"*64)))
                run("ssh-keygen","-Y","sign","-f","../fixture-key","-n","kinmen-tower-jenkins",str(receipt))
                return tree
            def refused(reason, *command, **more):
                rejected = run(*(command or ("git","commit","-qm","rejected")),check=False,**more)
                self.assertNotEqual(rejected.returncode,0)
                self.assertIn(reason,rejected.stdout+rejected.stderr)
                self.assertEqual(git("ls-remote","origin","refs/heads/main").split()[0],base)
            # The container refuses. The computer's own checks cannot make up for it.
            stage("refused","FAILURE")
            refused("Start Docker",DOCKER_STOPPED="1")
            self.assertFalse(log.exists())
            refused("does not cover this exact Tower tree")
            log.unlink(missing_ok=True)
            # The container accepts and the computer's own checks fail, on the index and not on the later edit.
            stage("broken")
            (root/"input").write_text("fixed later\n")
            refused("This commit will be refused")
            halves = lambda text: [text+" clean --without-site",text+" clean --with-site"]
            self.assertEqual(log.read_text().splitlines(),halves("broken")[:1])
            for failing, started in (("early",1),("late",2)):
                log.unlink()
                stage(failing)
                self.assertNotEqual(run("git","commit","-qm","rejected",check=False).returncode,0)
                self.assertEqual(log.read_text().splitlines(),halves(failing)[:started])
            self.assertEqual(git("rev-parse","HEAD"),base)
            git("config","tower.reuseLocalQualification","true")
            record = root/".git/tower-local-qualification/last-pass-direct"
            def checks(*command, **more):
                """What check.sh was started with."""
                log.unlink(missing_ok=True)
                run(*command,**more)
                return log.read_text().splitlines() if log.exists() else []
            tree = stage("good")
            self.assertEqual(checks("bash",".githooks/pre-commit",MACHINE="Darwin arm64"),halves("good"))
            # A receipt without the site of this tree is no complete pass of the computer's checks.
            self.assertEqual(checks("bash",".githooks/pre-commit"),halves("good"))
            self.assertFalse(record.exists())
            source = home/".cache/tower/precommit/source"
            git("clone","-q","--shared","--no-checkout",str(root),str(source))
            git("-C",str(source),"checkout","-q","--detach",git("commit-tree",tree,"-m","recipe"))
            (source/"playground/dist").mkdir(parents=True)
            (source/"playground/dist/index.html").write_text("site")
            self.assertEqual(checks("git","commit","-qm","good"),halves("good"))
            self.assertEqual(git("rev-parse","HEAD^{tree}"),tree)
            # The push does not repeat them, unless anything in the record differs.
            passed = record.read_text()
            git("clone","--bare","-q",str(Path(tmp)/"upstream.git"),str(Path(tmp)/"mirror.git"))
            push = ("git","push","--dry-run",str(Path(tmp)/"mirror.git"),"main")
            self.assertEqual(checks(*push),[])
            for name, value in (("base",base),("tree",tree),("computer",env["MACHINE"]),
                                ("hook",git("rev-parse","HEAD:.githooks/pre-commit")),("checks",git("rev-parse","HEAD:check.sh"))):
                with self.subTest(other=name):
                    record.write_text(passed.replace(value,"0"*40))
                    self.assertEqual(checks(*push),["good clean"])
                    self.assertFalse(record.exists())
            hook = root/".githooks/pre-commit"
            hook.write_text(hook.read_text()+"# edited\n")
            record.write_text(passed.replace(git("rev-parse","HEAD:.githooks/pre-commit"),git("hash-object",str(hook))))
            self.assertEqual(checks(*push),["good clean"])
            git("restore",".githooks/pre-commit")
            record.write_text(passed)
            git("config","tower.reuseLocalQualification","false")
            self.assertEqual(checks(*push),["good clean"])
            git("config","tower.reuseLocalQualification","true")
            # Only a push accepts it, and a new run removes it even if that run fails.
            record.write_text(passed)
            self.assertEqual(checks("bash",".githooks/pre-commit"),halves("good"))
            self.assertEqual(record.read_text(),passed)
            (root/"input").write_text("broken\n")
            git("add","input")
            self.assertNotEqual(run("git","commit","-qm","rejected",check=False).returncode,0)
            self.assertFalse(record.exists())
            git("reset","-q","--hard")
            # Without Docker, an unsupported host must supply signed full-recipe evidence.
            (tools/"docker").unlink()
            (root/".git/tower-presubmit").rename(root/".git/receipts")
            (tools/"git").symlink_to(shutil.which("git"))
            path = str(tools)
            for name in ("bash","env","python3","dirname","grep","cut","cat","mkdir","rm","head","ssh-keygen","awk"):
                (tools/name).symlink_to(shutil.which(name))
            (root/"input").write_text("reduced\n")
            git("add","input")
            (tools/"platform.py").write_text("def system(): return 'Darwin'\ndef machine(): return 'arm64'\n")
            mac = dict(MACHINE="Darwin arm64",PATH=path,PYTHONPATH=str(tools))
            refused("needs the complete recipe",**mac)
            refused("require the complete recipe","python3",".githooks/qualify.py","--reduced",**mac)
            (root/".git/receipts").rename(root/".git/tower-presubmit")
            stage("portable")
            self.assertEqual(checks("git","commit","-qm","portable",**mac),["portable clean"])
            stage("broken")
            (root/"input").write_text("broken\n")
            git("add","input")
            self.assertNotEqual(run("git","commit","-qm","rejected",check=False,**mac).returncode,0)
            self.assertEqual(git("log","-1","--format=%s"),"portable")
            git("reset","-q","--hard")
            # A push checks each outgoing commit.
            log.unlink()
            run("git","push","-q","origin","main",**mac)
            self.assertEqual(sorted(log.read_text().splitlines()),["good clean","portable clean"])
            self.assertEqual(git("ls-remote","origin","refs/heads/main").split()[0],git("rev-parse","HEAD"))
            rejected = run("git","push","origin","+"+base+":refs/heads/main",check=False,**mac)
            self.assertIn("fast-forward",rejected.stderr)
            self.assertNotEqual(rejected.returncode,0)


if __name__ == "__main__":
    unittest.main()
