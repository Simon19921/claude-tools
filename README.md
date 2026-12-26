# claude-tools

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
