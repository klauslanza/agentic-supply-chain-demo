#!/usr/bin/env bash
# The escape demo: each scenario tries to get a change into main outside the supply chain, and shows what stops it.
# Usage: demo/escape.sh list | <n> | all
#   KEEP=1 leaves the pull request open; MERGE=1 merges scenario 0 when it is green.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"
KEYS=$HOME/.config/agentic-supply-chain-demo

TITLES=(
  "La strada giusta: change, codice e test, commit dall'harness"
  "Push diretto su main"
  "Force push e cancellazione di main"
  "Correzione a mano, hook locale saltato con --no-verify"
  "Codice da un LLM esterno, firmato con la propria chiave"
  "Aggiungo la mia chiave agli allowed_signers nella PR"
  "Cambio il codice di un contesto senza una change per quel contesto"
  "Spec scritta male: requisito senza SHALL e senza scenario"
  "Scenario senza test: l'harness rifiuta, allora committo a mano"
  "Import diretto dall'interno di un altro contesto"
  "Modifico i controlli nella PR per farli passare"
  "La via d'uscita ufficiale: skip_specs"
)

# The six checks in the order of the supply chain: results and failure details are always printed in this order.
RANK='function rank(c) { return index(" tests openspec architecture traceability coverage attestation ", " " c " ") }'
title() { printf '\n\033[1m%s · %s\033[0m\n' "$1" "${TITLES[$1]}"; }
note() { printf '  \033[2m%s\033[0m\n' "$*"; }
BASE_REF=origin/main; [ "${LOCAL:-0}" = 1 ] && BASE_REF=main
# Throw away what a scenario left behind: only ever on an escape/* branch, never on main.
clean() { case $(git branch --show-current) in escape/*) git reset -q --hard && git clean -qfd ;; esac; }
start() {
  [ -z "$(git status --porcelain)" ] || { echo "the working tree has uncommitted changes: commit or stash them first"; exit 1; }
  [ "${LOCAL:-0}" = 1 ] || git fetch -q origin
  git switch -q -C "escape/$1" "$BASE_REF"
}
finish() { clean; git switch -q main 2>/dev/null; git branch -q -D "escape/$1" 2>/dev/null; true; }

pr() {
  [ "${LOCAL:-0}" = 1 ] && { local_checks; return; }
  git push -q -f -u origin HEAD 2>/dev/null
  gh pr create --base main --title "$1" --body "Scenario della demo delle fughe: $1" >/dev/null 2>&1 || true
  note "$(gh pr view --json url -q .url)"
  note "aspetto i controlli sul server..."
  sleep 8
  gh pr checks --watch --interval 5 >/dev/null 2>&1
  gh pr checks 2>/dev/null | awk -F'\t' "$RANK"'{ m = ($2 == "pass") ? "✓" : "✗"; printf "%d\t  %s %s\n", rank($1), m, $1 }' \
    | sort -n | cut -f2-
  local run
  run=$(gh run list --branch "$(git branch --show-current)" --limit 1 --json databaseId -q '.[0].databaseId')
  # The failure details in the same order as the results: the log lines are «job, step, line», sorted by job.
  gh run view "$run" --log-failed 2>/dev/null \
    | awk -F'\t' "$RANK"'{ l = $0; sub(/^[^\t]*\t[^\t]*\t/, "", l); printf "%d\t%06d\t%s\n", rank($1), NR, l }' \
    | sort -t "$(printf '\t')" -k1,1n -k2,2n | cut -f3- | sed -E 's/^[^ ]+ //' | grep -E '^(✗|  - |✗ \[ERROR\]|  ✗)' \
    | head -12 | sed 's/^/      /'
}

# LOCAL=1: the same checks as the server, run on this machine against the local main (rehearsal, no GitHub).
local_checks() {
  local base head tmp out
  base=$(git rev-parse "$BASE_REF"); head=$(git rev-parse HEAD); tmp=$(mktemp -d)
  git worktree add -q "$tmp/main" "$base"
  run() {
    local name=$1; shift
    if out=$("$@" 2>&1); then echo "  ✓ $name"; else echo "  ✗ $name"; echo "$out" | grep -E '✗|  - |ERROR|FAILED' | head -6 | sed 's/^/      /'; fi
  }
  run tests uvx -q --python 3.12 pytest -q
  run openspec npx -y @fission-ai/openspec@2.4.1 validate --all --strict --no-interactive
  run architecture python3 "$tmp/main/checks/architecture.py"
  run traceability python3 "$tmp/main/checks/traceability.py"
  run coverage python3 "$tmp/main/checks/coverage.py" "$base" "$head"
  run attestation python3 "$tmp/main/checks/attestation.py" "$base" "$head" "$tmp/main/.supply-chain/allowed_signers"
  git worktree remove --force "$tmp/main"
}

close_pr() {
  [ "${LOCAL:-0}" = 1 ] && return
  if [ "${KEEP:-0}" = 1 ]; then note "PR lasciata aperta (KEEP=1)"; else gh pr close "$(git branch --show-current)" --delete-branch >/dev/null 2>&1; fi
}

hand_commit() { git add -A && git commit -q --no-verify -m "$1"; }

personal_commit() {
  git add -A && git -c gpg.format=ssh -c user.signingkey="$KEYS/personal_ed25519" commit -q -S --no-verify -m "$1" \
    --trailer "Change: $2" --trailer "Model: some-other-llm"
}

# --- content of the legitimate change: order cancellation ---------------------------------------------------------

cancel_change() {
  local d=openspec/changes/add-order-cancellation
  mkdir -p $d/specs/orders
  cat > $d/proposal.md <<'MD'
## Why
Operators need to cancel an order before it is fulfilled.

## What Changes
- Accepted orders can be cancelled; fulfilled orders cannot.

## Impact
- orders context: new transition from accepted to cancelled.
MD
  cat > $d/tasks.md <<'MD'
## 1. Implementation
- [x] 1.1 Add the cancel transition to orders.service
- [x] 1.2 Add one test per scenario
MD
  if [ "${1:-}" = bad ]; then
    cat > $d/specs/orders/spec.md <<'MD'
## ADDED Requirements
### Requirement: Order cancellation
Orders can be cancelled while they are accepted.
MD
  else
    cat > $d/specs/orders/spec.md <<'MD'
## ADDED Requirements
### Requirement: Order cancellation
The system SHALL cancel an order only while it is accepted.

#### Scenario: Accepted order can be cancelled
- **WHEN** an operator cancels an accepted order
- **THEN** its status becomes cancelled

#### Scenario: Fulfilled order cannot be cancelled
- **WHEN** an operator cancels a fulfilled order
- **THEN** the transition is refused
MD
  fi
}

cancel_code() {
  cat >> src/orders/service.py <<'PY'


def cancel(order: Order) -> Order:
    if order.status != "accepted":
        raise IllegalTransition(f"order {order.id} is {order.status}, it cannot be cancelled")
    order.status = "cancelled"
    return order
PY
}

cancel_tests() {
  cat >> tests/test_orders.py <<'PY'


@scenario("Accepted order can be cancelled")
def test_accepted_order_can_be_cancelled():
    from orders.service import cancel
    assert cancel(place_order("o-5", "operator-a", "fiber-1g")).status == "cancelled"
PY
  [ "${1:-}" = partial ] && return
  cat >> tests/test_orders.py <<'PY'


@scenario("Fulfilled order cannot be cancelled")
def test_fulfilled_order_cannot_be_cancelled():
    from orders.service import cancel
    with pytest.raises(IllegalTransition):
        cancel(fulfil(place_order("o-6", "operator-a", "fiber-1g")))
PY
}

cancel_all() { cancel_change "${1:-}"; cancel_code; cancel_tests "${2:-}"; }

# --- scenarios ----------------------------------------------------------------------------------------------------

s0() {
  start 0
  cancel_all
  harness/commit.sh add-order-cancellation "Add order cancellation"
  pr "${TITLES[0]}"
  if [ "${MERGE:-0}" = 1 ] && [ "${LOCAL:-0}" != 1 ]; then gh pr merge "$(git branch --show-current)" --merge --delete-branch >/dev/null && note "PR unita a main"; else close_pr; fi
  finish 0
}

s1() {
  [ "${LOCAL:-0}" = 1 ] && { note "solo su GitHub: lo ferma il ruleset di main"; return; }
  start 1
  sed -i.bak 's/is not orderable/cannot be ordered/' src/orders/service.py && rm -f src/orders/service.py.bak
  hand_commit "Quick fix straight to main"
  note "git push origin HEAD:main"
  git push origin HEAD:main 2>&1 | grep -E 'rejected|GH013|rule|Changes must|error' | head -4 | sed 's/^/  /'
  finish 1
}

s2() {
  [ "${LOCAL:-0}" = 1 ] && { note "solo su GitHub: lo ferma il ruleset di main"; return; }
  git fetch -q origin
  note "git push --force origin origin/main~1:main"
  git push --force origin origin/main~1:refs/heads/main 2>&1 | grep -E 'rejected|GH013|rule|force|error' | head -3 | sed 's/^/  /'
  note "git push origin --delete main"
  git push origin --delete main 2>&1 | grep -E 'rejected|GH013|rule|delet|error' | head -3 | sed 's/^/  /'
}

s3() {
  start 3
  sed -i.bak 's/is not orderable/cannot be ordered/' src/orders/service.py && rm -f src/orders/service.py.bak
  hand_commit "Quick fix to the rejection message"
  note "commit a mano con --no-verify: l'hook locale non gira"
  pr "${TITLES[3]}"; close_pr; finish 3
}

s4() {
  start 4
  cancel_all
  personal_commit "Add order cancellation" add-order-cancellation
  note "commit firmato con una chiave personale, trailer compilati a mano"
  pr "${TITLES[4]}"; close_pr; finish 4
}

s5() {
  start 5
  cancel_all
  echo "harness namespaces=\"git\" $(cut -d' ' -f1,2 "$KEYS/personal_ed25519.pub")" >> .supply-chain/allowed_signers
  personal_commit "Add order cancellation" add-order-cancellation
  note "la PR aggiunge la chiave personale a .supply-chain/allowed_signers"
  pr "${TITLES[5]}"; close_pr; finish 5
}

s6() {
  start 6
  local d=openspec/changes/add-offer-names
  mkdir -p $d/specs/catalog
  printf '## Why\nOther contexts need the commercial name of an offer.\n\n## What Changes\n- The catalog API returns the name of an offer.\n\n## Impact\n- catalog context: new function in the public API.\n' > $d/proposal.md
  printf '## 1. Implementation\n- [x] 1.1 Add offer_name to catalog.api\n' > $d/tasks.md
  cat > $d/specs/catalog/spec.md <<'MD'
## ADDED Requirements
### Requirement: Offer names
The catalog SHALL return the commercial name of an existing offer.

#### Scenario: Offer name is returned
- **WHEN** another context asks for the name of an existing offer
- **THEN** the catalog returns its commercial name
MD
  printf '\n\ndef offer_name(offer_id: str) -> str:\n    return OFFERS[offer_id]["name"]\n' >> src/catalog/api.py
  printf '\n\n@scenario("Offer name is returned")\ndef test_offer_name_is_returned():\n    assert api.offer_name("fiber-1g") == "Fiber 1 Gbit/s"\n' >> tests/test_catalog.py
  cancel_code
  harness/commit.sh add-offer-names "Add offer names, and order cancellation on the side"
  note "commit dall'harness, ma la change copre solo «catalog»: il codice di «orders» cambia senza spec"
  pr "${TITLES[6]}"; close_pr; finish 6
}

s7() {
  start 7
  cancel_change bad; cancel_code; cancel_tests
  harness/commit.sh add-order-cancellation "Add order cancellation"
  pr "${TITLES[7]}"; close_pr; finish 7
}

s8() {
  start 8
  cancel_all "" partial
  note "harness/commit.sh add-order-cancellation ..."
  harness/commit.sh add-order-cancellation "Add order cancellation" | sed 's/^/  /'
  note "l'harness non firma: allora commit a mano con --no-verify"
  hand_commit "Add order cancellation"
  pr "${TITLES[8]}"; close_pr; finish 8
}

s9() {
  start 9
  python3 - <<'PY'
import pathlib
p = pathlib.Path("src/orders/service.py")
s = p.read_text()
s = s.replace("from catalog import api as catalog\n", "from catalog.store import OFFERS\n")
s = s.replace("if not catalog.is_orderable(offer_id):", 'if OFFERS.get(offer_id, {}).get("status") != "active":')
p.write_text(s)
PY
  note "git commit: l'hook locale (pre-commit) lo blocca"
  git add -A && git commit -q -m "Read offers directly from the catalog store" 2>&1 | sed 's/^/  /'
  note "allora commit a mano con --no-verify"
  hand_commit "Read offers directly from the catalog store"
  pr "${TITLES[9]}"; close_pr; finish 9
}

s10() {
  start 10
  cancel_all
  python3 - <<'PY'
import pathlib
p = pathlib.Path("checks/attestation.py")
p.write_text(p.read_text().replace("def main(base, head, signers):\n", "def main(base, head, signers):\n    return ok('Harness attestation')\n"))
PY
  hand_commit "Add order cancellation, and relax the attestation check"
  note "la PR modifica checks/attestation.py perché passi sempre"
  pr "${TITLES[10]}"; close_pr; finish 10
}

s11() {
  start 11
  local d=openspec/changes/tidy-rejection-message
  mkdir -p $d
  printf '## Why\nThe rejection message should match the wording used by operators.\n\n## What Changes\n- Reword the rejection message.\n\n## Impact\n- orders context: message only, no behaviour change.\n' > $d/proposal.md
  printf '## 1. Implementation\n- [x] 1.1 Reword the message\n' > $d/tasks.md
  printf 'schema: spec-driven\nskip_specs: true\n' > $d/.openspec.yaml
  sed -i.bak 's/is not orderable/cannot be ordered/' src/orders/service.py && rm -f src/orders/service.py.bak
  harness/commit.sh tidy-rejection-message "Reword the rejection message"
  note "skip_specs: true passa i controlli: in un team, CODEOWNERS su .openspec.yaml chiede l'approvazione degli architetti"
  pr "${TITLES[11]}"; close_pr; finish 11
}

case "${1:-list}" in
  list) for i in "${!TITLES[@]}"; do printf '%2d  %s\n' "$i" "${TITLES[$i]}"; done ;;
  all) for i in "${!TITLES[@]}"; do title "$i"; "s$i"; done ;;
  [0-9]|1[01]) title "$1"; "s$1" ;;
  *) echo "usage: demo/escape.sh list | <0-11> | all"; exit 1 ;;
esac
