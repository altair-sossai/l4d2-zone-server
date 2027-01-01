# Compiling the custom plugins

🌐 **English** | [Português](compile-custom-plugins.pt.md) | [Español](compile-custom-plugins.es.md)

This document explains how to compile the custom SourceMod plugins in this
repository using [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1).

The plugins of L4D2 PlayStats Hub are not compiled here: they are built and released by [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub/tree/main/plugins), and the deploy pipeline copies them to the server. See [Custom plugins → Statistics plugins](../plugins/README.md#statistics-plugins-l4d2-playstats-hub). `l4d2_stream_camera` and `l4d2_stream_hud` (L4D2 Match Stream) and `l4d2-anti-cheat` are not compiled here either: each one comes from its own repository.

## What the script does

The script compiles the custom `.sp` source files into `.smx` plugins using the
**SourcePawn compiler committed in this repository** — not one installed on your
machine. This keeps builds reproducible: anyone gets the exact same result regardless
of what is installed locally.

- **Compiler:** `addons/sourcemod/scripting/sourcemod/spcomp.exe`
  (SourceMod `1.12.0.7230`, matching the includes and the SourceMod running on
  the server).
- **Sources:** the `.sp` files in the script's build list, all in
  `addons/sourcemod/scripting/` (see [Plugins in the build list](#plugins-in-the-build-list)).
- **Output:** `addons/sourcemod/plugins/...` (each plugin goes to its mapped
  subfolder — `optional/` or the plugins root).
- **Include paths** are passed explicitly:
  - `addons/sourcemod/scripting/include` (custom includes)
  - `addons/sourcemod/scripting/sourcemod/include` (standard SourceMod includes)

If any plugin fails to compile, the script reports which one and exits with an
error at the end.

## Requirements

- **Windows** — the script runs `spcomp.exe`.
- **PowerShell 5.1+** (Windows PowerShell or PowerShell 7 / `pwsh`).
- Nothing else — the compiler and all includes are already in the repository.

## How to run all plugins

To compile every plugin in the build list, run the script with no arguments.
It can be run from anywhere — paths are resolved relative to the script (the
examples below run it from the repository root).

```powershell
./ps/compile-custom-plugins.ps1
```

## How to run plugin by plugin

Pass the plugin name (with or without the `.sp` extension, case-insensitive) to
compile only that one. You can also pass several names separated by spaces.

If you pass a name that is not in the build list, the script stops immediately
and prints the available names — nothing is compiled.

Pick a line below, copy it, and run it:

```powershell
# l4d2_alltalk_before_round_start
./ps/compile-custom-plugins.ps1 l4d2_alltalk_before_round_start

# l4d2_queue
./ps/compile-custom-plugins.ps1 l4d2_queue

# l4d2_friendly_fire_control
./ps/compile-custom-plugins.ps1 l4d2_friendly_fire_control

# l4d2_mix
./ps/compile-custom-plugins.ps1 l4d2_mix

# l4d2_spectating_cheat
./ps/compile-custom-plugins.ps1 l4d2_spectating_cheat

# l4d2_connect_announce
./ps/compile-custom-plugins.ps1 l4d2_connect_announce

# l4d2_tank_is_comming
./ps/compile-custom-plugins.ps1 l4d2_tank_is_comming

# l4d_death_item_glow
./ps/compile-custom-plugins.ps1 l4d_death_item_glow

# l4d2_no_skip_getup_animation
./ps/compile-custom-plugins.ps1 l4d2_no_skip_getup_animation

# l4d2_admin_spec_lock
./ps/compile-custom-plugins.ps1 l4d2_admin_spec_lock

# map-decals
./ps/compile-custom-plugins.ps1 map-decals

# l4d2_early_victory
./ps/compile-custom-plugins.ps1 l4d2_early_victory

# l4d2_afk_to_spec
./ps/compile-custom-plugins.ps1 l4d2_afk_to_spec

# l4d2_spec_chat
./ps/compile-custom-plugins.ps1 l4d2_spec_chat

# l4d2_spec_lister
./ps/compile-custom-plugins.ps1 l4d2_spec_lister

# l4d2_block_spec_during_tank
./ps/compile-custom-plugins.ps1 l4d2_block_spec_during_tank

# l4d2_custom_commands
./ps/compile-custom-plugins.ps1 l4d2_custom_commands

# l4d2_campaign_vote
./ps/compile-custom-plugins.ps1 l4d2_campaign_vote

# l4d2_forced_names
./ps/compile-custom-plugins.ps1 l4d2_forced_names

# l4d2_lerp_advisor
./ps/compile-custom-plugins.ps1 l4d2_lerp_advisor

# l4d2_fix
./ps/compile-custom-plugins.ps1 l4d2_fix

# l4d2_playstats
./ps/compile-custom-plugins.ps1 l4d2_playstats

# l4d2_vote_kick
./ps/compile-custom-plugins.ps1 l4d2_vote_kick

# slots_vote
./ps/compile-custom-plugins.ps1 slots_vote
```

## Notes

- Compiling regenerates the `.smx` files under `addons/sourcemod/plugins/...`,
  so they will show up as modified in `git status`. Stage and commit the ones
  you want.
- Deployment (Azure pipeline) does **not** compile — it ships the committed
  `.smx` files. So remember to commit the recompiled `.smx` for your change to
  reach the server.
- The GitHub Actions workflow [Check all plugins](../../.github/workflows/check_plugins.yml)
  does not use this script: on pushes and pull requests to `master` that change
  `.sp`/`.inc` files, it compiles every `.sp` in `addons/sourcemod/scripting/`
  with the upstream compiler (SourceMod 1.12) only to check that they
  build. It does not commit any `.smx`.
- The script compiles only the plugins of the [build list](#plugins-in-the-build-list).
  Other plugins changed in this repository are not in it, such as
  `annoyance_exploit_fixes`, `confoglcompmod`, `l4d2_fix_team_shuffle`,
  `l4d2_score_difference`, `l4d_tank_control_eq` and `spechud`: the script does not
  rebuild their `.smx`. They compile with the same compiler and the same two include
  paths.

## Plugins in the build list

Copy any name from this list to compile it individually.

| Plugin name | Output path (under `addons/sourcemod/plugins/`) |
| --- | --- |
| `l4d2_alltalk_before_round_start` | `optional/l4d2_alltalk_before_round_start.smx` |
| `l4d2_queue` | `optional/l4d2_queue.smx` |
| `l4d2_friendly_fire_control` | `optional/l4d2_friendly_fire_control.smx` |
| `l4d2_mix` | `optional/l4d2_mix.smx` |
| `l4d2_spectating_cheat` | `optional/l4d2_spectating_cheat.smx` |
| `l4d2_connect_announce` | `optional/l4d2_connect_announce.smx` |
| `l4d2_tank_is_comming` | `optional/l4d2_tank_is_comming.smx` |
| `l4d_death_item_glow` | `optional/l4d_death_item_glow.smx` |
| `l4d2_no_skip_getup_animation` | `optional/l4d2_no_skip_getup_animation.smx` |
| `l4d2_admin_spec_lock` | `optional/l4d2_admin_spec_lock.smx` |
| `map-decals` | `optional/map-decals.smx` |
| `l4d2_early_victory` | `optional/l4d2_early_victory.smx` |
| `l4d2_afk_to_spec` | `optional/l4d2_afk_to_spec.smx` |
| `l4d2_spec_chat` | `optional/l4d2_spec_chat.smx` |
| `l4d2_spec_lister` | `optional/l4d2_spec_lister.smx` |
| `l4d2_block_spec_during_tank` | `optional/l4d2_block_spec_during_tank.smx` |
| `l4d2_custom_commands` | `optional/l4d2_custom_commands.smx` |
| `l4d2_campaign_vote` | `optional/l4d2_campaign_vote.smx` |
| `l4d2_forced_names` | `optional/l4d2_forced_names.smx` |
| `l4d2_lerp_advisor` | `optional/l4d2_lerp_advisor.smx` |
| `l4d2_fix` | `optional/l4d2_fix.smx` |
| `l4d2_playstats` | `optional/l4d2_playstats.smx` |
| `l4d2_vote_kick` | `optional/l4d2_vote_kick.smx` |
| `slots_vote` | `optional/slots_vote.smx` |

### All names on one line (for quick copy-paste)

```
l4d2_alltalk_before_round_start l4d2_queue l4d2_friendly_fire_control l4d2_mix l4d2_spectating_cheat l4d2_connect_announce l4d2_tank_is_comming l4d_death_item_glow l4d2_no_skip_getup_animation l4d2_admin_spec_lock map-decals l4d2_early_victory l4d2_afk_to_spec l4d2_spec_lister l4d2_block_spec_during_tank l4d2_custom_commands l4d2_campaign_vote l4d2_forced_names l4d2_lerp_advisor l4d2_fix l4d2_playstats l4d2_vote_kick slots_vote l4d2_spec_chat
```
