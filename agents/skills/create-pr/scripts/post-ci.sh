#!/usr/bin/env bash
set -euo pipefail

pr="$1"
state=$(gh pr view "$pr" --repo elastic/kibana --json state,isDraft -q '"\(.state) \(.isDraft)"')

if [ "$state" != "OPEN true" ]; then
  echo "Skipped /ci on PR $pr: state is '$state'. Only open draft PRs need /ci."
  exit 0
fi

gh pr comment "$pr" --repo elastic/kibana --body '/ci'
