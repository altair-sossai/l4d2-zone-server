# Varios servidores de juego

🌐 [English](game-servers.md) | [Português](game-servers.pt.md) | **Español**

La máquina puede ejecutar más de un servidor de juego al mismo tiempo, cada uno en su puerto. Todos usan la misma instalación del juego (`/home/steam/l4d2`) y la misma carpeta `addons/sourcemod`, así que cada plugin, config y actualización llega a todos a la vez.

## ID del servidor

Cada servidor de juego se identifica por su **`PublicId` en L4D2 PlayStats Hub**: el ID en texto del servidor en el hub, que nunca cambia y es el prefijo de su token (`<publicId>:<clave>`).

| Puerto | PublicId | Nombre |
|--------|----------|--------|
| `27015` | `l4d2-com-br-competitive` | l4d2.com.br \| Competitive |
| `27016` | `l4d2-com-br-competitive-2` | l4d2.com.br \| Competitive #2 |

El ID llega a los plugins por la ConVar `l4d2_server_id`, definida en la config de cada servidor.

## Lo que cada servidor tiene de propio

| Elemento | Dónde |
|----------|-------|
| Config | `cfg/<publicId>.cfg`, pasado al juego con `+servercfgfile`. Ejecuta `server.cfg` (común) y luego define `hostname`, `sv_search_key`, `l4d2_server_id` y ejecuta `server_secrets_<publicId>.cfg` |
| Secretos | `cfg/server_secrets_<publicId>.cfg` (`rcon_password` y `playstats_token`), escrito por el pipeline de deploy, permiso `600` |
| Archivos de estadísticas | `addons/sourcemod/logs/<publicId>/`, escritos por `l4d2_playstats` y enviados por `l4d2_playstats_sync` |
| Cola de jugadores | `addons/sourcemod/data/l4d2_queue_<publicId>.txt`, mantenida por `l4d2_queue` |
| Puerto | la línea del servidor en [`bash/servers.conf`](../../bash/servers.conf) |

Todo lo demás (`cfg/server.cfg`, las configs de partida, los plugins y los bans, que viven en el hub) es común. El deploy mantiene vacío `cfg/banned_user.cfg` (el archivo vacío del repositorio lo sobrescribe): los bans los aplica `l4d2_bans` a través del hub, no `banid`/`writeid`.

## `bash/servers.conf`

Lista los servidores que [`start-all.sh`](../../bash/start-all.sh) inicia y [`stop-all.sh`](../../bash/stop-all.sh) detiene, uno por línea, con el formato `<puerto> <publicId> <mapa>`. Las líneas que empiezan con `#` y las líneas vacías se ignoran. Los dos servidores están activos:

```
27015 l4d2-com-br-competitive c2m1_highway
27016 l4d2-com-br-competitive-2 c2m1_highway
```

- [`bootstrap.sh`](../../bash/bootstrap.sh) (lo ejecuta el crontab al arrancar) ejecuta `permissions.sh` y `audit.sh`, aplica el firewall y ejecuta `start-all.sh`.
- [`update.sh`](../../bash/update.sh) ejecuta `stop-all.sh`, actualiza el juego y ejecuta `start-all.sh`. No ejecuta `bootstrap.sh`, así que nunca toca el firewall (`iptables.sh`): el pipeline de actualización lo ejecuta por SSH, y el firewall solo se aplica al arrancar.
- El pipeline de actualización ([`devops/l4d2-update.yml`](../../devops/l4d2-update.yml)) comprueba que todos los puertos de `servers.conf` estén escuchando después de la actualización.
- [`start.sh`](../../bash/start.sh) `<puerto> <mapa> <publicId>` inicia un solo servidor, con `+servercfgfile <publicId>.cfg`; se niega a iniciar cuando el puerto, el mapa o el publicId no son válidos (dígitos; letras, dígitos y `_`; letras minúsculas, dígitos y `-`) o cuando `cfg/<publicId>.cfg` o `cfg/server_secrets_<publicId>.cfg` no existe. `start-all.sh` comprueba lo mismo y omite las líneas con puerto o publicId repetidos. [`stop.sh`](../../bash/stop.sh) `<puerto>` detiene un solo servidor.

> No ejecutes `bootstrap.sh` ni `iptables.sh` a mano por SSH: reconstruyen el firewall y pueden dejarte sin acceso a la máquina. Para reiniciar un servidor de juego, usa `stop.sh <puerto>` y `start.sh <puerto> <mapa> <publicId>`, con el servidor vacío.

El firewall ([`iptables.sh`](../../bash/iptables.sh)) ya permite los puertos `27015:27016`. Un tercer servidor necesitaría un rango mayor ahí, aplicado en el próximo arranque.

## Usuario del juego

Los servidores de juego no se ejecutan como root. [`start.sh`](../../bash/start.sh) inicia `srcds_run` mediante `setpriv` con el usuario `l4d2`, sin capabilities, sin `sudo` y con `no_new_privs`, así que un fallo en el motor del juego no puede tomar la máquina. `screen` y `nice -n -20` siguen con root, así que `stop.sh` y el pipeline de actualización funcionan como antes.

### Carpeta del juego de solo lectura

[`permissions.sh`](../../bash/permissions.sh) crea el usuario (usuario de sistema, sin login, con home `/home/l4d2`) y deja toda la carpeta del juego `/home/steam/l4d2` con root y de solo lectura para el juego: binarios, plugins, extensiones, gamedata, configs y los scripts de `bash/`. Un código ejecutado dentro del juego no puede cambiar un plugin para seguir activo después de un reinicio ni dejar una biblioteca junto a los binarios. El juego solo escribe en:

| Ruta | Qué |
|------|-----|
| `left4dead2/logs/`, `left4dead2/addons/sourcemod/logs/` | Logs del juego y de SourceMod, y los archivos de estadísticas |
| `left4dead2/addons/sourcemod/data/` | Cola, admins, cachés del anti-cheat y de las skins, base de datos de clientprefs |
| `left4dead2/downloads/` | Archivos subidos por los jugadores (apagado desde `sv_allowupload 0`) |
| `steam_appid.txt`, `left4dead2/addonlist.txt`, `left4dead2/stats.txt`, `left4dead2/modelsounds.cache` | Archivos que el juego reescribe al arrancar |

Los `cfg/server_secrets_<publicId>.cfg` quedan con root, grupo `l4d2` y permiso `640`, así que el juego los lee y nadie más. `security_webhook.txt` queda con root y `600`.

Lo ejecutan `start.sh` antes de cada inicio, `bootstrap.sh` al arrancar, el deploy después de extraer los archivos y el pipeline de sincronización de mapas después de los mapas. Solo cambia lo que todavía no está bien, así que tarda una fracción de segundo. Un plugin que necesite escribir en otro lugar (por ejemplo, el primer `cfg/sourcemod/<plugin>.cfg` de `AutoExecConfig`) no puede: sube ese archivo al repositorio o agrega la carpeta a `writable_dirs` en `permissions.sh`. La actualización automática de SourceMod está apagada (`DisableAutoUpdate` en `core.cfg`): el gamedata viene solo del repositorio.

### Tráfico de salida

El firewall limita lo que el usuario `l4d2` puede abrir hacia internet, por IPv4 e IPv6 (chain `GAME_OUTPUT` de `iptables` y de `ip6tables`): respuestas a conexiones, UDP desde los puertos del juego, DNS, TCP `80`, `443` y `27000:27100` (Steam), UDP `27000:27100` y, solo por IPv4, cualquier puerto de `TRUSTED_HOSTS` (la máquina de PlayStats y del anti-cheat). Todo lo demás se rechaza y se registra como `OUT-DROP`:

```bash
sudo grep "OUT-DROP" /var/log/l4d2-firewall.log
```

Un plugin que necesite otro puerto u otro host va en `GAME_OUTPUT_TCP_PORTS`, `GAME_OUTPUT_UDP_PORTS` o `TRUSTED_HOSTS` de `iptables.sh`, aplicado en el próximo arranque. Root y los demás usuarios no tienen límite.

Los servidores de juego solo escuchan en IPv4, así que IPv6 solo acepta SSH (con el mismo límite de conexiones nuevas que IPv4), ICMPv6 (que IPv6 necesita para funcionar) y respuestas; todo lo demás se descarta.

### Alerta de programas inesperados

[`audit.sh`](../../bash/audit.sh) (lo ejecutan el arranque y el deploy) instala `auditd` cuando falta y registra todo programa que ejecuta el usuario `l4d2` (clave `l4d2_exec`). Cada 5 minutos [`exec-check.sh`](../../bash/exec-check.sh) (`/etc/cron.d/l4d2-exec-check`) lee los registros nuevos y los compara con lo que el juego ejecuta normalmente: `srcds_run` (`dash`), `srcds_linux`, `dirname`, `id`, `date`, `sleep`, `cat` y `rm`. Cualquier otro es una señal fuerte de exploit y va a `/var/log/l4d2-security.log`, al log del sistema (`l4d2-security`) y, cuando existe la variable secreta `SECURITY_WEBHOOK_URL`, a ese webhook de Discord:

```bash
sudo cat /var/log/l4d2-security.log
sudo ausearch --input-logs -k l4d2_exec --format text | tail
```

## Variable secreta `PLAYSTATS_TOKENS`

El pipeline de deploy ([`azure-pipelines.yml`](../../azure-pipelines.yml)) lee dos variables secretas y una tercera opcional:

| Variable | Contenido |
|----------|-----------|
| `PLAYSTATS_TOKENS` | Los tokens del hub de todos los servidores, separados por espacios o saltos de línea: `<publicId>:<clave> <publicId>:<clave>` |
| `RCON_PASSWORD` | La contraseña de RCON, la misma para todos los servidores |
| `SECURITY_WEBHOOK_URL` | Opcional: un webhook de Discord (`https://...`) para la [alerta de programas inesperados](#alerta-de-programas-inesperados). El deploy lo escribe en `bash/security_webhook.txt` (root, `600`) y borra el archivo cuando la variable deja de existir |

Para cada token, el pipeline escribe `cfg/server_secrets_<publicId>.cfg` con `rcon_password` y `playstats_token`. Falla cuando la lista está vacía, cuando un token no empieza con un ID válido (letras minúsculas, dígitos y guiones seguidos de `:`), cuando dos tokens tienen el mismo ID, cuando un servidor listado en `bash/servers.conf` no tiene token o cuando `RCON_PASSWORD` tiene `"`. La carpeta de subida en la máquina (`/home/devops/<build>`) tiene permiso `700`, así que un deploy fallido nunca deja `cfg.tar.gz` legible para otros usuarios. En la máquina, el deploy aplica el permiso `600` a esos archivos, se los entrega al [usuario del juego](#usuario-del-juego) y borra los antiguos `cfg/server_secrets.cfg` y `cfg/playstats_token.cfg`.

La API del anti-cheat acepta cada servidor de juego por su `playstats_token`, así que no hay otra clave que guardar. Para rotar un token, genera una clave nueva para el servidor en el hub, cambia `PLAYSTATS_TOKENS` y haz el deploy de nuevo.

## Dejar el servidor único

El servidor que esté corriendo cuando se publique este formato se inició con `+servercfgfile server.cfg`. Mantiene la configuración en memoria, pero cada vez que se reinicia solo (`linux_auto_restart` lo reinicia cuando sale el último jugador) vuelve con la misma línea de comandos y ejecuta solo el `server.cfg` nuevo: sin `hostname`, sin `playstats_token` y sin `rcon_password`, hasta que se inicie de nuevo con el `start.sh` nuevo. Por eso, publica y reinicia en la misma ventana, con el servidor vacío:

1. Antes: la release del hub con `l4d2_playstats_sync` 2.0.3 o más nuevo, y la API y el plugin 1.7.0 del anti-cheat publicados juntos.
2. Crea la variable secreta `PLAYSTATS_TOKENS` con el token actual (`l4d2-com-br-competitive:<clave>`). Mantén `RCON_PASSWORD`.
3. Publica (commit y push).
4. En la máquina, con el servidor vacío:
   ```bash
   sudo /home/steam/l4d2/left4dead2/bash/stop.sh 27015
   cd /home/steam/l4d2/left4dead2/addons/sourcemod
   sudo mkdir -p logs/l4d2-com-br-competitive
   sudo mv logs/20??-??-??_*.txt logs/l4d2-com-br-competitive/ 2>/dev/null
   sudo mv data/l4d2_queue.txt data/l4d2_queue_l4d2-com-br-competitive.txt 2>/dev/null
   sudo /home/steam/l4d2/left4dead2/bash/start.sh 27015 c2m1_highway l4d2-com-br-competitive
   ```
   El `mv` de los logs solo toma los archivos de estadísticas, no los `.log` de SourceMod. El plugin del anti-cheat mueve `data/anti_cheat_vote.cfg` al archivo del servidor por sí solo.
5. Comprueba: `hostname`, `l4d2_server_id` y `playstats_token` en la consola, ningún aviso de ID en la página del servidor en el hub, archivos de estadísticas nuevos en `logs/l4d2-com-br-competitive/` y solo `server_secrets_*.cfg` (permiso `600`) en `cfg/`. Después borra `PLAYSTATS_TOKEN` y `ANTI_CHEAT_ACCESS_TOKEN` del pipeline.

## Agregar un servidor

1. Registra el servidor en el hub, con nombre y dirección (`<host>:<puerto>`), y copia su token.
2. Agrega el token a `PLAYSTATS_TOKENS` en el pipeline, separado de los demás por un espacio o un salto de línea. El deploy falla mientras un servidor esté activo en `servers.conf` sin su token.
3. Crea `cfg/<publicId>.cfg` como [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg), con `hostname`, `sv_search_key`, `l4d2_server_id` y `server_secrets_<publicId>.cfg` nuevos.
4. Agrega (o descomenta) la línea del servidor en `bash/servers.conf`. Si el puerto está fuera de `27015:27016`, amplía también el rango en `iptables.sh`.
5. Haz el deploy. El deploy no inicia servidores: inicia el nuevo con `start.sh <puerto> <mapa> <publicId>` (o espera el próximo arranque). Los servidores que ya están en marcha no se tocan.

## Quitar un servidor

1. Detenlo con `stop.sh <puerto>`, con el servidor vacío.
2. Quita (o comenta) su línea en `bash/servers.conf`, su token de `PLAYSTATS_TOKENS` y, si no va a volver, `cfg/<publicId>.cfg`.
3. Haz el deploy. El antiguo `cfg/server_secrets_<publicId>.cfg` queda en la máquina hasta que se borre a mano.
