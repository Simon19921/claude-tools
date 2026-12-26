# claude-tools

What Claude uses in all of my projects, kept in one place: a fix here reaches every project at its next run. Public, so that public projects can use it. **No secret and nothing personal goes in here.**

| Part | State |
| --- | --- |
| The reviewers of pull requests (`review/`) | Built, on trial with the kitchen app |
| General skills and agents, as a Claude plugin | Not started |

## The reviewers

Independent Claudes read each pull request, one for each subject it touches, and approve it or ask for changes. When all of them approve, the commit gets the status **Claude approval**.

- **Shared, here:** the method (`review/method.md`), 11 subjects (`review/subjects/`), what earlier reviews taught (`review/lessons.md`), which files call which reviewer (`review/default.json`), and the scripts.
- **In each project:** two small workflow files that call this repo, and only if needed, what is special there.
- **What runs is never the pull request's own version:** the scripts come from `main` here, the project's settings and rules from its own `main`.
- **A change here acts on every project at once,** and this code is given their Claude token. Nobody but the owner should be able to push here.

### Add them to a project

1. Copy [`templates/claude-review.yml`](templates/claude-review.yml) and [`templates/claude-review-start.yml`](templates/claude-review-start.yml) into the project's `.github/workflows/`. The main branch must be called `main`. In a private project, change the schedule as the file says.
2. In the project on GitHub: Settings → Secrets and variables → Actions → New repository secret. Add `CLAUDE_CODE_OAUTH_TOKEN` (made with `claude setup-token`, lasts one year).
3. Optional, to sign the reviews "Second Look Reviewer": install [that app](https://github.com/settings/apps/second-look-reviewer/installations) on the project and add its key as the secret `REVIEWER_APP_PRIVATE_KEY`. Without it, reviews are posted as github-actions.
4. Public project: Settings → Rules → Rulesets, a rule on `main` that requires the status **Claude approval** (from GitHub Actions). On a private project, GitHub's free plan has no such rule: the review is posted, but nothing blocks the merge.

Minutes are counted in the project that calls: free if it is public. In a private one, each reviewer is at least one minute, so name fewer of them.

### What is special to a project

`.github/claude-review.json`, all of it optional:

```json
{
  "about": "One or two sentences: what the project is, who uses it, what would hurt them.",
  "reviewers": [
    { "key": "results" },
    { "key": "rules" },
    { "key": "saved-data", "files": "^src/save/" },
    { "key": "balance", "title": "Balance of the game", "files": "^src/economy/", "words": "cost|reward" }
  ],
  "pictures": { "workflow": "ci.yml", "artifact": "e2e-shots" }
}
```

- `reviewers`: only these look, in this order. What isn't said is taken from `review/default.json`. Without this list, all 11 shared ones look, each when its files or words change. Keep `results`: it is the one that reads every file.
- A reviewer's own points for the project: `.claude/skills/my-review-<key>/SKILL.md`, with a table of at least 4 lines `` | `name` | what to look for | `` for a new subject. They are added to the shared ones and win when the two differ. Its lessons: `LESSONS.md` beside it.
- `pictures`: where the project's CI keeps pictures of its screens (an artifact of PNG files).
- `words_in`, `words_not_in`, `tests`: see `review/default.json`.

Check a project's settings: `bash review/check.sh <project folder>`.

## Changing something here

`bash review/check.sh && bash review/test.sh`, also run at each push. The version of Claude Code is set in `.github/workflows/review.yml`.
To try a change on a project before it is on `main`: call `review.yml@<branch>` with `tools_ref: <branch>` and `dry_run: true`, which writes only in the run's summary.
