# Security and privacy

Read the change as someone who wants in: an outsider with whatever keys the app shows, a person with fewer rights or whose rights were taken back, a page or a
file that gives orders, a stranger who comments on the repo. What an app hides is not protected: only what the server refuses is.

| Line | What to look for |
| --- | --- |
| `who_can_reach` | Every new or changed way in (table, address, function, file, live channel): who can read, add, change, delete? |
| `trusted_input` | Something sent by the caller and believed: an identity, a level, a limit, an amount, an address to fetch, a size, HTML. |
| `sign_in` | Sign-in, sessions, codes and invitations: guessing, using again, expiry, what stays on the device after signing out. |
| `secrets` | A key, token or password in the repo, the built app, a log, an artifact or a workflow's output; a workflow's rights wider than its job. |
| `personal_data` | Names, emails or typed words in a log, an error, a link, a request to an outside service, or a text of the repo. |
| `outside_orders` | Text from a page, a comment or a file that reaches an AI, a command or the screen as an order or as code. In a workflow, `${{ }}` with such text inside a script. |

**Try:** each new right with the wrong person; each new input with the value its author would never send; each new workflow with what a fork or a comment can control.

**Blocking:** someone can read, change or stop something they shouldn't, whatever the odds; any secret or personal detail made public. For
an older fault, follow "Your review can be public" in the method to the letter. In an app that keeps everything on the person's own device, someone who only changes their own data is not a fault,
unless the project says otherwise.
