# WarlockWatch

**Warlock Buff and Pet Alerts**

Get configurable reminders for Demon Skin and your summoned pet. WarlockWatch is the Warlock companion to HunterWatch for World of Warcraft: Forever. It runs independently and uses the same options layout and alert style, with English settings and notifications.

## Installation

1. Copy the `WarlockWatch` folder into `_forever_/Interface/AddOns/`.
2. Restart WoW for a new installation. For an update, use `/reload`.
3. On a Warlock, open **Esc → Options → AddOns → WarlockWatch**, or type `/ww`.

On Windows, run `.\Update-WarlockWatch.ps1` in PowerShell from the project root to copy changed or missing add-on files into WoW. Use `-WhatIf` to preview the update. If WoW is installed elsewhere, pass `-AddOnsPath` with the path to its `_forever_\Interface\AddOns` directory. The update verifies installed files with SHA-256.

Run **Check-WarlockWatch.ps1** from the project root to verify Lua 5.1 syntax, the 200-local limit per Lua function or file, and version consistency. The check needs Node.js on PATH and uses the bundled luaparse 0.3.1 parser offline.

## Features

- **Demon Skin** shows a glowing icon when Demon Skin is missing. Both ranks and active Demon Armor satisfy the default reminder. Choose **When active** to highlight an active Demon Skin buff or **No reminder** to turn the alert off.
- Right-click an HUD alert to dismiss it. Outside combat, left-click to cast Demon Skin or summon a pet when the alert identifies a summon spell.
- **Alert settings** control sound, icon size and position, combat-only reminders, and suppression while mounted. Use **Test alert** to preview the icon.
- **Pet** warns when your summoned pet dies or is missing after you learn a summon spell. It also checks for Blood Pact and Paranoia when your active pet knows the spell. Warnings use chat, the local raid warning display, and the Pet HUD icon.
- **Curses**, **Soulstone**, **Soul Shards**, and **Raid Check** are placeholder pages.

Type `/ww status` or `/ww demonskin` for current buff status and `/ww pet` for pet status. Use **Search** in the WarlockWatch settings to find and edit options. See the [add-on guide](WarlockWatch/README.txt) for defaults and commands.

WarlockWatch was developed with assistance from OpenAI Codex.
