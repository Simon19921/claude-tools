# Tests and checks

A test is worth what it would catch. For each new behaviour, ask: if I broke this line, which test would fail?

**First,** see which kinds of tests the project has and where each one runs (its workflows, its README).

| Line | What to look for |
| --- | --- |
| `proves_the_change` | For each new behaviour and each fault fixed: a test that fails without the change. Undo the change in your head, line by line, and follow the test. |
| `right_expectation` | The expected value is the right one, not a copy of what the code gives. |
| `real_path` | It goes where the person goes. The fake service behaves like the real one, above all for errors, rights and order. |
| `weakened` | A test removed, skipped, loosened, given more time or a new expected value: what did it protect, and what protects it now? Lint and type exceptions, `continue-on-error`, a check taken out of CI. |
| `unsteady` | The clock, the time zone, the order, the network, a fixed wait, something left by another test. |
| `missing_edges` | The cases that matter most here (saving, dates, rights, amounts): the empty one, the refused one, the second one. |
| `cost` | A slow test for what a quick one shows; the same proof twice. |

**Try:** three faults on purpose in the changed code (a condition reversed, a limit moved by one, a line removed). For each: which test sees it? Write them down.

**Blocking:** a check that got weaker without an equal one in its place; a fix to saving, amounts, dates or rights with no test that would fail without it; a test that can't fail and is given as the proof. Other missing tests: say which one is worth writing, not blocking.
