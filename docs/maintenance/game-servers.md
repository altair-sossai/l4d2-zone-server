# Running several game servers

🌐 **English** | [Português](game-servers.pt.md) | [Español](game-servers.es.md)

The machine can run more than one game server at the same time, each on its own port. They all use the same game installation (`/home/steam/l4d2`) and the same `addons/sourcemod` folder, so every plugin, config and update reaches all of them at once.

## Server id

Each game server is identified by its **`PublicId` in L4D2 PlayStats Hub**: the text id of the server in the hub, which never changes and is the prefix of its token (`<publicId>:<key>`).

| Port | PublicId | Name |
|------|----------|------|
| `27015` | `l4d2-com-br-competitive` | l4d2.com.br \| Competitive |
| `27016` | `l4d2-com-br-competitive-2` | l4d2.com.br \| Competitive #2 |

The id reaches the plugins through the ConVar `l4d2_server_id`, set in the config of each server.

## What each server has of its own

| Item | Where |
|------|-------|
| Config | `cfg/<publicId>.cfg`, passed to the game with `+servercfgfile`. It runs `server.cfg` (shared) and then sets `hostname`, `sv_search_key`, `l4d2_server_id` and runs `server_secrets_<publicId>.cfg` |
| Secrets | `cfg/server_secrets_<publicId>.cfg` (`rcon_password` and `playstats_token`), written by the deploy pipeline, permission `600` |
| Statistics files | `addons/sourcemod/logs/<publicId>/`, written by `l4d2_playstats` and sent by `l4d2_playstats_sync` |
| Player queue | `addons/sourcemod/data/l4d2_queue_<publicId>.txt`, kept by `l4d2_queue` |
| Port | the line of the server in [`bash/servers.conf`](../../bash/servers.conf) |

Everything else (`cfg/server.cfg`, the match configs, the plugins and the bans, which live in the hub) is shared. `cfg/banned_user.cfg` is kept empty by the deploy (the empty file of the repository overwrites it): bans are enforced by `l4d2_bans` through the hub, not by `banid`/`writeid`.

## `bash/servers.conf`

Lists the servers that [`start-all.sh`](../../bash/start-all.sh) starts and [`stop-all.sh`](../../bash/stop-all.sh) stops, one per line, as `<port> <publicId> <map>`. Lines starting with `#` and empty lines are ignored. Both servers are active:

```
27015 l4d2-com-br-competitive c2m1_highway
27016 l4d2-com-br-competitive-2 c2m1_highway
```

- [`bootstrap.sh`](../../bash/bootstrap.sh) (run at boot by the crontab) runs `permissions.sh` and `audit.sh`, applies the firewall and runs `start-all.sh`.
- [`update.sh`](../../bash/update.sh) runs `stop-all.sh`, updates the game and runs `start-all.sh`. It does not run `bootstrap.sh`, so it never touches the firewall (`iptables.sh`): the update pipeline runs it over SSH, and the firewall is applied only at boot.
- The update pipeline ([`devops/l4d2-update.yml`](../../devops/l4d2-update.yml)) checks that every port of `servers.conf` is listening after the update.
- [`start.sh`](../../bash/start.sh) `<port> <map> <publicId>` starts a single server, with `+servercfgfile <publicId>.cfg`; it refuses to start when the port, map or publicId is not valid (digits; letters, digits and `_`; lowercase letters, digits and `-`) or when `cfg/<publicId>.cfg` or `cfg/server_secrets_<publicId>.cfg` does not exist. `start-all.sh` checks the same and skips lines with a repeated port or publicId. [`stop.sh`](../../bash/stop.sh) `<port>` stops a single server.

> Do not run `bootstrap.sh` or `iptables.sh` by hand over SSH: they rebuild the firewall and can lock you out of the machine. To restart a game server, use `stop.sh <port>` and `start.sh <port> <map> <publicId>`, with the server empty.

The firewall ([`iptables.sh`](../../bash/iptables.sh)) already allows the ports `27015:27016`. A third server would need a wider range there, applied on the next boot.

## Game user

The game servers do not run as root. [`start.sh`](../../bash/start.sh) starts `srcds_run` through `setpriv` as the user `l4d2`, with no capabilities, no `sudo` and `no_new_privs`, so a flaw in the game engine cannot take over the machine. `screen` and `nice -n -20` stay with root, so `stop.sh` and the update pipeline work as before.

### Read-only game folder

[`permissions.sh`](../../bash/permissions.sh) creates the user (a system user with no login and home `/home/l4d2`) and leaves the whole game folder `/home/steam/l4d2` with root and read-only for the game: binaries, plugins, extensions, gamedata, configs and the `bash/` scripts. Code run inside the game can neither change a plugin to stay after a restart nor drop a library next to the binaries. The game only writes to:

| Path | What |
|------|------|
| `left4dead2/logs/`, `left4dead2/addons/sourcemod/logs/` | Logs of the game and of SourceMod, and the statistics files |
| `left4dead2/addons/sourcemod/data/` | Queue, admins, anti-cheat and skins caches, clientprefs database |
| `left4dead2/downloads/` | Files uploaded by players (off since `sv_allowupload 0`) |
| `steam_appid.txt`, `left4dead2/addonlist.txt`, `left4dead2/stats.txt`, `left4dead2/modelsounds.cache` | Files the game rewrites when it starts |

`cfg/server_secrets_<publicId>.cfg` stay with root, group `l4d2` and permission `640`, so the game reads them and nobody else does. `security_webhook.txt` stays with root and `600`.

`start.sh` runs it before every start, `bootstrap.sh` at boot, the deploy after extracting the files and the map sync pipeline after the maps. It only changes what is not right yet, so it takes a fraction of a second. A plugin that needs to write somewhere else (for example the first `cfg/sourcemod/<plugin>.cfg` of `AutoExecConfig`) cannot: commit that file to the repository instead, or add the folder to `writable_dirs` in `permissions.sh`. The automatic SourceMod update is off (`DisableAutoUpdate` in `core.cfg`): gamedata comes only from the repository.

### Outgoing traffic

The firewall limits what the user `l4d2` can open towards the internet, over IPv4 and IPv6 (chain `GAME_OUTPUT` of `iptables` and `ip6tables`): answers to connections, UDP from the game ports, DNS, TCP `80`, `443` and `27000:27100` (Steam), UDP `27000:27100` and, over IPv4 only, every port of `TRUSTED_HOSTS` (the PlayStats and anti-cheat machine). Anything else is refused and logged as `OUT-DROP`:

```bash
sudo grep "OUT-DROP" /var/log/l4d2-firewall.log
```

A plugin that needs another port or host goes into `GAME_OUTPUT_TCP_PORTS`, `GAME_OUTPUT_UDP_PORTS` or `TRUSTED_HOSTS` in `iptables.sh`, applied on the next boot. Root and the other users are not limited.

The game servers listen only on IPv4, so IPv6 only accepts SSH (with the same limit of new connections as IPv4), ICMPv6 (which IPv6 needs to work) and answers; the rest is dropped.

### Alert of unexpected programs

[`audit.sh`](../../bash/audit.sh) (run at boot and by the deploy) installs `auditd` when it is missing and records every program the user `l4d2` runs (key `l4d2_exec`). Every 5 minutes [`exec-check.sh`](../../bash/exec-check.sh) (`/etc/cron.d/l4d2-exec-check`) reads the new records and compares them with what the game runs normally: `srcds_run` (`dash`), `srcds_linux`, `dirname`, `id`, `date`, `sleep`, `cat` and `rm`. Anything else is a strong sign of an exploit and goes to `/var/log/l4d2-security.log`, to the system log (`l4d2-security`) and, when the secret variable `SECURITY_WEBHOOK_URL` exists, to that Discord webhook:

```bash
sudo cat /var/log/l4d2-security.log
sudo ausearch --input-logs -k l4d2_exec --format text | tail
```

## Secret variable `PLAYSTATS_TOKENS`

The deploy pipeline ([`azure-pipelines.yml`](../../azure-pipelines.yml)) reads two secret variables and an optional third:

| Variable | Content |
|----------|---------|
| `PLAYSTATS_TOKENS` | The hub tokens of every server, separated by spaces or line breaks: `<publicId>:<key> <publicId>:<key>` |
| `RCON_PASSWORD` | The RCON password, the same for every server |
| `SECURITY_WEBHOOK_URL` | Optional: a Discord webhook (`https://...`) for the [alert of unexpected programs](#alert-of-unexpected-programs). The deploy writes it to `bash/security_webhook.txt` (root, `600`) and deletes the file when the variable is gone |

For each token, the pipeline writes `cfg/server_secrets_<publicId>.cfg` with `rcon_password` and `playstats_token`. It fails when the list is empty, when a token does not start with a valid id (lowercase letters, digits and hyphens followed by `:`), when two tokens have the same id, when a server listed in `bash/servers.conf` has no token or when `RCON_PASSWORD` has a `"`. The upload folder on the machine (`/home/devops/<build>`) has permission `700`, so a failed deploy never leaves `cfg.tar.gz` readable by other users. On the machine, the deploy sets permission `600` on these files, gives them to the [game user](#game-user) and deletes the old `cfg/server_secrets.cfg` and `cfg/playstats_token.cfg`.

The anti-cheat API accepts each game server by its `playstats_token`, so there is no other key to keep. To rotate a token, generate a new key for the server in the hub, change `PLAYSTATS_TOKENS` and deploy again.

## Moving from the single server

The server that is running when this layout is deployed was started with `+servercfgfile server.cfg`. It keeps its settings in memory, but every time it restarts by itself (`linux_auto_restart` restarts it when the last player leaves) it comes back with the same command line and runs only the new `server.cfg`: no `hostname`, no `playstats_token` and no `rcon_password` until it is started again with the new `start.sh`. So deploy and restart in the same window, with the server empty:

1. Before: the hub release with `l4d2_playstats_sync` 2.0.3 or newer, and the anti-cheat API and plugin 1.7.0 published together.
2. Create the secret variable `PLAYSTATS_TOKENS` with the current token (`l4d2-com-br-competitive:<key>`). Keep `RCON_PASSWORD`.
3. Deploy (commit and push).
4. On the machine, with the server empty:
   ```bash
   sudo /home/steam/l4d2/left4dead2/bash/stop.sh 27015
   cd /home/steam/l4d2/left4dead2/addons/sourcemod
   sudo mkdir -p logs/l4d2-com-br-competitive
   sudo mv logs/20??-??-??_*.txt logs/l4d2-com-br-competitive/ 2>/dev/null
   sudo mv data/l4d2_queue.txt data/l4d2_queue_l4d2-com-br-competitive.txt 2>/dev/null
   sudo /home/steam/l4d2/left4dead2/bash/start.sh 27015 c2m1_highway l4d2-com-br-competitive
   ```
   The `mv` of the logs only takes the statistics files, not the `.log` files of SourceMod. The anti-cheat plugin moves `data/anti_cheat_vote.cfg` to the file of the server by itself.
5. Check: the `hostname`, `l4d2_server_id` and `playstats_token` in the console, no server id warning on the server page of the hub, new statistics files in `logs/l4d2-com-br-competitive/`, and only `server_secrets_*.cfg` (permission `600`) in `cfg/`. Then delete `PLAYSTATS_TOKEN` and `ANTI_CHEAT_ACCESS_TOKEN` from the pipeline.

## Adding a server

1. Register the server in the hub, with its name and address (`<host>:<port>`), and copy its token.
2. Add the token to `PLAYSTATS_TOKENS` in the pipeline, separated from the others by a space or a line break. The deploy fails while a server is active in `servers.conf` without its token.
3. Create `cfg/<publicId>.cfg` like [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg), with the new `hostname`, `sv_search_key`, `l4d2_server_id` and `server_secrets_<publicId>.cfg`.
4. Add (or uncomment) the line of the server in `bash/servers.conf`. If the port is outside `27015:27016`, widen the range in `iptables.sh` too.
5. Deploy. The deploy does not start servers: start the new one with `start.sh <port> <map> <publicId>` (or wait for the next boot). The servers already running are not touched.

## Removing a server

1. Stop it with `stop.sh <port>`, with the server empty.
2. Remove (or comment) its line in `bash/servers.conf`, its token from `PLAYSTATS_TOKENS` and, if it is not coming back, `cfg/<publicId>.cfg`.
3. Deploy. The old `cfg/server_secrets_<publicId>.cfg` stays on the machine until it is deleted by hand.
