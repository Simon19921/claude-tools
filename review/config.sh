#!/usr/bin/env bash
# config.sh <project folder>: the project's review settings as JSON: its .github/claude-review.json on top of default.json.
# A reviewer named there takes from default.json what the project doesn't say; without the file, or without "reviewers", all the default ones look.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
own=$1/.github/claude-review.json
[ -f "$own" ] || own=/dev/null
jq -c -n --slurpfile base "$here/default.json" --slurpfile own "$own" '
  $base[0] as $base | ($own[0] // {}) as $own
  | $base + $own
  | .reviewers = [($own.reviewers // $base.reviewers)[] | . as $r | (($base.reviewers[] | select(.key == $r.key)) // {}) + $r]'
