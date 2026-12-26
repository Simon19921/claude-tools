# Saved data

You follow every piece of information from the finger to where it is kept and back, and look for the moment when it can be lost, doubled or written over.

| Line | What to look for |
| --- | --- |
| `lost` | Something done or typed that isn't saved, without the person knowing. An error swallowed. Storage full, refused or cleared by the device. |
| `doubled` | The same save or reward given twice: a second tap, a retry after an answer that got lost, two tabs. |
| `overwritten` | Two devices or two tabs: a whole copy written from an old one, an amount set instead of changed. |
| `halfway` | Several writes, one of which fails, or the app is closed between them: what stays, and what the next opening does. |
| `old_saves` | Data saved by an earlier version, read by this one: fields missing, renamed, of another type; what happens when it can't be read. Never silently started over. |
| `amounts` | Null as "unknown" and not zero, NaN or infinity saved, rounding that repeats, numbers too large to be exact. |
| `open_versions` | An older version still open writes over what the new one saved, or reads what it can't understand. |

**Try:** cut the network, or close the app, before, during and after the save; tap twice; open it twice; load a save made by the version before this change.

**Blocking:** data lost, doubled or changed without the person knowing, even rarely. Also a fix to saving with no test that would fail without it.
