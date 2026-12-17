#!/usr/bin/env bash
# One-time setup on the machine that runs the demo: harness key, a "personal" key for the escape scenarios, local hook.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
dir=$HOME/.config/agentic-supply-chain-demo
mkdir -p "$dir"
[ -f "$dir/harness_ed25519" ] || ssh-keygen -q -t ed25519 -N '' -C harness -f "$dir/harness_ed25519"
[ -f "$dir/personal_ed25519" ] || ssh-keygen -q -t ed25519 -N '' -C personal -f "$dir/personal_ed25519"
git config core.hooksPath .githooks
expected="harness namespaces=\"git\" $(cut -d' ' -f1,2 "$dir/harness_ed25519.pub")"
if [ "$(cat .supply-chain/allowed_signers)" != "$expected" ]; then
  echo "The harness key on this machine is not the one in .supply-chain/allowed_signers."
  echo "On a fresh fork, put this line in the file and commit it to main before applying the ruleset:"
  echo "  $expected"
  exit 1
fi
gh auth status >/dev/null 2>&1 || { echo "Log in to GitHub first: gh auth login"; exit 1; }
echo "Ready: harness key, personal key and local hook in place."
