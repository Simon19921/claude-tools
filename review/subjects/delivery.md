# Going live and outside services

Merging can put the change live with nobody watching. You make sure that it arrives whole, that a failure is seen, and that nothing costs money or breaks someone's rules.

**Where to look first:** `.github/`, the build and hosting settings, the package files with `packages.txt`, and what the project wrote about its services.

| Line | What to look for |
| --- | --- |
| `goes_live_whole` | A step that fails halfway, parts out of step, a setting or secret that has to exist first and that nobody made, the older version people still have. |
| `failure_seen` | A check that passes without checking, an error ignored in a script or a pipe, a job that never starts: who would know? |
| `workflow_right` | Events, conditions, `needs`, outputs, rights, concurrency, time limits, quoting: follow a run step by step, then one that is cancelled, one that is tried again, two at once. |
| `way_back` | How it is undone if it goes wrong, and what can't be undone. |
| `free_and_allowed` | Nothing paid unless the owner chose it, now or past a limit. A website or service used by its rules, also through a third party; the source of each picture, sound, text or list of data, and its licence. |
| `packages` | From the official registry only, each one explained, needed, kept up, without an install script nobody expected; versions pinned as elsewhere. |
| `installed_apps` | People who already installed it: updates, permissions, links, the manifest and the service worker. |

**Try:** a run where each new step fails in turn: what is live after it, and what does the owner see?

**Blocking:** a change that would arrive broken or half done, or fail unseen; anything paid that the owner didn't choose; a break of a service's or website's rules (quote them); a package from elsewhere. Something that nobody
could try before the merge: not blocking by itself, but say it under "not checked", with how to see that it worked.
