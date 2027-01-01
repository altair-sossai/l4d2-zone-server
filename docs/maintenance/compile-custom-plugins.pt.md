# Compilando os plugins customizados

🌐 [English](compile-custom-plugins.md) | **Português** | [Español](compile-custom-plugins.es.md)

Este documento explica como compilar os plugins SourceMod customizados deste
repositório usando o [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1).

Os plugins do L4D2 PlayStats Hub não são compilados aqui: eles são compilados e publicados pelo [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub/tree/main/plugins), e o pipeline de deploy os copia para o servidor. Veja [Plugins customizados → Plugins de estatísticas](../plugins/README.pt.md#plugins-de-estatísticas-l4d2-playstats-hub). O `l4d2_stream_camera` e o `l4d2_stream_hud` (L4D2 Match Stream) e o `l4d2-anti-cheat` também não são compilados aqui: cada um vem do seu próprio repositório.

## O que o script faz

O script compila os arquivos-fonte `.sp` customizados em plugins `.smx` usando o
**compilador SourcePawn que está no próprio repositório** — e não um instalado na sua
máquina. Isso mantém os builds reproduzíveis: qualquer pessoa obtém exatamente o mesmo
resultado, independentemente do que estiver instalado localmente.

- **Compilador:** `addons/sourcemod/scripting/sourcemod/spcomp.exe`
  (SourceMod `1.12.0.7230`, compatível com os includes e com o SourceMod que roda no
  servidor).
- **Fontes:** os arquivos `.sp` da lista de build do script, todos em
  `addons/sourcemod/scripting/` (veja [Plugins na lista de build](#plugins-na-lista-de-build)).
- **Saída:** `addons/sourcemod/plugins/...` (cada plugin vai para a subpasta
  definida para ele — `optional/` ou a raiz de plugins).
- **Caminhos de include** são passados explicitamente:
  - `addons/sourcemod/scripting/include` (includes customizados)
  - `addons/sourcemod/scripting/sourcemod/include` (includes padrão do SourceMod)

Se algum plugin falhar ao compilar, o script informa qual foi e termina com
erro no final.

## Requisitos

- **Windows** — o script executa o `spcomp.exe`.
- **PowerShell 5.1+** (Windows PowerShell ou PowerShell 7 / `pwsh`).
- Mais nada — o compilador e todos os includes já estão no repositório.

## Como compilar todos os plugins

Para compilar todos os plugins da lista de build, execute o script sem argumentos.
Ele pode ser executado de qualquer lugar — os caminhos são resolvidos a partir do script (os
exemplos abaixo o executam a partir da raiz do repositório).

```powershell
./ps/compile-custom-plugins.ps1
```

## Como compilar plugin por plugin

Passe o nome do plugin (com ou sem a extensão `.sp`, sem diferenciar maiúsculas e minúsculas) para
compilar só ele. Você também pode passar vários nomes separados por espaço.

Se você passar um nome que não está na lista de build, o script para na hora
e mostra os nomes disponíveis — nada é compilado.

Escolha uma linha abaixo, copie e execute:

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

## Observações

- Compilar gera de novo os arquivos `.smx` em `addons/sourcemod/plugins/...`,
  então eles vão aparecer como modificados no `git status`. Faça stage e commit dos
  que você quiser.
- O deploy (pipeline do Azure) **não** compila — ele envia os arquivos `.smx`
  que estão no repositório. Então lembre de fazer commit do `.smx` recompilado para que a sua mudança
  chegue ao servidor.
- O workflow do GitHub Actions [Check all plugins](../../.github/workflows/check_plugins.yml)
  não usa este script: em pushes e pull requests para a `master` que mudam
  arquivos `.sp`/`.inc`, ele compila todos os `.sp` de `addons/sourcemod/scripting/`
  com o compilador oficial (SourceMod 1.12) só para verificar se
  compilam. Ele não faz commit de nenhum `.smx`.
- O script compila só os plugins da [lista de build](#plugins-na-lista-de-build).
  Outros plugins alterados neste repositório não estão nela, como
  `annoyance_exploit_fixes`, `confoglcompmod`, `l4d2_fix_team_shuffle`,
  `l4d2_score_difference`, `l4d_tank_control_eq` e `spechud`: o script não gera de
  novo o `.smx` deles. Eles compilam com o mesmo compilador e os mesmos dois caminhos
  de include.

## Plugins na lista de build

Copie qualquer nome desta lista para compilá-lo individualmente.

| Nome do plugin | Caminho de saída (dentro de `addons/sourcemod/plugins/`) |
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

### Todos os nomes em uma linha (para copiar e colar rápido)

```
l4d2_alltalk_before_round_start l4d2_queue l4d2_friendly_fire_control l4d2_mix l4d2_spectating_cheat l4d2_connect_announce l4d2_tank_is_comming l4d_death_item_glow l4d2_no_skip_getup_animation l4d2_admin_spec_lock map-decals l4d2_early_victory l4d2_afk_to_spec l4d2_spec_lister l4d2_block_spec_during_tank l4d2_custom_commands l4d2_campaign_vote l4d2_forced_names l4d2_lerp_advisor l4d2_fix l4d2_playstats l4d2_vote_kick slots_vote l4d2_spec_chat
```
