# What earlier reviews taught, in any project

Every reviewer reads this, then the project's own lessons. One lesson a line: what to do next time, and why. A lesson says where to look further. It never makes a review
lighter, never says that something is fine without looking, never changes what is blocking, and never names a person or a secret. 40 lines at most.

- "No worse than before" compares with one moment. The same fault may be older: check the result itself, not only the difference.
- A fix tried on one example: try the same case with its neighbours.
- A new workflow, event or outside setting can be right on paper and refused by the service. If nothing shows that it ran for real, say so under "not checked".
- In a workflow, `continue-on-error` covers a step once it runs, not the fetching of its action when the job starts.
- A limit on retries that counts only one way of failing doesn't stop the others: count the tries.
- Instructions for Claude: follow them also when the work is cut short, and with an unfixed security fault in hand while the repo is public.
- When a list of checks is replaced by a finer one, map each old line to the new ones: a longer list can still look less at something.
