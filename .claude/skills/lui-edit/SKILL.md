---
name: lui-edit
description: Rules for safely changing files in the LUI repo (line endings, tools, bulk replaces). Use before editing Lua/TOC/pkgmeta files or doing any bulk text replacement.
---

# lui-edit

- Prefer the Edit tool (or Write for new files). Edit exact strings; do not rewrite whole files.
- Check line endings first: `git ls-files --eol <file>` (e.g. `.pkgmeta` is CRLF, most files LF). Keep the existing ending; new files follow the neighbours. Keep tabs and the `-- ####` section banners.
- Never run Python or shell heredoc scripts in the background, and avoid ad-hoc Python one-liners altogether.
- If a bulk text replace is truly unavoidable, use a PowerShell one-liner that preserves line endings and writes UTF-8 without BOM:
  ```powershell
  $p = (Resolve-Path 'path\file.lua').Path; $t = [IO.File]::ReadAllText($p); [IO.File]::WriteAllText($p, $t.Replace('old','new'), (New-Object Text.UTF8Encoding $false))
  ```
- Never leave processes running; stop only what you started.
- Stay inside the requested scope. After editing, run `lui-test`; new `.lua`/`.xml` files must also be added to the relevant `.toc`.
- Rules for the code itself (secret values, taint, client gating) are in `AGENTS.md` and `docs/dev/wow-addon-development.md`.
