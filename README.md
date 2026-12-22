# LUI — Next Generation World of Warcraft User Interface

> **This is a modified version of LUI.** This fork of [FireSiku/LUI](https://github.com/FireSiku/LUI) is maintained by
> [possibility022](https://github.com/possibility022/LUI_Exte) and has been changed since December 2026. It is not an
> official LUI release, so please report problems with it here, not to the original authors. It is distributed under the
> GNU General Public License v3.0, the same licence as the original, without any warranty.
> Third-party libraries and media keep their own licences.

LUI is a complete and highly configurable user-interface replacement for **World of Warcraft Retail**. It combines LUI's distinctive artwork with integrated unit frames, information displays, a minimap, a micro menu, utility modules, and an extensive in-game options panel.

The current Retail build has been modernized for the latest Blizzard UI systems while preserving the appearance, layouts, and configuration freedom that long-time LUI users expect.

## Highlights

- A complete LUI interface with safe defaults and configurable modules
- Highly configurable player, target, focus, pet, party, raid, boss, arena, and main-tank unit frames
- Modern health, power, cast bar, aura, absorb, heal-prediction, class-resource, and indicator support
- Configurable LUI artwork, information texts, minimap, micro menu, mirror bars, raid menu, tooltips, and other interface modules
- Profile management for different characters, roles, or layouts
- **Profile import and export**, including module settings and the selected custom LUI theme and unit-frame layout
- **Out-of-combat unit-frame previews** for individual frames and complete party, raid, boss, arena, and main-tank groups
- **Optional LUI Diagnostics** with guided recording, BugGrabber integration and shareable reports
- Optional support for compatible third-party addons and replacements; built-in LUI modules can be enabled or disabled where supported

## Installation

This fork is installed by hand, in its own folders: `LUI_Exte`, `LUI_Exte_Options`, `LUI_Exte_Diagnostics` and `LUI_Exte_Import`. **LUI Core** in the CurseForge app is the original addon; it uses the `LUI` folders and does not overwrite this version. The two can be installed side by side, but enable only one of them at a time. The source code does not include the libraries in `libs/`, so copy the ones from an installed LUI release.

1. Exit World of Warcraft completely.
2. Back up your `WTF` folder if you want an additional copy of your settings.
3. When updating this fork, move `Interface/AddOns/LUI_Exte/libs` aside, then delete the existing `LUI_Exte`, `LUI_Exte_Options`, `LUI_Exte_Diagnostics` and `LUI_Exte_Import` folders in `Interface/AddOns`. For a first installation, copy `libs` from an installed original LUI (`Interface/AddOns/LUI/libs`).
4. Copy this repository into `World of Warcraft/_retail_/Interface/AddOns/LUI_Exte`, move its `LUI_Exte_Options`, `LUI_Exte_Diagnostics` and `LUI_Exte_Import` folders up next to `LUI_Exte`, and put `libs` into `LUI_Exte`.
5. Start World of Warcraft and enable LUI Exte, LUI Exte Options and LUI Exte Import, and disable the original LUI. Keep LUI Exte Diagnostics enabled in the AddOns list if you want to use its guided diagnostic window; recording is activated separately inside the window.

LUI Exte keeps its own settings, separate from the original LUI. On the first start it offers to copy the settings and profiles of the original LUI, if that addon is installed (it can stay disabled). The UI reloads, the original LUI runs for a moment, and after you click **Copy settings** the UI reloads again with LUI Exte. Use `/lui import` to do this later; it replaces all current LUI Exte settings. The settings of the original LUI are not changed. LUI Exte Import can be disabled afterwards.

**Do not merge a new release into old LUI Exte addon folders.** A clean replacement prevents obsolete files from older versions from being loaded. Removing the addon folders does not remove your profiles; those are stored separately in the account's `WTF` folder.

## First start

New users start with LUI's default profile and can adjust modules from the options panel. Existing users normally keep their saved profiles when updating, although backing up the `WTF` folder before a major release is always recommended.

Open the options through the LUI micro menu or with the usual LUI options command. Unit-frame previews and profile transfer tools are available in the options while out of combat.

## Profile sharing

The profile transfer page can generate a text string for the active profile. An imported profile includes its module namespaces and the selected custom LUI theme and unit-frame layout. Account-wide records such as accumulated gold totals are intentionally not exported.

Imports are validated, cannot run during combat, and ask for confirmation before replacing an existing profile with the same name.

## Diagnostics and bug reports

Open **LUI DEBUG** in the options, or use `/luidebug`, to start a diagnostic
recording. The window guides you through confirmation, an automatic reload,
stopping and saving the recording, and sharing the results. Start and stop at
a safe moment outside combat. Recording continues until explicitly stopped.

Enable **!BugGrabber** to include general Lua errors and original stack traces.
Without it, native blocked actions and Lua warnings are still recorded. Copy
the latest session report from the window, or attach `LUI_Exte_Diagnostics.lua` from
your account's `WTF/Account/<account folder>/SavedVariables` directory after
stopping and saving. Error text may contain names; inspect it before sharing.

See [LUI_Exte_Diagnostics/README.md](LUI_Exte_Diagnostics/README.md) for the full workflow,
recorded data and history limits.

## Compatibility

- This project page is for **World of Warcraft Retail**.
- The current modernization targets the Blizzard 12.1 UI API and includes oUF 14.0.3 integration.
- The Classic edition is maintained separately by **Nitsah**.
- Optional integrations are only active when their corresponding third-party addons are installed.

## Project legacy and credits

LUI was originally created by **Loui** during the Wrath of the Lich King era. **Siku** has developed and maintained LUI for roughly sixteen years and remains the lead developer of the Retail project. **Nitsah** maintains the Classic edition.

The current Retail modernization was rebuilt and coordinated by **Pahn** to help Siku move LUI onto the modern Blizzard and oUF APIs. It remains part of Siku's LUI project, with testing and feedback contributed by the LUI community.

## Source, issues, and support

- Source code: [possibility022/LUI_Exte on GitHub](https://github.com/possibility022/LUI_Exte)
- Bug reports: use this fork's [GitHub issue tracker](https://github.com/possibility022/LUI_Exte/issues)
- Original project: [FireSiku/LUI](https://github.com/FireSiku/LUI)

When reporting a problem, please include the complete error message, the frame or option being used, steps to reproduce it, and a screenshot when the problem is visual.

LUI is licensed under the GNU General Public License v3.0.
