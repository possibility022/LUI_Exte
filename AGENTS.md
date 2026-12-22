# LUI: instructions for coding agents

LUI is a complete World of Warcraft UI replacement addon written in Lua 5.1 (WoW's dialect) with Ace3 and an embedded oUF.
It supports two game clients from one codebase:

- **Retail** (Midnight, patch 12.1.x, interface `120107`)
- **WoW: Forever** (client `1.60.x`, interface `16001`). Forever runs on the Mainline (Midnight) engine with vanilla-era gameplay.

The Classic edition is a separate project and is out of scope.

For WoW API background, the secret-values and taint rules, TOC syntax and links, read
**[docs/dev/wow-addon-development.md](docs/dev/wow-addon-development.md)**. Read it before changing anything that touches
combat, auras, unit frames, protected frames or the TOC files.

## Repository layout

| Path | What it is |
|---|---|
| `LUI_Exte.toc` | Main addon manifest. The installed addon folder is `LUI_Exte`; the internal AceAddon name and the Lua global stay `LUI`. The saved variable is `LUI_ExteDB`: `LUIDB` belongs to the original LUI and must never be written. **The file load order is defined here**, and every new `.lua`/`.xml` file must be added. |
| `init.lua` | Creates the AceAddon object and sets the client flags `LUI.IsRetail`, `LUI.IsForever` and `LUI.UsesModernUI`. |
| `LUI.lua`, `update.lua` | Core startup, DB setup, profile migrations. |
| `api/` | Shared helpers: `modapi.lua` (ModuleMixin), `client.lua` (`LUI:HasClientFeature`), `backdrop.lua`, `outofcombatwrapper.lua`, `colors.lua`, `devapi.lua` (legacy, still used by Chat) … |
| `api/oUF13/` | Embedded **upstream oUF 14.3.1**. The folder name is historical. Don't edit upstream files; put LUI fixes in `modules/unitframes/*_compat.lua`. |
| `api/emmy/` | LuaLS/EmmyLua type annotations. Keep them; they are not dead code. |
| `modules/<name>/` | Feature modules (artwork, bags, chat, expbars, infotext, merchant, micromenu, minimap, mirrorbar, raidmenu, tooltip, uielements, unitframes). |
| `LUI_Exte_Options/` | Separate load-on-demand addon with all option pages (AceConfig). One file per module. |
| `LUI_Exte_Diagnostics/` | Optional load-on-demand debug-report addon. |
| `LUI_Exte_Import/` | Small always-loaded addon that copies the original LUI's settings while LUI Exte is disabled. It must work without LUI, LUI Exte and Ace3. `api/settingsimport.lua` is its counterpart in LUI Exte. |
| `locale/` | AceLocale files. `enUS.lua` is the base; other locales come from the CurseForge localization app. |
| `scripts/` | Small standalone features (autoinvite, errorhider, …). |
| `media/` | Textures, fonts and the embedded Masque skin `Masque_Darion`. |
| `tests/` | Offline Lua 5.1 tests with hand-written WoW fixtures (see below). |
| `docs/` | GitHub Pages user guide (`index.html` etc.). `docs/dev/` holds developer docs and isn't part of the guide. |
| `.pkgmeta` | BigWigs/CurseForge packager config. Libraries in `libs/` are **not in git**; the packager fetches them. |
| `CHANGELOG.md`, `DEVELOPER_NOTES.md` | Release notes and the rationale for the v2609+ modernization. Read `DEVELOPER_NOTES.md` before removing "old" code. |

## Module pattern

```lua
---@class LUIAddon
local LUI = select(2, ...)

---@class LUI.MirrorBar: LUIModule
local module = LUI:NewModule("Mirror Bar", "LUIDevAPI")
module.enableButton = true
module.defaults = { profile = { ... } }   -- becomes an AceDB namespace via LUI:RegisterModule
```

- Options live in `LUI_Exte_Options/<Module>.lua`. They get the module with `Opt:GetLUIModule("<Name>")`, return early when
  `not module.registered`, and build tables with the `Opt:*` helpers (`Opt:Group`, `Opt:Toggle`, `Opt:Slider`, `Opt:Color` …).
- Store numbers as numbers in the DB. Option inputs must not write strings into numeric fields.
- Use the localized table `LUI.L` / `L["..."]` for user-facing strings. Only add new keys to `locale/enUS.lua`.
- Cache globals as locals at the top of a file (`local format = string.format`), as the existing files do.

## Hard rules (Retail 12.x and Forever)

1. **Secret values.** Combat-related APIs (`UnitHealth`, unit names in combat, auras, cooldowns, power and others) can
   return secrets. Never do arithmetic, comparisons, `#`, indexing or table keys on them. Check with `issecretvalue(v)`
   or `canaccessvalue(v)` and pass them straight to widgets that accept secrets (`StatusBar:SetValue`, `FontString:SetText`,
   duration/curve objects). The codebase already has ~190 `issecretvalue` guards; follow those patterns.
2. **Combat lockdown and taint.** Don't touch protected frames in combat. Wrap the change with
   `LUI.OutOfCombatWrapper(func)` or check `InCombatLockdown()`. Prefer `hooksecurefunc` / `HookScript` over
   replacing Blizzard functions. Don't write to Blizzard-owned state that can be protected (e.g. action button cooldowns).
   Blizzard owns those displays.
3. **Don't modify other addons' saved variables or profiles.** Integrations (Bartender4, Dominos, Grid2, VuhDo, HealBot,
   Danders Frames, Details) work on a *separate LUI copy* of the profile, or only position frames.
4. **Client differences.** Use `LUI.IsRetail` / `LUI.IsForever` and, preferably, capability checks
   (`LUI:HasClientFeature(...)`, `type(C_Foo.Bar) == "function"`, `_G.SomeFrame ~= nil`) rather than version numbers.
   Forever lacks some Retail systems (e.g. Housing, Encounter Journal) and uses AceDB `db.keys.char/realm` for identity
   (see `api/client.lua`). Every change should work on both clients or be gated.
5. **TOC.** All four TOCs (`LUI_Exte.toc`, `LUI_Exte_Options/LUI_Exte_Options.toc`,
   `LUI_Exte_Diagnostics/LUI_Exte_Diagnostics.toc`, `LUI_Exte_Import/LUI_Exte_Import.toc`) declare
   `## Interface: 120107, 16001`. When bumping for a new patch, update all four, together with `## Version`.
6. **Embedded oUF stays unmodified.** Upgrades replace `api/oUF13` wholesale (and update the comment in `LUI_Exte.toc`).

## Testing

There's no WoW client here, so the automated checks are offline. Run them all before every commit:

```bash
tests/run.sh               # everything
tests/run.sh bags colors   # syntax + references + lint, but only the named tests
```

Requirements: `lua5.1` (`sudo apt-get install lua5.1`) and `luacheck` (`sudo apt-get install lua-check`).
The script runs these stages:

1. **Syntax.** `luac5.1 -p` on every tracked `.lua` file.
2. **File references.** Every entry in the `.toc` files and in XML `<Script>`/`<Include>` tags must exist
   (`libs\` is skipped; the packager fetches it). The check is case-sensitive, which is stricter than Windows.
3. **luacheck** (`.luacheckrc`). Reading WoW API globals is allowed; writing globals, unused variables and similar
   are reported. The code has no warnings, and any new warning fails the run. Fix it, or for a deliberate exception
   add an inline `-- luacheck: ignore <code>` comment with the reason. Install luacheck so this stage isn't skipped.
4. **Tests** in `tests/*.lua`. Each loads real LUI files into hand-written WoW fixtures, prints `... checks passed: N`,
   and raises an error on failure. `setup_profiles.lua` and `snippets.lua` need unmodified Ace3. The script clones it
   once into `~/.cache/lui-tests/ace3` (override with `ACE3_DIR`) and passes a flat copy as `arg[1]`.

When you fix a bug, add a check to the closest test file in the same style (`Check(condition, "why")`). A new test
file in `tests/` is picked up automatically. The fixtures don't model C-side taint, secret values in real combat, or
visuals, so say which behavior still needs to be checked in the game client.

## Conventions

- **Indentation:** tabs (most files). Keep the style of the file you edit.
- **Line endings:** most files use LF, but some (e.g. `.pkgmeta`) use CRLF. Keep the existing endings; don't rewrite
  whole files with a different line ending.
- **Section banners:** `-- ####...` / `-- ##### Name ####...` blocks separate the parts of a file. Keep them.
- **Commit messages:** `Area: imperative summary`, e.g. `Bags: preserve Blizzard interactions and native preferences`,
  `Unitframes: prevent duplicate Blizzard raid frames`, `Docs: ...`, `Core: ...`.
- **Commit size:** commit often and keep commits small: one logical change per commit. Don't bundle a whole task
  into one large commit.
- **Changelog:** user-visible changes get a line in `CHANGELOG.md` under the current alpha, in the format
  `- Area: Past-tense sentence.` Write it for players, not developers.
- **Branches / PRs:** this repository is the fork `possibility022/LUI_Exte`, default branch `master`. The original
  project, `FireSiku/LUI`, is not tracked: don't add it as a remote or open PRs or issues there unless asked. Work on a
  topic branch (`fix/...`, `feature/...`, `docs/...`) and keep PRs focused on one area.
- **Licence:** GPLv3. Don't copy code from projects with incompatible licences.
- Developer docs and agent files (`AGENTS.md`, `CLAUDE.md`, `docs/dev/`) are excluded from the release package in `.pkgmeta`.
