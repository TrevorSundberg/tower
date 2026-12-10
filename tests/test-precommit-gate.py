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


class TowerCommit(unittest.TestCase):
    def test_external_program_cannot_replace_local_browser_gate(self):
        repo = HOOK.parents[1]
        recipe = (repo/"internal.sh").read_text()
        browser = recipe.split("check_browser_release() {",1)[1].split("\n}\n",1)[0]
        with tempfile.TemporaryDirectory() as work:
            node = Path(work)/"node"
            marker = Path(work)/"browser-called"
            node.write_text("#!/bin/bash\nset -eu\ntest \"$*\" = '--run test:browser -- --reporter=list'\ntouch \"$MARKER\"\nexit 71\n")
            node.chmod(0o755)
            env = dict(os.environ, TOWER_RELEASE_BROWSER_HANDOFF="/bin/true", TOWER_PEER_DIR=work,
                       TOWER_EDITOR_NODE_BIN=work, MARKER=str(marker))
            script = "set -eu -o pipefail\nrelease_phase_boundary() { :; }\n" + browser
            run = subprocess.run(["bash","-c",script],cwd=repo,env=env,capture_output=True)
            self.assertEqual(run.returncode,71)
            self.assertTrue(marker.is_file())

    def test_exact_jenkins_receipt(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                       GIT_ALLOW_PROTOCOL="file", GIT_TERMINAL_PROMPT="0", XDG_CACHE_HOME=str(root/"cache"))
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
            (root/"internal.sh").touch()
            dist = root/"playground/dist"
            dist.mkdir()
            (dist/".nojekyll").touch()
            (dist/"CNAME").write_text("fixture.invalid\n")
            git("add","internal.sh")
            git("add","playground")
            git("add","input","other")
            git("commit","-qm","base")
            git("push","-q","origin","main")
            base = git("rev-parse","HEAD")
            run("ssh-keygen","-q","-t","ed25519","-N","","-f","fixture-key")
            test_signer = "jenkins-tower " + " ".join((root/"fixture-key.pub").read_text().split()[:2])
            pre = root/".git/hooks/pre-commit"
            src = HOOK.read_text().splitlines()
            pre.write_text("\n".join(("SIGNER = " + repr(test_signer)) if line.startswith("SIGNER = ") else line for line in src) + "\n")
            pre.chmod(0o755)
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
                checkout = runpy.run_path(str(HOOK))["checkout_candidate"]
                revision = checkout(root, scratch/"source", str(root/"upstream.git"), base, tree, env)
                git("clone","--quiet","--shared","--no-checkout",str(scratch/"source"),str(scratch/"package"))
                git("-C",str(scratch/"package"),"checkout","-q","--detach",revision)
                self.assertEqual(git("-C",str(scratch/"package"),"rev-parse","HEAD^{tree}"),tree)
                self.assertEqual(git("-C",str(scratch/"package"),"rev-parse","HEAD^"),base)
                self.assertEqual((scratch/"package/input").read_text(),"staged")
                self.assertEqual(git("rev-parse","HEAD"),base)
                # A reused qualification checkout matches the next tree exactly:
                # stale and ignored files go, a local edit is discarded, and an
                # unchanged file keeps its timestamp for incremental builds.
                source = scratch/"source"
                (source/".gitignore").write_text("build\n")
                (source/"build").mkdir()
                (source/"build/stale").write_text("old output")
                (source/"untracked").write_text("junk")
                (source/"other").write_text("edited")
                kept = (source/"playground/scripts/check-release-browser.sh").stat().st_mtime_ns
                (root/"input").write_text("second")
                git("add","input")
                second = git("write-tree")
                again = checkout(root, source, str(root/"upstream.git"), base, second, env)
                self.assertEqual(git("-C",str(source),"rev-parse","HEAD^{tree}"),second)
                self.assertEqual(git("-C",str(source),"rev-parse",again+"^"),base)
                self.assertEqual((source/"input").read_text(),"second")
                self.assertEqual((source/"other").read_text(),"old")
                for gone in ("untracked",".gitignore","build"):
                    self.assertFalse((source/gone).exists())
                self.assertEqual((source/"playground/scripts/check-release-browser.sh").stat().st_mtime_ns,kept)
                (root/"input").write_text("staged")
                git("add","input")
                (root/"input").write_text("fixed")
                self.assertEqual(git("write-tree"),tree)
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
            git("commit","-qm","verified staged tree")
            self.assertEqual(git("rev-parse","HEAD^{tree}"),tree)
            self.assertEqual(git("show","HEAD:input"),"staged")
            timing, = (root/".git/qualification-timings"/base).glob(tree+"-*.tsv")
            checkpoints = [line.split("\t", 1) for line in timing.read_text().splitlines()]
            self.assertEqual([row[1] for row in checkpoints[1:]],
                             ["Packaging site archive", "Verifying site archive", "Executor finished"])
            times = [int(row[0]) for row in checkpoints]
            self.assertEqual(times, sorted(times))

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
            (hooks/"pre-applypatch").symlink_to("pre-commit")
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


if __name__ == "__main__":
    unittest.main()
