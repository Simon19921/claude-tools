#!/usr/bin/env bash
# lessons.sh <owner/repo> <project folder>: the lessons that the reviews of the last merged pull requests proposed, with the reviewer they are
# for. "(seen)": the project's lessons already have one from that pull request, so compare. Run by a session about to open a pull request.
set -euo pipefail
skills=$2/.claude/skills
gh api "repos/$1/pulls?state=closed&sort=updated&direction=desc&per_page=20" --jq '.[] | select(.merged_at) | .number' |
  while read -r n; do
    seen=
    ! cat "$skills"/my-review-*/LESSONS.md 2> /dev/null | grep "#$n\b" > /dev/null || seen='(seen) '
    gh api "repos/$1/pulls/$n/reviews?per_page=100" --jq '.[] | select((.user.login | IN("second-look-reviewer[bot]", "github-actions[bot]"))) | .body' < /dev/null |
      sed -nE "s/^- \*\*Lesson( \(([a-z-]+)\))?:\*\* /- $seen**#$n** \2: /p" | sort -u
  done
