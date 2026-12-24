<div align="center">

# 🎯 MegaMod — CS 1.6 Offline Pack

**Counter-Strike 1.6 contra bots, turbinado: 17 modos de jogo, 90+ recursos com liga/desliga,
progresso com níveis e patentes, e 64 mapas extras. Tudo em português.**

![CS 1.6](https://img.shields.io/badge/Counter--Strike-1.6-orange)
![AMX Mod X](https://img.shields.io/badge/AMX%20Mod%20X-1.9-blue)
![Metamod](https://img.shields.io/badge/Metamod-1.21.1--am-blue)
![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6)
![Offline](https://img.shields.io/badge/modo-offline%20com%20bots-success)

</div>

---

## 📑 Índice

- [Instalação rápida](#-instalação-rápida)
- [Ferramentas do pacote](#-ferramentas-do-pacote)
- [Primeiros passos no jogo](#-primeiros-passos-no-jogo)
- [Menus](#-menus)
- [Modos de jogo](#-modos-de-jogo)
- [Recursos do MegaMod (principal)](#-recursos-do-megamod-principal)
- [Extras](#-extras)
- [Plus](#-plus)
- [Arena](#-arena)
- [Pro](#-pro)
- [Skins](#-skins)
- [Progresso](#-progresso)
- [Todos os comandos](#-todos-os-comandos)
- [Teclas](#%EF%B8%8F-teclas)
- [Mapas](#%EF%B8%8F-mapas)
- [Arquivos salvos e configuração](#-arquivos-salvos-e-configuração)
- [Desinstalar](#-desinstalar)
- [Windows 11 e Smart App Control](#-windows-11-e-smart-app-control)
- [Para desenvolvedores](#-para-desenvolvedores)
- [Problemas comuns](#-problemas-comuns)
- [Créditos](#-créditos)

---

## ⚡ Instalação rápida

1. Baixe o projeto: **Code → Download ZIP** e extraia em qualquer pasta.
2. Dê dois cliques em **`instalar.bat`**.
3. Abra o jogo → **Novo Jogo** (com bots) → aperte **Y** e digite **`/menu`**.

O instalador:

| Faz sozinho | Detalhe |
|---|---|
| 🔍 Acha o jogo | Pelo Steam e procurando em todos os discos. Se achar mais de um, mostra uma lista; se não achar, pede a pasta. |
| ⛔ Fecha o jogo | Se o CS estiver aberto, pergunta se pode fechar. |
| 🗺️ Baixa os mapas | Na primeira vez, baixa os mapas extras do GameBanana (~250 MB). |
| 🔊 Baixa as vozes | Headshot, multi kill, first blood, godlike... (~2 MB). Sem internet, usa os sons do próprio jogo. |
| 🔧 Recompila | Se algum `.sma` foi alterado, recompila antes de instalar. |
| 🛡️ Protege o jogo | Nunca apaga nem substitui arquivos originais do jogo. |
| 💾 Guarda seu progresso | Reinstalar por cima mantém configurações, nível, ranking e recordes. |
| 📝 Anota tudo | Cada arquivo instalado vai para `cstrike\megamod_manifest.txt`, para a desinstalação remover exatamente isso. |

> **Outro PC?** Copie a pasta inteira e rode `instalar.bat`. Só isso.

---

## 🧰 Ferramentas do pacote

| Arquivo | Para que serve |
|---|---|
| **`instalar.bat`** | Instala ou atualiza o MegaMod no jogo. |
| **`desinstalar.bat`** | Remove tudo e devolve o jogo exatamente como era. |
| **`editor.bat`** | Janela do Windows para ligar/desligar cada recurso, escolher o modo e a dificuldade **sem abrir o jogo**. |
| **`atualizar.bat`** | Baixa a versão mais nova do GitHub e reinstala, mantendo mapas e progresso. |
| `baixar-mapas.ps1` + `mapas.txt` | Baixa os mapas da lista (chamado sozinho pelo instalador). |
| `baixar-sons.ps1` + `sons.txt` | Baixa as vozes de anúncio (chamado sozinho pelo instalador). |
| `compilar.ps1` | Recompila os plugins alterados (chamado sozinho pelo instalador). |
| `LEIA-ME.txt` | Resumo em texto simples. |

---

## 🚀 Primeiros passos no jogo

1. **Novo Jogo** → escolha um mapa → **Iniciar**.
2. Aperte **Y** (chat) e digite **`/menu`**.
3. Em **Mais recursos → Extras**, use **"Configurar teclas automaticamente"** (gancho, jetpack, minas e F4 para o menu).
4. Experimente: `/zumbi`, `/missoes`, `/armas`, `/patente`.
5. Digite **`/ajuda`** a qualquer momento para ver os comandos no chat.

---

## 📋 Menus

```
/menu
├── Modo de jogo ................ 17 modos
├── Tela ........................ vida, dano, velocímetro, anúncios, traçantes
├── Treino e trapaças ........... god, noclip, dinheiro, respawn, congelar bots
├── Bots ........................ quantidade e dificuldade
├── Opções do modo Zumbi ........ infecção, sorteio, classes, granada de gelo
├── Progresso ................... loja, nível, conquistas, chat dos bots
├── Mapas ....................... mapas instalados, separados por tipo
├── Mais recursos
│   ├── Extras (/extras) ........ gancho, jetpack, minas, heróis, clima, mira
│   ├── Plus (/plus) ............ missões, chefão, eventos, armas especiais, placar
│   ├── Arena (/arena) .......... dominação, CTF, duelos, jailbreak, torneio, patentes
│   ├── Pro (/pro) .............. perfis, ataque aéreo, maestria, bomba tensa, backup
│   └── Skins (/skins) .......... pinturas de armas e personagens, só para você
└── Ações ....................... reiniciar, trocar de time, desligar tudo
```

Cada item mostra **[ON]** ou **[OFF]**: é só escolher o número para alternar. A escolha fica salva.

---

## 🎮 Modos de jogo

| Comando | Modo | Como funciona |
|---|---|---|
| `/normal` | Normal | CS clássico com todos os recursos que você ligar. |
| `/faca` | Só faca | Todo mundo só com faca. |
| `/awp` | Só AWP | Todos com AWP e munição. |
| `/dm` | Deathmatch | Renasce na hora com arma aleatória. Você mantém as armas que pegar; para sortear a cada vida, desligue "Manter armas ao renascer". |
| `/gungame` | Gun Game | Cada kill troca para a próxima arma; quem fizer a última kill com a faca vence. |
| `/zumbi` | Zumbi | Um jogador sorteado vira zumbi; quem morre para zumbi vira zumbi. Humanos vencem se sobreviverem. |
| `/esconde` | Esconde-esconde | TRs se escondem com faca, CTs caçam. |
| `/1vstodos` | 1 contra todos | Você sozinho contra o time inteiro de bots. |
| `/ondas` | Ondas de zumbis | Você e aliados contra ondas cada vez mais fortes. Recorde salvo. |
| `/mira` | Treino de mira | Bots parados; mede seu tempo por kill. |
| `/deathrun` | Deathrun | Para mapas `deathrun_`: corra pelas armadilhas. |
| `/furien` | Furien | TRs quase invisíveis, rápidos e só com faca; CTs armados. |
| `/paintball` | Paintball | Todos com MP5, manchas de tinta e renascer. |
| `/sobrevivencia` | Sobrevivência | Você sem renascer; cada rodada vencida adiciona um bot. Recorde salvo. |
| `/ggtime` | Gun Game em time | O time inteiro sobe de arma junto. |
| `/br` | Battle royale | Todos contra todos: comece só com pistola, pegue armas pelo mapa e fique dentro da zona, que vai fechando. O último vivo ganha +300 XP. |
| `/props` | Prop hunt | TRs viram objetos do cenário (**E** troca o objeto). CTs esperam 20 s vendados e caçam; tiro errado tira 2 de vida, captura devolve 25. Os bots ficam no time contrário ao seu. |

> **Modo automático pelo mapa:** com ele ligado, mapas `zm_` viram Zumbi, `awp_` Só AWP, `hns_` Esconde,
> `aim_`/`fy_` Deathmatch, `he_` Só faca e `deathrun_` Deathrun.

---

## 🖥️ Recursos do MegaMod (principal)

### Tela
| Recurso | O que faz |
|---|---|
| Vida de todos | Lista à direita com a vida de aliados e inimigos. Some quando um menu está aberto. |
| Dano causado/recebido | Mostra quanto você tirou e quanto levou. |
| Direção do dano | Indica de que lado veio o tiro. |
| Resumo de quem te matou | Arma, distância, vida restante do assassino. |
| Velocímetro | Velocidade atual (ótimo para bhop e surf). |
| Estatísticas | Kills, mortes e headshots da partida. |
| Timer da C4 | Contagem regressiva da bomba. |
| Anúncios | Headshot, first blood, double/triple/multi kill, monster kill, godlike, unstoppable, rampage, holy shit, revanche... com voz. |
| Chat colorido ao matar | Mensagem colorida a cada kill. |
| Balas traçantes | Rajadas luminosas: laranja para TR, azul para CT, com faíscas. |
| Sangue extra | Mais sangue nos impactos. |

### Treino e trapaças
| Recurso | O que faz |
|---|---|
| Dinheiro infinito + comprar em qualquer lugar | $16000 sempre e menu de compra em todo o mapa. |
| Respawn automático | Renasce sozinho. |
| Manter armas ao renascer | Com respawn ou Deathmatch, você volta com as mesmas armas e granadas da vida anterior. Já vem ligado. |
| Só headshot conta | Tiros no corpo não tiram vida. |
| Congelar bots | Bots ficam parados. |
| Auto-balancear times | Você troca de time quando quiser (menu **M**, `/tr` ou `/ct`); depois os bots completam o outro lado, na rodada seguinte ou, com respawn, quando um bot morre. |
| God mode / Noclip | Imortal / voar através das paredes. |
| Treino de spray | Marca onde cada bala bateu. |
| Munição infinita | Nunca recarrega a reserva. |

### Zumbi
Infecção, sorteio do primeiro zumbi, **classes** (rápido, tanque, saltador) e **granada de gelo** para os humanos.

---

## 🧗 Extras

`/extras` (ou F4 depois de configurar as teclas)

| Grupo | Recursos |
|---|---|
| **Movimento** | Gancho/corda (**F**), jetpack (**V**), paraquedas (segure **E** caindo), bunny hop automático, pulo duplo |
| **Combate** | Laser mines (**N**, 2 por rodada), kit médico cai de quem morre, regenerar vida fora de combate, proteção ao nascer (3 s), duelo de faca no 1x1 (não vale com respawn ligado), bônus de último sobrevivente, reviver aliado (segure **E** no corpo por 3 s) |
| **Efeitos** | Números de dano saltando, hit marker, rastro de granadas, armas no chão brilham, música de fim de rodada, cronômetro kz/surf com recorde |
| **Heróis** (`/heroi`) | Velocista, Saltador, Fantasma, Regenerador, Tanque, Vampiro. O poder cresce com seu nível; bots ganham herói aleatório |
| **Clima** | Normal, Noite, Chuva, Neve (chuva e neve valem a partir do próximo mapa) |
| **Mira** (`/crosshair`) | Troca cor e tamanho |

---

## ✨ Plus

`/plus`

| Recurso | Comando | O que faz |
|---|---|---|
| Missões diárias | `/missoes` | 3 missões novas por dia (ex.: "15 kills de AK", "10 headshots"). Cada uma dá **+150 XP e +5 pontos**. |
| Bots se adaptam | automático | 3 vitórias seguidas → bots mais difíceis; 3 derrotas → mais fáceis. |
| Chefão | automático | A cada 4 rodadas, um bot roxo com **2000+ de vida** e barra no topo da tela. Derrotar dá **+300 XP**. |
| Evento maluco | automático | Cada rodada sorteia: gravidade da Lua, só pistolas, um tiro mata, vampiros, escuridão, todos rápidos ou 500 de vida. |
| Armas especiais | `/armas` | **Lança-granadas** (M3), **arma de raio** (Scout) e **besta explosiva** (USP). Volta a cada renascer. |
| Placar da partida | `/placar` | MVP, kills, mortes, headshots, dano e sua melhor arma. Abre sozinho no fim do mapa. |
| Gravar a rodada | `/replay` | Grava a última rodada. Para assistir: console → `playdemo mm_ultima_rodada`. |
| Sempre ligados (opcionais) | — | Um tiro mata, gravidade da Lua, vampiro (+30 de vida por kill), explosão de cabeça no headshot. |

---

## 🏟️ Arena

`/arena` — os modos de objetivo são **exclusivos**: ligar um desliga os outros.

### Modos de objetivo
| Modo | Como funciona |
|---|---|
| **Dominação** | 3 pontos de captura (A, B, C) marcados com anéis coloridos. Fique em cima sem inimigos para capturar. Cada ponto dá 1 ponto/s; quem chegar a **200** vence a rodada. |
| **Rei da colina** | Um ponto no meio do mapa valendo 3 pontos/s. |
| **Pega-bandeira (CTF)** | Cada base tem uma mochila brilhante. Pegue a inimiga e leve até a sua. **3 capturas** vencem. Se quem carrega morrer, a bandeira volta. |
| **Fila de duelos** | Você contra **um bot por vez**. Venceu, entra outro. Recorde de sequência salvo. |
| **Jailbreak simples** | TRs presos, CTs guardas armados com 150 de vida. Cada rodada sorteia um dia: normal (só faca), livre (pistola), esconde (TRs invisíveis por 20 s) ou guerra. |
| **Torneio** | Melhor de 3 mapas. Quem vencer 2 mapas é campeão (**+500 XP**). Use `/torneio` para ver o placar. |
| **Mapa aleatório** | No fim da partida, troca para um mapa sorteado entre os instalados. |

### Bots
| Recurso | O que faz |
|---|---|
| **Personalidades** | Cada bot vira **Atirador** (AWP), **Corredor** (rápido, faca), **Escopeta** (XM1014) ou **Tanque** (200 de vida, lento). |
| **Rádio** | Bots falam no rádio do time ("Me cubra!", "Inimigo avistado!") e **respondem** quando você usa os comandos de rádio (teclas Z, X, C). |
| **Clãs e rivalidade** | Bots TR ganham a tag **[LOBO]** e CTs **[URSO]**. O placar de partidas entre os clãs fica salvo. |

### Efeitos
| Recurso | O que faz |
|---|---|
| **Kill cam** | Quando você morre, a câmera mostra o assassino por 2,5 s com a vida que sobrou para ele. |
| **Câmera lenta** | A última kill da rodada acontece em câmera lenta. |
| **Clutch e MVP** | Venceu sozinho contra 2 ou mais? Anúncio de **CLUTCH** (+100 XP). No fim de cada rodada, mostra o MVP. |

---

## 🚀 Pro

`/pro`

| Recurso | Comando | O que faz |
|---|---|---|
| Armas do chão reaparecem | automático | Em mapas `fy_`/`awp_`, a arma pega volta depois de 8 s. |
| Recompensas por sequência | `/ataque` | 3 kills: radar. 5: ataque aéreo onde você mira. 7: metralhadora com munição infinita. |
| Maestria | `/maestria` | Cada arma evolui com as suas kills e ganha brilho e rastro. |
| Treino de granadas | `/granadas`, `/voltar` | Mostra a trajetória e volta ao ponto do lançamento. |
| Teste de mira | `/nota` | 60 segundos, com nota e recorde por arma. |
| Chefes das ondas | automático | A cada 5 ondas: Bruto (salta), Gritador (atordoa), Tóxico (não chegue perto) ou Invocador (revive zumbis). **+250 XP.** |
| Bomba tensa | automático | Batimento cada vez mais rápido, tela vermelha pulsando e, nos últimos 10 s, contagem em voz, sirene, tremor e luzes falhando. |
| Perfis | `/perfil treino` | Troca todas as configurações de uma vez. Já vêm `classico`, `treino` e `zoeira`; salve o seu pelo menu. |
| Backup | `/backup`, `/restaurar` | Uma cópia por dia do progresso, guardando as 7 últimas. |

> ⚠️ A Bomba tensa pisca a tela e as luzes. Se isso incomodar, desligue em `/pro`.

Em rede local, cada jogador tem o próprio nível, XP e conquistas.

---

## 🎨 Skins

`/skins`: só o dono do jogo usa; os bots continuam com as armas normais.

- **30 pinturas** para todas as armas: ouro, prata, rubi, safira, esmeralda, rosa, roxo, laranja, branco, preto,
  carbono, camufladas (floresta, deserto, urbana, neve), galáxia, Brasil, digitais, tigre, zebra, onça, lava, gelo,
  tóxico, neon, circuito, arco-íris e pôr do sol.
- Pinte **todas as armas de uma vez**, escolha **arma por arma** ou use **Me surpreenda**.
- **Personagens CT e TR**: escolha a base e a pintura (aparece na terceira pessoa e para quem joga com você).
- **Reset total** (`/resetskins`): tudo volta ao original.
- Uma pintura nova aparece depois de **Aplicar agora** (recarrega o mapa) ou na próxima troca de mapa.

As pinturas são feitas em cima dos modelos do seu próprio jogo; os originais não são alterados.
Para usar skins baixadas, crie `cstrike\models\megamod_packs\<nome>\` com os arquivos `v_ak47.mdl`, `v_m4a1.mdl`...
e o pacote aparece no menu.

---

## 📈 Progresso

| Sistema | Comando | Como funciona |
|---|---|---|
| **Pontos e loja** | `/loja` | Kill +1, headshot +2, onda vencida +3. Compre: +50 de vida, colete, velocidade, gravidade baixa, kit de granadas, invisibilidade, dano dobrado, renascer. |
| **Nível e XP** | `/nivel` | 200 XP por nível, até o **nível 50**. Cada nível dá +2 de vida ao nascer (máx. +50). |
| **Prestígio** | `/prestigio` | No nível 50, volta ao nível 1 e ganha uma ⭐. |
| **Patentes** | `/patente` | 18 patentes, de **Prata I** a **Global Elite**. Vitória +12 pontos, derrota −10. |
| **Conquistas** | `/conquistas` | 13 conquistas (primeiro sangue, 100 headshots, sequência de 10, onda 10...). |
| **Missões diárias** | `/missoes` | 3 por dia, +150 XP cada. |
| **Desafio semanal** | `/semanal` | Um desafio grande por semana (ex.: 300 kills, 80 headshots). **+1000 XP e +20 pontos.** |
| **Ranking** | `/rank` | Kills, mortes, headshots, melhores sequências e recordes. |
| **Histórico** | `/historico` | Últimas 15 partidas com mapa, K/D, headshots e barra de kills (verde = vitória). |

**De onde vem o XP:** kills, missões (+150), chefão (+300), capturas no CTF (+100), objetivos (+200), clutch (+100),
duelos (+10 a mais por sequência), rodadas no modo sobrevivência (+20), torneio (+500), desafio semanal (+1000).

---

## ⌨️ Todos os comandos

Digite no chat (tecla **Y**).

<details open>
<summary><b>Menus</b></summary>

| Comando | Abre |
|---|---|
| `/menu` ou `/mm` | Menu principal |
| `/extras` | Extras |
| `/plus` | Plus |
| `/arena` | Arena |
| `/pro` | Pro |
| `/skins` | Skins |
| `/ajuda` | Lista de comandos no chat |

</details>

<details open>
<summary><b>Modos</b></summary>

`/normal` `/faca` `/awp` `/dm` `/gungame` `/zumbi` `/esconde` `/1vstodos` `/ondas` `/mira` `/deathrun` `/furien` `/paintball` `/sobrevivencia` `/ggtime` `/br` `/props`

</details>

<details open>
<summary><b>Jogo e bots</b></summary>

| Comando | O que faz |
|---|---|
| `/tr` / `/ct` | Troca de time (funciona mesmo com o M bloqueado) |
| `/bots 10` | Define a quantidade de bots |
| `/restart` | Reinicia a partida |
| `/god` | Liga/desliga imortalidade |
| `/noclip` | Liga/desliga voar |
| `/tracantes` | Liga/desliga balas traçantes |

</details>

<details open>
<summary><b>Progresso</b></summary>

`/rank` `/loja` `/nivel` `/conquistas` `/missoes` `/semanal` `/patente` `/prestigio` `/historico` `/placar` `/torneio`

</details>

<details open>
<summary><b>Extras e Plus</b></summary>

| Comando | O que faz |
|---|---|
| `/heroi` | Escolher herói |
| `/crosshair` | Cor e tamanho da mira |
| `/armas` | Armas especiais |
| `/replay` | Como assistir a última rodada |
| `/perfil` `/ataque` `/maestria` `/granadas` `/voltar` `/nota` `/backup` `/restaurar` | Recursos do [Pro](#-pro) |
| `/resetskins` | Volta todas as skins ao original |

</details>

<details>
<summary><b>Comandos de console</b> (tecla ~)</summary>

| Comando | O que faz |
|---|---|
| `mm_<comando>` | Todo comando do chat tem versão direta: `mm_menu`, `mm_zumbi`, `mm_loja`, `mm_tr`, `mm_missoes`, `mm_heroi`... |
| `mm_mapas` | Abre a lista de mapas |
| `mm_treinar` ou `/treinar` | Os bots aprendem sozinhos todos os mapas que faltam (repita para parar) |
| `mm_bots 10` | Define a quantidade de bots (sem número, abre o menu de bots) |
| `mm_ajuda` | Lista todos os comandos no console |
| `bind F5 mm_loja` | Exemplo: coloca um comando em uma tecla |
| `megamod_extras` / `megamod_plus` / `megamod_arena` / `megamod_pro` / `megamod_skins` | Abrem os menus |
| `+hook` | Gancho (enquanto segurar) |
| `+jetpack` | Jetpack (enquanto segurar) |
| `lasermine` | Planta uma laser mine |
| `playdemo mm_ultima_rodada` | Assiste a última rodada gravada |

</details>

---

## ⌨️ Teclas

Configuradas pelo botão **"Configurar teclas automaticamente"** no menu Extras:

| Tecla | Ação |
|---|---|
| **F** | Gancho / corda |
| **V** | Jetpack |
| **N** | Laser mine |
| **E** | Paraquedas (caindo) / reviver aliado (no corpo) |
| **F4** | Menu Extras |
| **Y** | Chat (comandos) |

> A desinstalação devolve F (lanterna) e N (visão noturna) ao padrão do CS.

---

## 🗺️ Mapas

**64 mapas extras** baixados do [GameBanana](https://gamebanana.com), feitos pela comunidade, mais os que já vêm no jogo.
No jogo: `/menu → Mapas`, separados por categoria.

| Categoria | Mapas |
|---|---|
| **Clássicos** | de_rats, de_rats2, de_rats_1337, cs_rats2, cs_rio, de_desert, de_sandstorm, de_sahara, de_dust3, de_dust2_long, de_dust2_3x3, de_mirage, de_cache, de_tuscan, de_forge, de_contra, de_cpl_mill, de_cpl_fire, de_cpl_strike |
| **Inverno** | de_snow, cs_snowflake, de_winter, de_nuke_winter, de_cbble_winter |
| **Cidade** | de_vegas |
| **AWP** | awp_map, awp_india2, awp_dust, awp_rooftops, awp_bloodstrike |
| **Mira / fy** | aim_map, aim_headshot, aim_redline, aim_crossfire, fy_iceworld, fy_pool_day, fy_pool_day2, fy_poolparty, fy_snow, fy_snow2, fy_buzzkill, fy_dust, fy_desert |
| **Zumbi** | zm_dust2, zm_fortress, zm_ice_attack |
| **Esconde-esconde** | hns_floppytown, hns_snow |
| **Arenas Half-Life** | cs_crossfire, de_crossfire, cs_stalkyard, cs_datacore, cs_blackmesa, de_blackmesa (versões da comunidade) |
| **Diversão** | surf_ski_2, surf_green, kz_longjumps2, he_glass, deathrun_temple, deathrun_forest, deathrun_hotel |
| **Veículos** | de_jeepathon2k, fy_cars (carros e jipes: chegue perto e aperte **E**), cs_tank |

> **Adicionar mapas:** coloque `nome id` (id do GameBanana) em `mapas.txt` e rode `instalar.bat`.
> Na primeira vez em um mapa novo, os bots levam ~1 minuto ou mais "aprendendo" o mapa. Para não esperar jogando,
> use `/treinar` (ou `/menu → Mapas → Treinar mapas novos`) e deixe o jogo aberto: ele passa por todos sozinho.
> Em surf_, kz_ e deathrun_ os bots jogam mal (mapas feitos para pessoas).

---

## 💾 Arquivos salvos e configuração

Ficam em `cstrike\addons\amxmodx\configs\` e são **preservados** ao reinstalar ou atualizar.

| Arquivo | Guarda | Apagar faz |
|---|---|---|
| `megamod_save.txt` | Modo, dificuldade e recursos do menu principal | Volta ao padrão |
| `megamod_extras_save.txt` | Recursos dos Extras e clima | Volta ao padrão |
| `megamod_plus_save.txt` | Recursos do Plus | Volta ao padrão |
| `megamod_arena_save.txt` | Recursos da Arena | Volta ao padrão |
| `megamod_pro_save.txt` | Recursos do Pro | Volta ao padrão |
| `megamod_skins_save.txt` | Skins escolhidas | Volta ao original |
| `megamod_maestria.txt` | Kills por arma | Zera a maestria |
| `megamod_perfis\` | Seus perfis | Recria os três prontos |
| `megamod_backup\` | Backups diários | Perde os backups |
| `megamod_jogadores\` | Progresso de quem joga com você em rede | Zera o deles |
| `megamod_rank.txt` | Ranking, XP, nível, conquistas, recordes | **Zera o progresso** |
| `megamod_arena_progresso.txt` | Prestígio, patente, desafio semanal, rivalidade, torneio | Zera |
| `megamod_missoes.txt` | Missões do dia | Sorteia de novo |
| `megamod_historico.txt` | Histórico de partidas | Limpa o histórico |
| `megamod_records.txt` | Recordes kz/surf | Limpa os recordes |
| `megamod_bots.txt` | **Nomes e armas dos bots** (edite à vontade) | Usa os nomes padrão |

> O jeito mais fácil de configurar é o **`editor.bat`**: abas Jogo, Principal, Extras, Plus, Arena e Pro, com caixas de marcar.

---

## 🧹 Desinstalar

Dois cliques em **`desinstalar.bat`**. Ele:

- restaura o `liblist.gam` original (desliga o Metamod);
- apaga AMX Mod X, Metamod, plugins, sons, skins geradas e os mapas que o instalador colocou;
- devolve as teclas F e N ao padrão e libera V e F4;
- remove só as pastas que o instalador criou.

Depois de instalar e desinstalar, a pasta do jogo fica **idêntica** à original.

---

## 🪟 Windows 11 e Smart App Control

O Smart App Control bloqueia `csx_amxx.dll` e `nvault_amxx.dll` ("não projetado para este Windows").
Este pacote **não usa nenhuma das duas**: estatísticas, ranking e saves foram refeitos com módulos permitidos e arquivos de texto.

**Travadas (stutter) em notebook com duas placas de vídeo:** em Configurações → Sistema → Tela → Gráficos,
coloque o `cstrike.exe` (ou `hl.exe`) em **Alto desempenho** e use o plano de energia **Alto desempenho**.

---

## 👩‍💻 Para desenvolvedores

### Estrutura

```
MegaMod-CS16/
├── instalar.bat / .ps1        instalador
├── desinstalar.bat / .ps1     desinstalador
├── editor.bat / .ps1          editor fora do jogo
├── atualizar.bat / .ps1       atualizador pelo GitHub
├── compilar.ps1               compila os plugins alterados
├── baixar-mapas.ps1           baixa mapas do GameBanana
├── baixar-sons.ps1            baixa as vozes de anúncio
├── mapas.txt / sons.txt       listas do que baixar
└── arquivos/                  espelho da pasta cstrike
    ├── addons/metamod/
    ├── addons/amxmodx/
    │   ├── configs/           plugins.ini, modules.ini, megamod_bots.txt
    │   ├── plugins/           megamod*.amxx (compilados)
    │   └── scripting/         megamod*.sma (código-fonte) + amxxpc.exe
    └── maps/ sound/ models/ … baixados (fora do git)
```

### Plugins

| Plugin | Arquivo | Responsável por |
|---|---|---|
| **MegaMod** | `megamod.sma` | Modos, menu principal, tela, treino, zumbi, loja, nível, conquistas, ranking, mapas |
| **Extras** | `megamod_extras.sma` | Movimento, combate, efeitos, heróis, clima, mira, teclas |
| **Plus** | `megamod_plus.sma` | Missões, bots adaptativos, chefão, eventos, armas especiais, placar, replay |
| **Arena** | `megamod_arena.sma` | Objetivos, duelos, jailbreak, torneio, bots com personalidade/rádio/clã, prestígio, patentes, histórico, desafio semanal, kill cam, câmera lenta, clutch |
| **Pro** | `megamod_pro.sma` | Armas do chão, recompensas, maestria, granadas, teste de mira, bomba tensa, perfis, backup |
| **Modos** | `megamod_modos.sma` | Battle royale, Prop hunt e chefes das ondas |
| **Skins** | `megamod_skins.sma` | Pintura dos modelos de armas e personagens |

Os plugins conversam por cvars (`mm_level`, `mm_mode`, `mm_wave`) e comandos de servidor (`mm_addxp <n> [id]`, `mm_addpoints <id> <n>`, `mm_setdiff <0-3>`).

### Editar e compilar

Edite o `.sma` em `arquivos/addons/amxmodx/scripting/` e rode **`instalar.bat`**: ele recompila sozinho
o que mudou e instala no jogo. Não há passo manual.

Regras do código: módulos usados são só `hamsandwich`, `fakemeta`, `fun` e `cstrike` (sem `csx`, `nvault` nem `engine`).
Cada recurso novo entra no array de nomes e de padrões do plugin, para aparecer no menu **e** no editor automaticamente.

---

## ❓ Problemas comuns

| Problema | Solução |
|---|---|
| `/menu` não faz nada | Rode `instalar.bat` de novo e confirme que o jogo foi fechado antes. |
| Bots não aparecem | `/bots 10` ou menu → Bots. No primeiro uso de um mapa, espere ~1 minuto. |
| Não consigo trocar de time pelo M | Use `/tr` ou `/ct`. |
| Teclas F/V/N não funcionam | Menu Extras → "Configurar teclas automaticamente". |
| Jogo travando | Veja [Windows 11](#-windows-11-e-smart-app-control). |
| Mapa sem texturas (rosa/xadrez) | Rode `instalar.bat` para copiar os arquivos do mapa. |
| Quero começar do zero | Apague `megamod_rank.txt` e `megamod_arena_progresso.txt` em `configs`. |

---

## 🙏 Créditos

- [AMX Mod X](https://www.amxmodx.org) e [Metamod](http://metamod.org) — base dos plugins.
- Mapas da comunidade no [GameBanana](https://gamebanana.com) — créditos aos autores de cada mapa.
- Vozes de anúncio: [AdvancedQuakeSounds](https://github.com/ClaudiuHKS/AdvancedQuakeSounds), de ClaudiuHKS.
- Ideias inspiradas em plugins clássicos da comunidade [AlliedModders](https://forums.alliedmods.net).
- Counter-Strike é marca da Valve Corporation. Este projeto não tem relação com a Valve.
