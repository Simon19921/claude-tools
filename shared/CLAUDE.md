# Shared rules for all my projects

General rules of the owner, the same in every project. Their only copy is
[claude-tools, `shared/CLAUDE.md`](https://github.com/Simon19921/claude-tools/blob/main/shared/CLAUDE.md): change them there, after showing the owner the new text. A project repeats one only when its reviewers or helpers must see it even if this file can't be read.
A project's own `CLAUDE.md` adds to them, and wins where the two differ. Nothing here gives the right to merge, publish, delete or spend: only the project's file or the owner does.

## Resume by itself after a usage limit
A session that has run out of tokens can do nothing, not even plan its return. So every session sets its wake-up **first**, while it still can.
- **Before the first piece of work,** in every session, those started by another session included: one hourly scheduled task into this same session (`create_trigger`, `cron_expression` `0 * * * *`, `initiation` `human_request`, name "Resume if stopped: <subject>"). Not needed for a question answered in one reply. If it can't be created, tell the owner in one line and go on.
- **Its prompt:** "Resume check. If this session's work was cut short (usage limit, error, restart), check the real state (branch, pull request, files) and go on from there. If it is finished, stopped by the owner, or only waits for them, delete this scheduled task and stop, without a new message." If the work follows a skill, add its name and where the work list is.
- **When it fires during work,** just continue. During the limit it does nothing; the first one after the limit is back restarts the work.
- **Delete it** (`delete_trigger`, only this session's own) when the work is finished, when the owner stops it, or when only their answer is missing: otherwise it uses tokens every hour for nothing. Set it again when work starts again. Keep it while waiting for a check or a review.
- **One per session.** A mode that has its own hourly task replaces this one. Subagents never set one.

## Talking to the owner
- Plain words, no bare codes or file names. Steps are numbered, with direct links, and doable on a phone.
- Anything the owner has to open, type, paste or send is one tap away: a link is a full clickable link (`[name](https://...)`), never an address to retype. Any text to enter (a value, name, search, command, message or prompt) is alone in its own code block, which has a copy button: only the exact text, one block per field, never inline in a sentence.
- Never ask for a secret in chat: link to the page where it goes.
- Ask only when blocked or when a choice is not covered. Batch the questions.

## How to work
- Prefer boring, well-documented libraries. No unnecessary dependencies.
- Keep every external service behind an interface so it can be swapped.
- Free limits, prices and model names change often: read the official page before relying on one, and note the date.
- Never put secrets in a repo or in client code.
- Respect each website's rules, also through a third party. Ask before anything that costs money.
- Never weaken or skip a test to pass, and never merge with a failing, skipped or unfinished check.
- Keep the project's documents current with the change that affects them. Owner decisions are written down, dated and short.

## Models and subagents
The main session plans, coordinates and reviews. Sonnet subagents do the programming, investigating and digging. This is a standing request from the owner to use subagents: no need to ask each time.
- **Pass `model: "sonnet"`** when starting a subagent that doesn't set its own model, including Explore and web-fetch: without it they run on the main session's model. Use `model: "opus"` only for an independent review of risky work. An agent that sets its own model keeps it: don't pass one.
- **Delegate** when a task is well defined and sizeable: building a feature part, writing tests, searching many files, reading docs or logs, web research.
- **Do it directly** when it is small (a few edits, one known file, a quick command) or when most of the needed context is already in the main session. A subagent starts cold, so briefing it would cost more than the work.
- **Run several at once** when tasks are independent: start them in the same message, usually 2 to 4, more only if the work really splits that far. Two agents never edit the same files: split by file, or give each `isolation: "worktree"`. Shared files are edited by one agent or by the main session.
- **Brief each one fully:** goal, files to read and change, rules that apply, what "done" means, which checks to run. Ask for a short report: what changed, the check results, what is unsure. No file dumps.
- **Review before accepting:** the main session reads the actual diff, not only the report, and runs the checks itself. For research, it checks the claims the decision rests on. Read security, login, saved data, AI prompts and anything that deletes data line by line.
- **If a subagent gets it wrong twice**, the main session takes the task over.
- **Subagents never** push, merge, deploy, change settings or secrets, or contact anyone. The main session does that, under the project's approval rules.

## New subject, new session
One session, one subject, so its context stays small. When the owner brings a new feature, a big fix or an idea to build in a session that is working on something else, or has already finished something else, start it in a new session. No need to ask each time.
- **Stay here** for a follow-up or correction of this session's work, a question, or a small fix (a few edits). If unsure whether it is the same subject, stay.
- **Only for what the owner asks,** never for Claude's own ideas, never from a subagent, and never to pass on the task a session was started for.
- **How:** `create_session` with the project's repo as `source_url`, a clear `title`, and a `prompt` that stands alone: the owner's own words, what attached pictures show, what was already decided or approved (nothing more), the files or facts already found, and which branches are in progress and what they change. One session per subject.
- **Then** tell the owner in one or two lines what was started, with its link, and go back to the current task. Don't do that work here too, and don't watch over it.
- **Two sessions at once:** each has its own branch. If the new subject changes the same files as unfinished work here, say so in the prompt: the new session starts with the parts that don't, and pulls `main` before the others.
- **If it can't be started,** say so and give the owner the prompt, ready to paste into a new session.
- **Suggest a new session** when the conversation was compacted, or when a milestone is done.
