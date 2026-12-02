# Sons do RegexMon: lista do que falta

Estilo geral: chiptune ou 16 bits de GBA (como Pokémon FireRed e Zelda Minish Cap), alegre e leve. É um jogo de estudo, então nada cansativo nem alto demais.

**Formato**
- Músicas: `.ogg`, estéreo, 44,1 kHz, com loop limpo (sem silêncio no início ou no fim).
- Efeitos: `.wav` ou `.ogg`, mono, 44,1 kHz, sem silêncio sobrando.

Pastas no projeto: `assets/audio/musica/` e `assets/audio/efeitos/`, com os nomes de arquivo da coluna "Arquivo".

## Músicas (loops)

| # | Arquivo | Onde toca | Clima | Duração do loop |
|---|---|---|---|---|
| 1 | `titulo.ogg` | splash e tela inicial | convidativo, tema principal do jogo | 30–60 s |
| 2 | `campus.ogg` | mapa do campus | animado, de passeio, para ouvir muito tempo | 60–120 s |
| 3 | `interior.ogg` | salas, laboratórios e Bloco de CC | calmo, de sala de aula | 45–90 s |
| 4 | `biblioteca.ogg` | Biblioteca Central | bem tranquilo, de estudo (pode ser igual ao 3) | 45–90 s |
| 5 | `batalha.ogg` | batalhas na grama | rápido, mas sem estresse | 40–60 s |
| 6 | `batalha_ginasio.ogg` | ginásios, rival e guardiões | mais tenso e épico que o 5 | 45–75 s |
| 7 | `batalha_final.ogg` | vilão na Medicina | sombrio e dramático | 60–90 s |
| 8 | `creditos.ogg` | fim do jogo e créditos | comemorativo, de missão cumprida | 60–120 s |

## Jingles (tocam uma vez, por cima da música ou no lugar dela)

| # | Arquivo | Quando | Duração |
|---|---|---|---|
| 9 | `vitoria.ogg` | venceu uma batalha | 3–5 s |
| 10 | `derrota.ogg` | perdeu uma batalha (3 erros) | 2–4 s |
| 11 | `nivel.ogg` | subiu o nível de domínio | 2–3 s |
| 12 | `simbolos.ogg` | ganhou símbolos novos (luz, ginásio, laboratório) | 3–4 s |
| 13 | `missao.ogg` | concluiu uma missão opcional | 2–3 s |

## Efeitos de interface

| # | Arquivo | Quando | Como soa |
|---|---|---|---|
| 14 | `cursor.wav` | mover a seta em menus e opções | clique curto e agudo |
| 15 | `confirmar.wav` | ENTER numa opção | "plim" positivo |
| 16 | `voltar.wav` | ESC, cancelar | "plim" mais grave ou abafado |
| 17 | `menu_abrir.wav` | abrir o menu, o Grimório ou o Mapa | "fwip" curto |
| 18 | `pagina.wav` | virar página de livro ou do Grimório | papel |
| 20 | `fala.wav` | blip de fala, um por página (tocado com tons diferentes por personagem) | "bip" bem curto (~40 ms) |
| 21 | `digitar.wav` | cada tecla digitada na batalha | tique bem leve |

## Efeitos no campus

| # | Arquivo | Quando | Como soa |
|---|---|---|---|
| 22 | `parede.wav` | esbarrar em parede ou árvore | "tump" abafado |
| 23 | `porta.wav` | entrar ou sair de prédio | porta abrindo |
| 24 | `porta_trancada.wav` | porta trancada | maçaneta travada |
| 25 | `grama.wav` | pisar na grama alta | farfalhar curto |
| 26 | `encontro.wav` | Regexmon aparece na grama | alerta subindo (o "!" do encontro) |
| 27 | `luz.wav` | pegar a luz brilhante | brilho mágico |

## Efeitos de batalha

| # | Arquivo | Quando | Como soa |
|---|---|---|---|
| 28 | `lancar.wav` | enviar a resposta (ataque ou defesa) | "zap" de feitiço |
| 29 | `acerto.wav` | ataque certo, o inimigo leva dano | impacto |
| 30 | `defesa.wav` | defesa certa | escudo ou "ting" metálico |
| 31 | `erro.wav` | resposta errada, a jogadora perde vida | "bzzt" negativo |
| 32 | `dica.wav` | a dica aparece (2º erro) | "ding" de ideia |

## Resumo

- 8 músicas
- 5 jingles (feitos: gerados por `tests/tools_sfx.py`)
- 18 efeitos (feitos: gerados por `tests/tools_sfx.py`)

Falta só a música: o mínimo são as músicas 1, 2, 5 e 7.

**Onde buscar**
- **Grátis:** OpenGameArt (filtrar por CC0 ou CC-BY), itch.io (busca "chiptune music pack" e "8-bit sfx", muitos gratuitos ou pagos baratos), freesound.org (efeitos, conferir a licença de cada um).
- **Para fazer:** BeepBox (músicas chiptune no navegador), jsfxr / sfxr (efeitos retrô em segundos), Bfxr.

Quem tiver licença CC-BY precisa de crédito: anotar autor, link e licença de cada arquivo para pôr nos CRÉDITOS.
