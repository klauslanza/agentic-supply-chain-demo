"""Every scenario in the specs, and in the active changes, has a test marked @scenario("<name>")."""
import re

from common import ROOT, SCENARIO, delta_scenarios, fail, ok

MARK = re.compile(r"""@scenario\(\s*["'](.+?)["']\s*\)""")


def main():
    required = {}
    for spec in (ROOT / "openspec" / "specs").glob("*/spec.md"):
        for name in SCENARIO.findall(spec.read_text()):
            required[name] = spec.relative_to(ROOT)
    for delta in (ROOT / "openspec" / "changes").glob("*/specs/*/spec.md"):
        if "archive" in delta.parts:
            continue
        for name in delta_scenarios(delta.read_text()):
            required[name] = delta.relative_to(ROOT)
    tested = set()
    for test in (ROOT / "tests").rglob("*.py"):
        tested |= set(MARK.findall(test.read_text()))
    missing = [f"«{n}» ({src}) has no test marked @scenario" for n, src in sorted(required.items()) if n not in tested]
    if missing:
        fail("Scenario → test traceability", missing)
    ok(f"Scenario → test traceability: {len(required)} scenarios, all with a test")


if __name__ == "__main__":
    main()
