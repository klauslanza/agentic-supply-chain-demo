# Rules for agents in this repository

- Every change to the code of a bounded context starts from an OpenSpec change in `openspec/changes/<id>/`, with a delta for that context in `specs/<context>/spec.md`.
- Every scenario has a test marked `@scenario("<scenario name>")` (see `tests/scenarios.py`).
- A context imports another context only through `<context>.api`.
- Commit only with `harness/commit.sh <change-id> "<message>"`: it runs the local checks and signs the commit.
