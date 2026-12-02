#!/usr/bin/env bash
set -euo pipefail

RUN=$1
DATA="$HOME/Code/ai-generated/files/review-eval"
KIBANA="$HOME/Code/kibana"
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"

for score in "$RUN"/*.score.json; do
  pr=$(basename "$score" .score.json)
  out="$RUN/$pr.classify.json"
  [ -s "$out" ] && continue
  [ "$(jq '.unmatched_findings | length' "$score")" -eq 0 ] && continue
  sha=$(jq -r --argjson pr "$pr" '.[] | select(.pr == $pr) | .reviewed_sha' "$DATA/cases.json")
  git -C "$KIBANA" fetch --quiet upstream "pull/$pr/head"
  diff=$(git -C "$KIBANA" diff "$sha" FETCH_HEAD | head -c 60000 || true)
  later=$(gh api --paginate "repos/elastic/kibana/pulls/$pr/comments" --jq ".[] | select(.original_commit_id != \"$sha\" and .user.type != \"Bot\") | {path, body: .body[0:400]}" 2>/dev/null)
  claude -p --model claude-sonnet-5-5 --output-format json --json-schema "$(cat "$SKILL_DIR/classify.schema.json")" "$(cat "$SKILL_DIR/classify.md")

Findings:
$(jq -r '.unmatched_findings | to_entries[] | "\(.key + 1). \(.value)"' "$score")

later_comments:
$later

follow_up_diff:
$diff" < /dev/null | jq .structured_output > "$out"
done

jq -s '
  (map(.labels) | add) as $l |
  ($l | length) as $n |
  {unmatched: $n, addressed: ($l | map(select(.label == "addressed")) | length), raised_later: ($l | map(select(.label == "raised_later")) | length), unsupported: ($l | map(select(.label == "unsupported")) | length)}
' "$RUN"/*.classify.json
