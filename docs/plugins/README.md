# Custom Plugins — l4d2-zone-server

🌐 **English** | [Português](README.pt.md) | [Español](README.es.md)

This document describes the plugins maintained in this repository:

- **Custom plugins** — written specifically for this server.
- **Adapted plugins** — created by other authors and modified here (fixes and adjustments) to fit this server. These are **not original work**; the original author and repository are credited in each section.

For the remaining third-party plugins that ship unmodified with the base [ZoneMod / L4D2 Competitive Rework](https://github.com/SirPlease/L4D2-Competitive-Rework), refer to their original authors.

- **Sources:** [`addons/sourcemod/scripting/`](../../addons/sourcemod/scripting/) (`.sp`)
- **Compiled:** [`addons/sourcemod/plugins/optional/`](../../addons/sourcemod/plugins/optional/) (`.smx`) — except `annoyance_exploit_fixes`, which lives in `plugins/fixes/`
- **Compile script:** [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1) — see [Compiling the custom plugins](../maintenance/compile-custom-plugins.md)

---

## How configuration works in this repo

Most of these plugins live in `optional/`, so they don't auto-load — they are loaded explicitly and configured through the ZoneMod config layer. These are the touch points:

| File | Purpose |
|------|---------|
| `cfg/cfgogl/<mod>/shared_plugins.cfg`  | **Loads** each plugin (`sm plugins load optional/<name>.smx`) |
| `cfg/cfgogl/<mod>/shared_cvars.cfg`    | **Sets ConVars** via `confogl_addcvar <cvar> <value>` |
| `cfg/cfgogl/<mod>/shared_settings.cfg` | Also sets ConVars via `confogl_addcvar` (used for `l4d2_spec_lister_hint`) |
| `cfg/<publicId>.cfg`                   | Config of one game server (`+servercfgfile` of its `start.sh`): runs `server.cfg`, then sets `hostname`, `sv_search_key` and `l4d2_server_id`, and runs `server_secrets_<publicId>.cfg`. `<publicId>` is the id of the server in L4D2 PlayStats Hub, e.g. [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg) |
| `cfg/server.cfg`                       | Values shared by every game server that must exist before any match config is loaded (`l4d2_web_url`, `playstats_url`, `playstats_public_url`, and the anti-cheat `anti_cheat_endpoint` and `anti_cheat_download_url`) |
| `cfg/server_secrets_<publicId>.cfg`    | **Not in the repository.** Written by the deploy pipeline on every deploy, one per token of the secret variable `PLAYSTATS_TOKENS`, with `rcon_password` (from `RCON_PASSWORD`) and `playstats_token`, with permission `600`; executed at the end of `cfg/<publicId>.cfg` |

`<mod>` is the active config folder, primarily [`zonemod`](../../cfg/cfgogl/zonemod/) and [`neomod`](../../cfg/cfgogl/neomod/).

> **ConVars marked `PROTECTED`** are created with `FCVAR_PROTECTED`, so their value is never shown to clients. Real secrets never go in the versioned cfg files: the deploy pipeline writes them into `cfg/server_secrets_<publicId>.cfg`, so they never leak into the public repo; the other protected ConVars (URLs) are set in the versioned cfg files.

Chat messages shown to players are defined in [`addons/sourcemod/translations/`](../../addons/sourcemod/translations/) (`<name>.phrases.txt`) and can be translated/edited there.

---

## Index

**Custom plugins**

| Plugin | One-liner |
|--------|-----------|
| [l4d2_queue](#l4d2_queue) | Player queue — shows who plays next and lets players claim a slot |
| [l4d2_friendly_fire_control](#l4d2_friendly_fire_control) | Kicks players who exceed a friendly-fire limit |
| [l4d2_early_victory](#l4d2_early_victory) | Lets a team surrender, and asks the losing team to when the match is already decided |
| [l4d2_afk_to_spec](#l4d2_afk_to_spec) | Moves AFK players to spectator during ready-up |
| [l4d2_spec_chat](#l4d2_spec_chat) | Sends the public chat of the spectators only to the spectators while the game is live |
| [l4d2_block_spec_during_tank](#l4d2_block_spec_during_tank) | Blocks survivors, the tank and the player selected to be the tank from changing team |
| [l4d2_no_skip_getup_animation](#l4d2_no_skip_getup_animation) | Prevents skipping the get-up animation via team change |
| [l4d2_admin_spec_lock](#l4d2_admin_spec_lock) | Makes a player an admin moved to the spectators wait before joining a team again |
| [l4d2_alltalk_before_round_start](#l4d2_alltalk_before_round_start) | Enables all-talk before the first round goes live |
| [l4d2_tank_is_comming](#l4d2_tank_is_comming) | Warns everyone as the tank's spawn point approaches |
| [l4d2_spec_lister](#l4d2_spec_lister) | Lets spectators choose which team they hear |
| [l4d2_forced_names](#l4d2_forced_names) | Locks specific SteamIDs to a fixed name |
| [l4d2_campaign_vote](#l4d2_campaign_vote) | Lets any player vote to change to any installed campaign |
| [l4d2_vote_kick](#l4d2_vote_kick) | Replaces the vote kick of the game: it needs the majority of each team and keeps the player out for a few minutes |
| [l4d2_lerp_advisor](#l4d2_lerp_advisor) | Tells players with an invalid lerp which network commands to run |
| [l4d2_fix](#l4d2_fix) | Lets players fix a survivor's health, give pills, revive a downed survivor or restore the Tank's health through a vote of the other team |

**Statistics plugins (maintained in l4d2-playstats-hub)**

| Plugin | One-liner |
|--------|-----------|
| [Every plugin of the hub release](#statistics-plugins-l4d2-playstats-hub) | What connects the game server to l4d2.com.br: statistics, live match, ranking, patents, weapon skins, bans, shared queue and the rest |

**Adapted plugins (third-party)**

| Plugin | Original author | One-liner |
|--------|-----------------|-----------|
| [l4d2_mix](#l4d2_mix-adapted) | Luckylock (LuckyServ) | Captain/team picking (mix) through in-game menus |
| [annoyance_exploit_fixes](#annoyance_exploit_fixes-adapted) | Sir (SirPlease) | Blocks callvote abuse and chat-flooding via `bugpause` |

---

# Custom plugins

## l4d2_queue

**Source:** [`scripting/l4d2_queue.sp`](../../addons/sourcemod/scripting/l4d2_queue.sp) · **Version:** 2.0.2

**What it does** — Keeps an ordered queue of every human player on the server, in the order they connected, and uses it to decide who plays next. The queue is saved to `addons/sourcemod/data/l4d2_queue_<id>.txt` (`<id>` is the value of `l4d2_server_id`; `l4d2_queue.txt` when it is empty or has a character other than letters, digits, `-` and `_`), so it survives map changes and plugin reloads, and each game server on the machine keeps its own queue. The file is read after the configs run, and read again when `l4d2_server_id` gets a different value (a match mode loads the plugin before the config of the server sets it), starting from the queue and teams of that file only. Behavior players see:

- When a new game starts after a finished one, the queue is reordered: the winning team goes to the front and the losing team goes to the back, behind everyone who was waiting. For about 60 seconds after the round starts, the teams are arranged automatically so that the first players in the queue (skipping anyone with an invalid lerp) are the ones playing. Using `!slot` meanwhile shows *"The teams are being arranged automatically, please wait a moment."*
- `!fila` / `!queue` prints the waiting list in order (`Queue:` followed by `1º`, `2º`…). Players from the starting teams are left out, players currently on a team are highlighted, and nothing is printed while there are no more players than slots.
- `!vaga` / `!slot` during the ready-up of a new game (score 0–0):
  - If a team has a free spot, the player joins it: *"You have taken a slot in the game."*
  - Otherwise they take the slot of the player furthest back in the queue among those playing behind them. The claimer sees *"You have claimed a slot, {player} was moved to spectators."* and the bumped player is told *"{player} has claimed your slot because they were ahead of you in the queue."*
  - If everyone playing is ahead of them: *"Everyone on the teams is ahead of you in the queue."*
  - A player can claim a slot from the same player only `l4d2_queue_max_claims` times before the game goes live: *"You have already claimed a slot from {player} too many times."*
- During an ongoing game, only players from the starting teams can use `!slot`, to return to their original team in place of a substitute: *"During the game only players from the starting teams can request a slot."* If the substitute is controlling the tank, the claim waits: *"{player} is controlling the tank, request your slot again when the tank dies."* `!slot` does nothing after the round ends.
- No slot can be claimed while a mix is running: *"You can only request a slot at the start of a new game and while no mix is in progress."*
- A player with an invalid lerp (outside `lerpmonitor`'s `sm_min_lerp` / `sm_max_lerp`) can't claim a slot: *"Your lerp ({n}ms) is invalid. Adjust it between {min}ms and {max}ms before requesting a slot."*
- 30 seconds after a round starts, during the ready-up of a new game with more players than slots, every spectator is reminded: *"Check the !queue. If you are ahead of someone playing, use !slot."*
- A disconnected player keeps their place for `l4d2_queue_disconnect_timeout` seconds before being dropped. At the end of a map's second round, the queue is shown to everyone after `l4d2_queue_endmap_delay` seconds (so the MVP/stats panel is shown first).

**Objective** — Make rotation on a busy server fair and transparent, so nobody loses their turn and everyone can see who's next.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_queue_disconnect_timeout` | `300` | Seconds a disconnected player stays in the queue before removal |
| `l4d2_queue_endmap_delay` | `8.0` | Seconds after the map's 2nd round ends before showing the queue (waits for MVP/stats first) |
| `l4d2_queue_max_claims` | `2` | How many times a player can claim a slot from the same player before the game goes live |
| `l4d2_server_id` | `""` | Id of the game server in L4D2 PlayStats Hub, set in `cfg/<publicId>.cfg`; names the queue file |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_fila` / `sm_queue` | all | Print the current queue |
| `sm_vaga` / `sm_slot` | all | Claim an available slot |

**How to configure** — Set the ConVars in `shared_cvars.cfg`, e.g. `confogl_addcvar l4d2_queue_disconnect_timeout 300`.

---

## l4d2_friendly_fire_control

**Source:** [`scripting/l4d2_friendly_fire_control.sp`](../../addons/sourcemod/scripting/l4d2_friendly_fire_control.sp) · **Version:** 1.0.0

**What it does** — While a round is live, tracks friendly-fire damage between human survivors. Each player has an accumulator that goes up by the damage they deal to a teammate and goes down by `decrement` every `interval` seconds. When the accumulator reaches `limit`, the player is kicked and the game is paused (players unpause normally with `!unpause`, same as a crash pause); everyone sees *"{player} was kicked for friendly fire."* and the kicked player gets the reason *"You were kicked for friendly fire."* Occasional accidental damage decays away and never triggers a kick; only sustained/repeated team damage does.

Damage is ignored when the victim is incapacitated, hanging from or falling off a ledge, pinned by a special infected, or has total health (permanent + temporary) at or below `min_health` (e.g. mercy downs on low-health teammates). The counters are reset when the round ends.

**Objective** — Automatically deter intentional or repeated team-damage without needing an admin online, while forgiving the odd stray shot.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_friendly_fire_control_enabled` | `1` | Enable (`1`) / disable (`0`) the plugin |
| `l4d2_friendly_fire_control_interval` | `1.0` | Interval (s) at which accumulated FF damage decays |
| `l4d2_friendly_fire_control_decrement` | `1.0` | Amount subtracted from the accumulator each interval |
| `l4d2_friendly_fire_control_limit` | `20.0` | Accumulated FF damage that triggers the kick |
| `l4d2_friendly_fire_control_min_health` | `10.0` | FF is ignored when the victim's total health is at or below this value |

**Commands** — None.

**How to configure** — All five ConVars in `shared_cvars.cfg`. Lower `limit` for a stricter server; raise `decrement` or lower `interval` to forgive faster.

---

## l4d2_early_victory

**Source:** [`scripting/l4d2_early_victory.sp`](../../addons/sourcemod/scripting/l4d2_early_victory.sp) · **Version:** 1.9.0

**Team surrender** — `!surrender` or `!render` opens a vote for human teammates, including dead players. Spectators cannot initiate or vote. It is the only vote of the plugin: when the match is already decided, the server itself opens it for the losing team (see below). Defaults allow either round starting on map two, after 10 seconds live. YES must strictly exceed 50% of the original electorate: three of four players are required. Abstentions do not approve surrender. A voter leaving or changing teams cancels the vote; rejected or cancelled attempts impose a 60-second team cooldown.

When a player asked for the surrender, approval locks the result: the opponent receives `max(score A, score B) + l4d2_surrender_points` (default 250), preserving the surrendering team score and identity across the side switch. The final score is reapplied one frame after each score update of the game, never inside it, because the native that writes it calls the same hooked function again. New votes are blocked, each step is announced and everyone is slain after `l4d2_early_victory_slay_delay`. When surrender starts in round one, the plugin waits for round two, protects `l4d2_surrender_forcestart_delay` against early ready or forcestart, executes `sm_forcestart`, waits for the live event and slays everyone after `l4d2_surrender_second_slay_delay`. This flow requires manual or team ReadyUp (modes 1 or 3), with auto-ready disabled; second-round surrender has no such restriction. A forcestart that does not reach live is retried, with player notification and a diagnostic log; incomplete rounds never trigger campaign rotation. Human infected are prepared on approval, after round two goes live and right before the slays, ensuring the spawn records required by the API. Rotation only follows the completed second round and `l4d2_early_victory_change_delay`, with an effective minimum of two seconds for PlayStats to write. The existing synchronizer uploads on the next round; this plugin does not await HTTP confirmation. `l4d2_surrender_enabled` only covers the votes started by players; the one opened by the server follows `l4d2_early_victory_enabled`. Eligibility rules are fixed: map two onwards, either round, 10 seconds live and a strict majority of the original electorate. Vote duration reuses `l4d2_early_victory_vote_duration`. Since 1.8.0 other plugins learn that the match was decided, with `include/l4d2_early_victory.inc`.

**What it does** — Detects when a versus campaign is already decided before its last map. During the second round of the configured chapter (default the 4th map, never a finale), it checks the score every 5 seconds (not while a tank is alive or a survivor is incapacitated). The match is decided when the team playing survivors leads by at least `min_diff`, or can no longer get within `min_diff` of the other team even with the maximum score left on the map. Then everyone is told *"Game decided ({score} x {score}). The losing team will vote to surrender."* and the server opens the surrender vote above for the losing team, with the same rules. Since 1.9.0 there is no separate vote to keep playing:

- If more than half of the losing team votes Yes (three of four; missing votes do not count as Yes) → the match ends as in any surrender, but with the real score, without `l4d2_surrender_points`: the opponent has already won. Other plugins are told that the match was decided by the score, not given up.
- Otherwise → *"Surrender rejected. The match continues."* The server does not ask again on that map, and the team can still use `!surrender` after the cooldown.
- If a voter leaves or changes teams, the vote is cancelled and the server asks again after the cooldown. A cancellation for any other reason counts as the answer.
- During the second round of that chapter, change-campaign votes are blocked: *"Map change blocked until the match ends."* When campaign-change voting is blocked and surrender is enabled for that map and round, the message directs the player to `!surrender`. During an approved match ending, it asks players to wait for the next campaign.

The next campaign is the first entry of a rotation queue (see below); when the queue is empty, it is a random one of the 10 official campaigns the plugin knows (Dead Center, Dark Carnival, Swamp Fever, Hard Rain, The Parish, No Mercy, Death Toll, Dead Air, Blood Harvest, Cold Stream). The campaign being played is removed from the queue on map start. An admin can add campaigns to the queue or clear it with a menu (*"Queue the next campaigns (in queue: {n})"* / *"Clear list"*); each change is announced (*"The next campaigns are: …"*).

**Objective** — Avoid playing out a meaningless final map when the result is already settled, and cleanly rotate the server to a fresh campaign.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_early_victory_enabled` | `1` | Enable / disable the surrender vote opened by the server |
| `l4d2_early_victory_chapter` | `4` | Chapter (map index) that triggers the check |
| `l4d2_early_victory_min_diff` | `15` | Minimum score difference required to start the vote |
| `l4d2_early_victory_vote_duration` | `15` | Duration of surrender votes, in seconds |
| `l4d2_early_victory_slay_delay` | `5.0` | Seconds after the announcement before slaying everyone |
| `l4d2_early_victory_change_delay` | `3.0` | Seconds after slaying before changing campaign |
| `l4d2_surrender_enabled` | `1` | Enable surrender votes started by players |
| `l4d2_surrender_cooldown` | `60.0` | Per-team cooldown after rejected or cancelled attempts |
| `l4d2_surrender_points` | `250` | Points above the higher score awarded to the opponent when a player asked for the surrender |
| `l4d2_surrender_forcestart_delay` | `8.0` | Seconds after round two starts before forcestart; minimum 6 for PlayStats initialization |
| `l4d2_surrender_second_slay_delay` | `3.0` | Seconds live before slaying the automatic second round; minimum 1 |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `l4d2_early_victory_queue "<Campaign>"` | server (cfg) | Append one official campaign to the rotation queue (one per line); unknown names are logged as errors |
| `l4d2_early_victory_queue_lock` | server (cfg) | Lock the queue; later `l4d2_early_victory_queue` calls are ignored |
| `sm_setnextcampaign` | `ADMFLAG_CHANGEMAP` | Menu to add campaigns to the queue or clear it |
| `sm_early_victory_debug` | `ADMFLAG_ROOT` | Print internal scores/bonus breakdown for debugging |
| `sm_surrender`, `sm_render` | team players | Vote for your own team to surrender and lose the match |

**How to configure** — Set the ConVars via `confogl_addcvar` in `shared_cvars.cfg`, then build the campaign rotation right after with raw `l4d2_early_victory_queue` lines, ending with `l4d2_early_victory_queue_lock`. Example (abridged from [`zonemod/shared_cvars.cfg`](../../cfg/cfgogl/zonemod/shared_cvars.cfg)):

```
confogl_addcvar l4d2_early_victory_chapter 4
confogl_addcvar l4d2_early_victory_min_diff 15
l4d2_early_victory_queue "The Parish"
l4d2_early_victory_queue "Hard Rain"
l4d2_early_victory_queue "Death Toll"
l4d2_early_victory_queue_lock
```

---

## l4d2_afk_to_spec

**Source:** [`scripting/l4d2_afk_to_spec.sp`](../../addons/sourcemod/scripting/l4d2_afk_to_spec.sp) · **Version:** 1.3.1

**What it does** — During ready-up, watches for players who are AFK (no mouse movement, key press or chat message). When both teams are full and at least one spectator is waiting to play, a player who has been AFK longer than the timeout is moved to spectator to free their slot, and everyone sees *"{player} was moved to spectators after being AFK for {n} seconds."* The timeout depends on the game: `new_game_timeout` while the score is 0–0, `ongoing_game_timeout` after the game has started. It only acts during ready-up, so a live round is never disrupted. During a championship game (when `l4d2_championship_access` of L4D2 PlayStats Hub sets `l4d2_championship_game` to `1`) it moves nobody, since the spectators are not waiting for a slot. Since 1.2.0 the broadcast account of the server (the one `l4d2_broadcast_accounts` of L4D2 PlayStats Hub reads from the site) does not count as a spectator waiting to play; without that plugin nothing changes.

Since 1.3.0 it also handles who left the game open and went away before a new game. On the first map of a new game, a player on a team who gives no sign since entering it is warned after `absent_warning` and moved after `absent_timeout`, under the same conditions: both teams full and someone waiting. A player who gave no sign for `away_before_map` before the map changed starts the next game among the spectators, without taking a slot. Until `absent_mix_wait`, a mix cannot start without a player who has just entered and gave no sign yet. Anyone moved comes back by giving any sign, and the next player of `l4d2_shared_queue` takes the slot (`l4d2_shared_queue_fill_afk_slot`). Other plugins can ask who is away and learn who was moved, with `include/l4d2_afk_to_spec.inc`.

**Objective** — Stop AFK players from holding a slot while active players wait, without interfering with an ongoing round.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_afk_to_spec_new_game_timeout` | `180` | Seconds a player may stay AFK during ready-up while the score is 0–0 |
| `l4d2_afk_to_spec_ongoing_game_timeout` | `360` | Seconds a player may stay AFK during ready-up after the game has started |
| `l4d2_afk_to_spec_absent_timeout` | `60` | Seconds a player on a team may stay without any sign since entering the first map of a new game; `0` leaves only the new game timeout |
| `l4d2_afk_to_spec_absent_warning` | `30` | Seconds without any sign after which that player is warned; `0` turns the warning off |
| `l4d2_afk_to_spec_absent_mix_wait` | `120` | Seconds since that player entered during which a mix cannot start without them; `0` never waits |
| `l4d2_afk_to_spec_away_before_map` | `600` | Seconds without any sign before the map changes for a player to start the next one as away; `0` turns it off |

**Commands** — None.

**How to configure** — Set the ConVars in `shared_cvars.cfg`.

---

## l4d2_spec_chat

**Source:** [`scripting/l4d2_spec_chat.sp`](../../addons/sourcemod/scripting/l4d2_spec_chat.sp) · **Version:** 1.0.0

**What it does** — While the game is live, a message a spectator sends to the public chat goes to the team chat instead, so only the spectators read it. The public chat of the spectators opens during the ready-up and during a pause. The first time in each round, the spectator reads why. Commands such as `!slot` are left alone, since `bequiet` already hides them from everyone, and an administrator can still speak to everyone with `@message` (`sm_say`). Players in the teams are never affected. Without `readyup.smx` loaded, nothing is changed.

**Objective** — Stop spectators from passing information to the players, or distracting them, during the game.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_spec_chat_mode` | `1` | `0` = never; `1` = only during a championship game (when `l4d2_championship_access` of L4D2 PlayStats Hub sets `l4d2_championship_game` to `1`); `2` = in every game |

**Commands** — None.

**How to configure** — Set the mode in `shared_cvars.cfg`. Load it before `l4d2_gameinfo_sync.smx`, so the site does not record the message twice.

---

## l4d2_block_spec_during_tank

**Source:** [`scripting/l4d2_block_spec_during_tank.sp`](../../addons/sourcemod/scripting/l4d2_block_spec_during_tank.sp) · **Version:** 1.1.0

**What it does** — Blocks the team changes (`jointeam`, `sm_spectate`/`sm_spec`/`sm_s`) that get in the way of a tank:

- **Survivors** — while the tank is alive. A blocked player is told *"Tank is alive, use !pause to change team."*
- **The player selected to be the tank** — from 10% of the map before the tank spawns until it dies. The selection comes from `l4d_tank_control_eq`. The command is silently ignored.
- **The player controlling the tank** — while the tank is alive. The command is silently ignored.

The other infected can change team as usual. The restriction is lifted while the game is paused, so legitimate swaps are still possible. `playermanagement` never lets the tank use `sm_spectate`, so during a pause this plugin moves the tank to spectator itself. On maps with a static tank and in finales there is no spawn percentage, so the selected player is only blocked once the tank spawns.

**Objective** — Prevent players from going to spectator to hand the tank to someone else, from dodging the tank, or from abusing spec-swaps mid-tank to reset control/aggro.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_block_spec_during_tank_selected_percent` | `10` | How close to the tank spawn, in percent of the map, the selected player can no longer change team |

**Commands** — Hooks `sm_spectate`, `sm_spec`, `sm_s` and `jointeam` (no new commands registered).

**How to configure** — Load it after `l4d_tank_control_eq.smx`, `l4d_boss_percent.smx` and `pause.smx`. To use another distance, set the ConVar in `shared_cvars.cfg`.

---

## l4d2_no_skip_getup_animation

**Source:** [`scripting/l4d2_no_skip_getup_animation.sp`](../../addons/sourcemod/scripting/l4d2_no_skip_getup_animation.sp) · **Version:** 1.0.0

**What it does** — Blocks the exploit where a player skips their get-up animation (after being pounced, charged, etc.) by quickly going to spectator and back. A survivor who took any damage in the last 5 seconds can't go to spectator: `sm_spectate`/`sm_spec`/`sm_s` and `jointeam` to any team other than the survivors are silently ignored, so the animation always plays out.

**Objective** — Remove a movement/timing exploit and keep get-ups consistent for everyone.

**ConVars** — None.

**Commands** — Hooks `sm_spectate`, `sm_spec`, `sm_s` and `jointeam` (no new commands registered).

**How to configure** — No configuration needed; just load it.

---

## l4d2_admin_spec_lock

**Source:** [`scripting/l4d2_admin_spec_lock.sp`](../../addons/sourcemod/scripting/l4d2_admin_spec_lock.sp) · **Version:** 1.0.0

**What it does** — When an admin moves a player to the spectators with `sm_swapto 1 <player>` (the command of `playermanagement`), that player cannot join a team again for `l4d2_admin_spec_lock_time` seconds: `jointeam` to the survivors or the infected is blocked and the player is told *"An admin moved you to spectators. You can return to a team in {n} seconds."* The lock is set only when the command names the spectators and a single human player who was not a spectator; `sm_swapto force` and a command with several players set none. It does nothing during a mix (`l4d2_mix`), and the locks are cleared when a mix starts, when the map starts and when the player disconnects.

**Objective** — Stop a player an admin has just taken out of a team from joining it again right away.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_admin_spec_lock_enabled` | `0` | Enable (`1`) / disable (`0`) the lock; this server sets it to `1` in `shared_cvars.cfg` |
| `l4d2_admin_spec_lock_time` | `60` | Seconds the player must wait before joining a team again (`0` = no lock) |

**Commands** — Hooks `sm_swapto` and `jointeam` (no new commands registered).

**How to configure** — Loaded server-wide via [`cfg/generalfixes.cfg`](../../cfg/generalfixes.cfg) (`sm plugins load optional/l4d2_admin_spec_lock.smx`), independent of which mod is active; it stays off until a mode sets `l4d2_admin_spec_lock_enabled 1`, as `zonemod` and `neomod` do in `shared_cvars.cfg`. The message is in [`addons/sourcemod/translations/l4d2_admin_spec_lock.phrases.txt`](../../addons/sourcemod/translations/l4d2_admin_spec_lock.phrases.txt) (English, Portuguese and Spanish).

---

## l4d2_alltalk_before_round_start

**Source:** [`scripting/l4d2_alltalk_before_round_start.sp`](../../addons/sourcemod/scripting/l4d2_alltalk_before_round_start.sp) · **Version:** 1.1.0

**What it does** — 10 seconds after a map starts, turns `sv_alltalk` on if the score is still 0–0 (the first map of a game), so both teams can talk to each other during warm-up/ready-up, and off on any other map. Once the live countdown starts (from `readyup`), it turns all-talk off again, restoring competitive voice rules. Each change is announced with *"All talk: ON"* / *"All talk: OFF"*.

**Objective** — Allow friendly cross-team chat before the match starts, then automatically enforce team-only voice when it matters.

**ConVars** — None (drives the game's `sv_alltalk`).

**Commands** — None.

**How to configure** — No configuration needed; just load it.

---

## l4d2_tank_is_comming

**Source:** [`scripting/l4d2_tank_is_comming.sp`](../../addons/sourcemod/scripting/l4d2_tank_is_comming.sp) · **Version:** 1.0.0

**What it does** — Tracks the survivors' flow progress against the tank's stored spawn percentage and, as the team approaches it, prints a countdown to chat: *"Tank in {n}%"* (green **Tank**, light-green percentage). Alerts are shown at 15%, 10% and then every 1% from 5% down to 1%, each one only once. They stop as soon as the tank actually spawns and reset when the round goes live. Nothing is printed during ready-up or pauses.

**Objective** — Give both teams a fair, consistent heads-up that the tank is imminent, instead of relying on people memorizing spawn points.

**ConVars** — None (reads `versus_boss_buffer` and boss-percent data).

**Commands** — None.

**How to configure** — No configuration needed; just load it. Requires the `l4d2_boss_percents` / `readyup` / `pause` includes at compile time (already present in this repo).

---

## l4d2_spec_lister

**Source:** [`scripting/l4d2_spec_lister.sp`](../../addons/sourcemod/scripting/l4d2_spec_lister.sp) · **Version:** 2.0.0

**What it does** — Lets a spectator pick which playing team's voice they hear (default: everyone). `!hear` with no argument opens a menu (*"Who do you want to hear?"*) with options *Survivors + spectators*, *Infected + spectators*, *Spectators only*, and *Everyone*; or pass an argument directly (`!hear survivors|infected|spectators|all`), which confirms with *"You are now hearing: {choice}."* Other spectators are always audible. The choice has no effect while `sv_alltalk` is on. 15 seconds after a map starts (first round only), spectators get a hint about `!hear` when `l4d2_spec_lister_hint` is `1`. Admins get a broadcast toggle (`sm_broadcast`): while on, everyone hears them (*"{admin} is now talking to everyone."* / *"{admin} stopped talking to everyone."*).

**Objective** — Improve spectating and casting by letting viewers isolate one team's comms while still hearing other spectators.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_spec_lister_hint` | `1` | Show spectators a hint about the `!hear` command. `0`:hide, `1`:show |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_hear` | all (spectators) | Choose who you hear as a spectator. No arg opens the menu; optional arg: `survivors` / `infected` / `spectators` / `all` |
| `sm_broadcast` | `ADMFLAG_CHAT` | Toggle broadcast mode — while on, everyone hears you |

**How to configure** — Set `l4d2_spec_lister_hint` in `shared_settings.cfg` (`zonemod` sets it to `0`).

---

## l4d2_forced_names

**Source:** [`scripting/l4d2_forced_names.sp`](../../addons/sourcemod/scripting/l4d2_forced_names.sp) · **Version:** 1.1.0

**What it does** — Binds specific SteamIDs to a fixed display name. A bound player gets the name when they join, and if they rename themselves they're immediately renamed back. Both `STEAM_0` and `STEAM_1` id formats are accepted. With `l4d2_forced_names_hub 1` it also reads the list kept in the PlayStats Hub (**Administration > Forced names**, `GET <playstats_url>/api/forced-names` with `playstats_token`) when the configs run and at the start of each round, and joins it to the file: when both have the same player, the name from the hub wins. If the hub cannot be reached, it keeps the last list it read.

**Objective** — Keep known players under a consistent, recognizable name — useful for stats/ranking integrity and moderation.

**ConVars**

| ConVar | Default | Description |
|---|---|---|
| `l4d2_forced_names_hub` | `0` | `1` also reads the forced names from the PlayStats Hub; this server sets it to `1` in `shared_cvars.cfg`. |

**Commands** — None.

**How to configure** — Edit [`configs/forced_names.cfg`](../../addons/sourcemod/configs/forced_names.cfg), one `"<steamid>" "<name>"` pair per player, in KeyValues format:

```
"ForcedNames"
{
	"STEAM_0:0:90628109" "Altair" // https://steamcommunity.com/profiles/76561198141521946
}
```

The plugin reads this file with the `KeyValues` API (not `exec`), on plugin start and on every config execution — no manual reload needed, and unicode names aren't stripped like they would be through an `exec`'d cfg.

---

The players of this server are kept in the hub; the file only has an example.

## l4d2_campaign_vote

**Source:** [`scripting/l4d2_campaign_vote.sp`](../../addons/sourcemod/scripting/l4d2_campaign_vote.sp) · **Version:** 1.0.1

**What it does** — Lets any player browse every installed campaign — official and custom — and start a map change vote from a menu, without needing admin rights. Typing `!votecampaign` (or `!votecamp`) opens a menu titled *"Choose a campaign to start a map change vote:"* listing all campaigns alphabetically. The list is built by reading the `missions/*.txt` files from inside the mounted VPK addons (via the Valve filesystem), so it always reflects what is actually installed. The 14 official campaigns show their English names (Dead Center, Dark Carnival, …); custom campaigns show the display title from their own VPK. Selecting an entry runs `callvote changemission <Name>` as if the player had typed it, starting the standard change-mission vote. If the campaign list can't be read, the player is told *"Could not read the campaign list."*

**Objective** — Give players a simple, self-service way to propose a campaign change through the game's native vote, covering custom campaigns too.

**ConVars** — None.

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_votecampaign` / `sm_votecamp` | all | Open the campaign menu and start a map change vote for the chosen campaign |
| `sm_listcampaigns` | `ADMFLAG_CHANGEMAP` | Print the raw name and DisplayTitle of every campaign found in the missions folder to console |
| `sm_refreshcampaigns` | `ADMFLAG_CHANGEMAP` | Reload `campaign_vote.cfg` and clear the cached campaign list so it's read again on the next menu open |

**How to configure** — Optionally edit [`configs/campaign_vote.cfg`](../../addons/sourcemod/configs/campaign_vote.cfg) (KeyValues format) to hide campaigns from the menu (`IgnoredCampaigns`) or override a campaign's display title (`CustomTitles`); `<name>` must match the mission's raw `Name` exactly (see `sm_listcampaigns`). The file is read again on every config execution. Player-facing UI text (menu title and messages) is defined in [`addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt`](../../addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt) (English, Portuguese and Spanish). The `changemission` vote itself must be enabled in the server's vote settings for the vote to actually start.

---

## l4d2_vote_kick

**Source:** [`scripting/l4d2_vote_kick.sp`](../../addons/sourcemod/scripting/l4d2_vote_kick.sp) · **Version:** 1.0.0

**What it does** — Takes the place of the vote kick of the game, which never starts. A player calls it from the menu of the game (`Esc` → call a vote → kick) or with `!kickvote`, which lists the players of both teams.

- The vote only starts with both teams complete (`survivor_limit` on each side). Only who is on a team votes, and who calls it already votes Yes.
- It passes when the Yes votes of **each** team are more than `l4d2_vote_kick_percentage` of its players: in a 4v4, 3 survivors and 3 infected. Who does not vote, or leaves during the vote, is not a Yes.
- The player to be kicked votes too and counts in the team, unless `l4d2_vote_kick_count_target` is `0`: then that team needs 2 of 3.
- The kicked player cannot connect for `l4d2_vote_kick_block_minutes`, and leaving during the vote does not avoid it. It is not a ban: it is kept in memory, only on this server, and ends if the server restarts or unloads the config.
- There is no vote kick in a championship game.

The plugin turns `sv_vote_issue_kick_allowed` on, so that the menu of the game offers the vote, and off again when it is unloaded. Every vote and its count goes to the SourceMod log. Other plugins learn who was kicked with `include/l4d2_vote_kick.inc`: `l4d2_abandon` does not count that player as leaving the match.

**Objective** — Let the players remove who is ruining the match without an administrator, and without one team doing it alone.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_vote_kick_percentage` | `50` | The Yes votes of each team must be more than this percentage of its players |
| `l4d2_vote_kick_count_target` | `1` | `1` = the player to be kicked votes and counts in the team; `0` = is left out |
| `l4d2_vote_kick_duration` | `20` | Duration of the vote, in seconds (5 to 60) |
| `l4d2_vote_kick_block_minutes` | `5` | Minutes the kicked player cannot connect (`0` = can come back at once) |
| `l4d2_vote_kick_cooldown` | `180` | Seconds a player waits after calling a vote before calling another |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_kickvote [player]` / `sm_expulsar [player]` | players of the teams | Votes to kick the player; without a name, opens the list |

**How to configure** — All five ConVars in `shared_cvars.cfg`.

---

## l4d2_lerp_advisor

**Source:** [`scripting/l4d2_lerp_advisor.sp`](../../addons/sourcemod/scripting/l4d2_lerp_advisor.sp) · **Version:** 2.0.0

**What it does** — Works alongside `lerpmonitor`: it does **not** change anyone's settings (the server cannot force client CVars), it only *advises*. When a player connects (about 5 seconds after they are authorized and in the server) or joins the survivor/infected team, the plugin checks their lerp and, if it is outside the allowed range, shows a short two-line message — a colored heading (*"Invalid lerp! Paste this in the game console:"*) followed by the exact commands the player should paste into their game console (the command line itself is left uncolored for a clean copy/paste, and is also echoed to their console). Connect-time checks fire even while the player is a spectator, so they're warned before trying to play. The advice is only shown during ready-up (when `readyup` is loaded), and a 3-second cooldown prevents duplicate messages.

The lerp value and the valid range are taken **entirely from `lerpmonitor`** — the current lerp comes from its `LM_GetCurrentLerpTime` native and the bounds from its `sm_min_lerp` / `sm_max_lerp` CVars — so changing the limits there automatically changes when this advisory fires, with nothing to update here. If `lerpmonitor` isn't loaded, the plugin stays silent.

**Objective** — Give players with a bad/default lerp a clear, self-service fix instead of only being moved to spectators by `lerpmonitor`, without duplicating any of its detection logic.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_lerp_advisor_enabled` | `1` | Enable / disable the advisory message |

The suggested commands (`cl_interp 0; cl_interp_ratio 0; rate 100000; cl_cmdrate 100; cl_updaterate 100`) are hardcoded in the plugin, so they are shown to the player intact (a CVar value set through `confogl_addcvar` would be truncated at the first `;`).

**Commands** — None.

**How to configure** — Set `l4d2_lerp_advisor_enabled` in `shared_cvars.cfg`. Requires `lerpmonitor` to be loaded (it provides the lerp value and the `sm_min_lerp` / `sm_max_lerp` range). Player-facing text is defined in [`addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt`](../../addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt) (English, Portuguese and Spanish).

---

## l4d2_fix

**Source:** [`scripting/l4d2_fix.sp`](../../addons/sourcemod/scripting/l4d2_fix.sp) · **Version:** 1.0.4

**What it does** — `!fix` opens a menu for the players themselves to fix, during the game, problems that only an admin could fix before: a survivor's health, a pills, a downed survivor or the Tank's health. The menu has four options:

| Option | What it does |
|---|---|
| Change a survivor's health | Lists the standing survivors with their current total health and, if any, how much of it is temporary (*"Feeh: 57 HP (20 temp)"*) and offers: make it all permanent (permanent + temporary, up to the max health), set the permanent health or set the temporary health. The last two open a submenu with 100, 90, 80, 70, 60 and 50; for temporary health 1 stays permanent and the rest is temporary (100 = 1 + 99). A value that would change nothing is shown disabled. For non-admins the submenu only shows the values that do not lower the health: neither the permanent health nor the total (permanent + temporary) can end up lower, so the voting team cannot take health away from anyone |
| Give pills to a survivor | Lists only the survivors with no pills or adrenaline and gives a `weapon_pain_pills` |
| Revive a downed survivor | Lists the survivors who are incapacitated or hanging from a ledge and revives them with the game's own revive (`L4D_ReviveSurvivor`), which counts as a down (it can leave the player black and white). Survivors pinned by an infected, being picked up by a teammate or falling from a ledge are not listed |
| Restore the Tank's health | Only shown while a Tank is alive. Lists the Tanks with their current and max health and sets the health back to the max (`m_iMaxHealth`) |

The first three options are for survivors only (bots included). When nobody fits an option, it is shown disabled with *"(unavailable now)"*. After the choice, a confirmation menu shows the request (*"!fix: give pills to Feeh?"*).

- **Players** start a Yes/No game vote (F1/F2) that **only the other team sees and votes on**: the infected vote on requests for survivors, and the survivors vote on the Tank health request. A requester who is on the voting team votes Yes automatically. The vote passes with more Yes than No among that team's votes; with no votes it does not pass. Before applying it, the plugin checks again that the request still makes sense (the round is still live and not paused, and the player is still alive, down, without pills and so on). If it does not, it says the situation changed and applies nothing.
- **Admins** (override `sm_fix_admin`, slay flag by default) apply it right away, with no vote, from any team (spectators included) and at any time, ready-up included.

The chat tells everyone, in each player's language, when a request starts, passes, is refused or is applied by an admin, and every action goes to the SourceMod log (`LogAction`). The vote title on screen uses the server language.

A player cannot ask: as a spectator, during the ready-up, with the round over, with the game paused, with another vote in progress or during the server's wait between votes, before their own wait is over (`l4d2_fix_cooldown`), when the benefited team already got `l4d2_fix_round_limit` approved requests this round, and when there is no human player on the voting team. The vote is cancelled if the round or the map ends.

**Objective** — Let players fix, by themselves and with the other team's approval, situations where someone was harmed during the game, without depending on an admin being online, and bring these actions together in a single command for the admins.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_fix_enabled` | `1` | `1` = players ask through a vote; `0` = only admins use `!fix` |
| `l4d2_fix_vote_duration` | `15` | Vote duration, in seconds (5 to 60) |
| `l4d2_fix_cooldown` | `300` | Seconds a player waits after starting a vote before starting another |
| `l4d2_fix_round_limit` | `1` | Requests approved by vote that each team can get per round (`0` = no limit). What an admin applies does not count |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_fix` | all (survivors and infected) | Opens the menu. For whoever has the `sm_fix_admin` override, applies with no vote |

**How to configure** — Set the ConVars in `shared_cvars.cfg`. To change who applies without a vote, set the `sm_fix_admin` override in `admin_overrides.cfg`. Requires `left4dhooks` and the `builtinvotes` extension; uses `readyup` and `pause` when they are loaded. The texts are in [`addons/sourcemod/translations/l4d2_fix.phrases.txt`](../../addons/sourcemod/translations/l4d2_fix.phrases.txt) (English, Portuguese and Spanish).

---

# Statistics plugins (l4d2-playstats-hub)

The plugins of L4D2 PlayStats Hub, with their translations and `configs/weapon_skins.cfg`, are not kept in this repository. They are maintained in [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub), together with the site they talk to, l4d2.com.br; the list of them is in [The plugins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/README.md#the-plugins) of the hub's guide. `l4d2_playstats`, the Competitive Rework plugin that writes the statistics files, stays here. Since version 1.1.5 it writes them to `addons/sourcemod/logs/<id>/` when `l4d2_server_id` has a valid value (letters, digits, `-` and `_`), creating the folder (since 1.1.6 an error is logged, once per folder, when it cannot be created), and to `logs/` otherwise, so the files of each game server on the machine stay apart; `l4d2_playstats_sync` reads the same folder. Since 1.1.7 it has room for 200 maps in a row without the server getting empty, instead of 48: past the limit it stops writing the files.

- **Deploy** — on every deploy, the pipeline of this repository ([`azure-pipelines.yml`](../../azure-pipelines.yml)) downloads `l4d2-playstats-hub-plugins.zip` from the [latest hub release](https://github.com/altair-sossai/l4d2-playstats-hub/releases/latest) and copies its `addons` folder over the server. `l4d2_gameinfo_sync`, `l4d2_weapon_skins`, `l4d2_bans` and `l4d2_admins` go to `plugins/` (auto-load); the others go to `plugins/optional/`. The same pipeline takes `l4d2_stream_camera` and `l4d2_stream_hud`, the camera and the HUD of the broadcasts, from the `main` branch of [L4D2 Match Stream](https://github.com/altair-sossai/l4d2-match-stream), into `plugins/`. Besides the commits of this repository, the deploy runs by itself on every release of the hub and on every change of those plugins on the `main` of L4D2 Match Stream. `l4d2-anti-cheat`, the plugin of the anti-cheat, does not come with this deploy: its own repository puts it in `plugins/`, and here it is only loaded and configured.
- **Loading** — `cfg/cfgogl/<mod>/shared_plugins.cfg` loads them, as before.
- **Settings kept here** — the per-mode ConVars in `shared_cvars.cfg` (`ranking_show_motd_panel`, `patent_icon_*`, `gameinfo_*`, `weapon_skins_*`).
- **Site address** — `cfg/server.cfg` sets `playstats_url "https://l4d2.com.br"` (the address the plugins call), `playstats_public_url "https://l4d2.com.br"` (the address players read in chat) and `l4d2_web_url` (read by the anti-cheat plugin). The ZoneMod and NeoMod `shared_cvars.cfg` set `playstats_ingame_url "http://unsafe.l4d2.com.br"` (the same site through plain HTTP, for the in-game browser), since that ConVar only exists once the match mode loads `l4d2_ranking.smx`.
- **Secrets** — not in the repository. The pipeline writes one `cfg/server_secrets_<publicId>.cfg` per token of `PLAYSTATS_TOKENS`, and `cfg/<publicId>.cfg` runs it. The anti-cheat API also accepts the game server by its `playstats_token`, so there is no separate anti-cheat key. To rotate a token, generate a new key for the server in the hub, change `PLAYSTATS_TOKENS` and deploy again. See [Running several game servers](../maintenance/game-servers.md).
- **Removed** — the old ConVars `playstats_access_token` and `ranking_url`, and `playstats_url` pointing to the old PlayStats API.

What each plugin does, its ConVars and commands: [Connecting a game server](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/game-server.md) and the [plugins folder](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/README.md) of the hub. For players and admins: [skin shop](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/skin-shop.md), [live server](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/live-server.md), [patents](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/patents.md) and [in-game pages](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/in-game-pages.md).

---

# Adapted plugins (third-party)

## l4d2_mix (adapted)

> **Not original work.** This plugin was created by **Luckylock (LuckyServ)** — original repository: <https://github.com/LuckyServ/>. The copy in this repo has been **modified with fixes and adjustments for this server** (integration with the queue, translated/localized messages, and behavior tweaks). All credit for the original plugin goes to its author.

**Source (this server's version):** [`scripting/l4d2_mix.sp`](../../addons/sourcemod/scripting/l4d2_mix.sp) · **Version:** 5.3.0

**What it does** — Runs a "mix": players vote to start, everyone is moved to spectators, captains are chosen by vote, and the captains pick their teams through in-game menus. Messages players see (prefixed with *"Mix Manager:"*):

- A mix can only be started during the ready-up of a new game (score 0–0), with both teams full (*"Both teams must be full to start a mix."*).
- Anyone on a team can call `!mix` to vote to start. Progress is shown as votes come in (*"{player} has voted to start a mix. (votes needed: {n})"*), and it begins once enough votes are reached (*"Started by vote."*) or when an admin starts it (*"Started by admin {name}."*). After each completed mix, the next one in the same ready-up needs `l4d2_mix_additional_players_after_mix` more votes.
- `!mix <captain1> <captain2>` proposes two captains (players on the teams, by name or start of the name) and starts a yes/no vote among the players on the teams (*"{player} proposed {a} and {b} as captains."*); it passes with more than half of them voting Yes (*"Captains approved!"*). An admin using it starts the mix with those captains right away.
- Guards against invalid states: *"Mix has already started."*, *"A mix cannot be started during a live round."*, *"You cannot start a mix as a spectator."*, *"Mix is not available in 1v1 matches."*
- During picking, players can't self-assign: *"You cannot join a team without being picked."*
- `!rmix` starts a mix from the community ranking instead of captains, with the same checks and the same votes needed as `!mix` (*"{player} wants to start a mix from the community ranking. Type !rmix to vote (votes needed: {n})."*). Once enough players vote, the chat says *"Starting the mix from the community ranking..."* and the plugin asks the site (`POST <playstats_url>/api/community/mix`, with `playstats_token`) for two balanced teams. Everyone goes to spectators, each player is moved to their team, and the chat shows one line per team (*"Survivors: a | b | c | d"* and *"Infected: e | f | g | h"*), with the names in the color of the team. A long name is cut after 12 characters (9 when the teams have 5 or more players), without "..", and shorter still if needed so the line fits in the chat. If any player is not in the community ranking yet, the chat names them and the mix does not start; if the site cannot be reached, it suggests `!mix`. Starting it raises the votes needed for the next mix, as `!mix` does. Needs [REST in Pawn](https://github.com/ErikMinekus/sm-ripext) and the community ranking module on the site.
- Each captain has `l4d2_mix_pick_time` seconds for each pick, shown in the title of the menu. When the time runs out, one of the available players is drawn and the chat says so (*"{captain} did not pick in time: {player} was drawn."*).
- If a player from the teams leaves while the teams are being picked, the mix is cancelled and it counts as abandoning it right away.
- After the teams are picked and until the game goes live, a player who leaves has `l4d2_mix_abandon_return_time` seconds to come back (*"{player} left: {n} s to come back."*). Only the first player who does not come back counts in each mix. It ends when the game goes live, the map changes or another mix starts, but a player who left before that still has to come back in time. `l4d2_mix_abandon_until_live 0` turns this off.
- The first time, the player is warned. Abandoning again within `l4d2_mix_abandon_warning_time` minutes, even with games played in between, gets them banned for `l4d2_mix_abandon_ban_time` minutes. Each server keeps its own warnings, and they are lost when it empties or the plugin is loaded again.
- A player kicked from the server does not count as abandoning the mix, unless `l4d2_mix_abandon_count_kicks` is `1`.
- `sm_kickspecs` is blocked during a mix and for `l4d2_mix_kickspecs_block_time` seconds after it ends.
- An admin can stop it with `!stopmix` (*"Stopped by admin {name}."*); calling it when nothing is running returns *"No mix is currently in progress."*

**Objective** — Provide fair, captain-based team selection for pug/mix games, driven by the players themselves with admin override.

**ConVars**

| ConVar | Default | Description |
|--------|---------|-------------|
| `l4d2_mix_start_votes` | `2` | Number of votes required to start a mix (1–8) |
| `l4d2_mix_additional_players_after_mix` | `2` | Extra players required to vote after each mix starts before the game goes live (`0` disables) |
| `l4d2_mix_pick_time` | `60` | Seconds a captain has for each pick; after them one of the available players is drawn (`0` = no limit) |
| `l4d2_mix_kickspecs_block_time` | `40` | Seconds after a mix ends during which `sm_kickspecs` stays blocked (`0` disables) |
| `l4d2_mix_abandon_ban_time` | `30` | Minutes a player is banned when they abandon a mix for the second time (`0` disables the ban) |
| `l4d2_mix_abandon_warning_time` | `360` | Minutes the warning of the first abandoned mix stays valid |
| `l4d2_mix_abandon_until_live` | `1` | Whether leaving after the teams are picked and before the game goes live counts as abandoning the mix (`0` = only while the teams are being picked) |
| `l4d2_mix_abandon_return_time` | `120` | Seconds a player who left after the teams were picked has to come back before it counts (`0` = counts right away) |
| `l4d2_mix_abandon_count_kicks` | `0` | Whether a player kicked from the server counts as abandoning the mix |
| `l4d2_mix_captain_vote_duration` | `20` | Seconds the captain proposal vote (`!mix <captain1> <captain2>`) stays open |

**Commands**

| Command | Access | Description |
|---------|--------|-------------|
| `sm_mix` | all | Vote to start a mix; an admin with `ADMFLAG_CHANGEMAP` starts it right away |
| `sm_mix <captain1> <captain2>` | all | Propose two captains and start a vote among the players on the teams; an admin starts the mix with them right away |
| `sm_mix <captain>` | `ADMFLAG_CHANGEMAP` | Start the mix with that player as the first captain; the second captain is voted as usual |
| `sm_rmix` | all | Vote to start a mix with the teams split by the community ranking; an admin with `ADMFLAG_CHANGEMAP` starts it right away |
| `sm_stopmix` | `ADMFLAG_CHANGEMAP` | Stop the current mix |

**How to configure** — Set the ConVars in `shared_cvars.cfg`, e.g. `confogl_addcvar l4d2_mix_start_votes 2`. To change who starts a mix without a vote, set the `sm_mix_admin` override in `admin_overrides.cfg` (change map flag by default).

---

## annoyance_exploit_fixes (adapted)

> **Not original work.** This plugin was created by **Sir** as part of [SirPlease/L4D2-Competitive-Rework](https://github.com/SirPlease/L4D2-Competitive-Rework). The copy in this repo has been **modified with a fix for this server** (blocking `bugpause`, see below). All credit for the original plugin goes to its author.

**Source (this server's version):** [`scripting/annoyance_exploit_fixes.sp`](../../addons/sourcemod/scripting/annoyance_exploit_fixes.sp) · **Version:** 0.2.1

**What it does** — A compilation of small fixes for annoying/exploitable client behavior. Originally: blocks a vote while a new vote isn't allowed yet (*"A vote can't be called right now, try again in {n}s!"*), blocks kickvotes not aimed at a teammate, blocks self-kick, and (for CEDAPug games) blocks return-to-lobby/change-mission votes mid-match. This server's copy additionally blocks the client's native `bugpause` command outright, every time, for every client. `bugpause` fires when a player opens L4D2's built-in "Report a Bug" window — a legacy feature Valve no longer reads reports from — and the engine broadcasts a chat notification with no rate limit built in, so a player can bind a key to it and flood everyone's chat ([Valve issue #2765](https://github.com/ValveSoftware/Source-1-Games/issues/2765)). Since the feature serves no real purpose anymore, the block is unconditional.

**Objective** — Close off small client-side ways to grief or annoy other players, including `bugpause` chat-flooding.

**ConVars** — None.

**Commands** — Hooks `callvote` and `bugpause` (no new commands registered).

**How to configure** — No configuration needed; loaded server-wide via [`cfg/generalfixes.cfg`](../../cfg/generalfixes.cfg) (`sm plugins load fixes/annoyance_exploit_fixes.smx`), independent of which mod is active.
