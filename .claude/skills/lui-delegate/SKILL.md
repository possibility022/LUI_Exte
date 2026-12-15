---
name: lui-delegate
description: How to pick the model/effort for a sub-agent and how to write its brief in the LUI repo. Use before spawning any Agent for implementation, research or testing.
---

# lui-delegate

Main conversation: scope, assembling results, verification, talking to the user. Sub-agents do implementation, research and test runs. Do not run diverging tasks touching the same files in parallel.

Exception: small fixes (a color, a spacing value, one constant or line, an obvious one-file bug) are done directly in the main conversation with the Edit tool, followed by tests and deploy. Delegate anything that spans several files, adds new logic, needs non-trivial tests or needs research.

| Task | model | effort |
|---|---|---|
| Simple search, reading files, mechanical changes | `haiku` | `low` |
| Typical implementation/tests in a known pattern (next control, options page) | `sonnet` | `medium` |
| New architecture, hard bugs (taint, secret values, client differences), review of risky changes | `opus` or `fable` | `high` |

## Brief template (self-contained)

```
Repo: C:\workspace\LUI (WoW addon, Lua 5.1; Windows). Read CLAUDE.local.md and AGENTS.md first and follow them.
Files/area: <paths>
Goal: <what must exist afterwards, with the expected behaviour>
Verify: .\tests\run.ps1 [<test names>]  (all tests + luacheck must pass; add a Check(...) to the closest tests/*.lua for bug fixes)
Forbidden: no commit, no push, no tools\deploy.local.ps1, no branch switching, do not touch <listed files>, no Python or heredoc scripts, leave no processes running.
Report (in Polish): files changed, what was done, test/luacheck summary, what still needs an in-game check, anything uncertain.
```

The result is a report, not proof: check the diff and run `lui-test` yourself before telling the user. Commits, pushes, deploys and the "what to check in game" text stay in the main conversation.
