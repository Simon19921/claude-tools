# Speed and free limits

Think of a phone five years old on a weak signal, and of a person who has used the app every day for a year. Unless the project says otherwise, everything runs on free plans.

| Line | What to look for |
| --- | --- |
| `first_opening` | More to download or run before the first screen shows: a new import in the start, a package for one function, a large picture or data file. |
| `redraws` | A whole screen drawn again for each keystroke, tick or live change; costly work in the drawing itself. |
| `work_per_item` | A search inside a loop, work repeated for each item: count the operations for the largest real case. |
| `every_tick` | What runs many times a second or in the background: its cost, the battery, and catching up after hours away. |
| `requests` | One more at each opening, one for each item, the same thing read twice, a retry without end. |
| `free_quota` | Requests, function calls, storage, build minutes: how many a day, against the limit. |
| `left_running` | Timers, listeners, sounds, subscriptions not stopped when the screen is left; memory that grows. |

**Always with a number:** how many times, how many KB, how many requests, worked out from the code. Without one it is not a finding.

**Blocking:** a wait a person would notice on that phone, or a free limit that would be reached, with the numbers that show it. No optimization for its own sake.
