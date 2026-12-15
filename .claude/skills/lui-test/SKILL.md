---
name: lui-test
description: Run LUI's offline checks (luajit tests + luacheck) via tests/run.ps1. Use before any deploy or commit, after every code change, and when fixing a bug (to add a regression check).
---

# lui-test

Run from the repo root (`C:\workspace\LUI`):

```powershell
.\tests\run.ps1                 # all tests\*.lua + luacheck
.\tests\run.ps1 bags colors     # only the named tests + luacheck
```

- One line per test (`name: last output line`), then the luacheck summary. Exit code 1 means a test or luacheck failed; the failing output is printed below `FAIL`.
- It finds `luajit`/`luacheck.exe` in `%LOCALAPPDATA%\Programs\LuaJIT\bin` (else PATH), and builds the flat Ace3 temp dir itself (`ACE3_DIR` env overrides the source). Do not hand-assemble Ace3 copies or run Python.
- Expected state: every test passes and luacheck reports `0 warnings / 0 errors`. Any new warning must be fixed or get an inline `-- luacheck: ignore <code>` with a reason (see AGENTS.md, Testing).

## What it does NOT cover
The tests use hand-written WoW fixtures. They do not model the game client, taint, combat lockdown, secret values or visuals. Say which behaviour still needs an in-game check; never claim something works in game.

## Fixing a bug
Add a `Check(condition, "why")` to the closest `tests/*.lua` file, in that file's style, and confirm it fails without the fix. A new test file in `tests/` is picked up automatically.
