# Assets das skins

🌐 [English](02-assets.md) | **Português** | [Español](02-assets.es.md) · [Início da wiki](README.pt.md)

## Skins só de textura

Toda skin vem de um addon da Steam Workshop **só de textura**: ele troca as texturas (`.vtf`) e os materiais (`.vmt`) de uma arma original, mas mantém a geometria original. Addons que trocam o modelo da arma, e addons feitos para o modelo customizado de outro addon, foram descartados, porque:

- uma skin só de textura encaixa no layout do modelo original, então todas as skins de uma arma cabem em **um modelo combinado**;
- os jogadores nunca precisam instalar arquivos `.vpk`: tudo é entregue pelo FastDL.

O catálogo tem **196 skins** para 15 armas (quantidade de skins entre parênteses):

| Armas de fogo | Armas brancas (`weapon_melee_<script>`) |
|---|---|
| `weapon_smg` (8), `weapon_smg_silenced` (MAC-10, 30), `weapon_smg_mp5` (20), `weapon_pumpshotgun` (33), `weapon_shotgun_chrome` (34), `weapon_pistol_magnum` (Magnum / Desert Eagle, 26) | `fireaxe` (15), `katana` (7), `machete` (5), `baseball_bat` (4), `cricket_bat` (3), `electric_guitar` (6), `crowbar` (2), `golfclub` (2), `frying_pan` (1) |

O maior modelo combinado é o da escopeta cromada, com 34 skin families.

## Estrutura de pastas (repositório de assets)

```
models/l4d2br/weapons/<weapon>/            ← um modelo combinado por arma
    v.mdl  v.vvd  v.dx90.vtx                 modelo de visão (primeira pessoa)
    w.mdl  w.vvd  w.dx90.vtx                 modelo de mundo (terceira pessoa / chão)
materials/models/l4d2br/weapons/<weapon>_<workshopId>/   ← uma pasta por skin
    *.vmt  *.vtf
```

`<weapon>` é a chave da arma sem o prefixo `weapon_`: `smg_silenced`, `pistol_magnum`, `melee_katana`, …

Exemplo — a skin **Dark Matter** da MAC-10:

```
materials/models/l4d2br/weapons/smg_silenced_3377651383/
    smg_a.vmt   smg_a.vtf   smg_a_nrm.vtf   smg_a_worn.vmt
```

```text
VertexLitGeneric
{
$baseTexture "models/l4d2br/weapons/smg_silenced_3377651383/smg_a"
$bumpmap "models/l4d2br/weapons/smg_silenced_3377651383/smg_a_nrm"
...
}
```

Toda textura que o addon traz fica na pasta da própria skin. As texturas que o addon não troca (por exemplo o `$phongexponenttexture` ou a textura da versão desgastada) continuam apontando para as texturas originais do jogo, que os jogadores já têm. Por isso as skins nunca sobrescrevem arquivos originais nem umas às outras.

## Modelos combinados e skin families

Um `.mdl` do Source tem uma **tabela de texturas** e uma **tabela de skin families**. Cada family é uma linha que diz qual textura usar em cada slot de material do modelo. O `m_nSkin` de uma entidade escolhe a linha.

O modelo combinado de uma arma é o **modelo original** com essas duas tabelas refeitas:

- a tabela de texturas lista as texturas de **todas as skins** da arma (`<pasta>/<textura>`), com o caminho de busca de materiais `models\l4d2br\weapons\`, e no fim as texturas originais da arma;
- as primeiras families são as **originais** da arma (`stock_skins`, veja [abaixo](#families-originais-das-armas)), e a family `stock_skins + i` aponta todos os slots de material para as texturas da skin `i`.

Exemplo real: o `v.mdl` da MAC-10 tem 2 slots de material, 62 texturas e 32 families (2 originais + 30 skins):

| Family | Slot 0 | Slot 1 | O que é |
|---|---|---|---|
| 0 | `models/v_models/weapons/smg/smg_A` | `smg_a_worn` | MAC-10 original |
| 1 | `smg_a_worn` | `smg_a_worn` | MAC-10 original desgastada |
| 2 | `smg_silenced_2926162402/smg_a` | `smg_silenced_2926162402/smg_a_worn` | printstream-mac |
| 3 | `smg_silenced_3377651383/smg_a` | `smg_silenced_3377651383/smg_a_worn` | dark-matter |
| 4 | `smg_silenced_1883809532/smg_a` | `smg_silenced_1883809532/smg_a_worn` | urban |
| … | | | |

```mermaid
flowchart LR
    M["v.mdl (MAC-10)"] --> S0["family 0 → MAC-10 original"]
    M --> S1["family 1 → MAC-10 original desgastada"]
    M --> F2["family 2 → texturas da printstream-mac"]
    M --> F3["family 3 → texturas da dark-matter"]
    M --> FN["family N → …"]
```

Trocar a skin de uma arma é só trocar o `m_nSkin` dela: o modelo continua o mesmo.

Os arquivos de geometria (`.vvd`, `.dx90.vtx`) são copiados do modelo original sem alteração. Os passos da montagem são:

1. **Extrair e realocar** — ler o `.vpk` da workshop, pegar os materiais que o addon substitui na arma, mover para `materials/models/l4d2br/weapons/<weapon>_<workshopId>/` e reescrever os caminhos dentro de cada `.vmt`.
2. **Otimizar as texturas** — recodificar os `.vtf` grandes para no máximo **1024 px**, converter as texturas sem compressão (`BGR888`/`BGRA8888`) para DXT1 (sem alfa) ou DXT5 (com alfa) e gerar mipmaps nas texturas que não têm. Isso mantém os downloads pequenos: a maioria das skins tem 0,5–2 MB, a maior cerca de 14 MB.
3. **Guardar texturas idênticas uma vez só** — quando várias texturas dentro da pasta da mesma skin são idênticas, manter uma cópia e apontar os `.vmt` para ela. Uma skin nunca compartilha arquivos com outra, então remover uma skin nunca quebra outra.
4. **Montar o modelo combinado** — alterar o `.mdl` original: renomear, acrescentar a tabela de texturas, o caminho de busca de materiais e a tabela de families, e atualizar os campos do cabeçalho (`numtextures`, `textureindex`, `numcdtextures`, `cdtextureindex`, `numskinfamilies`, `skinindex`, `length`).

O coração do passo 4 (PowerShell, simplificado):

```powershell
foreach ($skin in $skins)                      # skins of this weapon, in cfg order
{
    $offset = $names.Count
    foreach ($t in $built.Textures) { $names.Add("$($skin.Folder)/$t") }
    foreach ($r in $built.Skins[0]) { $table.Add($offset + $r) }   # one family per skin
}
...
& $wr 204 $names.Count      # numtextures
& $wr 208 $textureArray     # textureindex
& $wr 212 1                 # numcdtextures  ("models\l4d2br\weapons\")
& $wr 216 $cdArray          # cdtextureindex
& $wr 224 $skins.Count      # numskinfamilies
& $wr 228 $skinTable        # skinindex
& $wr 76 $b.Count           # file length
```

Esse passo gera só as families das skins. As families originais entram depois, no começo da tabela, com o `scripts/add-stock-families.js` (veja abaixo).

> ⚠️ **O índice da family é a posição da skin dentro da arma no `weapon_skins.cfg`** (mais as families originais da arma, veja abaixo). Adicionar, remover ou reordenar skins de uma arma exige remontar os modelos combinados daquela arma e atualizar os valores de `"skin"` no cfg.

### Families originais das armas

Os modelos combinados (`v.mdl` e `w.mdl`) de toda arma com skin (as seis armas de fogo e as nove armas brancas) começam com as **families do modelo original** e só depois vêm as skins:

| Arma | `stock_skins` | Primeira family de skin |
|---|---|---|
| SMG, MAC-10, escopeta, chrome | 2 (normal e desgastada) | 2 |
| MP5 | 1 | 1 |
| Magnum | 3 | 3 |
| Taco de críquete, pé de cabra | 2 | 2 |
| Taco de beisebol, guitarra, machado, frigideira, taco de golfe, katana, machete | 1 | 1 |

Essas families apontam para as texturas do modelo original (os nomes e as pastas de busca de material entram no fim da tabela de texturas), então a family `0` de um modelo combinado fica idêntica à arma original. É isso que permite usar sempre o modelo combinado na primeira pessoa: uma arma sem skin mantém o `m_nSkin` original, e o cliente do anti-cheat pode apontar o jogo para o modelo combinado e acabar com o pisca nas trocas de animação (veja o plugin `l4d2_weapon_skins` no [l4d2-playstats-hub](https://github.com/altair-sossai/l4d2-playstats-hub/tree/main/plugins)).

Quem acrescenta essas families é o [`scripts/add-stock-families.js`](https://github.com/altair-sossai/l4d2-zone-server-assets/blob/main/scripts/add-stock-families.js) do repositório de assets: ele lê os modelos originais dos VPKs do jogo (primeiro `update/`) e reescreve os modelos combinados de mão e de mundo de cada arma. Rode depois de remontar os modelos combinados de uma arma; um modelo que já tem as families é ignorado, e com `check` no fim o script só mostra o que mudaria:

```bash
node scripts/add-stock-families.js "<pasta do Left 4 Dead 2>" <l4d2-playstats-hub>/plugins/left4dead2/addons/sourcemod/configs/weapon_skins.cfg [check]
```

O valor de `"skin"` de uma skin é portanto `stock_skins` + a posição dela dentro da arma (começando em 0). Na MAC-10 (`stock_skins` 2): printstream-mac, a primeira, é `2`; dark-matter, a segunda, é `3`.

## O cfg que amarra tudo

[`plugins/left4dead2/addons/sourcemod/configs/weapon_skins.cfg`](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/plugins/left4dead2/addons/sourcemod/configs/weapon_skins.cfg) (repositório l4d2-playstats-hub, enviado ao servidor de jogo junto com os plugins):

```text
"WeaponSkins"
{
	"Weapons"
	{
		"weapon_smg_silenced"
		{
			"view_model"			"models/l4d2br/weapons/smg_silenced/v.mdl"
			"world_model"			"models/l4d2br/weapons/smg_silenced/w.mdl"
			"default_view_model"	"models/v_models/v_silenced_smg.mdl"
			"default_world_model"	"models/w_models/weapons/w_smg_a.mdl"
			"models"				"models/l4d2br/weapons/smg_silenced"
			"stock_skins"			"2"
		}
		...
	}
	"Skins"
	{
		"dark-matter" // https://steamcommunity.com/sharedfiles/filedetails/?id=3377651383
		{
			"weapon"		"weapon_smg_silenced"
			"skin"		"3"
			"materials"	"materials/models/l4d2br/weapons/smg_silenced_3377651383"
		}
		...
	}
}
```

- `Weapons` — os modelos combinados, os modelos originais a restaurar, a pasta de modelos enviada pelo FastDL e `stock_skins` (quantidade de families originais no começo dos modelos combinados).
- `Skins` — o id da skin (o mesmo id usado pelo site e pelo `!skin <id>`), a arma, o índice da family e a pasta de materiais.

## Entrega: servidor de jogo + FastDL

A pipeline do repositório de assets (`azure-pipelines.yml`, roda a cada push na `main`):

1. empacota `models/` e `materials/` em arquivos `.tar.gz`;
2. envia por SSH e extrai na pasta do jogo (`left4dead2/models`, `left4dead2/materials`) — o servidor precisa dos arquivos porque o plugin faz precache dos modelos e lista os arquivos na tabela de downloads;
3. sincroniza com a conta de storage `l4d2playstats` usando o `scripts/sync-blob.sh`, que envia só os arquivos novos ou alterados: `models/` e `materials/` para o container `fastdl` (em `models/` e `materials/`), `fastdl/` para a raiz do container `fastdl`, `assets/skin-shots/` (as fotos das skins na loja, com cache de um ano) e o resto de `assets/` para o container `assets`.

A cópia para o servidor envia todos os arquivos em toda execução. Nenhum dos passos apaga nada: um arquivo removido do repositório também precisa ser removido à mão da pasta do jogo e do storage.

Os clientes baixam do `sv_downloadurl` (o container `fastdl`). Os arquivos são servidos **sem compressão** (sem `.bz2`).

## Créditos

Toda skin foi feita pela comunidade do Left 4 Dead 2 e publicada na Steam Workshop. O README do repositório de assets tem a seção [Weapon skin credits](https://github.com/altair-sossai/l4d2-zone-server-assets#weapon-skin-credits), com uma tabela por arma (skin, autor e link da Workshop) e a lista de autores: 196 skins de 83 autores. Uma skin da Magnum, *Desert Eagle Retrowave / Synthwave*, é licenciada pelo autor sob CC BY-NC 3.0, e os créditos dizem isso. A página da loja também avisa os jogadores que as skins vêm da Workshop e liga cada skin à página original.

## Adicionando uma skin nova (checklist)

1. Escolha um addon da workshop **só de textura** e confirme que ele é para o modelo original de uma das 15 armas. Addons que trocam o modelo da arma, ou que são feitos para o modelo customizado de outro addon, não cabem no modelo combinado.
2. Leia a descrição do addon na Workshop: se o autor pede para não redistribuir nem reenviar o trabalho, **não adicione** (itens encomendados, marcados com "[COMMS]", costumam pedir isso). Cinco skins foram removidas do catálogo por esse motivo.
3. Extraia, realoque e otimize os materiais em `materials/models/l4d2br/weapons/<weapon>_<workshopId>/`: no máximo 1024 px, DXT1/DXT5 em vez de formatos sem compressão, mipmaps e uma cópia só de cada textura idêntica.
4. Adicione a skin no `weapon_skins.cfg` (id, arma, materiais) e **remonte os modelos combinados** daquela arma (e rode `scripts/add-stock-families.js` depois); defina os índices de family em `"skin"` (`stock_skins` + posição).
5. Adicione a skin no catálogo do site `src/L4D2PlayStats.Hub.Core/Modules/Skins/Data/skins.json` (id, arma, raridade, preço, `workshopId`, `shots`, `author`, títulos/descrições em en/pt/es) e a miniatura `src/L4D2PlayStats.Hub.Web/wwwroot/imgs/skins/<id>.jpg`, os dois no l4d2-playstats-hub. Veja [Loja de skins → Catálogo](https://github.com/altair-sossai/l4d2-playstats-hub/blob/main/docs/manual/skin-shop.pt.md#catálogo).
6. No repositório de assets, adicione as fotos em `assets/skin-shots/<id>/` (30 arquivos: seis fotos em AVIF e WebP, nos tamanhos cheio, `-thumb` e, nas fotos 1, 5 e 6, `-card`; veja o README dos assets) e a skin na tabela de créditos da arma (skin, autor, link da Workshop), atualizando a contagem no título da arma e a lista de autores.
7. Gere de novo o manifesto de assets do servidor do anti-cheat (veja abaixo) e aumente a versão do cliente.
8. Faça o deploy na [ordem abaixo](#ordem-de-deploy), depois reinicie o servidor de jogo com ele vazio.

> Os scripts usados nos passos 3–4 foram rodados localmente durante o desenvolvimento e **ainda não estão versionados** em nenhum repositório.

## Manifesto do anti-cheat

O cliente do anti-cheat confere os arquivos que o servidor envia pelo FastDL (skins, decals, sprites: tudo que sai de `fastdl/`, `models/` e `materials/` do repositório de assets) com um manifesto (`Manifest/server-assets-manifest.json` no repositório l4d2-anti-cheat-client). Sempre que arquivos de skin forem adicionados ou alterados, gere o manifesto de novo a partir de um checkout do repositório de assets e publique uma nova versão do cliente:

```bash
dotnet run --project tools/L4D2AntiCheat.ManifestGenerator -- server-assets <path-to-l4d2-zone-server-assets>
```

Gere a partir de arquivos com fim de linha **LF**: o repositório de assets normaliza os arquivos de texto (`.vmt`) para LF, e é isso que o servidor e o FastDL recebem.

O cliente novo precisa ser publicado **antes** dos assets: um jogador cujo cliente ainda tem o manifesto antigo e que baixa os arquivos novos é expulso pelo anti-cheat.

## Ordem de deploy

Adicionar, remover ou alterar uma skin muda os modelos combinados e os arquivos das skins. Siga esta ordem:

1. **Cliente do anti-cheat** — publique o cliente novo (novo manifesto de assets do servidor + aumento da versão) e confira se ele já está disponível para os jogadores.
2. **Assets** — faça o push do repositório de assets (pasta do jogo + FastDL + fotos das skins).
3. **l4d2-playstats-hub** — publique uma release com o catálogo, as miniaturas e o `weapon_skins.cfg` (índices de family). O pipeline dele atualiza o site.
4. **Zone-server** — rode o pipeline dele. Ele copia os plugins e o `weapon_skins.cfg` da última release do hub para o servidor de jogo.
5. **Reinicie o servidor de jogo com ele vazio** (veja abaixo).

Por quê: o anti-cheat confere os arquivos de skin enviados pelo servidor com o manifesto dele, então um jogador cujo cliente ainda tem o manifesto antigo e que baixa o modelo novo é expulso. E um modelo alterado precisa ser baixado na conexão, não numa troca de mapa, por isso o servidor é reiniciado.

## Reiniciando o servidor de jogo

1. Confira se ninguém está jogando: envie `status` para a sessão `screen` `27015` e veja a quantidade de jogadores.
2. Reinicie usando só os scripts do servidor: `bash/stop.sh 27015`, espere alguns segundos, `bash/start.sh 27015 c2m1_highway l4d2-com-br-competitive`.
3. Confira `sm plugins info l4d2_weapon_skins` (status `running`) e o log de erros do SourceMod do dia.

> **Não** rode os scripts de bootstrap ou de firewall remotamente: eles podem derrubar a sessão SSH.
