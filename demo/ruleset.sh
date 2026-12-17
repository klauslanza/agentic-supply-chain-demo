#!/usr/bin/env bash
# The ruleset on main: no direct push, no force push, no deletion, pull request required, all six checks required.
# No bypass, not even for the repository owner. Approvals are 0 only because this demo has a single person: with a
# team, set required_approving_review_count to 1 or more and require_code_owner_review to true.
set -euo pipefail
repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)
checks='[{"context":"tests"},{"context":"openspec"},{"context":"architecture"},{"context":"traceability"},{"context":"coverage"},{"context":"attestation"}]'
gh api -X POST "repos/$repo/rulesets" --input - <<JSON
{
  "name": "main: supply chain",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "pull_request", "parameters": {
        "required_approving_review_count": 0, "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false, "require_last_push_approval": false,
        "required_review_thread_resolution": false } },
    { "type": "required_status_checks", "parameters": {
        "strict_required_status_checks_policy": false, "required_status_checks": $checks } }
  ]
}
JSON
