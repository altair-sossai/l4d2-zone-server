# Compilar los plugins personalizados

🌐 [English](compile-custom-plugins.md) | [Português](compile-custom-plugins.pt.md) | **Español**

Este documento explica cómo compilar los plugins de SourceMod personalizados de este
repositorio usando [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1).

Los plugins de L4D2 PlayStats Hub no se compilan aquí: los compila y publica [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub/tree/main/plugins), y el pipeline de deploy los copia al servidor. Consulta [Plugins personalizados → Plugins de estadísticas](../plugins/README.es.md#plugins-de-estadísticas-l4d2-playstats-hub). `l4d2_stream_camera` y `l4d2_stream_hud` (L4D2 Match Stream) y `l4d2-anti-cheat` tampoco se compilan aquí: cada uno viene de su propio repositorio.

## Qué hace el script

El script compila los archivos fuente `.sp` personalizados en plugins `.smx` usando el
**compilador de SourcePawn incluido en este repositorio** — no uno instalado en tu
máquina. Así los builds son reproducibles: cualquiera obtiene exactamente el mismo
resultado, sin importar lo que tenga instalado localmente.

- **Compilador:** `addons/sourcemod/scripting/sourcemod/spcomp.exe`
  (SourceMod `1.12.0.7230`, compatible con los includes y con el SourceMod que corre en
  el servidor).
- **Fuentes:** los archivos `.sp` de la lista de build del script, todos en
  `addons/sourcemod/scripting/` (ver [Plugins en la lista de build](#plugins-en-la-lista-de-build)).
- **Salida:** `addons/sourcemod/plugins/...` (cada plugin va a la subcarpeta
  asignada — `optional/` o la raíz de plugins).
- **Rutas de include** se pasan explícitamente:
  - `addons/sourcemod/scripting/include` (includes personalizados)
  - `addons/sourcemod/scripting/sourcemod/include` (includes estándar de SourceMod)

Si algún plugin no compila, el script indica cuál y termina con un
error al final.

## Requisitos

- **Windows** — el script ejecuta `spcomp.exe`.
- **PowerShell 5.1+** (Windows PowerShell o PowerShell 7 / `pwsh`).
- Nada más — el compilador y todos los includes ya están en el repositorio.

## Cómo compilar todos los plugins

Para compilar todos los plugins de la lista de build, ejecuta el script sin argumentos.
Se puede ejecutar desde cualquier lugar — las rutas se resuelven a partir del script (los
ejemplos de abajo lo ejecutan desde la raíz del repositorio).

```powershell
./ps/compile-custom-plugins.ps1
```

## Cómo compilar plugin por plugin

Pasa el nombre del plugin (con o sin la extensión `.sp`, sin distinguir mayúsculas y minúsculas) para
compilar solo ese. También puedes pasar varios nombres separados por espacios.

Si pasas un nombre que no está en la lista de build, el script se detiene de inmediato
y muestra los nombres disponibles — no se compila nada.

Elige una línea de abajo, cópiala y ejecútala:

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

## Notas

- Compilar regenera los archivos `.smx` en `addons/sourcemod/plugins/...`,
  así que aparecerán como modificados en `git status`. Haz stage y commit de los
  que quieras.
- El deploy (pipeline de Azure) **no** compila — envía los archivos `.smx`
  del repositorio. Así que recuerda hacer commit del `.smx` recompilado para que tu cambio
  llegue al servidor.
- El workflow de GitHub Actions [Check all plugins](../../.github/workflows/check_plugins.yml)
  no usa este script: en pushes y pull requests a `master` que cambian
  archivos `.sp`/`.inc`, compila todos los `.sp` de `addons/sourcemod/scripting/`
  con el compilador oficial (SourceMod 1.12) solo para comprobar que
  compilan. No hace commit de ningún `.smx`.
- El script compila solo los plugins de la [lista de build](#plugins-en-la-lista-de-build).
  Otros plugins cambiados en este repositorio no están en ella, como
  `annoyance_exploit_fixes`, `confoglcompmod`, `l4d2_fix_team_shuffle`,
  `l4d2_score_difference`, `l4d_tank_control_eq` y `spechud`: el script no vuelve a
  generar su `.smx`. Compilan con el mismo compilador y las mismas dos rutas de
  include.

## Plugins en la lista de build

Copia cualquier nombre de esta lista para compilarlo individualmente.

| Nombre del plugin | Ruta de salida (dentro de `addons/sourcemod/plugins/`) |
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

### Todos los nombres en una línea (para copiar y pegar rápido)

```
l4d2_alltalk_before_round_start l4d2_queue l4d2_friendly_fire_control l4d2_mix l4d2_spectating_cheat l4d2_connect_announce l4d2_tank_is_comming l4d_death_item_glow l4d2_no_skip_getup_animation l4d2_admin_spec_lock map-decals l4d2_early_victory l4d2_afk_to_spec l4d2_spec_lister l4d2_block_spec_during_tank l4d2_custom_commands l4d2_campaign_vote l4d2_forced_names l4d2_lerp_advisor l4d2_fix l4d2_playstats l4d2_vote_kick slots_vote l4d2_spec_chat
```
