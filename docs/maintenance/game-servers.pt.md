# Vários servidores de jogo

🌐 [English](game-servers.md) | **Português** | [Español](game-servers.es.md)

A máquina pode rodar mais de um servidor de jogo ao mesmo tempo, cada um na sua porta. Todos usam a mesma instalação do jogo (`/home/steam/l4d2`) e a mesma pasta `addons/sourcemod`, então cada plugin, config e atualização chega a todos de uma vez.

## ID do servidor

Cada servidor de jogo é identificado pelo seu **`PublicId` no L4D2 PlayStats Hub**: o ID em texto do servidor no hub, que nunca muda e é o prefixo do token dele (`<publicId>:<chave>`).

| Porta | PublicId | Nome |
|-------|----------|------|
| `27015` | `l4d2-com-br-competitive` | l4d2.com.br \| Competitive |
| `27016` | `l4d2-com-br-competitive-2` | l4d2.com.br \| Competitive #2 |

O ID chega aos plugins pela ConVar `l4d2_server_id`, definida na config de cada servidor.

## O que cada servidor tem de próprio

| Item | Onde |
|------|------|
| Config | `cfg/<publicId>.cfg`, passado ao jogo com `+servercfgfile`. Executa o `server.cfg` (comum) e depois define `hostname`, `sv_search_key`, `l4d2_server_id` e executa o `server_secrets_<publicId>.cfg` |
| Segredos | `cfg/server_secrets_<publicId>.cfg` (`rcon_password` e `playstats_token`), gravado pelo pipeline de deploy, permissão `600` |
| Arquivos de estatísticas | `addons/sourcemod/logs/<publicId>/`, gravados pelo `l4d2_playstats` e enviados pelo `l4d2_playstats_sync` |
| Fila de jogadores | `addons/sourcemod/data/l4d2_queue_<publicId>.txt`, mantida pelo `l4d2_queue` |
| Porta | a linha do servidor no [`bash/servers.conf`](../../bash/servers.conf) |

Todo o resto (`cfg/server.cfg`, as configs de partida, os plugins e os bans, que ficam no hub) é comum. O `cfg/banned_user.cfg` é mantido vazio pelo deploy (o arquivo vazio do repositório o sobrescreve): os bans são aplicados pelo `l4d2_bans` através do hub, não por `banid`/`writeid`.

## `bash/servers.conf`

Lista os servidores que o [`start-all.sh`](../../bash/start-all.sh) inicia e o [`stop-all.sh`](../../bash/stop-all.sh) para, um por linha, no formato `<porta> <publicId> <mapa>`. Linhas que começam com `#` e linhas vazias são ignoradas. Os dois servidores estão ativos:

```
27015 l4d2-com-br-competitive c2m1_highway
27016 l4d2-com-br-competitive-2 c2m1_highway
```

- O [`bootstrap.sh`](../../bash/bootstrap.sh) (executado no boot pelo crontab) executa o `permissions.sh` e o `audit.sh`, aplica o firewall e executa o `start-all.sh`.
- O [`update.sh`](../../bash/update.sh) executa o `stop-all.sh`, atualiza o jogo e executa o `start-all.sh`. Ele não executa o `bootstrap.sh`, então nunca mexe no firewall (`iptables.sh`): o pipeline de atualização o executa por SSH, e o firewall só é aplicado no boot.
- O pipeline de atualização ([`devops/l4d2-update.yml`](../../devops/l4d2-update.yml)) confere se todas as portas do `servers.conf` estão escutando depois da atualização.
- O [`start.sh`](../../bash/start.sh) `<porta> <mapa> <publicId>` inicia um único servidor, com `+servercfgfile <publicId>.cfg`; ele se recusa a iniciar quando a porta, o mapa ou o publicId não são válidos (dígitos; letras, dígitos e `_`; letras minúsculas, dígitos e `-`) ou quando o `cfg/<publicId>.cfg` ou o `cfg/server_secrets_<publicId>.cfg` não existe. O `start-all.sh` confere o mesmo e pula linhas com porta ou publicId repetidos. O [`stop.sh`](../../bash/stop.sh) `<porta>` para um único servidor.

> Não execute o `bootstrap.sh` nem o `iptables.sh` manualmente por SSH: eles recriam o firewall e podem bloquear o seu acesso à máquina. Para reiniciar um servidor de jogo, use `stop.sh <porta>` e `start.sh <porta> <mapa> <publicId>`, com o servidor vazio.

O firewall ([`iptables.sh`](../../bash/iptables.sh)) já libera as portas `27015:27016`. Um terceiro servidor precisaria de uma faixa maior ali, aplicada no próximo boot.

## Usuário do jogo

Os servidores de jogo não rodam como root. O [`start.sh`](../../bash/start.sh) inicia o `srcds_run` pelo `setpriv` com o usuário `l4d2`, sem capabilities, sem `sudo` e com `no_new_privs`, então uma falha no motor do jogo não consegue tomar a máquina. O `screen` e o `nice -n -20` continuam com o root, então o `stop.sh` e o pipeline de atualização funcionam como antes.

### Pasta do jogo somente leitura

O [`permissions.sh`](../../bash/permissions.sh) cria o usuário (usuário de sistema, sem login, com home `/home/l4d2`) e deixa a pasta do jogo `/home/steam/l4d2` inteira com o root e somente leitura para o jogo: binários, plugins, extensões, gamedata, configs e os scripts de `bash/`. Um código executado dentro do jogo não consegue alterar um plugin para continuar ativo depois de um restart nem colocar uma biblioteca ao lado dos binários. O jogo só escreve em:

| Caminho | O quê |
|---------|-------|
| `left4dead2/logs/`, `left4dead2/addons/sourcemod/logs/` | Logs do jogo e do SourceMod, e os arquivos de estatística |
| `left4dead2/addons/sourcemod/data/` | Fila, admins, caches do anti-cheat e das skins, banco do clientprefs |
| `left4dead2/downloads/` | Arquivos enviados pelos jogadores (desligado desde o `sv_allowupload 0`) |
| `steam_appid.txt`, `left4dead2/addonlist.txt`, `left4dead2/stats.txt`, `left4dead2/modelsounds.cache` | Arquivos que o jogo reescreve ao iniciar |

Os `cfg/server_secrets_<publicId>.cfg` ficam com o root, grupo `l4d2` e permissão `640`, então o jogo os lê e mais ninguém. O `security_webhook.txt` fica com o root e `600`.

O `start.sh` o executa antes de cada início, o `bootstrap.sh` no boot, o deploy depois de extrair os arquivos e o pipeline de sincronização de mapas depois dos mapas. Ele só muda o que ainda não está certo, então leva uma fração de segundo. Um plugin que precise escrever em outro lugar (por exemplo, o primeiro `cfg/sourcemod/<plugin>.cfg` do `AutoExecConfig`) não consegue: comite esse arquivo no repositório ou acrescente a pasta em `writable_dirs` no `permissions.sh`. A atualização automática do SourceMod está desligada (`DisableAutoUpdate` no `core.cfg`): o gamedata vem só do repositório.

### Tráfego de saída

O firewall limita o que o usuário `l4d2` pode abrir para a internet, por IPv4 e IPv6 (chain `GAME_OUTPUT` do `iptables` e do `ip6tables`): respostas a conexões, UDP saindo das portas do jogo, DNS, TCP `80`, `443` e `27000:27100` (Steam), UDP `27000:27100` e, só por IPv4, qualquer porta dos `TRUSTED_HOSTS` (a máquina do PlayStats e do anti-cheat). O resto é recusado e registrado como `OUT-DROP`:

```bash
sudo grep "OUT-DROP" /var/log/l4d2-firewall.log
```

Um plugin que precise de outra porta ou outro host entra em `GAME_OUTPUT_TCP_PORTS`, `GAME_OUTPUT_UDP_PORTS` ou `TRUSTED_HOSTS` no `iptables.sh`, aplicado no próximo boot. O root e os outros usuários não são limitados.

Os servidores de jogo só escutam em IPv4, então o IPv6 só aceita SSH (com o mesmo limite de conexões novas do IPv4), ICMPv6 (de que o IPv6 precisa para funcionar) e respostas; o resto é descartado.

### Alerta de programas inesperados

O [`audit.sh`](../../bash/audit.sh) (executado no boot e pelo deploy) instala o `auditd` quando falta e registra todo programa que o usuário `l4d2` executa (chave `l4d2_exec`). A cada 5 minutos o [`exec-check.sh`](../../bash/exec-check.sh) (`/etc/cron.d/l4d2-exec-check`) lê os registros novos e os compara com o que o jogo executa normalmente: `srcds_run` (`dash`), `srcds_linux`, `dirname`, `id`, `date`, `sleep`, `cat` e `rm`. Qualquer outro é um sinal forte de exploit e vai para `/var/log/l4d2-security.log`, para o log do sistema (`l4d2-security`) e, quando a variável secreta `SECURITY_WEBHOOK_URL` existe, para esse webhook do Discord:

```bash
sudo cat /var/log/l4d2-security.log
sudo ausearch --input-logs -k l4d2_exec --format text | tail
```

## Variável secreta `PLAYSTATS_TOKENS`

O pipeline de deploy ([`azure-pipelines.yml`](../../azure-pipelines.yml)) lê duas variáveis secretas e uma terceira opcional:

| Variável | Conteúdo |
|----------|----------|
| `PLAYSTATS_TOKENS` | Os tokens do hub de todos os servidores, separados por espaço ou quebra de linha: `<publicId>:<chave> <publicId>:<chave>` |
| `RCON_PASSWORD` | A senha do RCON, a mesma para todos os servidores |
| `SECURITY_WEBHOOK_URL` | Opcional: um webhook do Discord (`https://...`) para o [alerta de programas inesperados](#alerta-de-programas-inesperados). O deploy o grava em `bash/security_webhook.txt` (root, `600`) e apaga o arquivo quando a variável deixa de existir |

Para cada token, o pipeline grava o `cfg/server_secrets_<publicId>.cfg` com `rcon_password` e `playstats_token`. Ele falha quando a lista está vazia, quando um token não começa com um ID válido (letras minúsculas, dígitos e hífens seguidos de `:`), quando dois tokens têm o mesmo ID, quando um servidor listado no `bash/servers.conf` não tem token ou quando o `RCON_PASSWORD` tem `"`. A pasta de upload na máquina (`/home/devops/<build>`) tem permissão `700`, então um deploy que falha nunca deixa o `cfg.tar.gz` legível por outros usuários. Na máquina, o deploy aplica a permissão `600` nesses arquivos, os entrega ao [usuário do jogo](#usuário-do-jogo) e apaga os antigos `cfg/server_secrets.cfg` e `cfg/playstats_token.cfg`.

A API do anti-cheat aceita cada servidor de jogo pelo `playstats_token` dele, então não existe outra chave para guardar. Para rotacionar um token, gere uma chave nova para o servidor no hub, troque o `PLAYSTATS_TOKENS` e faça o deploy de novo.

## Saindo do servidor único

O servidor que estiver rodando quando este formato for publicado foi iniciado com `+servercfgfile server.cfg`. Ele guarda as configurações na memória, mas toda vez que reinicia sozinho (o `linux_auto_restart` o reinicia quando o último jogador sai) volta com a mesma linha de comando e executa só o `server.cfg` novo: sem `hostname`, sem `playstats_token` e sem `rcon_password`, até ser iniciado de novo com o `start.sh` novo. Por isso, publique e reinicie na mesma janela, com o servidor vazio:

1. Antes: a release do hub com o `l4d2_playstats_sync` 2.0.3 ou mais novo, e a API e o plugin 1.7.0 do anti-cheat publicados juntos.
2. Crie a variável secreta `PLAYSTATS_TOKENS` com o token atual (`l4d2-com-br-competitive:<chave>`). Mantenha a `RCON_PASSWORD`.
3. Publique (commit e push).
4. Na máquina, com o servidor vazio:
   ```bash
   sudo /home/steam/l4d2/left4dead2/bash/stop.sh 27015
   cd /home/steam/l4d2/left4dead2/addons/sourcemod
   sudo mkdir -p logs/l4d2-com-br-competitive
   sudo mv logs/20??-??-??_*.txt logs/l4d2-com-br-competitive/ 2>/dev/null
   sudo mv data/l4d2_queue.txt data/l4d2_queue_l4d2-com-br-competitive.txt 2>/dev/null
   sudo /home/steam/l4d2/left4dead2/bash/start.sh 27015 c2m1_highway l4d2-com-br-competitive
   ```
   O `mv` dos logs só pega os arquivos de estatística, não os `.log` do SourceMod. O plugin do anti-cheat move o `data/anti_cheat_vote.cfg` para o arquivo do servidor sozinho.
5. Confira: `hostname`, `l4d2_server_id` e `playstats_token` no console, nenhum aviso de ID na página do servidor no hub, arquivos de estatística novos em `logs/l4d2-com-br-competitive/` e só `server_secrets_*.cfg` (permissão `600`) em `cfg/`. Depois apague `PLAYSTATS_TOKEN` e `ANTI_CHEAT_ACCESS_TOKEN` do pipeline.

## Adicionar um servidor

1. Cadastre o servidor no hub, com nome e endereço (`<host>:<porta>`), e copie o token dele.
2. Acrescente o token ao `PLAYSTATS_TOKENS` do pipeline, separado dos outros por um espaço ou uma quebra de linha. O deploy falha enquanto um servidor estiver ativo no `servers.conf` sem o token dele.
3. Crie o `cfg/<publicId>.cfg` como o [`l4d2-com-br-competitive.cfg`](../../cfg/l4d2-com-br-competitive.cfg), com `hostname`, `sv_search_key`, `l4d2_server_id` e `server_secrets_<publicId>.cfg` novos.
4. Acrescente (ou descomente) a linha do servidor no `bash/servers.conf`. Se a porta estiver fora de `27015:27016`, amplie a faixa no `iptables.sh` também.
5. Faça o deploy. O deploy não inicia servidores: inicie o novo com `start.sh <porta> <mapa> <publicId>` (ou espere o próximo boot). Os servidores que já estão rodando não são tocados.

## Remover um servidor

1. Pare-o com `stop.sh <porta>`, com o servidor vazio.
2. Remova (ou comente) a linha dele no `bash/servers.conf`, o token dele do `PLAYSTATS_TOKENS` e, se ele não for voltar, o `cfg/<publicId>.cfg`.
3. Faça o deploy. O antigo `cfg/server_secrets_<publicId>.cfg` fica na máquina até ser apagado à mão.
