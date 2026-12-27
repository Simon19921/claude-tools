#!/usr/bin/env bash
# Which reviewers a change needs, in the order of the settings, and which files each one must read. A script and not Claude decides, so the
# same change always gets the same ones.
#   select.sh pick <from> <to>          ["security", ...]
#   select.sh files <from> <to> <key>   the files that this reviewer must read, one a line
#   select.sh all <from> <to>           {"security": ["file", ...], ...}: the files of every reviewer
#   select.sh skipped <from> <to>       true when the project's "skip" covers every changed file: no reviewer at all
# A file belongs to a reviewer when its path is in the reviewer's "files", or when one of its changed lines has one of the "words".
# "always": called by every change. A file that no list knows, or outside the project's "places" when it gives them (a new folder), belongs to
# all of them (or to those of "new_files", when the project gives it), so nothing new goes in without being looked at.
# Lighter reviews, when the project asks for them: "skip" (a pattern) leaves out a change whose every file matches it, and a reviewer with
# "main_only" looks only in a review of main. FULL_REVIEW=true (the label full-review) ignores both. Needs PROJECT.
set -euo pipefail
full=false; [ "${FULL_REVIEW:-}" != true ] || full=true
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
config=$(mktemp) names=$(mktemp) lines=$(mktemp)
trap 'rm -f "$config" "$names" "$lines"' EXIT
project_config > "$config"
git -C "$PROJECT" -c core.quotePath=false diff --name-only --no-renames "$2" "$3" > "$names"
# Words are looked for in code only: documents talk about everything.
mapfile -t paths < <(jq -r '(.words_in[]), (.words_not_in[] | ":(exclude)" + .)' "$config")
git -C "$PROJECT" -c core.quotePath=false diff -U0 --no-renames "$2" "$3" -- "${paths[@]}" > "$lines"

belongs=$(jq -nc --argjson full "$full" --rawfile names "$names" --rawfile lines "$lines" --slurpfile c "$config" '
  $c[0] as $c | $c.reviewers as $reviewers
  | ($names | split("\n") | map(select(. != ""))) as $all
  # {"path": ["+changed line", ...]}
  | (reduce ($lines | split("\n")[]) as $l ({at: "", of: {}};
      if ($l | startswith("diff --git a/")) then .at = ($l | ltrimstr("diff --git a/") | .[0:((length - 3) / 2 | floor)])
      elif ($l | test("^[+-](?![+-]{2} )")) then .of[.at] += [$l] else . end) | .of) as $changed
  | [$all[] | select((test($c.places // "") | not) or (. as $f | all($reviewers[] | select(.files != "."); .files as $re | $f | test($re) | not)))] as $unknown
  | [$reviewers[] | . as $r | {key, value: {always, main_only: (.main_only // false), files: [$all[] | . as $f | select(
      (($unknown | length > 0) and ($full or ($c.new_files // null) == null or ($r.key | IN($c.new_files[]?))))
      or ($r.files == ".")
      # A test belongs to the reviewer of tests and to the one that reads everything.
      or ($r.key == "tests" and test($c.tests))
      or (($r.key == "tests" or $r.key == "rules" or (test($c.tests) | not)) and test($r.files))
      or (($r.words // "") != "" and any($changed[$f] // [] | .[]; test($r.words; "i"))))]}}] | from_entries')

# Every file matches "skip": nobody is needed. Never for an empty change, and never when the owner asked for all of them.
skipped=$(jq -n --argjson full "$full" --rawfile names "$names" --slurpfile c "$config" '
  ($names | split("\n") | map(select(. != ""))) as $all | ($c[0].skip // "") as $skip
  | ($full | not) and $skip != "" and ($all | length > 0) and all($all[]; test($skip))')

case $1 in
  pick) jq -c --argjson full "$full" --argjson skipped "$skipped" 'if $skipped then [] else to_entries
    | map(select((.value.always or (.value.files | length > 0)) and ($full or (.value.main_only | not))) | .key) end' <<< "$belongs" ;;
  skipped) echo "$skipped" ;;
  all) jq -c 'map_values(.files)' <<< "$belongs" ;;
  files) jq -r --arg key "$4" '.[$key].files[]' <<< "$belongs" ;;
esac
