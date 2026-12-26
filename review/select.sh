#!/usr/bin/env bash
# Which reviewers a change needs, in the order of the settings, and which files each one must read. A script and not Claude decides, so the
# same change always gets the same ones.
#   select.sh pick <from> <to>          ["security", ...]
#   select.sh files <from> <to> <key>   the files that this reviewer must read, one a line
#   select.sh all <from> <to>           {"security": ["file", ...], ...}: the files of every reviewer
# A file belongs to a reviewer when its path is in the reviewer's "files", or when one of its changed lines has one of the "words".
# "always": called by every change. A file that no list knows, or outside the project's "places" when it gives them (a new folder), belongs to
# all of them, so nothing new goes in without being looked at. Needs PROJECT.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
config=$(mktemp) names=$(mktemp) lines=$(mktemp)
trap 'rm -f "$config" "$names" "$lines"' EXIT
project_config > "$config"
git -C "$PROJECT" -c core.quotePath=false diff --name-only --no-renames "$2" "$3" > "$names"
# Words are looked for in code only: documents talk about everything.
mapfile -t paths < <(jq -r '(.words_in[]), (.words_not_in[] | ":(exclude)" + .)' "$config")
git -C "$PROJECT" -c core.quotePath=false diff -U0 --no-renames "$2" "$3" -- "${paths[@]}" > "$lines"

belongs=$(jq -nc --rawfile names "$names" --rawfile lines "$lines" --slurpfile c "$config" '
  $c[0] as $c | $c.reviewers as $reviewers
  | ($names | split("\n") | map(select(. != ""))) as $all
  # {"path": ["+changed line", ...]}
  | (reduce ($lines | split("\n")[]) as $l ({at: "", of: {}};
      if ($l | startswith("diff --git a/")) then .at = ($l | ltrimstr("diff --git a/") | .[0:((length - 3) / 2 | floor)])
      elif ($l | test("^[+-](?![+-]{2} )")) then .of[.at] += [$l] else . end) | .of) as $changed
  | [$all[] | select((test($c.places // "") | not) or (. as $f | all($reviewers[] | select(.files != "."); .files as $re | $f | test($re) | not)))] as $unknown
  | [$reviewers[] | . as $r | {key, value: {always, files: [$all[] | . as $f | select(
      ($unknown | length > 0)
      or ($r.files == ".")
      # A test belongs to the reviewer of tests and to the one that reads everything.
      or ($r.key == "tests" and test($c.tests))
      or (($r.key == "tests" or $r.key == "rules" or (test($c.tests) | not)) and test($r.files))
      or (($r.words // "") != "" and any($changed[$f] // [] | .[]; test($r.words; "i"))))]}}] | from_entries')

case $1 in
  pick) jq -c 'to_entries | map(select(.value.always or (.value.files | length > 0)) | .key)' <<< "$belongs" ;;
  all) jq -c 'map_values(.files)' <<< "$belongs" ;;
  files) jq -r --arg key "$4" '.[$key].files[]' <<< "$belongs" ;;
esac
