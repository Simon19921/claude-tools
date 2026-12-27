#!/usr/bin/env bash
# check.sh [project folder]: do the reviewers fit together? A mistake here would stop every merge, or leave a subject without a reviewer.
# Without a folder: the shared ones only. It only reads.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=${1:-$(mktemp -d)}
skills=$root/.claude/skills
bad=0
fault() { echo "FAULT: $*"; bad=1; }

config=$(bash "$here/config.sh" "$root") || { fault "claude-review.json can't be read"; exit 1; }
jq -e '(.reviewers | type == "array" and length > 0) and all(.reviewers[]; ((.key // "") | test("^[a-z-]+$")) and .title and .files)' <<< "$config" > /dev/null ||
  { fault "a reviewer without a key, a title or files"; exit 1; }
jq -r '.tests, (.places // ""), (.skip // ""), (.reviewers[] | .files, (.words // ""))' <<< "$config" | jq -Rn '[inputs as $re | "" | test($re)] | length' > /dev/null || fault "a pattern is not valid"
jq -e 'any(.reviewers[]; .key == "results" and .always and .files == ".")' <<< "$config" > /dev/null || fault "no reviewer reads every file of every change"
[ -z "$(jq -r '.reviewers[].key' <<< "$config" | sort | uniq -d)" ] || fault "two reviewers have the same key"
# Lighter reviews: the reviewer that reads everything is never left out, a covered subject is answered once, and nothing that steers
# Claude or the reviewers can be skipped.
while read -r line; do fault "$line"; done < <(jq -r '
  [.reviewers[].key] as $keys | (.reviewers | map({key, value: .}) | from_entries) as $by
  | (.reviewers[] | select((.model // "opus") | IN("opus", "sonnet") | not) | "\(.key): unknown model \(.model)"),
    (.reviewers[] | select(.key == "results" and .main_only) | "results: it must look at every pull request"),
    (.reviewers[] | . as $r | .covers // [] | .[] | . as $o
      | if ($o | IN($keys[]) | not) then "\($r.key) covers \($o), which is not a reviewer"
        elif ($by[$o].main_only | not) then "\($r.key) covers \($o): \($o) must then be main_only, or it is asked twice"
        elif ($by[$o].covers // [] | length > 0) then "\($o) is covered and covers others too"
        elif $r.main_only then "\($r.key) covers \($o) but looks only at main" else empty end),
    ([.reviewers[].covers // [] | .[]] | group_by(.) | map(select(length > 1) | "\(.[0]): covered by two reviewers") | .[]),
    (.new_files // [] | .[] | select(IN($keys[]) | not) | "new_files: \(.) is not a reviewer"),
    ((.skip // "") as $skip | select($skip != "")
      | ("CLAUDE.md", "x/CLAUDE.md", ".claude/skills/x/SKILL.md", ".github/claude-review.json", ".github/workflows/x.yml", "AGENTS.md")
      | select(test($skip)) | "skip: \(.) would go in without a review")' <<< "$config")

seen=$(mktemp)
for key in $(jq -r '.reviewers[].key' <<< "$config"); do
  texts=()
  for file in "$here/subjects/$key.md" "$skills/my-review-$key/SKILL.md"; do
    [ -f "$file" ] || continue
    texts+=("$file")
    [ "$(wc -l < "$file")" -le 70 ] || fault "${file##*/review/}: over 70 lines, too long to be followed to the letter"
  done
  [ "${#texts[@]}" -gt 0 ] || { fault "$key: no text, neither shared nor in the project"; continue; }
  lines=$(sed -n 's/^| `\([a-z_]*\)` |.*/\1/p' "${texts[@]}" | sort -u)
  [ "$(grep -c . <<< "$lines")" -ge 4 ] || fault "$key: a checklist of less than 4 lines"
  sed "s/$/ $key/" <<< "$lines" >> "$seen"
done
# The agent that does the same review in a session, when the project names one.
while IFS=$'\t' read -r key agent; do
  grep -qs "my-review-$key/SKILL.md" "$root/.claude/agents/$agent.md" || fault "$key: the agent $agent doesn't read its skill"
  # Both do the same review: losing the project's own points must be seen, also when the subject has a shared text.
  [ -f "$skills/my-review-$key/SKILL.md" ] || fault "$key: the project's own text is missing"
  [ -f "$skills/my-review-$key/LESSONS.md" ] || fault "$key: no lessons file"
done < <(jq -r '.reviewers[] | select(.agent) | [.key, .agent] | @tsv' <<< "$config")
while read -r line; do fault "two reviewers have the line $line: one subject, one reviewer"; done < <(cut -d' ' -f1 "$seen" | sort | uniq -d)

for file in "$here/lessons.md" "$skills"/my-review-*/LESSONS.md; do
  [ ! -f "$file" ] || [ "$(wc -l < "$file")" -le 45 ] || fault "$file: over 45 lines, join or drop some"
done
for folder in "$skills"/my-review-*/; do
  [ -d "$folder" ] || continue
  key=$(basename "$folder"); key=${key#my-review-}
  case $key in pr | main) continue ;; esac
  jq -e --arg key "$key" 'any(.reviewers[]; .key == $key)' <<< "$config" > /dev/null || fault "my-review-$key: a skill without its reviewer in .github/claude-review.json"
done
[ "$bad" = 0 ] && echo "$(jq '.reviewers | length' <<< "$config") reviewers, $(wc -l < "$seen") checklist lines, all in order"
exit "$bad"
