#!/usr/bin/env bash
# Which reviewers a change needs, in the order of the settings. A script and not Claude decides, so the same change always gets the same ones.
#   select.sh pick <from> <to>          ["security", ...]
#   select.sh files <key> < names       the files that this reviewer must read
# A reviewer is needed when one of its "files" changed, or when a changed line of code has one of its "words". "always": every change.
# A file that no list knows (a new kind of file) calls all of them, so nothing new goes in without being looked at. Needs PROJECT.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
config=$(mktemp)
trap 'rm -f "$config" "${names:-}" "${lines:-}"' EXIT
project_config > "$config"

case $1 in
  files)
    jq -rR --arg key "$2" --slurpfile c "$config" '($c[0].reviewers[] | select(.key == $key) | .files) as $re | select(. != "" and test($re))'
    ;;
  pick)
    names=$(mktemp) lines=$(mktemp)
    git -C "$PROJECT" -c core.quotePath=false diff --name-only --no-renames "$2" "$3" > "$names"
    # Words are looked for in code only: documents talk about everything.
    mapfile -t paths < <(jq -r '(.words_in[]), (.words_not_in[] | ":(exclude)" + .)' "$config")
    git -C "$PROJECT" diff -U0 --no-renames "$2" "$3" -- "${paths[@]}" > "$lines"
    jq -nc --rawfile names "$names" --rawfile lines "$lines" --slurpfile c "$config" '
      $c[0].reviewers as $reviewers
      | ($names | split("\n") | map(select(. != ""))) as $all
      # Changing only a test calls the reviewer of tests and the ones that see everything.
      | ($all | map(select(test($c[0].tests) | not))) as $code
      | ($lines | split("\n") | map(select(test("^[+-](?![+-]{2} )")))) as $changed
      | any($code[]; . as $f | all($reviewers[] | select(.files != "."); .files as $re | $f | test($re) | not)) as $unknown
      | [$reviewers[] | . as $r | select(
          $r.always or $unknown
          or any((if $r.key == "tests" then $all else $code end)[]; test($r.files))
          or ($r.key == "tests" and any($all[]; test($c[0].tests)))
          or (($r.words // "") != "" and any($changed[]; test($r.words; "i")))) | .key]'
    ;;
esac
