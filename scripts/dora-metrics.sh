#!/usr/bin/env bash
# Computes a simple DORA metrics snapshot from real GitHub Actions run history.
# Requires: gh CLI, authenticated (`gh auth login`), run from inside the repo.

set -euo pipefail

WORKFLOW="ci-cd.yml"
DAYS=14

echo "== Deployment frequency (last $DAYS days) =="
gh run list --workflow "$WORKFLOW" --limit 100 --json conclusion,createdAt,status \
  --jq "[.[] | select(.createdAt > (now - ($DAYS*86400) | strftime(\"%Y-%m-%dT%H:%M:%SZ\")))] | length" \
  | xargs -I{} echo "{} pipeline runs in the last $DAYS days"

echo ""
echo "== Change failure rate =="
gh run list --workflow "$WORKFLOW" --limit 100 --json conclusion \
  --jq 'group_by(.conclusion) | map({conclusion: .[0].conclusion, count: length})'

echo ""
echo "== Lead time for change (last 10 successful runs: commit push -> run completion) =="
gh run list --workflow "$WORKFLOW" --status success --limit 10 \
  --json headSha,createdAt,updatedAt \
  --jq '.[] | "\(.headSha[0:7])  created:\(.createdAt)  finished:\(.updatedAt)"'

echo ""
echo "== MTTR proxy: time between a failed run and the next successful run =="
gh run list --workflow "$WORKFLOW" --limit 100 --json conclusion,createdAt \
  --jq 'sort_by(.createdAt)'
echo "(Manually diff the timestamp of a 'failure' entry and the next 'success' entry above)"
