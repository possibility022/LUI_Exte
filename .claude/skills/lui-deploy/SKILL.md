---
name: lui-deploy
description: Deploy the current LUI working tree to the local WoW Forever client for in-game testing. Use when the user asks to deploy or wants to test a change in game. Main conversation only, not for sub-agents.
---

# lui-deploy

1. Run the `lui-test` skill (`.\tests\run.ps1`). Do not deploy if anything fails.
2. Run `.\tools\deploy.local.ps1` from the repo root. It is a local-only file (listed in `.git/info/exclude`, never committed). It backs up the whole `WTF` folder with 7-Zip into `C:\workspace\LUI-backups` and copies the addon to the Forever client (`D:\Battlenet\World of Warcraft\_forever_`). `libs\` stay as installed; `tools\` is not copied.
3. Tell the user exactly what to check in game (concrete steps and the expected result for each).
   - `/reload` is enough, unless a `.toc` changed or files were added: then the game must be restarted.
4. Never claim anything was tested in game. Only the user's confirmation counts.

Notes: the addon installs as `LUI_Exte`, `LUI_Exte_Options`, `LUI_Exte_Diagnostics` and `LUI_Exte_Import`. A CurseForge update only touches the original `LUI` folders; enable only one of the two addons at a time. Commit and push stay separate steps (`lui-commit`), done only when the user asks.
