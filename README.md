# CS 1.6 MegaMod Offline Pack

Pacote para jogar **Counter-Strike 1.6 offline contra bots** com dezenas de modos e recursos,
tudo com liga/desliga num menu dentro do jogo. Instala e desinstala com dois cliques.

## Instalar

1. Baixe o repositório (Code > Download ZIP) e extraia.
2. Feche o jogo e dê dois cliques em **`instalar.bat`**.
   - Acha o CS 1.6 sozinho (ou pergunta a pasta).
   - Na primeira vez, baixa os mapas extras do GameBanana (~200 MB).
   - Não apaga nem substitui nenhum arquivo do jogo.
3. Abra o jogo > Novo Jogo (com bots) > digite **`/menu`** no chat.

Para remover: **`desinstalar.bat`** (devolve o jogo exatamente como era).

## O que vem

- **Modos:** normal, só faca, só AWP, deathmatch, Gun Game, zumbi (infecção, classes,
  granada de gelo), esconde-esconde, 1 contra todos, ondas de zumbis, treino de mira,
  deathrun, Furien, Paintball.
- **Tela:** vida de todos, dano causado/recebido, direção do dano, resumo da morte,
  velocímetro, estatísticas, timer da C4, anúncios (headshot, multi kill...), balas traçantes.
- **Progresso:** loja com pontos, níveis/XP, 13 conquistas, ranking salvo, bots que falam no chat.
- **Extras:** gancho, jetpack, paraquedas, bunny hop, pulo duplo, laser mines, kit médico,
  regeneração, proteção ao nascer, duelo de faca, reviver aliado, heróis com poderes,
  cronômetro kz/surf, clima (noite/chuva/neve), mira personalizada.
- **55 mapas extras** (awp, aim, fy, zm, hns, surf, kz, deathrun, arenas estilo Half-Life,
  clássicos de campeonato) em `mapas.txt`, organizados por tipo no menu.

Todos os comandos estão no [LEIA-ME.txt](LEIA-ME.txt).

## Conteúdo

| Pasta/arquivo | O que é |
|---|---|
| `instalar.bat` / `instalar.ps1` | Instalador automático |
| `desinstalar.bat` / `desinstalar.ps1` | Desinstalador (remove só o que foi instalado) |
| `baixar-mapas.ps1`, `mapas.txt` | Baixa os mapas extras do GameBanana |
| `compilar.bat` / `compilar.ps1` | Compila os plugins e copia para o pacote e o jogo |
| `arquivos/addons/metamod` | Metamod 1.21.1-am |
| `arquivos/addons/amxmodx` | AMX Mod X 1.9 configurado |
| `arquivos/addons/amxmodx/scripting/megamod*.sma` | Código-fonte dos plugins |

A compilação é automática: ao fazer commit de um `.sma` alterado, o hook em `.githooks` recompila e
inclui o `.amxx` no commit; o `instalar.bat` também recompila o que mudou. `compilar.bat` força na hora.

## Windows 11

O pacote não inclui `csx_amxx.dll` nem `nvault_amxx.dll`, que o Smart App Control bloqueia.
Os plugins não dependem delas.

## Créditos

- [AMX Mod X](https://www.amxmodx.org/) e Metamod (AlliedModders, GPL).
- Mapas: autores da comunidade no [GameBanana](https://gamebanana.com/); são baixados
  direto de lá e não ficam neste repositório.
