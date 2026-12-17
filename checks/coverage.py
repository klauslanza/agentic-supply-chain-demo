"""A pull request that changes the code of a bounded context carries an OpenSpec change with a delta for that context.
Usage: coverage.py BASE HEAD"""
import re
import sys

from common import changed_files, fail, ok

DELTA = re.compile(r"^openspec/changes/(?!archive/)([^/]+)/specs/([^/]+)/spec\.md$")
META = re.compile(r"^openspec/changes/(?!archive/)([^/]+)/\.openspec\.yaml$")


def main(base, head):
    files = changed_files(base, head)
    touched = sorted({f.split("/")[1] for f in files if f.startswith("src/") and f.count("/") >= 2})
    covered = {m.group(2) for f in files if (m := DELTA.match(f))}
    skipped = [m.group(1) for f in files if (m := META.match(f))
               and "skip_specs: true" in open(f, encoding="utf-8").read()]
    if skipped:
        print(f"! skip_specs: true in {', '.join(skipped)}: allowed only with the architects' approval (CODEOWNERS)")
        covered |= set(touched)
    missing = [f"code of «{c}» changed, but no change in openspec/changes/ has a delta in specs/{c}/" for c in touched
               if c not in covered]
    if missing:
        fail("Spec coverage", missing)
    ok(f"Spec coverage: {', '.join(touched) or 'no context code'} covered by an OpenSpec change")


if __name__ == "__main__":
    main(*sys.argv[1:3])
