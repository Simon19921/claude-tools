#!/usr/bin/env bash
# pictures.sh <folder made by gather.sh>: the pictures of the screens that the project's CI took of this change, in pictures/.
# Only for a project that says where they are: "pictures": {"workflow": "ci.yml", "artifact": "e2e-shots*"} in .github/claude-review.json (* for several bundles).
# The change's code never runs here: CI runs it, without any secret. No pictures is not a failure: pictures.txt says why, and the review
# says it too. Needs PROJECT, REPO, HEAD and GH_TOKEN.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
repo=$PROJECT work=$1
workflow=$(project_config | jq -r .pictures.workflow) artifact=$(project_config | jq -r .pictures.artifact)
tries=${PICTURE_TRIES:-50}
mkdir -p "$work/pictures"
none() { echo "No pictures: $1" | tee "$work/pictures.txt"; exit 0; }

# A push of documents starts no CI: then the pictures of the commit before it are still right.
commit='' run=''
find_run() {
  local c
  for c in $(git -C "$repo" rev-list --first-parent --max-count=10 "$HEAD"); do
    ! git -C "$repo" diff --name-only "$c" "$HEAD" | grep -vE '^docs/|\.md$' > /dev/null || return 0
    run=$(gh api "repos/$REPO/actions/workflows/$workflow/runs?head_sha=$c&per_page=1" --jq '.workflow_runs[0].id // empty') || run=''
    [ -z "$run" ] || { commit=$c; return 0; }
  done
}
for ((i = 0; i < tries; i++)); do
  [ -n "$run" ] || find_run
  # CI starts with the push: nothing after three minutes means there is none.
  [ -n "$run" ] || [ "$i" -lt 6 ] || none "no CI run for this commit"
  if [ -n "$run" ]; then
    state=$(gh api "repos/$REPO/actions/runs/$run" --jq .status) || state=unknown
    [ "$state" != completed ] || break
  fi
  sleep "${PICTURE_WAIT:-30}"
done
[ "${state:-}" = completed ] || none "CI was not finished in time"

got=$(mktemp -d)
gh run download "$run" -R "$REPO" -p "$artifact" -D "$got" 2> /dev/null || none "CI kept none (it skipped the screens, or stopped before them)"
# Plain pictures only: names are kept simple, links are left out.
find "$got" -type f -name '*.png' -size -5M | while read -r f; do
  cp "$f" "$work/pictures/$(basename "$f" | tr -cd 'A-Za-z0-9._-')"
done
n=$(find "$work/pictures" -name '*.png' | wc -l)
[ "$n" -gt 0 ] || none "CI kept none"
{ echo "$n pictures, taken by CI on ${commit:0:7} (look at those of the screens that the change can touch):"; ls "$work/pictures"; } > "$work/pictures.txt"
