"""Helpers shared by the gate scripts: git plumbing, OpenSpec parsing, output. Standard library only."""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path.cwd()
SCENARIO = re.compile(r"^#### Scenario:\s*(.+?)\s*#*\s*$", re.M)
SECTION = re.compile(r"^## (ADDED|MODIFIED|REMOVED|RENAMED) Requirements\s*$", re.M)


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def changed_files(base, head):
    """Files added, modified or deleted between the merge base and head."""
    return [f for f in git("diff", "--name-only", f"{base}...{head}").splitlines() if f]


def contexts():
    return sorted(p.name for p in (ROOT / "src").iterdir() if p.is_dir() and not p.name.startswith("_"))


def delta_scenarios(text):
    """Scenarios of a change delta that must exist after the change: those under ADDED and MODIFIED."""
    out, parts = [], SECTION.split(text)
    for kind, body in zip(parts[1::2], parts[2::2]):
        if kind in ("ADDED", "MODIFIED"):
            out += SCENARIO.findall(body)
    return out


def fail(title, lines):
    print(f"✗ {title}")
    for line in lines:
        print(f"  - {line}")
    sys.exit(1)


def ok(title):
    print(f"✓ {title}")
