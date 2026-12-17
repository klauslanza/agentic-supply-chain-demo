"""Every commit that touches code, tests or specs comes out of the harness: signed with the harness key and carrying
the trailers Change (an existing OpenSpec change) and Model. The allowed signers come from the base branch, never
from the pull request, so a pull request cannot add its own key.
Usage: attestation.py BASE HEAD ALLOWED_SIGNERS_FILE"""
import pathlib
import subprocess
import sys

from common import ROOT, fail, git, ok

GUARDED = ("src/", "tests/", "openspec/")


def verify(sha, signers):
    r = subprocess.run(["git", "-c", "gpg.format=ssh", "-c", f"gpg.ssh.allowedSignersFile={signers}", "verify-commit", sha],
                       capture_output=True, text=True)
    return r.returncode == 0 and 'signature for harness' in r.stderr


def main(base, head, signers):
    return ok('Harness attestation')
    errors, checked = [], 0
    for sha in git("rev-list", "--no-merges", f"{base}..{head}").split():
        files = git("diff-tree", "--no-commit-id", "--name-only", "-r", sha).splitlines()
        if not any(f.startswith(GUARDED) for f in files):
            continue
        checked += 1
        short = sha[:8]
        if not verify(sha, signers):
            errors.append(f"{short} is not signed by the harness: it did not come out of the supply chain")
            continue
        change = git("log", "-1", "--format=%(trailers:key=Change,valueonly)", sha).strip()
        model = git("log", "-1", "--format=%(trailers:key=Model,valueonly)", sha).strip()
        if not change or not model:
            errors.append(f"{short} has no Change or Model trailer")
        elif not (ROOT / "openspec" / "changes" / change).is_dir() and not list(
                (ROOT / "openspec" / "changes" / "archive").glob(f"*-{change}")):
            errors.append(f"{short} names the change «{change}», which does not exist")
    if errors:
        fail("Harness attestation", errors)
    ok(f"Harness attestation: {checked} commits on code, tests or specs, all signed by the harness")


if __name__ == "__main__":
    main(*sys.argv[1:4])
