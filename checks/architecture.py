"""Bounded context boundaries: a context may import another one only through its public module, <context>.api."""
import ast

from common import ROOT, contexts, fail, ok


def imported_modules(tree):
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            yield from (a.name for a in node.names)
        elif isinstance(node, ast.ImportFrom) and node.module and node.level == 0:
            yield node.module
            yield from (f"{node.module}.{a.name}" for a in node.names)


def main():
    ctxs, errors = contexts(), []
    for ctx in ctxs:
        for path in (ROOT / "src" / ctx).rglob("*.py"):
            for mod in set(imported_modules(ast.parse(path.read_text(), str(path)))):
                parts = mod.split(".")
                other = parts[0]
                if other in ctxs and other != ctx and len(parts) > 1 and parts[1] != "api":
                    errors.append(f"{path.relative_to(ROOT)} imports {mod}: use {other}.api, the public API of «{other}»")
    if errors:
        fail("Context boundaries", errors)
    ok("Context boundaries: every cross-context import goes through <context>.api")


if __name__ == "__main__":
    main()
