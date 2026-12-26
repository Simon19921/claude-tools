---
name: big-pass
description: One single, big, in-depth pass over the whole project, then stop - one specialized agent for each area (safety, bugs, speed, code, screens, tests, documents, Claude's files, tech stack, ideas), check what they find, send agents to fix and improve, ship it, report. Only the owner starts it. Takes an optional topic and an optional time to resume by itself after a usage limit. If the project has its own version, use that one.
argument-hint: "[topic] [resume time, e.g. Friday 16:05]"
disable-model-invocation: true
---

# One big pass

- `/my:big-pass`: the whole project. `/my:big-pass <topic>`: just as deep, on that part only.
- With a day or time at the end ("Friday 16:05", "vendredi 16h05"): starts now, and resumes by itself then if it was cut short.

**It runs once,** no second pass. Waiting for a check or an approval in the middle is still the same pass.
**Agents do the work,** small fixes included (grouped). The main session plans, checks, reads each diff and writes the shared documents.
Typing the command is the owner's go-ahead for the looking, the fixing and the small improvements, on branches. **Merging follows the project's `CLAUDE.md`:** where it gives no right to merge, stop at the
finished pull requests and ask once, for all of them.

**Never on your own:** spend money, create accounts, handle secrets, delete branches or data, act on a live database, contact anyone, change who can see the repo, weaken a check,
describe an unfixed security fault in a public repo (its unfinished fix included).

## Resume time

Québec time (`America/Toronto`) unless another zone is named. Get the current time with `TZ=America/Toronto date`. It means the next time that moment comes. A full date already past, or a day without a time:
ask, and start meanwhile. Set it **first**: `create_trigger`, `name` "Resume the big pass", `initiation` `human_request`, `run_once_at` `<YYYY-MM-DD>T<HH:MM>:00[America/Toronto]`,
`prompt` "Resume the big pass from the last work list in this session (my:big-pass skill). Don't start a new pass." Tell the owner the time it was set for.

When it fires: still at work, just continue; finished or stopped by the owner, do nothing; cut, compare the last work list with what is real (branches, pull requests, `main`) and go on from there.
The same command with a new time during a pass moves it (`update_trigger`). Delete it at the end if it has not fired.

## 1. Prepare

1. Tell the owner in two lines what starts, and that it uses a large part of their plan. Don't wait for an answer.
2. Read the project's `CLAUDE.md` and its documents on what is known, decided, refused and left to do. Look at the open pull requests: what another session has taken is left out.
3. Give the agents that look a folder of their own: `git worktree add --detach <scratchpad>/pass origin/main`, and install what it needs.
4. **Choose the areas** from the table below: leave out what the project doesn't have (no database, no screens yet), split "Bugs" into one line for each main part of the project, and
   add what is special to it. An empty or planning-only project: only the areas with something to read.
5. Start a **work list,** in the session itself (the computer behind it can disappear): areas, findings with their state (to check, dropped, to fix, being fixed, in a pull request, merged, for the owner), branches. Update it at each step.

| # | Area | Agent |
| --- | --- | --- |
| 1 | Security: who can reach what; what leaks | `security-reviewer`, one for each half |
| 2 | Saved data, money, and what could hurt someone | `risk-reviewer` |
| 3 | Bugs, one line for each main part of the project, and one for bad signal, two devices, an old version | `bug-hunter` |
| 4 | Speed | `performance-reviewer`, with nothing heavy beside it |
| 5 | The code itself | `code-health-reviewer` |
| 6 | Screens in real use; then their look and clearness | `screen-reviewer`, one at a time |
| 7 | Accessibility | `accessibility-reviewer` |
| 8 | Building, going live, backups, watching | `delivery-reviewer` |
| 9 | Tests: missing and wrong; then too many and slow | `test-reviewer`, one for each half |
| 10 | Documents: right and current; then lighter | `docs-reviewer`, one for each half |
| 11 | Claude's files | `claude-files-reviewer` |
| 12 | Tech stack: what changes; then what is new or better | `stack-reviewer`, one for each half |
| 13 | Free limits, prices, rules of the services used | `source-reader` |
| 14 | Ideas: similar projects; other kinds; this one itself | `idea-scout`, one for each |

## 2. Look at everything

In that order, up to four agents at once. Nobody changes anything yet. Give each one its area, the folder, what is known already, and a notes file in the scratchpad where it writes each finding as soon as it has it.
An agent that says it did not get to something: send another for that part. Stopped by a usage limit: continue the same agents (`SendMessage`).

## 3. Check and sort

**Check every finding yourself** in the code or the running project. Drop what you can't prove. One cause found twice is one finding. Someone at risk right now: tell the owner at once and fix it first.

- **Fix:** every proven fault, unless the fix costs more than the fault: then write it down where the project keeps such things.
- **Improve:** with a consequence you can name. No change for its own sake. A test is removed only when another, named, was seen failing on the same break.
- **Build:** an idea that is small, clearly useful, free, uses no new service or permission, and is easy to undo. Larger ones are written down and told to the owner.
- **The owner:** a choice that is theirs, removing something people see, `CLAUDE.md`, a technology, a skill or plugin made by others, their accounts.

Then plan the work in **subjects**: one subject is one pull request that can be explained in one sentence. Order: people and data first, other faults, improvements, new parts, tests, then documents and Claude's files.

## 4. Fix, improve, ship

- One folder per subject: `git worktree add -b <branch> <scratchpad>/<subject> origin/main`. Up to three at once, and only subjects that share no file.
- Faults go to a `fixer`, improvements and new parts to a Sonnet helper with a full brief. Neither commits or pushes.
- Read the whole diff, see that each fix has a test that fails without it, run the checks yourself. Risky work gets the `risk-reviewer`, screens a `screen-reviewer`.
- Each subject as soon as it is ready, one at a time, with the project's way of shipping (else the `ship` skill). Bring the other branches up to date after each merge.
- If this session may push only one branch, use it for one subject after another.

## 5. Finish and stop

- One `risk-reviewer` reads all that the pass changed, together. Fix what it proves. No new subjects any more.
- Remove the folders and the resume task. **Tell the owner,** in plain words, worst first: what was wrong and is fixed, what is better or new, what is sound, what was not looked at and why, and last, numbered, the choices that are theirs.
- **Then stop.** Another pass only when they ask.

**Cut short:** push what is unfinished on its branch, except a security or privacy fix not yet checked (tell the owner here), and say which subjects are merged and which are not.
