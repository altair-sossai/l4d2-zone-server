# Plugins Personalizados — l4d2-zone-server

🌐 [English](README.md) | [Português](README.pt.md) | **Español**

Este documento describe los plugins mantenidos en este repositorio:

- **Plugins personalizados** — escritos específicamente para este servidor.
- **Plugins adaptados** — creados por otros autores y modificados aquí (correcciones y ajustes) para adaptarse a este servidor. **No son obra original**; el autor y el repositorio originales se acreditan en cada sección.

Para el resto de plugins de terceros que vienen sin modificaciones con la base [ZoneMod / L4D2 Competitive Rework](https://github.com/SirPlease/L4D2-Competitive-Rework), consulta a sus autores originales.

- **Fuentes:** [`addons/sourcemod/scripting/`](../../addons/sourcemod/scripting/) (`.sp`)
- **Compilados:** [`addons/sourcemod/plugins/optional/`](../../addons/sourcemod/plugins/optional/) (`.smx`) — excepto `annoyance_exploit_fixes`, que está en `plugins/fixes/`
- **Script de compilación:** [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1) — consulta [Compilar los plugins personalizados](../maintenance/compile-custom-plugins.es.md)

---

## Cómo funciona la configuración en este repositorio

La mayoría de estos plugins están en `optional/`, así que no se cargan automáticamente — se cargan de forma explícita y se configuran a través de la capa de configuración de ZoneMod. Estos son los puntos de contacto:

| Archivo | Propósito |
|------|---------|
| `cfg/cfgogl/<mod>/shared_plugins.cfg`  | **Carga** cada plugin (`sm plugins load optional/<name>.smx`) |
| `cfg/cfgogl/<mod>/shared_cvars.cfg`    | **Define ConVars** mediante `confogl_addcvar <cvar> <value>` |
| `cfg/cfgogl/<mod>/shared_settings.cfg` | También define ConVars mediante `confogl_addcvar` (se usa para `l4d2_spec_lister_hint`) |
| `cfg/<publicId>.cfg`                   | Config de un servidor de juego (`+servercfgfile` de su `start.sh`): ejecuta `server.cfg`, luego define `hostname`, `sv_search_key` y `l4d2_server_id` y ejecuta `server_secrets_<publicId>.cfg`. `<publicId>` es el ID del servidor en L4D2 PlayStats Hub, por ejemplo [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg) |
| `cfg/server.cfg`                       | Valores comunes a todos los servidores de juego que deben existir antes de cargar cualquier config de partida (`l4d2_web_url`, `playstats_url`, `playstats_public_url`, y los del anti-cheat `anti_cheat_endpoint` y `anti_cheat_download_url`) |
| `cfg/server_secrets_<publicId>.cfg`    | **Fuera del repositorio.** Lo escribe el pipeline en cada deploy, uno por token de la variable secreta `PLAYSTATS_TOKENS`, con `rcon_password` (de `RCON_PASSWORD`) y `playstats_token`, con permiso `600`; se ejecuta al final de `cfg/<publicId>.cfg` |

`<mod>` es la carpeta de config activa, principalmente [`zonemod`](../../cfg/cfgogl/zonemod/) y [`neomod`](../../cfg/cfgogl/neomod/).

> **Las ConVars marcadas como `PROTECTED`** se crean con `FCVAR_PROTECTED`, así que su valor nunca se muestra a los clientes. Los secretos reales nunca van en los archivos de cfg versionados: el pipeline de deploy los escribe en `cfg/server_secrets_<publicId>.cfg`, para que nunca se filtren en el repositorio público; las demás ConVars protegidas (URLs) se definen en los archivos cfg versionados.

Los mensajes de chat que ven los jugadores están en [`addons/sourcemod/translations/`](../../addons/sourcemod/translations/) (`<name>.phrases.txt`) y se pueden traducir/editar ahí.

---

## Índice

**Plugins personalizados**

| Plugin | Resumen |
|--------|-----------|
| [l4d2_queue](#l4d2_queue) | Cola de jugadores — muestra quién juega después y permite que los jugadores pidan un lugar |
| [l4d2_friendly_fire_control](#l4d2_friendly_fire_control) | Expulsa a los jugadores que superan un límite de fuego amigo |
| [l4d2_early_victory](#l4d2_early_victory) | Salta el último mapa cuando la partida ya está decidida |
| [l4d2_afk_to_spec](#l4d2_afk_to_spec) | Mueve a los jugadores AFK a espectador durante el ready-up |
| [l4d2_spec_chat](#l4d2_spec_chat) | Envía el chat público de los espectadores solo a los espectadores con la partida en curso |
| [l4d2_block_spec_during_tank](#l4d2_block_spec_during_tank) | Impide que los supervivientes cambien de equipo mientras el tank está vivo |
| [l4d2_no_skip_getup_animation](#l4d2_no_skip_getup_animation) | Impide saltarse la animación de levantarse cambiando de equipo |
| [l4d2_alltalk_before_round_start](#l4d2_alltalk_before_round_start) | Activa el all-talk antes de que empiece la primera ronda |
| [l4d2_tank_is_comming](#l4d2_tank_is_comming) | Avisa a todos cuando se acerca el punto de aparición del tank |
| [l4d2_spec_lister](#l4d2_spec_lister) | Permite que los espectadores elijan qué equipo escuchan |
| [l4d2_forced_names](#l4d2_forced_names) | Fija un nombre para SteamIDs específicos |
| [l4d2_campaign_vote](#l4d2_campaign_vote) | Permite que cualquier jugador vote para cambiar a cualquier campaña instalada |
| [l4d2_campaign_rotation](#l4d2_campaign_rotation) | Deja que el equipo ganador vote la siguiente campaña, dejando fuera las últimas completadas |
| [l4d2_lerp_advisor](#l4d2_lerp_advisor) | Indica a los jugadores con un lerp inválido qué comandos de red ejecutar |
| [l4d2_fix](#l4d2_fix) | Deja que los jugadores ajusten la vida de un superviviente, den pills, levanten a un caído o restauren la vida del Tank por votación del equipo contrario |

**Plugins de estadísticas (mantenidos en l4d2-playstats-hub)**

| Plugin | Resumen |
|--------|---------|
| [l4d2_playstats_sync, l4d2_gameinfo_sync, l4d2_ranking, l4d2_show_patent_icon, l4d2_weapon_skins](#plugins-de-estadísticas-l4d2-playstats-hub) | Estadísticas, partida en vivo, ranking, rangos y skins de armas de l4d2.com.br |

**Plugins adaptados (de terceros)**

| Plugin | Autor original | Resumen |
|--------|-----------------|-----------|
| [l4d2_mix](#l4d2_mix-adaptado) | Luckylock (LuckyServ) | Elección de capitanes/equipos (mix) mediante menús en el juego |
| [annoyance_exploit_fixes](#annoyance_exploit_fixes-adaptado) | Sir (SirPlease) | Bloquea el abuso de callvote y el flood de chat mediante `bugpause` |

---

# Plugins personalizados

## l4d2_queue

**Fuente:** [`scripting/l4d2_queue.sp`](../../addons/sourcemod/scripting/l4d2_queue.sp) · **Versión:** 2.0.2

**Qué hace** — Mantiene una cola ordenada de todos los jugadores humanos del servidor, en el orden en que se conectaron, y la usa para decidir quién juega después. La cola se guarda en `addons/sourcemod/data/l4d2_queue_<id>.txt` (`<id>` es el valor de `l4d2_server_id`; `l4d2_queue.txt` cuando está vacío o tiene algún carácter que no sea letra, dígito, `-` o `_`), así que sobrevive a los cambios de mapa y a las recargas del plugin, y cada servidor de juego de la máquina tiene su propia cola. El archivo se lee después de que corren las configs y se vuelve a leer cuando `l4d2_server_id` cambia de valor (el modo de partida carga el plugin antes de que el cfg del servidor lo defina), partiendo solo de la cola y los equipos de ese archivo. Comportamiento que ven los jugadores:

- Cuando empieza un juego nuevo después de uno terminado, la cola se reordena: el equipo ganador pasa al frente y el equipo perdedor pasa al final, detrás de todos los que estaban esperando. Durante unos 60 segundos después de que empieza la ronda, los equipos se organizan automáticamente para que los primeros jugadores de la cola (saltando a quien tenga un lerp inválido) sean los que juegan. Usar `!slot` mientras tanto muestra *"The teams are being arranged automatically, please wait a moment."*
- `!fila` / `!queue` muestra la lista de espera en orden (`Queue:` seguido de `1º`, `2º`…). Los jugadores de los equipos iniciales quedan fuera, los jugadores que están en un equipo aparecen resaltados, y no se muestra nada mientras no haya más jugadores que lugares.
- `!vaga` / `!slot` durante el ready-up de un juego nuevo (marcador 0–0):
  - Si un equipo tiene un lugar libre, el jugador entra en él: *"You have taken a slot in the game."*
  - Si no, toma el lugar del jugador más atrasado en la cola entre los que están jugando detrás de él. Quien lo pidió ve *"You have claimed a slot, {player} was moved to spectators."* y el jugador desplazado recibe *"{player} has claimed your slot because they were ahead of you in the queue."*
  - Si todos los que están jugando están por delante de él: *"Everyone on the teams is ahead of you in the queue."*
  - Un jugador solo puede tomar el lugar del mismo jugador `l4d2_queue_max_claims` veces antes de que el juego empiece: *"You have already claimed a slot from {player} too many times."*
- Durante un juego en curso, solo los jugadores de los equipos iniciales pueden usar `!slot`, para volver a su equipo original en lugar de un sustituto: *"During the game only players from the starting teams can request a slot."* Si el sustituto está controlando el tank, la petición espera: *"{player} is controlling the tank, request your slot again when the tank dies."* `!slot` no hace nada después de que termina la ronda.
- No se puede pedir un lugar mientras hay un mix en curso: *"You can only request a slot at the start of a new game and while no mix is in progress."*
- Un jugador con un lerp inválido (fuera de `sm_min_lerp` / `sm_max_lerp` de `lerpmonitor`) no puede pedir un lugar: *"Your lerp ({n}ms) is invalid. Adjust it between {min}ms and {max}ms before requesting a slot."*
- 30 segundos después de que empieza una ronda, durante el ready-up de un juego nuevo con más jugadores que lugares, cada espectador recibe el recordatorio: *"Check the !queue. If you are ahead of someone playing, use !slot."*
- Un jugador desconectado conserva su lugar durante `l4d2_queue_disconnect_timeout` segundos antes de ser eliminado. Al final de la segunda ronda de un mapa, la cola se muestra a todos después de `l4d2_queue_endmap_delay` segundos (para que primero aparezca el panel de MVP/estadísticas).

**Objetivo** — Hacer que la rotación en un servidor lleno sea justa y transparente, para que nadie pierda su turno y todos puedan ver quién sigue.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_queue_disconnect_timeout` | `300` | Segundos que un jugador desconectado permanece en la cola antes de ser eliminado |
| `l4d2_queue_endmap_delay` | `8.0` | Segundos después del final de la 2.ª ronda del mapa antes de mostrar la cola (espera primero el MVP/estadísticas) |
| `l4d2_queue_max_claims` | `2` | Cuántas veces un jugador puede tomar el lugar del mismo jugador antes de que el juego empiece |
| `l4d2_server_id` | `""` | ID del servidor de juego en L4D2 PlayStats Hub, definido en `cfg/<publicId>.cfg`; da nombre al archivo de la cola |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `sm_fila` / `sm_queue` | todos | Muestra la cola actual |
| `sm_vaga` / `sm_slot` | todos | Pide un lugar disponible |

**Cómo configurar** — Define las ConVars en `shared_cvars.cfg`, por ejemplo `confogl_addcvar l4d2_queue_disconnect_timeout 300`.

---

## l4d2_friendly_fire_control

**Fuente:** [`scripting/l4d2_friendly_fire_control.sp`](../../addons/sourcemod/scripting/l4d2_friendly_fire_control.sp) · **Versión:** 1.0.0

**Qué hace** — Mientras una ronda está en juego, registra el daño de fuego amigo entre supervivientes humanos. Cada jugador tiene un acumulador que sube con el daño que hace a un compañero y baja `decrement` cada `interval` segundos. Cuando el acumulador llega a `limit`, el jugador es expulsado y el juego se pausa (los jugadores reanudan normalmente con `!unpause`, igual que en una pausa por crash); todos ven *"{player} was kicked for friendly fire."* y el jugador expulsado recibe el motivo *"You were kicked for friendly fire."* El daño accidental ocasional se disipa y nunca provoca una expulsión; solo el daño al equipo continuo/repetido lo hace.

El daño se ignora cuando la víctima está incapacitada, colgando o cayendo de un borde, atrapada por un infectado especial, o tiene una vida total (permanente + temporal) igual o inferior a `min_health` (por ejemplo, rematar por piedad a un compañero con poca vida). Los contadores se reinician cuando termina la ronda.

**Objetivo** — Desalentar automáticamente el daño intencional o repetido al propio equipo sin necesitar un admin conectado, perdonando algún disparo perdido.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_friendly_fire_control_enabled` | `1` | Activa (`1`) / desactiva (`0`) el plugin |
| `l4d2_friendly_fire_control_interval` | `1.0` | Intervalo (s) en el que disminuye el daño de FF acumulado |
| `l4d2_friendly_fire_control_decrement` | `1.0` | Cantidad que se resta del acumulador en cada intervalo |
| `l4d2_friendly_fire_control_limit` | `20.0` | Daño de FF acumulado que provoca la expulsión |
| `l4d2_friendly_fire_control_min_health` | `10.0` | El FF se ignora cuando la vida total de la víctima es igual o inferior a este valor |

**Comandos** — Ninguno.

**Cómo configurar** — Las cinco ConVars en `shared_cvars.cfg`. Baja `limit` para un servidor más estricto; sube `decrement` o baja `interval` para perdonar más rápido.

---

## l4d2_early_victory

**Fuente:** [`scripting/l4d2_early_victory.sp`](../../addons/sourcemod/scripting/l4d2_early_victory.sp) · **Versión:** 1.8.0

**Rendición por equipo** — `!surrender` o `!render` abre una votación para los humanos del propio equipo, incluidos los muertos. Los espectadores no pueden iniciar ni votar. Por defecto se permite desde el segundo mapa, en cualquier round, tras 10 segundos live. Los votos Sí deben superar estrictamente el 50% del electorado inicial: hacen falta tres de cuatro. Las abstenciones no aprueban la rendición. Si un elector sale o cambia de equipo se cancela; los intentos rechazados o cancelados tienen una espera de 60 segundos por equipo.

Al aprobar, el resultado queda fijado: el rival recibe `max(marcador A, marcador B) + l4d2_surrender_points` (250 por defecto), conservando los puntos y la identidad del equipo rendido al cambiar de lados. El marcador final se vuelve a aplicar un frame después de cada actualización de marcador del juego, nunca dentro de ella, porque el native que lo escribe llama de nuevo a la misma función interceptada. Se bloquean nuevas votaciones, se anuncia cada paso y todos mueren tras `l4d2_early_victory_slay_delay`. Si era el primer round, se espera al segundo, se protege `l4d2_surrender_forcestart_delay` contra ready o forcestart anticipados, se ejecuta `sm_forcestart`, se espera el evento live y se mata a todos tras `l4d2_surrender_second_slay_delay`. Este flujo requiere ReadyUp manual o por equipo (modos 1 o 3), sin auto-ready; la rendición en el segundo round no tiene esta restricción. Si el forcestart no produce live a tiempo, se reintenta con aviso a los jugadores y diagnóstico en el log; no se cambia de campaña con rounds incompletos. Los infectados humanos se preparan al aprobar, después del live del segundo round y justo antes de los slays, asegurando los spawns requeridos por la API. La campaña cambia solo después del segundo round y de `l4d2_early_victory_change_delay`, con un mínimo efectivo de dos segundos para escribir las estadísticas. Cuando [`l4d2_campaign_rotation`](#l4d2_campaign_rotation) se hace cargo de la siguiente campaña, su menú se abre en cuanto termina el segundo round; el marcador final se sigue aplicando en ese plazo, pero quien cambia el mapa es `l4d2_campaign_rotation`, cuyo `l4d2_campaign_rotation_change_delay` mantiene el mismo mínimo de dos segundos. El sincronizador existente envía los archivos en el próximo round; este plugin no espera confirmación HTTP. La rendición se habilita independientemente de la victoria anticipada. Las reglas son fijas: desde el segundo mapa, cualquier round, 10 segundos live y mayoría estricta del electorado inicial. La duración reutiliza `l4d2_early_victory_vote_duration`.

**Qué hace** — Detecta cuando una campaña versus ya está decidida antes de su último mapa. Durante la segunda ronda del capítulo configurado (por defecto el 4.º mapa, nunca un final), revisa el marcador cada 5 segundos (no mientras haya un tank vivo o un superviviente incapacitado). La partida está decidida cuando el equipo que juega de superviviente va por delante por al menos `min_diff`, o ya no puede quedar a menos de `min_diff` del otro equipo ni con la puntuación máxima que queda en el mapa. Entonces todos reciben *"Game decided ({score} x {score}). Losing team will vote."* y el equipo perdedor recibe una votación corta con el título *"Game decided, keep playing?"*:

- Si al menos la mitad del equipo perdedor vota Sí (los votos no emitidos cuentan como No) → *"Losing team chose to continue."* y la partida sigue con normalidad. Si la votación se cancela → *"Vote cancelled. Match continues."*
- Si no → *"No majority to continue. Ending match."*, suena un sonido de victoria, se anuncia la siguiente campaña (*"Next campaign: {name}"*) con una cuenta regresiva en pantalla (*"Next campaign: {name} - changing map in {n}s"*), todos mueren tras `slay_delay`, y el servidor cambia al primer mapa de la siguiente campaña tras `change_delay` segundos más. Cuando el equipo ganador vota la siguiente campaña (ver abajo), el anuncio y la cuenta regresiva lo dicen, y la votación reemplaza el `change_delay`.
- Durante la segunda ronda de ese capítulo, las votaciones para cambiar de campaña están bloqueadas: *"Map change blocked until the match ends."* Cuando se bloquea la votación de cambio de campaña y la rendición está habilitada para ese mapa y round, el mensaje indica usar `!surrender`. Durante un cierre ya aprobado, pide esperar la próxima campaña.

La siguiente campaña es la primera entrada de la cola que un admin arma con un menú (*"Queue the next campaigns (in queue: {n})"* / *"Clear list"*; cada cambio se anuncia: *"The next campaigns are: …"*). La campaña en juego se quita de la cola al iniciar el mapa. Cuando la cola está vacía y [`l4d2_campaign_rotation`](#l4d2_campaign_rotation) está cargado y activo, quien elige la siguiente campaña es el equipo ganador: el cierre anuncia *"The winning team will choose the next campaign."* en lugar de una campaña, y el cambio de mapa pasa a ese plugin. En la victoria anticipada, la cuenta regresiva en pantalla muestra *"The winning team will choose the next campaign in {n}s"* y el menú se abre en el momento en que todos mueren; en la rendición, se abre en cuanto termina el segundo round. Con campañas en la cola, vale la campaña del admin y no se vota nada. Sin cola y sin la rotación, o cuando la rotación no puede ejecutarse, es una aleatoria entre las 10 campañas oficiales que conoce el plugin (Dead Center, Dark Carnival, Swamp Fever, Hard Rain, The Parish, No Mercy, Death Toll, Dead Air, Blood Harvest, Cold Stream); cuando él mismo cambia el mapa, avisa a `l4d2_campaign_rotation` de que la campaña se completó.

**Objetivo** — Evitar jugar un último mapa sin sentido cuando el resultado ya está definido, y rotar el servidor a una campaña nueva de forma limpia.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_early_victory_enabled` | `1` | Activa / desactiva |
| `l4d2_early_victory_chapter` | `4` | Capítulo (índice del mapa) que dispara la revisión |
| `l4d2_early_victory_min_diff` | `15` | Diferencia mínima de marcador necesaria para iniciar la votación |
| `l4d2_early_victory_vote_duration` | `15` | Duración de las votaciones de victoria anticipada y rendición, en segundos |
| `l4d2_early_victory_slay_delay` | `5.0` | Segundos después del anuncio antes de matar a todos |
| `l4d2_early_victory_change_delay` | `3.0` | Segundos después de matar a todos antes de cambiar de campaña |
| `l4d2_surrender_enabled` | `1` | Activa las votaciones de rendición |
| `l4d2_surrender_cooldown` | `60.0` | Espera por equipo tras intento rechazado o cancelado |
| `l4d2_surrender_points` | `250` | Puntos por encima del mayor marcador otorgados al rival |
| `l4d2_surrender_forcestart_delay` | `8.0` | Espera tras iniciar el segundo round antes del forcestart; mínimo 6 segundos para inicializar PlayStats |
| `l4d2_surrender_second_slay_delay` | `3.0` | Segundos live antes del slay del segundo round automático; mínimo 1 |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `l4d2_early_victory_queue "<Campaign>"` | servidor (cfg) | Añade una campaña oficial a la cola (una por línea); los nombres desconocidos se registran como error. Este servidor ya no lo usa |
| `l4d2_early_victory_queue_lock` | servidor (cfg) | Bloquea la cola; las llamadas posteriores a `l4d2_early_victory_queue` se ignoran |
| `sm_setnextcampaign` | `ADMFLAG_CHANGEMAP` | Menú para añadir campañas a la cola o vaciarla; una campaña en la cola gana sobre la votación de `l4d2_campaign_rotation` |
| `sm_early_victory_debug` | `ADMFLAG_ROOT` | Muestra los marcadores internos y el desglose de bonificaciones para depuración |
| `sm_surrender`, `sm_render` | jugadores de los equipos | Vota para que el propio equipo se rinda y pierda la partida |

**Natives** — Biblioteca `l4d2_early_victory` ([`include/l4d2_early_victory.inc`](../../addons/sourcemod/scripting/include/l4d2_early_victory.inc)), usada por `l4d2_campaign_rotation`: `EarlyVictory_IsEndingMatch()` indica si hay un cierre de partida aprobado en curso, y `EarlyVictory_TakeQueuedMap(map, maxlength)` saca la primera campaña de la cola y devuelve su primer mapa.

**Cómo configurar** — Define las ConVars mediante `confogl_addcvar` en `shared_cvars.cfg` y termina con `l4d2_early_victory_queue_lock`. La cola empieza vacía, así que solo guarda las campañas que un admin añade con `sm_setnextcampaign`; la rotación de campañas está en [`l4d2_campaign_rotation`](#l4d2_campaign_rotation) (`l4d2_campaign_rotation_pool`). Las líneas `l4d2_early_victory_queue` antes del bloqueo todavía llenarían la cola, y esas campañas ganarían sobre la votación del equipo ganador. Ejemplo (resumido de [`zonemod/shared_cvars.cfg`](../../cfg/cfgogl/zonemod/shared_cvars.cfg)):

```
confogl_addcvar l4d2_early_victory_chapter 4
confogl_addcvar l4d2_early_victory_min_diff 15
l4d2_early_victory_queue_lock
```

---

## l4d2_afk_to_spec

**Fuente:** [`scripting/l4d2_afk_to_spec.sp`](../../addons/sourcemod/scripting/l4d2_afk_to_spec.sp) · **Versión:** 1.1.0

**Qué hace** — Durante el ready-up, vigila a los jugadores AFK (sin mover el ratón, pulsar teclas ni escribir en el chat). Cuando los dos equipos están llenos y al menos un espectador está esperando para jugar, un jugador que lleva AFK más tiempo que el límite pasa a espectador para liberar su lugar, y todos ven *"{player} was moved to spectators after being AFK for {n} seconds."* El límite depende del juego: `new_game_timeout` mientras el marcador es 0–0, `ongoing_game_timeout` una vez que el juego ha empezado. Solo actúa durante el ready-up, así que una ronda en juego nunca se interrumpe. Durante un partido del campeonato (cuando `l4d2_championship_access` de L4D2 PlayStats Hub define `l4d2_championship_game` como `1`) no mueve a nadie, pues los espectadores no están esperando un lugar.

**Objetivo** — Evitar que los jugadores AFK ocupen un lugar mientras los jugadores activos esperan, sin interferir en una ronda en curso.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_afk_to_spec_new_game_timeout` | `180` | Segundos que un jugador puede estar AFK durante el ready-up mientras el marcador es 0–0 |
| `l4d2_afk_to_spec_ongoing_game_timeout` | `360` | Segundos que un jugador puede estar AFK durante el ready-up después de que el juego ha empezado |

**Comandos** — Ninguno.

**Cómo configurar** — Define los dos límites en `shared_cvars.cfg`.

---

## l4d2_spec_chat

**Fuente:** [`scripting/l4d2_spec_chat.sp`](../../addons/sourcemod/scripting/l4d2_spec_chat.sp) · **Versión:** 1.0.0

**Qué hace** — Con la partida en curso, el mensaje que un espectador envía al chat público va al chat de equipo, así que solo lo leen los espectadores. El chat público de los espectadores se abre en el ready-up y en la pausa. La primera vez en cada ronda, el espectador lee el motivo. Los comandos como `!slot` quedan como están, pues `bequiet` ya los oculta a todos, y un administrador todavía puede hablar con todos con `@mensaje` (`sm_say`). Quien está en los equipos nunca se ve afectado. Sin el `readyup.smx` cargado, nada cambia.

**Objetivo** — Impedir que los espectadores pasen información a los jugadores, o los distraigan, durante la partida.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|----------------|-------------|
| `l4d2_spec_chat_mode` | `1` | `0` = nunca; `1` = solo durante un juego de campeonato (cuando `l4d2_championship_access` de L4D2 PlayStats Hub define `l4d2_championship_game` como `1`); `2` = en toda partida |

**Comandos** — Ninguno.

**Cómo configurar** — Define el modo en `shared_cvars.cfg`. Cárgalo antes de `l4d2_gameinfo_sync.smx`, para que el sitio no registre el mensaje dos veces.

---

## l4d2_block_spec_during_tank

**Fuente:** [`scripting/l4d2_block_spec_during_tank.sp`](../../addons/sourcemod/scripting/l4d2_block_spec_during_tank.sp) · **Versión:** 1.0.0

**Qué hace** — Mientras el tank está vivo, impide que los supervivientes cambien de equipo (`jointeam`, `sm_spectate`/`sm_spec`/`sm_s`). El jugador bloqueado recibe *"Tank is alive, use !pause to change team."* La restricción se levanta mientras el juego está en pausa, así que los cambios legítimos siguen siendo posibles.

**Objetivo** — Evitar que los jugadores esquiven el tank o abusen de pasar a espectador en mitad del tank para reiniciar el control/aggro.

**ConVars** — Ninguna.

**Comandos** — Intercepta `sm_spectate`, `sm_spec`, `sm_s` y `jointeam` (no registra comandos nuevos).

**Cómo configurar** — No necesita configuración; basta con cargarlo.

---

## l4d2_no_skip_getup_animation

**Fuente:** [`scripting/l4d2_no_skip_getup_animation.sp`](../../addons/sourcemod/scripting/l4d2_no_skip_getup_animation.sp) · **Versión:** 1.0.0

**Qué hace** — Bloquea el exploit en el que un jugador se salta la animación de levantarse (después de un pounce, un charge, etc.) pasando rápidamente a espectador y volviendo. Un superviviente que recibió cualquier daño en los últimos 5 segundos no puede pasar a espectador: `sm_spectate`/`sm_spec`/`sm_s` y `jointeam` a cualquier equipo que no sea el de los supervivientes se ignoran en silencio, así que la animación siempre se completa.

**Objetivo** — Eliminar un exploit de movimiento/tiempo y mantener las animaciones de levantarse iguales para todos.

**ConVars** — Ninguna.

**Comandos** — Intercepta `sm_spectate`, `sm_spec`, `sm_s` y `jointeam` (no registra comandos nuevos).

**Cómo configurar** — No necesita configuración; basta con cargarlo.

---

## l4d2_alltalk_before_round_start

**Fuente:** [`scripting/l4d2_alltalk_before_round_start.sp`](../../addons/sourcemod/scripting/l4d2_alltalk_before_round_start.sp) · **Versión:** 1.1.0

**Qué hace** — 10 segundos después de que empieza un mapa, activa `sv_alltalk` si el marcador sigue en 0–0 (el primer mapa de un juego), para que los dos equipos puedan hablar entre sí durante el calentamiento/ready-up, y lo desactiva en cualquier otro mapa. Cuando empieza la cuenta regresiva para jugar (de `readyup`), vuelve a desactivar el all-talk, restaurando las reglas de voz competitivas. Cada cambio se anuncia con *"All talk: ON"* / *"All talk: OFF"*.

**Objetivo** — Permitir una charla amistosa entre equipos antes de que empiece la partida y, después, aplicar automáticamente la voz solo entre el equipo cuando importa.

**ConVars** — Ninguna (controla el `sv_alltalk` del juego).

**Comandos** — Ninguno.

**Cómo configurar** — No necesita configuración; basta con cargarlo.

---

## l4d2_tank_is_comming

**Fuente:** [`scripting/l4d2_tank_is_comming.sp`](../../addons/sourcemod/scripting/l4d2_tank_is_comming.sp) · **Versión:** 1.0.0

**Qué hace** — Sigue el progreso de los supervivientes en el mapa respecto al porcentaje de aparición del tank y, a medida que el equipo se acerca, muestra una cuenta regresiva en el chat: *"Tank in {n}%"* (**Tank** en verde, porcentaje en verde claro). Los avisos aparecen al 15%, al 10% y luego cada 1% del 5% al 1%, cada uno una sola vez. Se detienen en cuanto el tank aparece de verdad y se reinician cuando la ronda empieza. No se muestra nada durante el ready-up ni las pausas.

**Objetivo** — Dar a los dos equipos un aviso justo y consistente de que el tank está por llegar, en lugar de depender de que la gente memorice los puntos de aparición.

**ConVars** — Ninguna (lee `versus_boss_buffer` y los datos de porcentaje de los jefes).

**Comandos** — Ninguno.

**Cómo configurar** — No necesita configuración; basta con cargarlo. Requiere los includes `l4d2_boss_percents` / `readyup` / `pause` al compilar (ya presentes en este repositorio).

---

## l4d2_spec_lister

**Fuente:** [`scripting/l4d2_spec_lister.sp`](../../addons/sourcemod/scripting/l4d2_spec_lister.sp) · **Versión:** 2.0.0

**Qué hace** — Permite que un espectador elija la voz de qué equipo quiere escuchar (por defecto: todos). `!hear` sin argumento abre un menú (*"Who do you want to hear?"*) con las opciones *Survivors + spectators*, *Infected + spectators*, *Spectators only* y *Everyone*; o pasa un argumento directamente (`!hear survivors|infected|spectators|all`), que lo confirma con *"You are now hearing: {choice}."* Los demás espectadores siempre se escuchan. La elección no tiene efecto mientras `sv_alltalk` está activado. 15 segundos después de que empieza un mapa (solo en la primera ronda), los espectadores reciben una pista sobre `!hear` cuando `l4d2_spec_lister_hint` es `1`. Los admins tienen un modo de transmisión (`sm_broadcast`): mientras está activado, todos los escuchan (*"{admin} is now talking to everyone."* / *"{admin} stopped talking to everyone."*).

**Objetivo** — Mejorar la experiencia de ver y narrar partidas, permitiendo aislar la comunicación de un equipo sin dejar de escuchar a los demás espectadores.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_spec_lister_hint` | `1` | Muestra a los espectadores una pista sobre el comando `!hear`. `0`:ocultar, `1`:mostrar |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `sm_hear` | todos (espectadores) | Elige a quién escuchas como espectador. Sin argumento abre el menú; argumento opcional: `survivors` / `infected` / `spectators` / `all` |
| `sm_broadcast` | `ADMFLAG_CHAT` | Activa/desactiva el modo de transmisión — mientras está activado, todos te escuchan |

**Cómo configurar** — Define `l4d2_spec_lister_hint` en `shared_settings.cfg` (`zonemod` lo pone en `0`).

---

## l4d2_forced_names

**Fuente:** [`scripting/l4d2_forced_names.sp`](../../addons/sourcemod/scripting/l4d2_forced_names.sp) · **Versión:** 1.1.0

**Qué hace** — Vincula SteamIDs específicos a un nombre fijo. Un jugador vinculado recibe el nombre al entrar y, si se cambia el nombre, se le vuelve a poner el nombre fijo de inmediato. Se aceptan los formatos de id `STEAM_0` y `STEAM_1`. Con `l4d2_forced_names_hub 1`, también lee la lista guardada en el PlayStats Hub (**Administración > Nombres forzados**, `GET <playstats_url>/api/forced-names` con el `playstats_token`) cuando se ejecutan las configs y al comienzo de cada ronda, y la junta con el archivo: cuando los dos tienen el mismo jugador, vale el nombre del hub. Si el hub no responde, mantiene la última lista leída.

**Objetivo** — Mantener a los jugadores conocidos con un nombre consistente y reconocible — útil para la integridad de las estadísticas/ranking y para la moderación.

**ConVars**

| ConVar | Predeterminado | Descripción |
|---|---|---|
| `l4d2_forced_names_hub` | `0` | `1` también lee los nombres forzados del PlayStats Hub; este servidor la deja en `1` en `shared_cvars.cfg`. |

**Comandos** — Ninguno.

**Cómo configurar** — Edita [`configs/forced_names.cfg`](../../addons/sourcemod/configs/forced_names.cfg), un par `"<steamid>" "<name>"` por jugador, en formato KeyValues:

```
"ForcedNames"
{
	"STEAM_0:0:90628109" "Altair" // https://steamcommunity.com/profiles/76561198141521946
}
```

El plugin lee este archivo con la API `KeyValues` (no con `exec`), al iniciarse y en cada ejecución de config — no hace falta recargarlo a mano, y los nombres con unicode no se recortan como pasaría con un cfg ejecutado con `exec`.

---

Los jugadores de este servidor están en el hub; el archivo solo tiene un ejemplo.

## l4d2_campaign_vote

**Fuente:** [`scripting/l4d2_campaign_vote.sp`](../../addons/sourcemod/scripting/l4d2_campaign_vote.sp) · **Versión:** 1.1.0

**Qué hace** — Permite que cualquier jugador explore todas las campañas instaladas — oficiales y personalizadas — e inicie una votación de cambio de mapa desde un menú, sin necesitar permisos de admin. Escribir `!votecampaign` (o `!votecamp`) abre un menú con el título *"Choose a campaign to start a map change vote:"* que lista todas las campañas en orden alfabético. La lista se arma leyendo los archivos `missions/*.txt` desde dentro de los addons VPK montados (mediante el sistema de archivos de Valve), así que siempre refleja lo que está realmente instalado. Las 14 campañas oficiales aparecen con su nombre en inglés (Dead Center, Dark Carnival, …); las campañas personalizadas aparecen con el título de su propio VPK. Seleccionar una entrada ejecuta `callvote changemission <Name>` como si el jugador lo hubiera escrito, iniciando la votación estándar de cambio de campaña. Si no se puede leer la lista de campañas, el jugador recibe *"Could not read the campaign list."* Cuando [`l4d2_campaign_rotation`](#l4d2_campaign_rotation) está cargado, las campañas que bloquea (las últimas completadas) aparecen deshabilitadas con el sufijo *"(played recently)"*; sin él, el menú no cambia.

**Objetivo** — Dar a los jugadores una forma simple y autónoma de proponer un cambio de campaña mediante la votación nativa del juego, incluidas las campañas personalizadas.

**ConVars** — Ninguna.

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `sm_votecampaign` / `sm_votecamp` | todos | Abre el menú de campañas e inicia una votación de cambio de mapa para la campaña elegida |
| `sm_listcampaigns` | `ADMFLAG_CHANGEMAP` | Muestra en la consola el nombre en bruto y el DisplayTitle de cada campaña encontrada en la carpeta missions |
| `sm_refreshcampaigns` | `ADMFLAG_CHANGEMAP` | Recarga `campaign_vote.cfg` y limpia la lista de campañas en caché para que se vuelva a leer la próxima vez que se abra el menú |

**Cómo configurar** — Opcionalmente, edita [`configs/campaign_vote.cfg`](../../addons/sourcemod/configs/campaign_vote.cfg) (formato KeyValues) para ocultar campañas del menú (`IgnoredCampaigns`) o cambiar el título que se muestra de una campaña (`CustomTitles`); `<name>` debe coincidir exactamente con el `Name` en bruto de la misión (consulta `sm_listcampaigns`). El archivo se vuelve a leer en cada ejecución de config. Los textos que ven los jugadores (título del menú y mensajes) están en [`addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt`](../../addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt) (inglés, portugués y español). La votación `changemission` debe estar habilitada en la configuración de votaciones del servidor para que la votación realmente empiece.

---

## l4d2_campaign_rotation

**Fuente:** [`scripting/l4d2_campaign_rotation.sp`](../../addons/sourcemod/scripting/l4d2_campaign_rotation.sp) · **Versión:** 1.0.0

**Qué hace** — Cuando termina un partido versus, deja que el equipo ganador elija la siguiente campaña, dejando fuera las campañas completadas más recientemente. Solo los jugadores humanos del equipo con el mayor marcador de la campaña reciben un menú con el título *"Choose the next campaign:"* (los espectadores no votan), con el mismo estilo del menú de capitanes de `l4d2_mix` (con páginas, sin botón de salir). Lista las campañas del pool, menos las últimas `l4d2_campaign_rotation_history` completadas. Todos leen *"The winning team is choosing the next campaign."* y una cuenta regresiva en pantalla (*"The winning team is choosing the next campaign: {n}s"*), y cada voto se anuncia (*"{player} voted for {campaign}."*). La votación termina tras `l4d2_campaign_rotation_vote_duration` segundos o en cuanto todos los ganadores votaron:

- Gana la campaña más votada: *"Next campaign: {campaign} (votes: {n})"*.
- Un empate se sortea entre las campañas empatadas: *"Tie in the vote. Campaign drawn: {campaign} (votes: {n})"*.
- Si nadie vota, o no queda ningún ganador en la partida, se sortea una de las campañas que se pueden votar: *"Nobody voted. Campaign drawn: {campaign}"*.
- Si solo se puede votar una campaña, se usa sin menú: *"Only one campaign can be played now: {campaign}"*.

Después el servidor cambia al primer mapa de esa campaña tras `l4d2_campaign_rotation_change_delay` segundos. Un partido termina, y la votación se abre, en tres casos:

- `l4d2_early_victory` cierra una partida decidida: el menú se abre en el momento en que todos mueren.
- Termina un `!surrender` aprobado: el menú se abre en cuanto termina el segundo round (el automático, cuando el equipo se rindió en el primer round).
- Termina el segundo round del último mapa de la campaña: el menú se abre 2 segundos después del final del round. Aquí, un marcador de la campaña empatado no hace nada, y el partido sigue su curso normal. Si un admin puso campañas en la cola con `sm_setnextcampaign` (la cola de `l4d2_early_victory`), se carga la primera en lugar de la votación: *"Next campaign chosen by an admin: {campaign}"*.

La votación es corta y se abre justo al final del round porque el juego pasa solo al siguiente mapa unos segundos después del segundo round (`l4d2_map_transitions` ya cuenta con 15 segundos).

Una campaña entra en el historial de campañas completadas solo cuando el partido termina de una de esas tres formas; cambiar de campaña en medio de un partido no cuenta. El historial se guarda en `addons/sourcemod/data/l4d2_campaign_rotation.txt` (la más reciente primero), así que sobrevive a los reinicios. Un `callvote ChangeMission` a una campaña del historial, desde `!votecamp` o desde el menú de votaciones del juego, se bloquea en cualquier momento con *"{campaign} was one of the last {n} completed campaigns and is out of the rotation for now. Pick another campaign."*, incluso cuando lo inicia un admin; los comandos de admin como `sm_map`, `changelevel` y `sm_setnextcampaign` nunca se bloquean. Mientras el menú está abierto o el mapa está por cambiar, toda votación `ChangeMission` y `ChangeChapter` se bloquea: *"Map change blocked while the winning team chooses the next campaign."*

Todo el plugin queda inactivo (sin menú, sin bloqueo, sin historial) mientras `l4d2_campaign_rotation_enabled` es `0` o durante un partido del campeonato (cuando `l4d2_championship_access` de L4D2 PlayStats Hub pone `l4d2_championship_game` en `1`).

**Objetivo** — Dejar que quien ganó decida a dónde va el servidor, sin repetir las campañas que se acaban de jugar.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_campaign_rotation_enabled` | `1` | Activa (`1`) / desactiva (`0`) el plugin: sin menú, sin bloqueo y sin historial |
| `l4d2_campaign_rotation_vote_duration` | `10` | Segundos que tiene el equipo ganador para votar (mínimo 5) |
| `l4d2_campaign_rotation_change_delay` | `2.0` | Segundos después de la votación antes de cambiar a la campaña elegida (mínimo 2, para que PlayStats escriba el último round) |
| `l4d2_campaign_rotation_history` | `2` | Cuántas de las últimas campañas completadas quedan fuera de la votación y bloqueadas en las votaciones de cambio de campaña (0 a 10) |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `l4d2_campaign_rotation_pool "<Name>"` | servidor (cfg) | Añade una campaña al pool por el `Name` de la misión (ej.: `L4D2C5`; consulta `sm_listcampaigns`), una por línea; las repetidas se ignoran, y una campaña que no está instalada se registra como error y queda fuera del menú |
| `sm_campaign_rotation` | `ADMFLAG_CHANGEMAP` | Muestra el pool, las últimas campañas completadas, la campaña actual y las campañas que se pueden votar ahora |

**Natives** — Biblioteca `l4d2_campaign_rotation` ([`include/l4d2_campaign_rotation.inc`](../../addons/sourcemod/scripting/include/l4d2_campaign_rotation.inc)), usada por `l4d2_early_victory` y `l4d2_campaign_vote`: `CampaignRotation_IsAvailable()`, `CampaignRotation_StartVote(winnerCampaignTeam)`, `CampaignRotation_IsRestricted(campaign)` y `CampaignRotation_RecordCompleted()`.

**Cómo configurar** — Define las ConVars mediante `confogl_addcvar` en `shared_cvars.cfg` y, justo después, arma el pool con líneas `l4d2_campaign_rotation_pool` directas, una por campaña; el menú las lista en ese orden. Las campañas oficiales aparecen con su nombre en inglés y las personalizadas con el título de su propio VPK. Si no se puede votar ninguna campaña del pool, el error se registra y no hay votación (`l4d2_early_victory` entonces sortea la campaña por su cuenta). Requiere `left4dhooks`. Los textos que ven los jugadores están en [`addons/sourcemod/translations/l4d2_campaign_rotation.phrases.txt`](../../addons/sourcemod/translations/l4d2_campaign_rotation.phrases.txt) (inglés, portugués y español). Ejemplo (resumido de [`zonemod/shared_cvars.cfg`](../../cfg/cfgogl/zonemod/shared_cvars.cfg)):

```
confogl_addcvar l4d2_campaign_rotation_enabled 1
confogl_addcvar l4d2_campaign_rotation_vote_duration 10
confogl_addcvar l4d2_campaign_rotation_change_delay 2.0
confogl_addcvar l4d2_campaign_rotation_history 2
l4d2_campaign_rotation_pool "L4D2C5"
l4d2_campaign_rotation_pool "L4D2C4"
l4d2_campaign_rotation_pool "L4D2C10"
```

---

## l4d2_lerp_advisor

**Fuente:** [`scripting/l4d2_lerp_advisor.sp`](../../addons/sourcemod/scripting/l4d2_lerp_advisor.sp) · **Versión:** 2.0.0

**Qué hace** — Funciona junto con `lerpmonitor`: **no** cambia la configuración de nadie (el servidor no puede forzar las CVars del cliente), solo *aconseja*. Cuando un jugador se conecta (unos 5 segundos después de estar autorizado y dentro del servidor) o entra en el equipo de los supervivientes/infectados, el plugin revisa su lerp y, si está fuera del rango permitido, muestra un mensaje corto de dos líneas — un encabezado de color (*"Invalid lerp! Paste this in the game console:"*) seguido de los comandos exactos que el jugador debe pegar en la consola del juego (la línea de comandos se deja sin color para copiar/pegar sin problemas, y también se repite en su consola). Las revisiones al conectarse se hacen aunque el jugador esté como espectador, así que recibe el aviso antes de intentar jugar. El consejo solo se muestra durante el ready-up (cuando `readyup` está cargado), y una espera de 3 segundos evita mensajes duplicados.

El valor del lerp y el rango válido se toman **por completo de `lerpmonitor`** — el lerp actual viene de su native `LM_GetCurrentLerpTime` y los límites de sus CVars `sm_min_lerp` / `sm_max_lerp` — así que cambiar los límites ahí cambia automáticamente cuándo aparece este aviso, sin nada que actualizar aquí. Si `lerpmonitor` no está cargado, el plugin no dice nada.

**Objetivo** — Dar a los jugadores con un lerp malo/por defecto una solución clara y autónoma, en lugar de que `lerpmonitor` solo los mueva a espectador, sin duplicar nada de su lógica de detección.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_lerp_advisor_enabled` | `1` | Activa / desactiva el mensaje de aviso |

Los comandos sugeridos (`cl_interp 0; cl_interp_ratio 0; rate 100000; cl_cmdrate 100; cl_updaterate 100`) están fijos en el código del plugin, así que se muestran al jugador completos (un valor de CVar definido mediante `confogl_addcvar` se cortaría en el primer `;`).

**Comandos** — Ninguno.

**Cómo configurar** — Define `l4d2_lerp_advisor_enabled` en `shared_cvars.cfg`. Requiere que `lerpmonitor` esté cargado (proporciona el valor del lerp y el rango `sm_min_lerp` / `sm_max_lerp`). Los textos que ven los jugadores están en [`addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt`](../../addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt) (inglés, portugués y español).

---

## l4d2_fix

**Fuente:** [`scripting/l4d2_fix.sp`](../../addons/sourcemod/scripting/l4d2_fix.sp) · **Versión:** 1.0.4

**Qué hace** — `!fix` abre un menú para que los propios jugadores resuelvan, durante el juego, problemas que antes solo un admin resolvía: la vida de un superviviente, unas pills, un superviviente caído o la vida del Tank. El menú tiene cuatro opciones:

| Opción | Qué hace |
|---|---|
| Ajustar la vida de un superviviente | Lista los supervivientes de pie con su vida total actual y, si la hay, cuánta es temporal (*"Feeh: 57 HP (20 temp)"*) y ofrece: dejar todo permanente (permanente + temporal, hasta la vida máxima), definir la vida permanente o definir la vida temporal. Las dos últimas abren un submenú con 100, 90, 80, 70, 60 y 50; en la temporal queda 1 de vida permanente y el resto temporal (100 = 1 + 99). Un valor que no cambiaría nada aparece desactivado. Para quien no es admin, el submenú solo muestra los valores que no bajan la vida: ni la vida permanente ni el total (permanente + temporal) pueden quedar más bajos, para que el equipo que vota no pueda quitarle vida a nadie |
| Dar pills a un superviviente | Lista solo los supervivientes sin pills ni adrenalina y da unas `weapon_pain_pills` |
| Levantar a un superviviente caído | Lista los supervivientes incapacitados o colgando de un borde y los levanta con el revive del propio juego (`L4D_ReviveSurvivor`), que cuenta como una caída (puede dejar al jugador en blanco y negro). No aparecen los que están atrapados por un infectado, siendo levantados por un compañero o cayendo del borde |
| Restaurar la vida del Tank | Solo aparece con un Tank vivo. Lista los Tanks con su vida actual y máxima y devuelve la vida al máximo (`m_iMaxHealth`) |

Las tres primeras opciones valen solo para supervivientes (bots incluidos). Cuando no hay nadie para una opción, aparece desactivada con *"(no disponible ahora)"*. Después de elegir, un menú de confirmación muestra el pedido (*"!fix: ¿dar pills a Feeh?"*).

- **Los jugadores** empiezan una votación de Sí/No del juego (F1/F2) que **solo el equipo contrario ve y vota**: los infectados votan los pedidos para supervivientes, y los supervivientes votan el pedido de vida del Tank. Quien pide y está en el equipo que vota ya entra con Sí. La votación pasa con más Sí que No entre los votos de ese equipo; sin votos, no pasa. Antes de aplicarla, el plugin comprueba de nuevo que el pedido todavía tiene sentido (la ronda sigue en juego y sin pausa, y el jugador sigue vivo, caído, sin pills, etc.). Si no, avisa que la situación cambió y no aplica nada.
- **Los admins** (override `sm_fix_admin`, flag slay por defecto) lo aplican en el acto, sin votación, desde cualquier equipo (espectador incluido) y en cualquier momento, ready-up incluido.

El chat avisa a todos, en el idioma de cada uno, cuando un pedido empieza, pasa, es rechazado o lo aplica un admin, y cada acción queda en el log de SourceMod (`LogAction`). El título de la votación en pantalla usa el idioma del servidor.

Un jugador no puede pedir: como espectador, en el ready-up, con la ronda terminada, con el juego en pausa, con otra votación en curso o durante la espera entre votaciones del servidor, antes de que termine su propio tiempo de espera (`l4d2_fix_cooldown`), cuando el equipo beneficiado ya recibió `l4d2_fix_round_limit` pedidos aprobados en la ronda y cuando no hay ningún jugador humano en el equipo que vota. La votación se cancela si la ronda o el mapa terminan.

**Objetivo** — Dejar que los jugadores corrijan por su cuenta, con el visto bueno del equipo contrario, situaciones en las que alguien salió perjudicado durante el juego, sin depender de un admin conectado, y reunir esas acciones en un solo comando para los admins.

**ConVars**

| ConVar | Por defecto | Descripción |
|--------|---------|-------------|
| `l4d2_fix_enabled` | `1` | `1` = los jugadores piden por votación; `0` = solo los admins usan el `!fix` |
| `l4d2_fix_vote_duration` | `15` | Duración de la votación, en segundos (5 a 60) |
| `l4d2_fix_cooldown` | `300` | Segundos que un jugador espera después de empezar una votación para empezar otra |
| `l4d2_fix_round_limit` | `1` | Pedidos aprobados por votación que cada equipo puede recibir por ronda (`0` = sin límite). Lo que aplica un admin no cuenta |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `sm_fix` | todos (supervivientes e infectados) | Abre el menú. Para quien tiene el override `sm_fix_admin`, aplica sin votación |

**Cómo configurar** — Define las ConVars en `shared_cvars.cfg`. Para cambiar quién aplica sin votación, ajusta el override `sm_fix_admin` en `admin_overrides.cfg`. Requiere `left4dhooks` y la extensión `builtinvotes`; usa `readyup` y `pause` cuando están cargados. Los textos están en [`addons/sourcemod/translations/l4d2_fix.phrases.txt`](../../addons/sourcemod/translations/l4d2_fix.phrases.txt) (inglés, portugués y español).

---

# Plugins de estadísticas (l4d2-playstats-hub)

`l4d2_playstats_sync`, `l4d2_gameinfo_sync`, `l4d2_ranking`, `l4d2_show_patent_icon` y `l4d2_weapon_skins`, con sus traducciones y `configs/weapon_skins.cfg`, no están en este repositorio. Se mantienen en [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub), junto con el sitio con el que hablan, l4d2.com.br. `l4d2_playstats`, el plugin de Competitive Rework que escribe los archivos de estadísticas, sigue aquí. Desde la versión 1.1.5 los escribe en `addons/sourcemod/logs/<id>/` cuando `l4d2_server_id` tiene un valor válido (letras, dígitos, `-` y `_`), creando la carpeta (desde la 1.1.6 se registra un error, una vez por carpeta, cuando no se puede crear), y en `logs/` en otro caso, para que los archivos de cada servidor de juego de la máquina queden separados; `l4d2_playstats_sync` lee la misma carpeta.

- **Deploy** — en cada deploy, el pipeline de este repositorio ([`azure-pipelines.yml`](../../azure-pipelines.yml)) descarga `l4d2-playstats-hub-plugins.zip` de la [última release del hub](https://github.com/altair-sossai/l4d2-playstats-hub/releases/latest) y copia su carpeta `addons` sobre el servidor. `l4d2_gameinfo_sync` y `l4d2_weapon_skins` van a `plugins/` (carga automática); los otros tres van a `plugins/optional/`.
- **Carga** — `cfg/cfgogl/<mod>/shared_plugins.cfg` los carga, como antes.
- **Ajustes que quedan aquí** — las ConVars de cada modo en `shared_cvars.cfg` (`ranking_show_motd_panel`, `patent_icon_*`, `gameinfo_*`, `weapon_skins_*`).
- **Dirección del sitio** — `cfg/server.cfg` define `playstats_url "https://l4d2.com.br"` (la dirección que llaman los plugins), `playstats_public_url "https://l4d2.com.br"` (la dirección que los jugadores leen en el chat) y `l4d2_web_url` (la lee el plugin del anti-cheat). Los `shared_cvars.cfg` de ZoneMod y NeoMod definen `playstats_ingame_url "http://unsafe.l4d2.com.br"` (el mismo sitio por HTTP simple, para el navegador del juego), porque esa ConVar solo existe cuando el modo de partida carga `l4d2_ranking.smx`.
- **Secretos** — fuera del repositorio. El pipeline escribe un `cfg/server_secrets_<publicId>.cfg` por token de `PLAYSTATS_TOKENS`, y `cfg/<publicId>.cfg` lo ejecuta. La API del anti-cheat también acepta el servidor de juego por su `playstats_token`, así que no hay una clave propia del anti-cheat. Para rotar un token, genera una clave nueva para el servidor en el hub, cambia `PLAYSTATS_TOKENS` y haz el deploy de nuevo. Consulta [Varios servidores de juego](../maintenance/game-servers.es.md).
- **Eliminados** — las ConVars antiguas `playstats_access_token` y `ranking_url`, y `playstats_url` apuntando a la API antigua de PlayStats.

Qué hace cada plugin, sus ConVars y comandos: [Conectar un servidor de juego](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/game-server.es.md) y la [carpeta de plugins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/README.es.md) del hub. Para jugadores y admins: [tienda de skins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/skin-shop.es.md), [servidor en vivo](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/live-server.es.md), [rangos](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/patents.es.md) y [páginas dentro del juego](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/in-game-pages.es.md).

---

# Plugins adaptados (de terceros)

## l4d2_mix (adaptado)

> **No es obra original.** Este plugin fue creado por **Luckylock (LuckyServ)** — repositorio original: <https://github.com/LuckyServ/>. La copia de este repositorio fue **modificada con correcciones y ajustes para este servidor** (integración con la cola, mensajes traducidos/localizados y ajustes de comportamiento). Todo el mérito del plugin original es de su autor.

**Fuente (versión de este servidor):** [`scripting/l4d2_mix.sp`](../../addons/sourcemod/scripting/l4d2_mix.sp) · **Versión:** 5.1.2

**Qué hace** — Organiza un "mix": los jugadores votan para empezar, todos pasan a espectador, los capitanes se eligen por votación y los capitanes eligen sus equipos mediante menús en el juego. Mensajes que ven los jugadores (con el prefijo *"Mix Manager:"*):

- Un mix solo se puede iniciar durante el ready-up de un juego nuevo (marcador 0–0), con los dos equipos llenos (*"Both teams must be full to start a mix."*).
- Cualquiera que esté en un equipo puede usar `!mix` para votar por el inicio. El progreso se muestra a medida que llegan los votos (*"{player} has voted to start a mix. (votes needed: {n})"*), y el mix empieza cuando se alcanzan los votos suficientes (*"Started by vote."*) o cuando un admin lo inicia (*"Started by admin {name}."*). Después de cada mix completado, el siguiente en el mismo ready-up necesita `l4d2_mix_additional_players_after_mix` votos más.
- `!mix <captain1> <captain2>` propone dos capitanes (jugadores de los equipos, por su nombre o el comienzo del nombre) e inicia una votación de sí/no entre los jugadores de los equipos (*"{player} proposed {a} and {b} as captains."*); se aprueba con más de la mitad de ellos votando Sí (*"Captains approved!"*). Un admin que lo usa inicia el mix con esos capitanes al momento.
- Protecciones contra estados inválidos: *"Mix has already started."*, *"A mix cannot be started during a live round."*, *"You cannot start a mix as a spectator."*, *"Mix is not available in 1v1 matches."*
- Durante la elección, los jugadores no pueden unirse solos a un equipo: *"You cannot join a team without being picked."*
- `!rmix` empieza un mix por el ranking de la comunidad en lugar de capitanes, con las mismas comprobaciones y los mismos votos necesarios que `!mix` (*"{jugador} wants to start a mix from the community ranking. Type !rmix to vote (votes needed: {n})."*, en portugués para los clientes en portugués). Con votos suficientes, el chat dice *"Starting the mix from the community ranking..."* y el plugin le pide al sitio (`POST <playstats_url>/api/community/mix`, con el `playstats_token`) dos equipos equilibrados. Todos pasan a espectador, cada jugador se mueve a su equipo y el chat muestra una línea por equipo (*"Survivors: a | b | c | d"* e *"Infected: e | f | g | h"*), con los nombres en el color del equipo. Un nombre largo se corta después de 12 caracteres (9 cuando los equipos tienen 5 jugadores o más), sin "..", y un poco antes si hace falta para que la línea quepa en el chat. Si algún jugador todavía no está en el ranking de la comunidad, el chat dice quién es y el mix no empieza; si el sitio no responde, sugiere `!mix`. Empezar uno aumenta los votos necesarios para el siguiente mix, como `!mix`. Necesita [REST in Pawn](https://github.com/ErikMinekus/sm-ripext) y el módulo del ranking de la comunidad activado en el sitio.
- Si un jugador de los equipos se va durante el mix, el mix se cancela. La primera vez, se le avisa de que abandonar otra vez conlleva un ban; la segunda vez (antes de que el juego empiece) se le banea durante `l4d2_mix_abandon_ban_time` minutos.
- `sm_kickspecs` queda bloqueado durante un mix y durante `l4d2_mix_kickspecs_block_time` segundos después de que termina.
- Un admin puede detenerlo con `!stopmix` (*"Stopped by admin {name}."*); usarlo cuando no hay nada en curso devuelve *"No mix is currently in progress."*

**Objetivo** — Ofrecer una selección de equipos justa, basada en capitanes, para partidas pug/mix, dirigida por los propios jugadores y con la posibilidad de que un admin intervenga.

**ConVars**

| ConVar | Predeterminado | Descripción |
|--------|---------|-------------|
| `l4d2_mix_start_votes` | `2` | Número de votos necesarios para iniciar un mix (1–8) |
| `l4d2_mix_additional_players_after_mix` | `2` | Jugadores extra que deben votar después de cada mix iniciado, antes de que el juego empiece (`0` lo desactiva) |
| `l4d2_mix_kickspecs_block_time` | `40` | Segundos después del final de un mix durante los cuales `sm_kickspecs` sigue bloqueado (`0` lo desactiva) |
| `l4d2_mix_abandon_ban_time` | `30` | Minutos de ban para un jugador que abandona un mix por segunda vez (`0` desactiva el ban) |
| `l4d2_mix_captain_vote_duration` | `20` | Segundos que la votación de propuesta de capitanes (`!mix <captain1> <captain2>`) permanece abierta |

**Comandos**

| Comando | Acceso | Descripción |
|---------|--------|-------------|
| `sm_mix` | todos | Vota para iniciar un mix; un admin con `ADMFLAG_CHANGEMAP` lo inicia al momento |
| `sm_mix <captain1> <captain2>` | todos | Propone dos capitanes e inicia una votación entre los jugadores de los equipos; un admin inicia el mix con ellos al momento |
| `sm_mix <captain>` | `ADMFLAG_CHANGEMAP` | Inicia el mix con ese jugador como primer capitán; el segundo capitán se vota como siempre |
| `sm_rmix` | todos | Vota para empezar un mix con los equipos divididos por el ranking de la comunidad; un admin con `ADMFLAG_CHANGEMAP` lo empieza al instante |
| `sm_stopmix` | `ADMFLAG_CHANGEMAP` | Detiene el mix actual |

**Cómo configurar** — Define las ConVars en `shared_cvars.cfg`, por ejemplo `confogl_addcvar l4d2_mix_start_votes 2`. Para cambiar quién empieza un mix sin votación, ajusta el override `sm_mix_admin` en `admin_overrides.cfg` (flag change map por defecto).

---

## annoyance_exploit_fixes (adaptado)

> **No es obra original.** Este plugin fue creado por **Sir** como parte de [SirPlease/L4D2-Competitive-Rework](https://github.com/SirPlease/L4D2-Competitive-Rework). La copia de este repositorio fue **modificada con una corrección para este servidor** (bloqueo de `bugpause`, ver abajo). Todo el mérito del plugin original es de su autor.

**Fuente (versión de este servidor):** [`scripting/annoyance_exploit_fixes.sp`](../../addons/sourcemod/scripting/annoyance_exploit_fixes.sp) · **Versión:** 0.2.1

**Qué hace** — Una recopilación de pequeñas correcciones para comportamientos molestos/explotables de los clientes. Originalmente: bloquea una votación mientras todavía no se permite una nueva (*"A vote can't be called right now, try again in {n}s!"*), bloquea las votaciones de expulsión que no apuntan a un compañero de equipo, bloquea la autoexpulsión y (en partidas CEDAPug) bloquea las votaciones de volver al lobby/cambiar de campaña en mitad de la partida. La copia de este servidor además bloquea por completo el comando nativo `bugpause` del cliente, siempre, para todos los clientes. `bugpause` se dispara cuando un jugador abre la ventana integrada "Report a Bug" de L4D2 — una función antigua cuyos reportes Valve ya no lee — y el motor difunde una notificación en el chat sin ningún límite de frecuencia, así que un jugador puede asignarlo a una tecla e inundar el chat de todos ([Valve issue #2765](https://github.com/ValveSoftware/Source-1-Games/issues/2765)). Como la función ya no sirve para nada, el bloqueo es incondicional.

**Objetivo** — Cerrar pequeñas formas en que los clientes pueden molestar o fastidiar a otros jugadores, incluido el flood de chat con `bugpause`.

**ConVars** — Ninguna.

**Comandos** — Intercepta `callvote` y `bugpause` (no registra comandos nuevos).

**Cómo configurar** — No necesita configuración; se carga para todo el servidor desde [`cfg/generalfixes.cfg`](../../cfg/generalfixes.cfg) (`sm plugins load fixes/annoyance_exploit_fixes.smx`), sin importar qué modo esté activo.
