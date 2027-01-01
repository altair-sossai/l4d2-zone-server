# Plugins Customizados — l4d2-zone-server

🌐 [English](README.md) | **Português** | [Español](README.es.md)

Este documento descreve os plugins mantidos neste repositório:

- **Plugins customizados** — escritos especificamente para este servidor.
- **Plugins adaptados** — criados por outros autores e modificados aqui (correções e ajustes) para se adequar a este servidor. Eles **não são obra original**; o autor e o repositório originais são creditados em cada seção.

Para os demais plugins de terceiros que vêm sem modificações com a base [ZoneMod / L4D2 Competitive Rework](https://github.com/SirPlease/L4D2-Competitive-Rework), consulte os autores originais.

- **Fontes:** [`addons/sourcemod/scripting/`](../../addons/sourcemod/scripting/) (`.sp`)
- **Compilados:** [`addons/sourcemod/plugins/optional/`](../../addons/sourcemod/plugins/optional/) (`.smx`) — exceto `annoyance_exploit_fixes`, que fica em `plugins/fixes/`
- **Script de compilação:** [`ps/compile-custom-plugins.ps1`](../../ps/compile-custom-plugins.ps1) — veja [Compilando os plugins customizados](../maintenance/compile-custom-plugins.pt.md)

---

## Como a configuração funciona neste repositório

A maioria destes plugins fica em `optional/`, então eles não são carregados automaticamente — são carregados explicitamente e configurados pela camada de configuração do ZoneMod. Estes são os pontos de contato:

| Arquivo | Finalidade |
|------|---------|
| `cfg/cfgogl/<mod>/shared_plugins.cfg`  | **Carrega** cada plugin (`sm plugins load optional/<name>.smx`) |
| `cfg/cfgogl/<mod>/shared_cvars.cfg`    | **Define ConVars** via `confogl_addcvar <cvar> <value>` |
| `cfg/cfgogl/<mod>/shared_settings.cfg` | Também define ConVars via `confogl_addcvar` (usado para `l4d2_spec_lister_hint`) |
| `cfg/<publicId>.cfg`                   | Config de um servidor de jogo (`+servercfgfile` do `start.sh` dele): executa o `server.cfg`, depois define `hostname`, `sv_search_key` e `l4d2_server_id` e executa o `server_secrets_<publicId>.cfg`. `<publicId>` é o ID do servidor no L4D2 PlayStats Hub, por exemplo [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg) |
| `cfg/server.cfg`                       | Valores comuns a todos os servidores de jogo que precisam existir antes de qualquer config de partida ser carregada (`l4d2_web_url`, `playstats_url`, `playstats_public_url`, e os do anti-cheat `anti_cheat_endpoint` e `anti_cheat_download_url`) |
| `cfg/server_secrets_<publicId>.cfg`    | **Fora do repositório.** Gravado pelo pipeline a cada deploy, um por token da variável secreta `PLAYSTATS_TOKENS`, com `rcon_password` (de `RCON_PASSWORD`) e `playstats_token`, com permissão `600`; executado no fim do `cfg/<publicId>.cfg` |

`<mod>` é a pasta de config ativa, principalmente [`zonemod`](../../cfg/cfgogl/zonemod/) e [`neomod`](../../cfg/cfgogl/neomod/).

> **ConVars marcadas como `PROTECTED`** são criadas com `FCVAR_PROTECTED`, então o valor delas nunca é mostrado aos clientes. Segredos de verdade nunca vão nos arquivos de cfg versionados: o pipeline de deploy os grava no `cfg/server_secrets_<publicId>.cfg`, para nunca vazarem no repositório público; as demais ConVars protegidas (URLs) são definidas nos arquivos cfg versionados.

As mensagens de chat mostradas aos jogadores ficam em [`addons/sourcemod/translations/`](../../addons/sourcemod/translations/) (`<name>.phrases.txt`) e podem ser traduzidas/editadas lá.

---

## Índice

**Plugins customizados**

| Plugin | Resumo |
|--------|-----------|
| [l4d2_queue](#l4d2_queue) | Fila de jogadores — mostra quem joga em seguida e permite que os jogadores peçam uma vaga |
| [l4d2_friendly_fire_control](#l4d2_friendly_fire_control) | Expulsa jogadores que passam de um limite de fogo amigo |
| [l4d2_early_victory](#l4d2_early_victory) | Permite que uma equipe se renda, e pergunta isso à equipe perdedora quando a partida já está decidida |
| [l4d2_afk_to_spec](#l4d2_afk_to_spec) | Move jogadores AFK para espectador durante o ready-up |
| [l4d2_spec_chat](#l4d2_spec_chat) | Envia o chat público dos espectadores só para os espectadores com o jogo em andamento |
| [l4d2_block_spec_during_tank](#l4d2_block_spec_during_tank) | Impede que os sobreviventes, o tank e o jogador escolhido para ser o tank troquem de time |
| [l4d2_no_skip_getup_animation](#l4d2_no_skip_getup_animation) | Impede pular a animação de levantar trocando de time |
| [l4d2_admin_spec_lock](#l4d2_admin_spec_lock) | Faz o jogador que um admin moveu para espectador esperar antes de voltar a um time |
| [l4d2_alltalk_before_round_start](#l4d2_alltalk_before_round_start) | Ativa o all-talk antes de a primeira rodada começar |
| [l4d2_tank_is_comming](#l4d2_tank_is_comming) | Avisa todos quando o ponto de spawn do tank se aproxima |
| [l4d2_spec_lister](#l4d2_spec_lister) | Permite que espectadores escolham qual time ouvem |
| [l4d2_forced_names](#l4d2_forced_names) | Fixa um nome para SteamIDs específicos |
| [l4d2_campaign_vote](#l4d2_campaign_vote) | Permite que qualquer jogador vote para trocar para qualquer campanha instalada |
| [l4d2_vote_kick](#l4d2_vote_kick) | Substitui o voto de expulsão do jogo: precisa da maioria de cada time e deixa o jogador fora por alguns minutos |
| [l4d2_lerp_advisor](#l4d2_lerp_advisor) | Diz aos jogadores com lerp inválido quais comandos de rede executar |
| [l4d2_fix](#l4d2_fix) | Deixa os jogadores ajustarem a vida de um sobrevivente, darem pills, levantarem um caído ou restaurarem a vida do Tank por votação do time adversário |

**Plugins de estatísticas (mantidos no l4d2-playstats-hub)**

| Plugin | Resumo |
|--------|--------|
| [Todos os plugins da release do hub](#plugins-de-estatísticas-l4d2-playstats-hub) | O que liga o servidor de jogo ao l4d2.com.br: estatísticas, partida ao vivo, ranking, patentes, skins de armas, banimentos, fila compartilhada e o resto |

**Plugins adaptados (terceiros)**

| Plugin | Autor original | Resumo |
|--------|-----------------|-----------|
| [l4d2_mix](#l4d2_mix-adaptado) | Luckylock (LuckyServ) | Escolha de capitães/times (mix) por menus no jogo |
| [annoyance_exploit_fixes](#annoyance_exploit_fixes-adaptado) | Sir (SirPlease) | Bloqueia abuso do callvote e flood de chat via `bugpause` |

---

# Plugins customizados

## l4d2_queue

**Fonte:** [`scripting/l4d2_queue.sp`](../../addons/sourcemod/scripting/l4d2_queue.sp) · **Versão:** 2.0.2

**O que faz** — Mantém uma fila ordenada de todos os jogadores humanos do servidor, na ordem em que conectaram, e a usa para decidir quem joga em seguida. A fila é salva em `addons/sourcemod/data/l4d2_queue_<id>.txt` (`<id>` é o valor de `l4d2_server_id`; `l4d2_queue.txt` quando está vazio ou tem algum caractere além de letras, dígitos, `-` e `_`), então sobrevive a trocas de mapa e recarregamentos do plugin, e cada servidor de jogo da máquina tem a sua própria fila. O arquivo é lido depois que as configs rodam e lido de novo quando `l4d2_server_id` muda de valor (o modo de partida carrega o plugin antes de o cfg do servidor defini-lo), partindo só da fila e dos times desse arquivo. Comportamento que os jogadores veem:

- Quando um novo jogo começa depois de um jogo terminado, a fila é reordenada: o time vencedor vai para a frente e o time perdedor vai para o final, atrás de todos que estavam esperando. Por cerca de 60 segundos depois que a rodada começa, os times são organizados automaticamente para que os primeiros jogadores da fila (pulando quem tem lerp inválido) sejam os que jogam. Usar `!slot` nesse meio-tempo mostra *"The teams are being arranged automatically, please wait a moment."*
- `!fila` / `!queue` mostra a lista de espera em ordem (`Queue:` seguido de `1º`, `2º`…). Jogadores dos times iniciais ficam de fora, jogadores que estão em um time aparecem destacados, e nada é mostrado enquanto não houver mais jogadores do que vagas.
- `!vaga` / `!slot` durante o ready-up de um novo jogo (placar 0–0):
  - Se um time tem uma vaga livre, o jogador entra nela: *"You have taken a slot in the game."*
  - Caso contrário, ele pega a vaga do jogador mais atrás na fila entre os que estão jogando atrás dele. Quem pediu vê *"You have claimed a slot, {player} was moved to spectators."* e o jogador removido recebe *"{player} has claimed your slot because they were ahead of you in the queue."*
  - Se todos que estão jogando estão à frente dele: *"Everyone on the teams is ahead of you in the queue."*
  - Um jogador só pode pegar a vaga do mesmo jogador `l4d2_queue_max_claims` vezes antes de o jogo começar: *"You have already claimed a slot from {player} too many times."*
- Durante um jogo em andamento, só jogadores dos times iniciais podem usar `!slot`, para voltar ao time original no lugar de um substituto: *"During the game only players from the starting teams can request a slot."* Se o substituto estiver controlando o tank, o pedido espera: *"{player} is controlling the tank, request your slot again when the tank dies."* `!slot` não faz nada depois que a rodada termina.
- Nenhuma vaga pode ser pedida enquanto um mix está em andamento: *"You can only request a slot at the start of a new game and while no mix is in progress."*
- Um jogador com lerp inválido (fora do `sm_min_lerp` / `sm_max_lerp` do `lerpmonitor`) não pode pedir vaga: *"Your lerp ({n}ms) is invalid. Adjust it between {min}ms and {max}ms before requesting a slot."*
- 30 segundos depois que uma rodada começa, durante o ready-up de um novo jogo com mais jogadores do que vagas, todo espectador recebe o lembrete: *"Check the !queue. If you are ahead of someone playing, use !slot."*
- Um jogador desconectado mantém seu lugar por `l4d2_queue_disconnect_timeout` segundos antes de ser removido. No fim da segunda rodada de um mapa, a fila é mostrada a todos depois de `l4d2_queue_endmap_delay` segundos (para que o painel de MVP/estatísticas apareça primeiro).

**Objetivo** — Tornar o rodízio em um servidor cheio justo e transparente, para que ninguém perca a vez e todos possam ver quem é o próximo.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_queue_disconnect_timeout` | `300` | Segundos que um jogador desconectado fica na fila antes de ser removido |
| `l4d2_queue_endmap_delay` | `8.0` | Segundos depois do fim da 2ª rodada do mapa antes de mostrar a fila (espera o MVP/estatísticas primeiro) |
| `l4d2_queue_max_claims` | `2` | Quantas vezes um jogador pode pegar a vaga do mesmo jogador antes de o jogo começar |
| `l4d2_server_id` | `""` | ID do servidor de jogo no L4D2 PlayStats Hub, definido no `cfg/<publicId>.cfg`; dá nome ao arquivo da fila |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `sm_fila` / `sm_queue` | todos | Mostra a fila atual |
| `sm_vaga` / `sm_slot` | todos | Pede uma vaga disponível |

**Como configurar** — Defina as ConVars no `shared_cvars.cfg`, por exemplo `confogl_addcvar l4d2_queue_disconnect_timeout 300`.

---

## l4d2_friendly_fire_control

**Fonte:** [`scripting/l4d2_friendly_fire_control.sp`](../../addons/sourcemod/scripting/l4d2_friendly_fire_control.sp) · **Versão:** 1.0.0

**O que faz** — Enquanto uma rodada está valendo, acompanha o dano de fogo amigo entre sobreviventes humanos. Cada jogador tem um acumulador que sobe com o dano que causa a um colega de time e desce `decrement` a cada `interval` segundos. Quando o acumulador chega a `limit`, o jogador é expulso e o jogo é pausado (os jogadores despausam normalmente com `!unpause`, como numa pausa por crash); todos veem *"{player} was kicked for friendly fire."* e o jogador expulso recebe o motivo *"You were kicked for friendly fire."* Dano acidental ocasional se dissipa e nunca causa expulsão; só dano ao time contínuo/repetido causa.

O dano é ignorado quando a vítima está incapacitada, pendurada ou caindo de uma borda, presa por um infectado especial, ou tem vida total (permanente + temporária) igual ou abaixo de `min_health` (por exemplo, derrubar por misericórdia um colega com pouca vida). Os contadores são zerados quando a rodada termina.

**Objetivo** — Desencorajar automaticamente dano intencional ou repetido ao próprio time sem precisar de um admin online, perdoando um tiro perdido de vez em quando.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_friendly_fire_control_enabled` | `1` | Ativa (`1`) / desativa (`0`) o plugin |
| `l4d2_friendly_fire_control_interval` | `1.0` | Intervalo (s) em que o dano de FF acumulado diminui |
| `l4d2_friendly_fire_control_decrement` | `1.0` | Quanto é subtraído do acumulador a cada intervalo |
| `l4d2_friendly_fire_control_limit` | `20.0` | Dano de FF acumulado que causa a expulsão |
| `l4d2_friendly_fire_control_min_health` | `10.0` | O FF é ignorado quando a vida total da vítima é igual ou menor que este valor |

**Comandos** — Nenhum.

**Como configurar** — As cinco ConVars no `shared_cvars.cfg`. Diminua `limit` para um servidor mais rígido; aumente `decrement` ou diminua `interval` para perdoar mais rápido.

---

## l4d2_early_victory

**Fonte:** [`scripting/l4d2_early_victory.sp`](../../addons/sourcemod/scripting/l4d2_early_victory.sp) · **Versão:** 1.9.0

**Rendição por equipe** — `!surrender` ou `!render` abre uma votação somente para os humanos da própria equipe, inclusive jogadores mortos. Espectadores não podem iniciar nem votar. É a única votação do plugin: quando a partida já está decidida, o próprio servidor a abre para a equipe perdedora (veja abaixo). Por padrão, fica disponível a partir do segundo mapa, em qualquer round, após 10 segundos de live. Os votos Sim precisam superar estritamente 50% dos integrantes elegíveis no início: em quatro jogadores, são necessários três. Abstenções não aprovam a rendição; saída ou troca de equipe de um eleitor cancela a votação. Uma tentativa recusada ou cancelada aplica um intervalo de 60 segundos para aquela equipe.

Quando um jogador pediu a rendição, a aprovação fixa o resultado: o adversário recebe `max(placar A, placar B) + l4d2_surrender_points` (250 por padrão), preservando o placar de quem se rendeu e a identidade da equipe durante a troca de lados. O placar final é reaplicado um frame depois de cada atualização de placar do jogo, nunca dentro dela, porque o native que o grava chama de novo a mesma função interceptada. O plugin bloqueia novas votações, anuncia cada etapa e mata todos após `l4d2_early_victory_slay_delay`. Se era o primeiro round, aguarda o segundo, protege a espera de `l4d2_surrender_forcestart_delay` contra ready ou forcestart antecipados, executa `sm_forcestart`, aguarda o evento de live e mata todos após `l4d2_surrender_second_slay_delay`. Esse fluxo exige ReadyUp manual ou por equipe (modos 1 ou 3), com auto-ready desativado; no segundo round essa restrição não se aplica. Se o forcestart não produzir live no tempo esperado, há retentativa, aviso aos jogadores e diagnóstico no log; a campanha não é trocada com rounds incompletos. Os infectados humanos são preparados após a aprovação, após o live do segundo round e logo antes dos slays, garantindo os registros de spawn exigidos pela API. Só troca de campanha após concluir o segundo round e esperar `l4d2_early_victory_change_delay`, com mínimo efetivo de 2 segundos para a gravação do PlayStats. O envio continua pelo sincronizador existente no próximo round; o plugin não aguarda confirmação HTTP. `l4d2_surrender_enabled` vale só para as votações abertas por jogadores; a aberta pelo servidor segue `l4d2_early_victory_enabled`. As regras de liberação (segundo mapa, qualquer round, 10 segundos de live e maioria estrita dos integrantes) são fixas; a duração da votação reutiliza `l4d2_early_victory_vote_duration`. Desde a 1.8.0 outros plugins ficam sabendo que a partida foi decidida, com o `include/l4d2_early_victory.inc`.

**O que faz** — Detecta quando uma campanha versus já está decidida antes do último mapa. Durante a segunda rodada do capítulo configurado (por padrão o 4º mapa, nunca um final), verifica o placar a cada 5 segundos (não enquanto há um tank vivo ou um sobrevivente incapacitado). A partida está decidida quando o time que joga de sobrevivente está à frente por pelo menos `min_diff`, ou não consegue mais ficar a menos de `min_diff` do outro time nem com a pontuação máxima que resta no mapa. Então todos recebem *"Game decided ({score} x {score}). The losing team will vote to surrender."* e o servidor abre para o time perdedor a votação de rendição acima, com as mesmas regras. Desde a 1.9.0 não existe mais uma votação separada para continuar jogando:

- Se mais da metade do time perdedor votar Sim (três de quatro; votos não dados não contam como Sim) → a partida termina como em qualquer rendição, mas com o placar real, sem `l4d2_surrender_points`: o adversário já venceu. Os outros plugins ficam sabendo que a partida foi decidida pelo placar, e não por desistência.
- Caso contrário → *"Surrender rejected. The match continues."* O servidor não pergunta de novo naquele mapa, e a equipe ainda pode usar `!surrender` depois do intervalo.
- Se um eleitor sair ou trocar de equipe, a votação é cancelada e o servidor pergunta de novo depois do intervalo. Um cancelamento por qualquer outro motivo vale como resposta.
- Durante a segunda rodada desse capítulo, votações para trocar de campanha são bloqueadas: *"Map change blocked until the match ends."* Quando a trava de troca de campanha está ativa e a rendição está habilitada para aquele mapa e round, a mensagem orienta o jogador a usar `!surrender`. Durante um encerramento já aprovado, pede para aguardar a próxima campanha.

A próxima campanha é o primeiro item de uma fila de rotação (veja abaixo); quando a fila está vazia, é uma aleatória entre as 10 campanhas oficiais que o plugin conhece (Dead Center, Dark Carnival, Swamp Fever, Hard Rain, The Parish, No Mercy, Death Toll, Dead Air, Blood Harvest, Cold Stream). A campanha em jogo é removida da fila no início do mapa. Um admin pode adicionar campanhas à fila ou limpá-la por um menu (*"Queue the next campaigns (in queue: {n})"* / *"Clear list"*); cada mudança é anunciada (*"The next campaigns are: …"*).

**Objetivo** — Evitar jogar um último mapa sem sentido quando o resultado já está definido, e girar o servidor para uma campanha nova de forma limpa.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_early_victory_enabled` | `1` | Ativa / desativa a votação de rendição aberta pelo servidor |
| `l4d2_early_victory_chapter` | `4` | Capítulo (índice do mapa) que dispara a verificação |
| `l4d2_early_victory_min_diff` | `15` | Diferença mínima de placar necessária para iniciar a votação |
| `l4d2_early_victory_vote_duration` | `15` | Duração das votações de rendição, em segundos |
| `l4d2_early_victory_slay_delay` | `5.0` | Segundos depois do anúncio antes de matar todos |
| `l4d2_early_victory_change_delay` | `3.0` | Segundos depois de matar todos antes de trocar de campanha |
| `l4d2_surrender_enabled` | `1` | Ativa as votações de rendição abertas por jogadores |
| `l4d2_surrender_cooldown` | `60.0` | Intervalo após tentativa recusada ou cancelada, por equipe |
| `l4d2_surrender_points` | `250` | Pontos acima do maior placar, dados ao adversário quando um jogador pediu a rendição |
| `l4d2_surrender_forcestart_delay` | `8.0` | Espera após início do segundo round antes do forcestart; mínimo 6 segundos para inicializar o PlayStats |
| `l4d2_surrender_second_slay_delay` | `3.0` | Espera após live no segundo round automático; mínimo 1 segundo |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `l4d2_early_victory_queue "<Campaign>"` | servidor (cfg) | Adiciona uma campanha oficial à fila de rotação (uma por linha); nomes desconhecidos são registrados como erro |
| `l4d2_early_victory_queue_lock` | servidor (cfg) | Trava a fila; chamadas seguintes de `l4d2_early_victory_queue` são ignoradas |
| `sm_setnextcampaign` | `ADMFLAG_CHANGEMAP` | Menu para adicionar campanhas à fila ou limpá-la |
| `sm_early_victory_debug` | `ADMFLAG_ROOT` | Mostra os placares internos e o detalhamento dos bônus para depuração |
| `sm_surrender`, `sm_render` | jogadores das equipes | Votação para a própria equipe se render e perder a partida |

**Como configurar** — Defina as ConVars via `confogl_addcvar` no `shared_cvars.cfg` e, logo depois, monte a rotação de campanhas com linhas `l4d2_early_victory_queue` diretas, terminando com `l4d2_early_victory_queue_lock`. Exemplo (resumido do [`zonemod/shared_cvars.cfg`](../../cfg/cfgogl/zonemod/shared_cvars.cfg)):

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

**Fonte:** [`scripting/l4d2_afk_to_spec.sp`](../../addons/sourcemod/scripting/l4d2_afk_to_spec.sp) · **Versão:** 1.3.1

**O que faz** — Durante o ready-up, observa jogadores AFK (sem mexer o mouse, apertar teclas ou mandar mensagem no chat). Quando os dois times estão cheios e pelo menos um espectador está esperando para jogar, um jogador que está AFK há mais tempo que o limite é movido para espectador para liberar a vaga, e todos veem *"{player} was moved to spectators after being AFK for {n} seconds."* O limite depende do jogo: `new_game_timeout` enquanto o placar é 0–0, `ongoing_game_timeout` depois que o jogo começou. Só age durante o ready-up, então uma rodada valendo nunca é atrapalhada. Durante um jogo do campeonato (quando o `l4d2_championship_access` do L4D2 PlayStats Hub define `l4d2_championship_game` como `1`) ele não move ninguém, pois os espectadores não estão esperando uma vaga. Desde a 1.2.0, a conta de transmissão do servidor (a que o `l4d2_broadcast_accounts` do L4D2 PlayStats Hub lê do site) não conta como um espectador esperando para jogar; sem esse plugin nada muda.

Desde a 1.3.0 ele também cuida de quem deixou o jogo aberto e saiu antes de um jogo novo. No primeiro mapa de um jogo novo, quem está num time e não dá nenhum sinal desde que entrou é avisado depois de `absent_warning` e movido depois de `absent_timeout`, nas mesmas condições: os dois times cheios e alguém esperando. Quem não deu nenhum sinal por `away_before_map` antes da troca de mapa começa o jogo seguinte nos espectadores, sem ocupar vaga. Até `absent_mix_wait`, um mix não começa sem quem acabou de entrar e ainda não deu sinal. Quem foi movido volta dando qualquer sinal, e o próximo jogador da `l4d2_shared_queue` entra na vaga (`l4d2_shared_queue_fill_afk_slot`). Outros plugins podem perguntar quem está ausente e saber quem foi movido, com o `include/l4d2_afk_to_spec.inc`.

**Objetivo** — Impedir que jogadores AFK segurem uma vaga enquanto jogadores ativos esperam, sem interferir em uma rodada em andamento.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_afk_to_spec_new_game_timeout` | `180` | Segundos que um jogador pode ficar AFK durante o ready-up enquanto o placar é 0–0 |
| `l4d2_afk_to_spec_ongoing_game_timeout` | `360` | Segundos que um jogador pode ficar AFK durante o ready-up depois que o jogo começou |
| `l4d2_afk_to_spec_absent_timeout` | `60` | Segundos que um jogador num time pode ficar sem dar nenhum sinal desde que entrou no primeiro mapa de um jogo novo; `0` deixa só o limite de jogo novo |
| `l4d2_afk_to_spec_absent_warning` | `30` | Segundos sem nenhum sinal para esse jogador ser avisado; `0` desliga o aviso |
| `l4d2_afk_to_spec_absent_mix_wait` | `120` | Segundos desde que esse jogador entrou em que um mix não começa sem ele; `0` nunca espera |
| `l4d2_afk_to_spec_away_before_map` | `600` | Segundos sem nenhum sinal antes da troca de mapa para um jogador começar o próximo como ausente; `0` desliga |

**Comandos** — Nenhum.

**Como configurar** — Defina as ConVars no `shared_cvars.cfg`.

---

## l4d2_spec_chat

**Fonte:** [`scripting/l4d2_spec_chat.sp`](../../addons/sourcemod/scripting/l4d2_spec_chat.sp) · **Versão:** 1.0.0

**O que faz** — Com o jogo em andamento, a mensagem que um espectador manda no chat público vai para o chat de equipe, então só os espectadores leem. O chat público dos espectadores abre no ready-up e na pausa. Na primeira vez em cada rodada, o espectador lê o motivo. Comandos como `!slot` ficam como estão, pois o `bequiet` já os esconde de todos, e um administrador ainda pode falar com todos usando `@mensagem` (`sm_say`). Quem está nos times nunca é afetado. Sem o `readyup.smx` carregado, nada muda.

**Objetivo** — Impedir que espectadores passem informação aos jogadores, ou os distraiam, durante o jogo.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|--------|-----------|
| `l4d2_spec_chat_mode` | `1` | `0` = nunca; `1` = só durante um jogo de campeonato (quando o `l4d2_championship_access` do L4D2 PlayStats Hub define `l4d2_championship_game` como `1`); `2` = em todo jogo |

**Comandos** — Nenhum.

**Como configurar** — Defina o modo no `shared_cvars.cfg`. Carregue-o antes do `l4d2_gameinfo_sync.smx`, para o site não registrar a mensagem duas vezes.

---

## l4d2_block_spec_during_tank

**Fonte:** [`scripting/l4d2_block_spec_during_tank.sp`](../../addons/sourcemod/scripting/l4d2_block_spec_during_tank.sp) · **Versão:** 1.1.0

**O que faz** — Impede as trocas de time (`jointeam`, `sm_spectate`/`sm_spec`/`sm_s`) que atrapalham um tank:

- **Sobreviventes** — enquanto o tank está vivo. O jogador bloqueado recebe *"Tank is alive, use !pause to change team."*
- **O jogador escolhido para ser o tank** — a partir de 10% do mapa antes de o tank nascer, até ele morrer. A escolha vem do `l4d_tank_control_eq`. O comando é ignorado em silêncio.
- **O jogador que controla o tank** — enquanto o tank está vivo. O comando é ignorado em silêncio.

Os outros infectados trocam de time normalmente. A restrição é liberada enquanto o jogo está pausado, então trocas legítimas continuam possíveis. O `playermanagement` nunca deixa o tank usar `sm_spectate`, então durante o pause é este plugin que move o tank para espectador. Em mapas com tank fixo e em finais não existe porcentagem de spawn, então o jogador escolhido só é bloqueado quando o tank nasce.

**Objetivo** — Impedir que jogadores vão para espectador para passar o tank a outro, fujam do tank ou abusem de trocas para espectador no meio do tank para resetar o controle/aggro.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_block_spec_during_tank_selected_percent` | `10` | A que distância do spawn do tank, em porcentagem do mapa, o jogador escolhido não pode mais trocar de time |

**Comandos** — Intercepta `sm_spectate`, `sm_spec`, `sm_s` e `jointeam` (nenhum comando novo registrado).

**Como configurar** — Carregue-o depois de `l4d_tank_control_eq.smx`, `l4d_boss_percent.smx` e `pause.smx`. Para usar outra distância, defina a ConVar no `shared_cvars.cfg`.

---

## l4d2_no_skip_getup_animation

**Fonte:** [`scripting/l4d2_no_skip_getup_animation.sp`](../../addons/sourcemod/scripting/l4d2_no_skip_getup_animation.sp) · **Versão:** 1.0.0

**O que faz** — Bloqueia o exploit em que um jogador pula a animação de levantar (depois de levar pounce, charge etc.) indo rapidamente para espectador e voltando. Um sobrevivente que levou qualquer dano nos últimos 5 segundos não pode ir para espectador: `sm_spectate`/`sm_spec`/`sm_s` e `jointeam` para qualquer time que não seja o dos sobreviventes são ignorados em silêncio, então a animação sempre acontece até o fim.

**Objetivo** — Remover um exploit de movimento/tempo e manter as animações de levantar iguais para todos.

**ConVars** — Nenhuma.

**Comandos** — Intercepta `sm_spectate`, `sm_spec`, `sm_s` e `jointeam` (nenhum comando novo registrado).

**Como configurar** — Não precisa de configuração; basta carregá-lo.

---

## l4d2_admin_spec_lock

**Fonte:** [`scripting/l4d2_admin_spec_lock.sp`](../../addons/sourcemod/scripting/l4d2_admin_spec_lock.sp) · **Versão:** 1.0.0

**O que faz** — Quando um admin move um jogador para espectador com `sm_swapto 1 <jogador>` (o comando do `playermanagement`), esse jogador não pode voltar a um time por `l4d2_admin_spec_lock_time` segundos: o `jointeam` para os sobreviventes ou os infectados é bloqueado e o jogador recebe *"An admin moved you to spectators. You can return to a team in {n} seconds."* O bloqueio só é criado quando o comando indica os espectadores e um único jogador humano que não era espectador; o `sm_swapto force` e um comando com vários jogadores não criam nenhum. Ele não faz nada durante um mix (`l4d2_mix`), e os bloqueios são apagados quando um mix começa, quando o mapa começa e quando o jogador desconecta.

**Objetivo** — Impedir que um jogador que um admin acabou de tirar de um time volte a ele na mesma hora.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_admin_spec_lock_enabled` | `0` | Ativa (`1`) / desativa (`0`) o bloqueio; este servidor deixa em `1` no `shared_cvars.cfg` |
| `l4d2_admin_spec_lock_time` | `60` | Segundos que o jogador precisa esperar para voltar a um time (`0` = sem bloqueio) |

**Comandos** — Intercepta `sm_swapto` e `jointeam` (nenhum comando novo registrado).

**Como configurar** — Carregado para o servidor inteiro pelo [`cfg/generalfixes.cfg`](../../cfg/generalfixes.cfg) (`sm plugins load optional/l4d2_admin_spec_lock.smx`), independentemente de qual modo está ativo; fica desligado até um modo definir `l4d2_admin_spec_lock_enabled 1`, como o `zonemod` e o `neomod` fazem no `shared_cvars.cfg`. A mensagem fica em [`addons/sourcemod/translations/l4d2_admin_spec_lock.phrases.txt`](../../addons/sourcemod/translations/l4d2_admin_spec_lock.phrases.txt) (inglês, português e espanhol).

---

## l4d2_alltalk_before_round_start

**Fonte:** [`scripting/l4d2_alltalk_before_round_start.sp`](../../addons/sourcemod/scripting/l4d2_alltalk_before_round_start.sp) · **Versão:** 1.1.0

**O que faz** — 10 segundos depois que um mapa começa, liga o `sv_alltalk` se o placar ainda é 0–0 (o primeiro mapa de um jogo), para que os dois times possam conversar durante o aquecimento/ready-up, e desliga em qualquer outro mapa. Quando a contagem regressiva para valer começa (do `readyup`), desliga o all-talk de novo, restaurando as regras de voz competitivas. Cada mudança é anunciada com *"All talk: ON"* / *"All talk: OFF"*.

**Objetivo** — Permitir conversa amigável entre os times antes da partida começar e, depois, aplicar automaticamente a voz só entre o time quando importa.

**ConVars** — Nenhuma (controla o `sv_alltalk` do jogo).

**Comandos** — Nenhum.

**Como configurar** — Não precisa de configuração; basta carregá-lo.

---

## l4d2_tank_is_comming

**Fonte:** [`scripting/l4d2_tank_is_comming.sp`](../../addons/sourcemod/scripting/l4d2_tank_is_comming.sp) · **Versão:** 1.0.0

**O que faz** — Acompanha o progresso dos sobreviventes no mapa em relação à porcentagem de spawn do tank e, conforme o time se aproxima, mostra uma contagem regressiva no chat: *"Tank in {n}%"* (**Tank** em verde, porcentagem em verde-claro). Os avisos aparecem em 15%, 10% e depois a cada 1% de 5% até 1%, cada um só uma vez. Eles param assim que o tank realmente nasce e são reiniciados quando a rodada começa a valer. Nada é mostrado durante o ready-up ou pausas.

**Objetivo** — Dar aos dois times um aviso justo e consistente de que o tank está chegando, em vez de depender de as pessoas decorarem os pontos de spawn.

**ConVars** — Nenhuma (lê `versus_boss_buffer` e os dados de porcentagem dos bosses).

**Comandos** — Nenhum.

**Como configurar** — Não precisa de configuração; basta carregá-lo. Requer os includes `l4d2_boss_percents` / `readyup` / `pause` na compilação (já presentes neste repositório).

---

## l4d2_spec_lister

**Fonte:** [`scripting/l4d2_spec_lister.sp`](../../addons/sourcemod/scripting/l4d2_spec_lister.sp) · **Versão:** 2.0.0

**O que faz** — Permite que um espectador escolha a voz de qual time quer ouvir (padrão: todos). `!hear` sem argumento abre um menu (*"Who do you want to hear?"*) com as opções *Survivors + spectators*, *Infected + spectators*, *Spectators only* e *Everyone*; ou passe um argumento direto (`!hear survivors|infected|spectators|all`), que confirma com *"You are now hearing: {choice}."* Os outros espectadores são sempre ouvidos. A escolha não tem efeito enquanto o `sv_alltalk` está ligado. 15 segundos depois que um mapa começa (só na primeira rodada), os espectadores recebem uma dica sobre o `!hear` quando `l4d2_spec_lister_hint` é `1`. Admins têm um modo de transmissão (`sm_broadcast`): enquanto ligado, todos ouvem o admin (*"{admin} is now talking to everyone."* / *"{admin} stopped talking to everyone."*).

**Objetivo** — Melhorar a experiência de assistir e narrar, permitindo isolar a comunicação de um time sem deixar de ouvir os outros espectadores.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_spec_lister_hint` | `1` | Mostra aos espectadores uma dica sobre o comando `!hear`. `0`:esconder, `1`:mostrar |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `sm_hear` | todos (espectadores) | Escolhe quem você ouve como espectador. Sem argumento abre o menu; argumento opcional: `survivors` / `infected` / `spectators` / `all` |
| `sm_broadcast` | `ADMFLAG_CHAT` | Liga/desliga o modo de transmissão — enquanto ligado, todos ouvem você |

**Como configurar** — Defina `l4d2_spec_lister_hint` no `shared_settings.cfg` (o `zonemod` define como `0`).

---

## l4d2_forced_names

**Fonte:** [`scripting/l4d2_forced_names.sp`](../../addons/sourcemod/scripting/l4d2_forced_names.sp) · **Versão:** 1.1.0

**O que faz** — Vincula SteamIDs específicos a um nome fixo. Um jogador vinculado recebe o nome ao entrar e, se trocar de nome, volta imediatamente para o nome fixo. Os formatos de id `STEAM_0` e `STEAM_1` são aceitos. Com `l4d2_forced_names_hub 1`, ele também lê a lista mantida no PlayStats Hub (**Administração > Nomes forçados**, `GET <playstats_url>/api/forced-names` com o `playstats_token`) quando as configs rodam e no começo de cada round, e junta com o arquivo: quando os dois têm o mesmo jogador, vale o nome do hub. Se o hub não responder, ele mantém a última lista lida.

**Objetivo** — Manter jogadores conhecidos com um nome consistente e reconhecível — útil para a integridade das estatísticas/ranking e para a moderação.

**ConVars**

| ConVar | Padrão | Descrição |
|---|---|---|
| `l4d2_forced_names_hub` | `0` | `1` também lê os nomes forçados do PlayStats Hub; este servidor deixa em `1` no `shared_cvars.cfg`. |

**Comandos** — Nenhum.

**Como configurar** — Edite o [`configs/forced_names.cfg`](../../addons/sourcemod/configs/forced_names.cfg), um par `"<steamid>" "<name>"` por jogador, no formato KeyValues:

```
"ForcedNames"
{
	"STEAM_0:0:90628109" "Altair" // https://steamcommunity.com/profiles/76561198141521946
}
```

O plugin lê este arquivo com a API `KeyValues` (não com `exec`), ao iniciar e a cada execução de config — não precisa recarregar manualmente, e nomes com unicode não são cortados como seriam em um cfg executado com `exec`.

---

Os jogadores deste servidor ficam no hub; o arquivo tem só um exemplo.

## l4d2_campaign_vote

**Fonte:** [`scripting/l4d2_campaign_vote.sp`](../../addons/sourcemod/scripting/l4d2_campaign_vote.sp) · **Versão:** 1.0.1

**O que faz** — Permite que qualquer jogador navegue por todas as campanhas instaladas — oficiais e customizadas — e inicie uma votação de troca de mapa por um menu, sem precisar de permissão de admin. Digitar `!votecampaign` (ou `!votecamp`) abre um menu com o título *"Choose a campaign to start a map change vote:"* listando todas as campanhas em ordem alfabética. A lista é montada lendo os arquivos `missions/*.txt` de dentro dos addons VPK montados (pelo sistema de arquivos da Valve), então sempre reflete o que está realmente instalado. As 14 campanhas oficiais aparecem com o nome em inglês (Dead Center, Dark Carnival, …); campanhas customizadas aparecem com o título do próprio VPK. Selecionar um item executa `callvote changemission <Name>` como se o jogador tivesse digitado, iniciando a votação padrão de troca de campanha. Se a lista de campanhas não puder ser lida, o jogador recebe *"Could not read the campaign list."*

**Objetivo** — Dar aos jogadores uma forma simples e independente de propor uma troca de campanha pela votação nativa do jogo, incluindo campanhas customizadas.

**ConVars** — Nenhuma.

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `sm_votecampaign` / `sm_votecamp` | todos | Abre o menu de campanhas e inicia uma votação de troca de mapa para a campanha escolhida |
| `sm_listcampaigns` | `ADMFLAG_CHANGEMAP` | Mostra no console o nome bruto e o DisplayTitle de cada campanha encontrada na pasta missions |
| `sm_refreshcampaigns` | `ADMFLAG_CHANGEMAP` | Recarrega o `campaign_vote.cfg` e limpa a lista de campanhas em cache para que ela seja lida de novo na próxima abertura do menu |

**Como configurar** — Opcionalmente edite o [`configs/campaign_vote.cfg`](../../addons/sourcemod/configs/campaign_vote.cfg) (formato KeyValues) para esconder campanhas do menu (`IgnoredCampaigns`) ou trocar o título exibido de uma campanha (`CustomTitles`); `<name>` precisa ser exatamente o `Name` bruto da missão (veja `sm_listcampaigns`). O arquivo é lido de novo a cada execução de config. Os textos mostrados aos jogadores (título do menu e mensagens) ficam em [`addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt`](../../addons/sourcemod/translations/l4d2_campaign_vote.phrases.txt) (inglês, português e espanhol). A votação `changemission` precisa estar habilitada nas configurações de votação do servidor para a votação realmente começar.

---

## l4d2_vote_kick

**Fonte:** [`scripting/l4d2_vote_kick.sp`](../../addons/sourcemod/scripting/l4d2_vote_kick.sp) · **Versão:** 1.0.0

**O que faz** — Toma o lugar do voto de expulsão do jogo, que nunca começa. O jogador abre a votação pelo menu do jogo (`Esc` → convocar votação → expulsar) ou com `!kickvote`, que lista os jogadores dos dois times.

- A votação só começa com os dois times completos (`survivor_limit` de cada lado). Só vota quem está num time, e quem abre já vota Sim.
- Passa quando os votos Sim de **cada** time são mais que `l4d2_vote_kick_percentage` dos jogadores dele: num 4x4, 3 sobreviventes e 3 infectados. Quem não vota, ou sai durante a votação, não conta como Sim.
- O jogador a expulsar também vota e conta no time dele, a não ser que `l4d2_vote_kick_count_target` seja `0`: aí esse time precisa de 2 de 3.
- O expulso não consegue se conectar por `l4d2_vote_kick_block_minutes`, e sair durante a votação não evita isso. Não é um ban: fica na memória, só deste servidor, e acaba se o servidor reiniciar ou descarregar a config.
- Não há voto de expulsão em jogo de campeonato.

O plugin liga `sv_vote_issue_kick_allowed`, para o menu do jogo oferecer a votação, e desliga quando é descarregado. Toda votação e a contagem dela vão para o log do SourceMod. Outros plugins ficam sabendo quem foi expulso pelo `include/l4d2_vote_kick.inc`: o `l4d2_abandon` não conta esse jogador como quem saiu da partida.

**Objetivo** — Deixar os jogadores tirarem quem está estragando a partida sem um administrador, e sem que um time faça isso sozinho.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_vote_kick_percentage` | `50` | Os votos Sim de cada time precisam ser mais que esta porcentagem dos jogadores dele |
| `l4d2_vote_kick_count_target` | `1` | `1` = o jogador a expulsar vota e conta no time; `0` = fica de fora |
| `l4d2_vote_kick_duration` | `20` | Duração da votação, em segundos (5 a 60) |
| `l4d2_vote_kick_block_minutes` | `5` | Minutos em que o expulso não consegue se conectar (`0` = pode voltar na hora) |
| `l4d2_vote_kick_cooldown` | `180` | Segundos que o jogador espera depois de abrir uma votação para abrir outra |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-----------|
| `sm_kickvote [jogador]` / `sm_expulsar [jogador]` | jogadores dos times | Vota para expulsar o jogador; sem nome, abre a lista |

**Como configurar** — As cinco ConVars em `shared_cvars.cfg`.

---

## l4d2_lerp_advisor

**Fonte:** [`scripting/l4d2_lerp_advisor.sp`](../../addons/sourcemod/scripting/l4d2_lerp_advisor.sp) · **Versão:** 2.0.0

**O que faz** — Funciona junto com o `lerpmonitor`: **não** altera as configurações de ninguém (o servidor não pode forçar CVars do cliente), apenas *orienta*. Quando um jogador conecta (cerca de 5 segundos depois de ser autorizado e estar no servidor) ou entra no time dos sobreviventes/infectados, o plugin verifica o lerp dele e, se estiver fora da faixa permitida, mostra uma mensagem curta de duas linhas — um título colorido (*"Invalid lerp! Paste this in the game console:"*) seguido dos comandos exatos que o jogador deve colar no console do jogo (a linha de comandos fica sem cor para copiar/colar sem problemas, e também é repetida no console dele). As verificações ao conectar acontecem mesmo com o jogador como espectador, então ele é avisado antes de tentar jogar. A orientação só aparece durante o ready-up (quando o `readyup` está carregado), e um intervalo de 3 segundos evita mensagens duplicadas.

O valor do lerp e a faixa válida vêm **inteiramente do `lerpmonitor`** — o lerp atual vem do native `LM_GetCurrentLerpTime` e os limites das CVars `sm_min_lerp` / `sm_max_lerp` dele — então mudar os limites lá muda automaticamente quando este aviso aparece, sem nada para atualizar aqui. Se o `lerpmonitor` não estiver carregado, o plugin fica em silêncio.

**Objetivo** — Dar aos jogadores com lerp ruim/padrão uma solução clara e independente, em vez de apenas serem movidos para espectador pelo `lerpmonitor`, sem duplicar nada da lógica de detecção dele.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_lerp_advisor_enabled` | `1` | Ativa / desativa a mensagem de orientação |

Os comandos sugeridos (`cl_interp 0; cl_interp_ratio 0; rate 100000; cl_cmdrate 100; cl_updaterate 100`) estão fixos no código do plugin, então são mostrados ao jogador por inteiro (um valor de CVar definido via `confogl_addcvar` seria cortado no primeiro `;`).

**Comandos** — Nenhum.

**Como configurar** — Defina `l4d2_lerp_advisor_enabled` no `shared_cvars.cfg`. Requer o `lerpmonitor` carregado (ele fornece o valor do lerp e a faixa `sm_min_lerp` / `sm_max_lerp`). Os textos mostrados aos jogadores ficam em [`addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt`](../../addons/sourcemod/translations/l4d2_lerp_advisor.phrases.txt) (inglês, português e espanhol).

---

## l4d2_fix

**Fonte:** [`scripting/l4d2_fix.sp`](../../addons/sourcemod/scripting/l4d2_fix.sp) · **Versão:** 1.0.4

**O que faz** — `!fix` abre um menu para os próprios jogadores resolverem, durante o jogo, problemas que antes só um admin resolvia: a vida de um sobrevivente, uma pills, um sobrevivente caído ou a vida do Tank. O menu tem quatro opções:

| Opção | O que faz |
|---|---|
| Ajustar a vida de um sobrevivente | Lista os sobreviventes de pé com a vida total atual e, se houver, quanto dela é temporária (*"Feeh: 57 HP (20 temp)"*) e oferece: deixar tudo permanente (permanente + temporária, até a vida máxima), definir a vida permanente ou definir a vida temporária. As duas últimas abrem um submenu com 100, 90, 80, 70, 60 e 50; na temporária fica 1 de vida permanente e o resto temporária (100 = 1 + 99). Um valor que não mudaria nada aparece desativado. Para quem não é admin, o submenu só mostra os valores que não baixam a vida: a vida permanente e o total (permanente + temporária) não podem ficar menores, para o time que vota não conseguir tirar vida de ninguém |
| Dar pills para um sobrevivente | Lista só os sobreviventes sem pills nem adrenalina e dá uma `weapon_pain_pills` |
| Levantar um sobrevivente caído | Lista os sobreviventes incapacitados ou pendurados na borda e levanta com o revive do próprio jogo (`L4D_ReviveSurvivor`), que conta como uma queda (pode deixar o jogador no preto e branco). Não aparecem os que estão presos por um infectado, sendo levantados por um colega ou caindo da borda |
| Restaurar a vida do Tank | Só aparece com um Tank vivo. Lista os Tanks com a vida atual e a máxima e volta a vida para o máximo (`m_iMaxHealth`) |

As três primeiras opções valem só para sobreviventes (bots incluídos). Quando não há ninguém para uma opção, ela aparece desativada com *"(indisponível agora)"*. Depois de escolher, um menu de confirmação mostra o pedido (*"!fix: dar pills para Feeh?"*).

- **Jogadores** começam uma votação de Sim/Não do jogo (F1/F2) que **só o time adversário vê e vota**: os infectados votam os pedidos para sobreviventes, e os sobreviventes votam o pedido de vida do Tank. Quem pede e está no time que vota já entra com Sim. A votação passa com mais Sim do que Não entre os votos desse time; sem votos, não passa. Antes de aplicar, o plugin confere de novo se o pedido ainda faz sentido (o round continua valendo, sem pausa, e o jogador continua vivo, caído, sem pills etc.). Se não fizer, avisa que a situação mudou e não aplica.
- **Admins** (override `sm_fix_admin`, padrão flag slay) aplicam na hora, sem votação, de qualquer time (inclusive espectador) e a qualquer momento, inclusive no ready-up.

O chat avisa todo mundo, no idioma de cada um, quando um pedido começa, passa, é recusado ou é aplicado por um admin, e cada ação fica no log do SourceMod (`LogAction`). O título da votação na tela usa o idioma do servidor.

Um jogador não consegue pedir: como espectador, no ready-up, com o round encerrado, com o jogo pausado, com outra votação em andamento ou durante a espera entre votações do servidor, antes de terminar o seu próprio tempo de espera (`l4d2_fix_cooldown`), quando o time beneficiado já recebeu `l4d2_fix_round_limit` pedidos aprovados no round e quando não há nenhum jogador humano no time que vota. A votação é cancelada se o round ou o mapa acabar.

**Objetivo** — Deixar os jogadores corrigirem sozinhos, com o aval do time adversário, situações em que alguém foi prejudicado durante o jogo, sem depender de um admin online, e centralizar essas ações num comando só para os admins.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_fix_enabled` | `1` | `1` = os jogadores pedem por votação; `0` = só os admins usam o `!fix` |
| `l4d2_fix_vote_duration` | `15` | Duração da votação, em segundos (5 a 60) |
| `l4d2_fix_cooldown` | `300` | Segundos que um jogador espera depois de começar uma votação para começar outra |
| `l4d2_fix_round_limit` | `1` | Pedidos aprovados por votação que cada time pode receber por round (`0` = sem limite). O que um admin aplica não conta |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `sm_fix` | todos (sobreviventes e infectados) | Abre o menu. Para quem tem o override `sm_fix_admin`, aplica sem votação |

**Como configurar** — Defina as ConVars no `shared_cvars.cfg`. Para mudar quem aplica sem votação, ajuste o override `sm_fix_admin` no `admin_overrides.cfg`. Precisa do `left4dhooks` e da extensão `builtinvotes`; usa o `readyup` e o `pause` quando eles estão carregados. Os textos ficam em [`addons/sourcemod/translations/l4d2_fix.phrases.txt`](../../addons/sourcemod/translations/l4d2_fix.phrases.txt) (inglês, português e espanhol).

---

# Plugins de estatísticas (l4d2-playstats-hub)

Os plugins do L4D2 PlayStats Hub, com as traduções deles e o `configs/weapon_skins.cfg`, não ficam neste repositório. Eles são mantidos no [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub), junto com o site com que conversam, o l4d2.com.br; a lista deles está em [Os plugins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/README.pt.md#os-plugins), no guia do hub. O `l4d2_playstats`, plugin do Competitive Rework que grava os arquivos de estatísticas, continua aqui. Desde a versão 1.1.5 ele os grava em `addons/sourcemod/logs/<id>/` quando `l4d2_server_id` tem um valor válido (letras, dígitos, `-` e `_`), criando a pasta (desde a 1.1.6 um erro é registrado, uma vez por pasta, quando ela não pode ser criada), e em `logs/` caso contrário, para os arquivos de cada servidor de jogo da máquina ficarem separados; o `l4d2_playstats_sync` lê a mesma pasta. Desde a 1.1.7 ele tem espaço para 200 mapas seguidos sem o servidor ficar vazio, em vez de 48: acima do limite ele para de gravar os arquivos.

- **Deploy** — a cada deploy, o pipeline deste repositório ([`azure-pipelines.yml`](../../azure-pipelines.yml)) baixa o `l4d2-playstats-hub-plugins.zip` da [última release do hub](https://github.com/altair-sossai/l4d2-playstats-hub/releases/latest) e copia a pasta `addons` dele por cima do servidor. `l4d2_gameinfo_sync`, `l4d2_weapon_skins`, `l4d2_bans` e `l4d2_admins` vão para `plugins/` (carregamento automático); os outros vão para `plugins/optional/`. O mesmo pipeline traz o `l4d2_stream_camera` e o `l4d2_stream_hud`, a câmera e a HUD das transmissões, da branch `main` do [L4D2 Match Stream](https://github.com/altair-sossai/l4d2-match-stream), para `plugins/`. Além dos commits deste repositório, o deploy roda sozinho a cada release do hub e a cada mudança desses plugins na `main` do L4D2 Match Stream. O `l4d2-anti-cheat`, o plugin do anti-cheat, não vem neste deploy: o repositório dele o coloca em `plugins/`, e aqui ele só é carregado e configurado.
- **Carregamento** — o `cfg/cfgogl/<mod>/shared_plugins.cfg` carrega os plugins, como antes.
- **Configurações que ficam aqui** — as ConVars de cada modo no `shared_cvars.cfg` (`ranking_show_motd_panel`, `patent_icon_*`, `gameinfo_*`, `weapon_skins_*`).
- **Endereço do site** — o `cfg/server.cfg` define `playstats_url "https://l4d2.com.br"` (o endereço que os plugins chamam), `playstats_public_url "https://l4d2.com.br"` (o endereço que os jogadores leem no chat) e `l4d2_web_url` (lido pelo plugin do anti-cheat). Os `shared_cvars.cfg` do ZoneMod e do NeoMod definem `playstats_ingame_url "http://unsafe.l4d2.com.br"` (o mesmo site por HTTP simples, para o navegador do jogo), porque essa ConVar só existe depois que o modo de partida carrega o `l4d2_ranking.smx`.
- **Segredos** — fora do repositório. O pipeline grava um `cfg/server_secrets_<publicId>.cfg` por token de `PLAYSTATS_TOKENS`, e o `cfg/<publicId>.cfg` o executa. A API do anti-cheat também aceita o servidor de jogo pelo `playstats_token`, então não existe uma chave própria do anti-cheat. Para rotacionar um token, gere uma chave nova para o servidor no hub, troque o `PLAYSTATS_TOKENS` e faça o deploy de novo. Veja [Vários servidores de jogo](../maintenance/game-servers.pt.md).
- **Removidos** — as ConVars antigas `playstats_access_token` e `ranking_url`, e o `playstats_url` apontando para a API antiga do PlayStats.

O que cada plugin faz, as ConVars e os comandos: [Conectando um servidor de jogo](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/game-server.pt.md) e a [pasta de plugins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/README.pt.md) do hub. Para jogadores e admins: [loja de skins](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/skin-shop.pt.md), [servidor ao vivo](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/live-server.pt.md), [patentes](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/patents.pt.md) e [páginas dentro do jogo](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/in-game-pages.pt.md).

---

# Plugins adaptados (terceiros)

## l4d2_mix (adaptado)

> **Não é obra original.** Este plugin foi criado por **Luckylock (LuckyServ)** — repositório original: <https://github.com/LuckyServ/>. A cópia neste repositório foi **modificada com correções e ajustes para este servidor** (integração com a fila, mensagens traduzidas/localizadas e ajustes de comportamento). Todo o crédito pelo plugin original é do seu autor.

**Fonte (versão deste servidor):** [`scripting/l4d2_mix.sp`](../../addons/sourcemod/scripting/l4d2_mix.sp) · **Versão:** 5.3.0

**O que faz** — Conduz um "mix": os jogadores votam para começar, todos são movidos para espectador, os capitães são escolhidos por votação e os capitães escolhem seus times por menus no jogo. Mensagens que os jogadores veem (com o prefixo *"Mix Manager:"*):

- Um mix só pode ser iniciado durante o ready-up de um novo jogo (placar 0–0), com os dois times cheios (*"Both teams must be full to start a mix."*).
- Qualquer um que esteja em um time pode usar `!mix` para votar pelo início. O progresso aparece conforme os votos chegam (*"{player} has voted to start a mix. (votes needed: {n})"*), e o mix começa quando votos suficientes são atingidos (*"Started by vote."*) ou quando um admin o inicia (*"Started by admin {name}."*). Depois de cada mix concluído, o próximo no mesmo ready-up precisa de `l4d2_mix_additional_players_after_mix` votos a mais.
- `!mix <captain1> <captain2>` propõe dois capitães (jogadores nos times, pelo nome ou começo do nome) e inicia uma votação de sim/não entre os jogadores nos times (*"{player} proposed {a} and {b} as captains."*); ela passa com mais da metade deles votando Sim (*"Captains approved!"*). Um admin que usa esse formato inicia o mix com esses capitães na hora.
- Proteções contra estados inválidos: *"Mix has already started."*, *"A mix cannot be started during a live round."*, *"You cannot start a mix as a spectator."*, *"Mix is not available in 1v1 matches."*
- Durante a escolha, os jogadores não podem entrar sozinhos em um time: *"You cannot join a team without being picked."*
- `!rmix` começa um mix pelo ranking da comunidade em vez de capitães, com as mesmas verificações e os mesmos votos necessários do `!mix` (*"{jogador} quer iniciar o mix pelo ranking da comunidade. Digite !rmix para votar (votos necessários: {n})."*). Com votos suficientes, o chat diz *"Iniciando o mix com base no ranking da comunidade..."* e o plugin pede ao site (`POST <playstats_url>/api/community/mix`, com o `playstats_token`) dois times equilibrados. Todos vão para espectador, cada jogador é movido para o seu time e o chat mostra uma linha por time (*"Sobreviventes: a | b | c | d"* e *"Infectados: e | f | g | h"*), com os nomes na cor do time. Um nome longo é cortado depois de 12 caracteres (9 quando os times têm 5 jogadores ou mais), sem "..", e um pouco antes se precisar para a linha caber no chat. Se algum jogador ainda não estiver no ranking da comunidade, o chat mostra quem é e o mix não começa; se o site não responder, ele sugere o `!mix`. Começar um aumenta os votos necessários para o próximo mix, como o `!mix`. Precisa do [REST in Pawn](https://github.com/ErikMinekus/sm-ripext) e do módulo do ranking da comunidade ligado no site.
- Cada capitão tem `l4d2_mix_pick_time` segundos para cada escolha, mostrados no título do menu. Quando o tempo acaba, um dos jogadores disponíveis é sorteado e o chat avisa (*"{capitão} não escolheu a tempo: {jogador} foi sorteado."*).
- Se um jogador dos times sair enquanto os times são escolhidos, o mix é cancelado e isso conta na hora como abandono.
- Depois que os times fecham e até o jogo começar, quem sai tem `l4d2_mix_abandon_return_time` segundos para voltar (*"{jogador} saiu: {n} s para voltar."*). Em cada mix, só conta o primeiro que não voltar. Isso termina quando o jogo começa, o mapa muda ou outro mix é iniciado, mas quem saiu antes disso ainda precisa voltar a tempo. `l4d2_mix_abandon_until_live 0` desliga essa parte.
- Na primeira vez, o jogador recebe um aviso. Abandonar de novo dentro de `l4d2_mix_abandon_warning_time` minutos, mesmo com partidas no meio, dá ban de `l4d2_mix_abandon_ban_time` minutos. Cada servidor guarda os próprios avisos, que se perdem quando ele esvazia ou o plugin é carregado de novo.
- Um jogador expulso do servidor não conta como abandono, a não ser que `l4d2_mix_abandon_count_kicks` seja `1`.
- O `sm_kickspecs` fica bloqueado durante um mix e por `l4d2_mix_kickspecs_block_time` segundos depois que ele termina.
- Um admin pode pará-lo com `!stopmix` (*"Stopped by admin {name}."*); usar esse comando quando nada está em andamento retorna *"No mix is currently in progress."*

**Objetivo** — Oferecer uma escolha de times justa, baseada em capitães, para jogos pug/mix, conduzida pelos próprios jogadores e com possibilidade de intervenção de admin.

**ConVars**

| ConVar | Padrão | Descrição |
|--------|---------|-------------|
| `l4d2_mix_start_votes` | `2` | Número de votos necessários para iniciar um mix (1–8) |
| `l4d2_mix_additional_players_after_mix` | `2` | Jogadores extras que precisam votar depois de cada mix iniciado, antes de o jogo começar (`0` desativa) |
| `l4d2_mix_pick_time` | `60` | Segundos que o capitão tem para cada escolha; depois disso, um dos jogadores disponíveis é sorteado (`0` = sem limite) |
| `l4d2_mix_kickspecs_block_time` | `40` | Segundos depois do fim de um mix durante os quais o `sm_kickspecs` fica bloqueado (`0` desativa) |
| `l4d2_mix_abandon_ban_time` | `30` | Minutos de ban para um jogador que abandona um mix pela segunda vez (`0` desativa o ban) |
| `l4d2_mix_abandon_warning_time` | `360` | Minutos que o aviso do primeiro mix abandonado continua valendo |
| `l4d2_mix_abandon_until_live` | `1` | Se sair depois que os times fecham e antes de o jogo começar conta como abandono (`0` = só enquanto os times são escolhidos) |
| `l4d2_mix_abandon_return_time` | `120` | Segundos que quem saiu depois que os times fecharam tem para voltar antes de contar (`0` = conta na hora) |
| `l4d2_mix_abandon_count_kicks` | `0` | Se um jogador expulso do servidor conta como abandono |
| `l4d2_mix_captain_vote_duration` | `20` | Segundos que a votação de proposta de capitães (`!mix <captain1> <captain2>`) fica aberta |

**Comandos**

| Comando | Acesso | Descrição |
|---------|--------|-------------|
| `sm_mix` | todos | Vota para iniciar um mix; um admin com `ADMFLAG_CHANGEMAP` o inicia na hora |
| `sm_mix <captain1> <captain2>` | todos | Propõe dois capitães e inicia uma votação entre os jogadores nos times; um admin inicia o mix com eles na hora |
| `sm_mix <captain>` | `ADMFLAG_CHANGEMAP` | Inicia o mix com esse jogador como primeiro capitão; o segundo capitão é votado normalmente |
| `sm_rmix` | todos | Vota para começar um mix com os times divididos pelo ranking da comunidade; um admin com `ADMFLAG_CHANGEMAP` começa na hora |
| `sm_stopmix` | `ADMFLAG_CHANGEMAP` | Para o mix atual |

**Como configurar** — Defina as ConVars no `shared_cvars.cfg`, por exemplo `confogl_addcvar l4d2_mix_start_votes 2`. Para mudar quem começa um mix sem votação, ajuste o override `sm_mix_admin` no `admin_overrides.cfg` (padrão flag change map).

---

## annoyance_exploit_fixes (adaptado)

> **Não é obra original.** Este plugin foi criado por **Sir** como parte do [SirPlease/L4D2-Competitive-Rework](https://github.com/SirPlease/L4D2-Competitive-Rework). A cópia neste repositório foi **modificada com uma correção para este servidor** (bloqueio do `bugpause`, veja abaixo). Todo o crédito pelo plugin original é do seu autor.

**Fonte (versão deste servidor):** [`scripting/annoyance_exploit_fixes.sp`](../../addons/sourcemod/scripting/annoyance_exploit_fixes.sp) · **Versão:** 0.2.1

**O que faz** — Uma coletânea de pequenas correções para comportamentos irritantes/exploráveis dos clientes. Originalmente: bloqueia uma votação enquanto uma nova votação ainda não é permitida (*"A vote can't be called right now, try again in {n}s!"*), bloqueia votações de kick que não miram um colega de time, bloqueia o auto-kick e (em jogos CEDAPug) bloqueia votações de voltar ao lobby/trocar de campanha no meio da partida. A cópia deste servidor também bloqueia por completo o comando nativo `bugpause` do cliente, sempre, para todos os clientes. O `bugpause` é disparado quando um jogador abre a janela "Report a Bug" embutida do L4D2 — um recurso antigo cujos relatórios a Valve não lê mais — e a engine transmite uma notificação no chat sem nenhum limite de frequência, então um jogador pode associar uma tecla a ele e inundar o chat de todos ([Valve issue #2765](https://github.com/ValveSoftware/Source-1-Games/issues/2765)). Como o recurso não serve mais para nada, o bloqueio é incondicional.

**Objetivo** — Fechar pequenas formas de os clientes atrapalharem ou irritarem outros jogadores, incluindo o flood de chat pelo `bugpause`.

**ConVars** — Nenhuma.

**Comandos** — Intercepta `callvote` e `bugpause` (nenhum comando novo registrado).

**Como configurar** — Não precisa de configuração; carregado para o servidor inteiro pelo [`cfg/generalfixes.cfg`](../../cfg/generalfixes.cfg) (`sm plugins load fixes/annoyance_exploit_fixes.smx`), independentemente de qual modo está ativo.
