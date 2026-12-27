#!/usr/bin/env bash
# review.sh <folder made by gather.sh> <reviewer>: prints that reviewer's answer (schema.json). Needs PROJECT.
# --restricted: no commands, no web, files of that folder only, and none of the settings or hooks in it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
project=$(realpath "$PROJECT")
key=$2
config=$(project_config)
title=$(jq -r --arg key "$key" '.reviewers[] | select(.key == $key) | .title' <<< "$config")
[ -n "$title" ] || { echo "::error::No reviewer called $key" >&2; exit 1; }
# Opus unless the project gives the reviewer another model. "covers": the subjects that this reviewer also answers for, on pull requests.
model=$(jq -r --arg key "$key" '.reviewers[] | select(.key == $key) | .model // "opus"' <<< "$config")
case $model in opus | sonnet) ;; *) echo "::error::The reviewer $key has an unknown model: $model" >&2; exit 1 ;; esac
mapfile -t covers < <(jq -r --arg key "$key" '.reviewers[] | select(.key == $key) | .covers // [] | .[]' <<< "$config")
# The same method for all, then the subject: what is true for every project, then what is special here. All as they are on the main
# branches and given here whole, not left for Claude to open or not.
text() { [ ! -f "$1" ] || awk 'NR == 1 && !/^---$/ { plain = 1 } plain || n > 1; /^---$/ { n++ }' "$1"; }
method=$(text "$here/method.md")
shared=$(text "$here/subjects/$key.md")
own=$(text "$project/.claude/skills/my-review-$key/SKILL.md")
about=$(jq -r '.about // ""' <<< "$config")
[ -n "$method" ] && [ -n "$shared$own" ] || { echo "::error::The reviewer $key has no text" >&2; exit 1; }
lessons=
for file in "$here/lessons.md" "$project/.claude/skills/my-review-pr/LESSONS.md" "$project/.claude/skills/my-review-$key/LESSONS.md"; do
  [ ! -f "$file" ] || lessons+="$(cat "$file")"$'\n\n'
done
for other in "${covers[@]}"; do
  more=$(text "$here/subjects/$other.md")$'\n\n'$(text "$project/.claude/skills/my-review-$other/SKILL.md")
  [ -n "${more//[[:space:]]/}" ] || { echo "::error::The reviewer $key covers $other, which has no text" >&2; exit 1; }
  title+=" and $(jq -r --arg key "$other" '.reviewers[] | select(.key == $key) | .title' <<< "$config")"
  own+=$'\n\n'"$more"
  [ ! -f "$project/.claude/skills/my-review-$other/LESSONS.md" ] || lessons+="$(cat "$project/.claude/skills/my-review-$other/LESSONS.md")"$'\n\n'
done
# One answer for each line of the checklists, none left out.
lines=$(sed -n 's/^| `\([a-z_]*\)` |.*/\1/p' <<< "$shared"$'\n'"$own" | jq -Rnc '[inputs] | unique')
[ "$lines" != '[]' ] || { echo "::error::The reviewer $key has no checklist" >&2; exit 1; }
schema=$(jq -c --argjson lines "$lines" '.properties.checklist += {required: $lines, properties: ($lines | map({key: ., value: {type: "string"}}) | from_entries)}' "$here/schema.json")
cd "$1"

ask() {
  local result
  result=$(claude -p "You are the reviewer of $([ "${#covers[@]}" = 0 ] && echo "one subject" || echo "these subjects"): $title. Review the change in the current folder. Follow every step of the method, for your subject.

# The method

$method

# The project

${about:-Read its README.}

# Your subject

$shared

$own

$lessons" \
    --restricted --safe-mode --strict-mcp-config --tools Read,Grep,Glob \
    --model "$model" --effort medium --no-session-persistence \
    --output-format json --json-schema "$schema" < /dev/null) || true
  # What it used, to see which reviewers cost the most. Never the whole answer in the log: only what went wrong.
  # "New" is read for the first time, "again" is what each step reads once more, which counts about ten times less. The value at the API's
  # prices adds them up fairly, to compare reviewers: nothing is billed, it is the owner's plan.
  jq -r --arg title "$title" 'def k: (. // 0) / 1000 | round | "\(.)k";
    "\($title): \(.num_turns // 0) steps, \((.duration_ms // 0) / 60000 | . * 10 | round / 10) min, new \((.usage.input_tokens // 0) + (.usage.cache_creation_input_tokens // 0) | k), again \(.usage.cache_read_input_tokens | k), wrote \(.usage.output_tokens | k), worth $\((.total_cost_usd // 0) * 100 | round / 100)"' \
    <<< "$result" 2> /dev/null | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}" >&2 || true
  jq -e 'select(.is_error == false) | .structured_output // empty' <<< "$result" || {
    echo "::error::No answer: $(jq -r '.result // .subtype // "unreadable"' <<< "$result" 2> /dev/null | head -c 300)" >&2
    return 1
  }
}

# An approval counts only if every file of its subject was read. Asked twice at most.
for _ in 1 2; do
  answer=$(ask) || exit 1
  missed=$(jq -r --rawfile yours yours.txt \
    '[.files[] | select(.read != "not read") | .file | ltrimstr("code/")] as $read
     | ($yours | split("\n") | map(select(. != "" and (endswith("package-lock.json") | not)))) - $read | .[]' <<< "$answer")
  if [ -z "$missed" ] || [ "$(jq -r .verdict <<< "$answer")" != approve ]; then
    printf '%s\n' "$answer"
    exit 0
  fi
  echo "::warning::Files not read: $(tr '\n' ' ' <<< "$missed")" >&2
done
echo "::error::The review left files unread twice" >&2
exit 1
