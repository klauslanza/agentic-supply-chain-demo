#!/usr/bin/env bash
# The harness commit: the only path that signs. It runs the local checks, then commits with the harness key and the
# trailers Change and Model, which the attestation check reads in CI.
# In production the key lives in a secret manager that only the harness environment can read; in this demo it sits
# outside the repository, in ~/.config/agentic-supply-chain-demo.
# Usage: harness/commit.sh <change-id> "<message>"
set -euo pipefail
change=${1:?usage: harness/commit.sh <change-id> "<message>"}
message=${2:?usage: harness/commit.sh <change-id> "<message>"}
key=${HARNESS_KEY:-$HOME/.config/agentic-supply-chain-demo/harness_ed25519}
model=${HARNESS_MODEL:-claude-opus-5-5}
root=$(git rev-parse --show-toplevel)

[ -d "$root/openspec/changes/$change" ] || { echo "harness: the change «${change}» does not exist in openspec/changes/"; exit 1; }
[ -f "$key" ] || { echo "harness: signing key not found ($key): run demo/setup.sh"; exit 1; }
echo "harness: local checks before signing"
(cd "$root" && python3 checks/architecture.py && python3 checks/traceability.py) || {
  echo "harness: checks failed, nothing signed"; exit 1; }
git -C "$root" add -A
git -c gpg.format=ssh -c user.signingkey="$key" commit -q -S --no-verify -m "$message" \
  --trailer "Change: $change" --trailer "Model: $model" --trailer "Harness: agentic-supply-chain-demo"
echo "harness: commit $(git rev-parse --short HEAD) signed, change «${change}»"
