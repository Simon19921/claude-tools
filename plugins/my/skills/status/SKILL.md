---
name: status
description: Say where this project stands - what is live, what is built but not live, what is in progress, what waits for the owner, and what there is to test. Use when the owner asks "what isn't live yet?", "are these done?", "what have you done?", "what are you waiting for?", "what do I need to test?" or for a list of remaining tasks. If the project has its own status skill, use that one.
---

# Where things stand

Look, don't remember: an answer from memory can be wrong.

```bash
git fetch -q origin; git status --short; git log --oneline -12 origin/main
git branch -r --no-merged origin/main --sort=-committerdate | head       # built, not merged
gh api 'repos/{owner}/{repo}/pulls?state=open' --jq '.[]|"#\(.number) \(.title) draft=\(.draft)"'
gh api 'repos/{owner}/{repo}/actions/runs?per_page=8' --jq '.workflow_runs[]|[.name,.head_branch,.status,.conclusion]|@tsv'
```

- **Live** means merged, deployed and seen where people use it, as the project's `CLAUDE.md` says. Otherwise it is "merged, going live".
  A project with nothing live yet: say "done" for what is on `main`.
- **The owner's requests:** go through their messages since the last status, one by one, with every
  part of a message that had several. Each one is live, built, in progress, not started or refused.
- **Waiting for the owner:** open questions, checks only they can do that are not ticked in the project's documents, account steps.

## The answer

Short, in this order, leaving out what is empty:
1. One line that answers the question asked.
2. **Live since last time**, **Built, not live yet** (and why), **Being worked on**, **Not started**.
3. **Waiting for you:** each with its steps, a direct link and how long it takes.

Plain words: say what it does for them, never a bare code, branch or file name. For "what do I need to test?", give only what is
not tested yet, with the steps, in the order they'd do them. Never tick a box they have not reported.
