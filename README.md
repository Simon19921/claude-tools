# claude-tools

What Claude uses in all of my projects, kept in one place: a fix here reaches every project at its next run. Public, so that public projects can use it. **No secret and nothing personal goes in here.**

| Part | State |
| --- | --- |
| The reviewers of pull requests (`review/`) | In use on the kitchen app since 2026-12-27. Added to the idle game, not yet seen running there |
| The general instructions for Claude (`shared/CLAUDE.md`) | In use |
| General skills and agents, as a Claude plugin (`plugins/my/`) | In use. The kitchen app keeps its own versions of the ones that know it |

## The reviewers

Independent Claudes read each pull request, one for each subject it touches, and approve it or ask for changes. When all of them approve, the commit gets the status **Claude approval**.

- **Shared, here:** the method (`review/method.md`), 11 subjects (`review/subjects/`), what earlier reviews taught (`review/lessons.md`), which files call which reviewer (`review/default.json`), and the scripts.
- **In each project:** two small workflow files that call this repo, and only if needed, what is special there.
- **What runs is never the pull request's own version:** the scripts come from `main` here, the project's settings and rules from its own `main`.
- **To use less of the owner's plan** (their choices, 2026-12-26 and 2026-12-27): Opus at medium effort unless a project names Sonnet; a review starts 3 minutes after the last push; an approval is kept while nothing of its subject changes; after a usage limit, waiting reviews are asked again one at a time, and once a day after 3 tries; a project can ask for lighter reviews (below).
- **A change here acts on every project at once,** and this code is given their Claude token. Nobody but the owner should be able to push here.

### Add them to a project

1. Copy [`templates/claude-review.yml`](templates/claude-review.yml) and [`templates/claude-review-start.yml`](templates/claude-review-start.yml) into the project's `.github/workflows/`. The main branch must be called `main`. In a private project, change the schedule as the file says.
2. In the project on GitHub: Settings → Secrets and variables → Actions → New repository secret. Add `CLAUDE_CODE_OAUTH_TOKEN` (made with `claude setup-token`, lasts one year).
3. Optional, to sign the reviews "Second Look Reviewer": install [that app](https://github.com/settings/apps/second-look-reviewer/installations) on the project and add its key as the secret `REVIEWER_APP_PRIVATE_KEY`. Without it, reviews are posted as github-actions.
4. Public project: Settings → Rules → Rulesets, a rule on `main` that requires the status **Claude approval** (from GitHub Actions). Stricter, with the app of step 3: give the app the right **Commit statuses: Read and write**, add `signed_status: Second Look approval` under `with:` in `claude-review.yml`, let one pull request be approved, then require **Second Look approval** from the app **Second Look Reviewer** in place of the other. If the app then fails, nothing is approved until it works again. On a private project, GitHub's free plan has no such rule: the review is posted, but nothing blocks the merge.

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
  "pictures": { "workflow": "ci.yml", "artifact": "e2e-shots*" }
}
```

- `reviewers`: only these look, in this order. What isn't said is taken from `review/default.json`. Without this list, all 11 shared ones look, each when its files or words change. Keep `results`: it is the one that reads every file.
- A reviewer's own points for the project: `.claude/skills/my-review-<key>/SKILL.md`, with a table of at least 4 lines `` | `name` | what to look for | `` for a new subject. They are added to the shared ones and win when the two differ. Its lessons: `LESSONS.md` beside it.
- `agent`, in a reviewer: the agent of the project (`.claude/agents/`) that does the same review in a session. It must read `my-review-<key>/SKILL.md`.
- `pictures`: where the project's CI keeps pictures of its screens (an artifact of PNG files; `*` in its name for several).
- `places`: a pattern of the folders and files the project knows. Anything elsewhere calls every reviewer.
- `words_in`, `words_not_in`, `tests`: see `review/default.json`.

**Lighter reviews** (owner's choice, 2026-12-27), each one off unless the project asks for it:

- `skip`: a pattern. A change whose every file matches it gets no reviewer: the status is written "approved" without one. It can never cover `CLAUDE.md`, `.claude/`, workflows or these settings (`check.sh` refuses it). A reviewer that last asked for changes is still asked.
- `main_only: true`, in a reviewer: it looks only in a review of `main` (the project's own skill), never at a pull request. `results` can't be.
- `model`: `opus` (when not given) or `sonnet`.
- `covers`, in a reviewer: the subjects it also answers for on pull requests, with their texts and lessons. Each one must be `main_only`.
- `new_files`: the reviewers that a file in an unknown place calls, beside `results`. Without it: all of them.
- The label **`full-review`** on a pull request: every reviewer, as if none of these were set. The project's start workflow must also start on that label (see the template).

The lessons that recent reviews proposed: `bash review/lessons.sh <owner/repo> <project folder>`. Check a project's settings: `bash review/check.sh <project folder>`.

## Shared instructions

[`shared/CLAUDE.md`](shared/CLAUDE.md) holds the general rules for Claude, the same in every project. This is their only copy.

**How a project gets them.** Its own `CLAUDE.md` starts with this:

```markdown
## Shared rules
The general rules are in one place for all projects. If "Shared rules for all my projects" is not already in your context, read it before anything else and follow it:
`curl -fsSL https://raw.githubusercontent.com/Simon19921/claude-tools/main/shared/CLAUDE.md`
This file adds to them, and wins where the two differ.
```

**Optional, without that extra read:** this setup script on a cloud environment loads them in every session that uses it, projects without a `CLAUDE.md` included. If the download fails, the session starts anyway. A change made here arrives when the environment's saved copy is renewed, after about two days.

```bash
mkdir -p ~/.claude && curl -fsSL --retry 2 --max-time 20 https://raw.githubusercontent.com/Simon19921/claude-tools/main/shared/CLAUDE.md -o ~/.claude/CLAUDE.md || true
```

## The plugin

Skills `/my:ship`, `/my:status`, `/my:waiting-for-me`, `/my:archive-sessions`, `/my:big-pass`, and 15 agents (bug hunter, fixer, one specialist for each kind of review, source reader, idea scout).
They hold nothing special to one project: they read that in its `CLAUDE.md`. They give no right to merge. Where a project has its own version of a skill, its own is used.

**Add it once,** for all sessions:
1. Open [Claude's plugin settings](https://claude.ai/customize/plugins) and choose to add a marketplace from GitHub.
2. Enter `Simon19921/claude-tools`, then install the plugin **my**.
3. Start a new session: typing `/my:` lists the skills.

`CLAUDE.md` can't be in a plugin: the shared rules are in `shared/`.

## Changing something here

`bash review/check.sh && bash review/test.sh`, also run at each push. The version of Claude Code is set in `.github/workflows/review.yml`.
To try a change on a project before it is on `main`: call `review.yml@<branch>` with `tools_ref: <branch>` and `dry_run: true`, which writes only in the run's summary.
