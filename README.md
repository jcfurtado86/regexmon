# RegexMon

Jogo RPG 2D de apoio ao ensino-aprendizagem de **expressões regulares**, ambientado no campus Marco Zero da UNIFAP. Desenvolvido em **Godot 4.7** como Trabalho de Conclusão de Curso de Lorena Roberta Nunes Guimarães (Ciência da Computação, UNIFAP, 2026), com orientação do Prof. Dr. Julio Cezar Costa Furtado. Desenvolvimento: Lorena Roberta Nunes Guimarães e Julio Cezar Costa Furtado. Desenvolvimento adicional: Anderson dos Santos Guerra, Gabriel Enrique Almeida Gonçalves e José Olimpio de Freitas Dias Júnior.

A jogadora, Mini me, herda dos avós a missão de proteger o campus dos Regexmons. Cada batalha tem dois turnos:

- **Ataque (reconhecimento):** digitar uma string que case com o feitiço (regex) do Regexmon.
- **Defesa (síntese):** escrever uma regex que aceite um conjunto de strings e rejeite outro.

![Demonstração do RegexMon: tela inicial, batalha com ataque e defesa, dica após o 2º erro e Grimório](docs/demo.gif)

[Vídeo completo da demonstração (3min30s, com som)](docs/demo.mp4): abertura, tela inicial, Vô Chico, a câmera deslizando entre as telas, a luz no campo, o MAPA com zoom, batalha na grama, ginásio da Quadra com a dica, Grimório, um livro da Biblioteca Central, porta trancada pelo domínio, Laboratório do Escape e a batalha final.

A progressão segue os grupos de metacaracteres: **representantes** (ginásio da Quadra), **quantificadores** (ginásio do RU) e **âncoras** (ginásio do prédio de Engenharia). Depois vêm a **Trilha dos Laboratórios** (escape `\`, ou `|` e grupo `( )`), o rival na estrada oeste, três guardiões na estrada norte e a batalha final contra o vilão, no Bloco de Medicina.

## Versão 2.0

- **Mapa por telas**, no estilo Zelda de Game Boy: 25 telas numa grade 6x8 no formato do campus, com a câmera deslizando entre elas (ver [docs/MAPA_TELAS.md](docs/MAPA_TELAS.md)). A jogadora anda um tile por toque.
- **Interiores próprios** para cada prédio (uma tela cada), incluindo os três laboratórios da trilha.
- **Missões opcionais repetíveis** (vigia, motorista, porteiro e locutora) e dicas dos moradores.
- **Menu MAPA**: o campus, com zoom (1x, 2x e 4x), a jogadora e o objetivo marcados; o que ainda não foi visitado fica coberto por nuvens.
- **Rival e guardiões da estrada** ficam na saída da tela e acompanham a jogadora, bloqueando a passagem até serem vencidos (ENTER, de frente).
- **Batalha final** contra o vilão com 3 Regexmons, do mais fácil ao mais difícil.
- **Bússola** que aponta a saída da tela rumo ao objetivo.
- **Idioma**: português do Brasil ou inglês, na tela inicial.
- **Abertura** com as logos do SERDE, do curso de Ciência da Computação e da UNIFAP.

## Como rodar

1. Instale o Godot 4.7 (a versão do Flathub serve: `flatpak install flathub org.godotengine.Godot`).
2. Abra o projeto pela pasta do repositório e rode a cena principal (`scenes/Splash.tscn`, que abre a tela inicial), ou pela linha de comando:

```sh
godot --path .
```

Controles: setas para andar, **ENTER** para conversar e confirmar, **F11** ou **Alt+Enter** para alternar a tela cheia (o jogo abre em tela cheia), **ESC** para o menu (Grimório, Mapa, Missão, Salvar, Tela inicial, Sair). Na batalha, ENTER abre a digitação e um segundo ENTER lança a resposta; ESC volta.

Atalhos de teste, só ao rodar pelo editor (builds de debug):

- **F9:** leva a jogadora ao próximo objetivo.
- **F10:** numa batalha, com o menu de resposta aberto, preenche uma resposta correta.

## Exportar para Windows

Requer os templates de exportação do Godot 4.7.2.

```sh
godot --headless --path . --export-release "Windows Desktop" build/windows/RegexMon.exe
```

O executável sai com os dados embutidos (um único `.exe`). A pasta `build/` não é versionada.

## Como o jogo está organizado

```
scenes/      cenas: SceneManager e Splash; mapa/ (Town, jogadora, portas, grama),
             mapa/objetos/ (prédios, carros, postes...), interiores/ (salas),
             batalha/ e interface/
scripts/     scripts: SceneManager; autoload/ (estado, roteiro, idioma, som, falas,
             HUD, Grimório, mapa, regex), mapa/, batalha/ e interface/
assets/      imagens, fontes, sons (assets/Audio/efeitos)
data/        desafios, livros e missões (data/en/: versão em inglês)
locale/      traduções do texto (locale/en/*.json)
tests/       testes e ferramentas
docs/        documentação
```

| Arquivo | Responsabilidade |
|---|---|
| `scenes/Splash.tscn` | Abertura com as logos; abre a cena principal |
| `scripts/SceneManager.gd` | Cena principal: tela inicial, troca de mapas, entrada e saída de batalhas |
| `scenes/mapa/Town.tscn`, `scripts/mapa/MapaTelas.gd`, `scripts/mapa/ScreenCamera.gd` | Mapa do campus por telas: a cena montada, as saídas de cada tela e a câmera que desliza |
| `scenes/interiores/*.tscn` | A sala de cada prédio (uma tela) |
| `scripts/autoload/GameState.gd` | Progresso (etapa da história, grupos liberados, domínio), requisitos dos ginásios, portas, save/load |
| `scripts/autoload/Story.gd` | Roteiro: portas, NPCs, diálogos, batalhas roteirizadas, trilha e missões |
| `data/challenges.json` | Os 23 desafios roteirizados (treino, grama, ginásios, rival, guardiões e vilão) |
| `data/biblioteca.json` | Os livros e exercícios da Biblioteca Central |
| `data/missoes.json` | Trilha dos Laboratórios, missões opcionais e dicas dos moradores |
| `scripts/autoload/RegexGenerator.gd` | Padrões procedurais da grama, por nível (1 a 3) e dificuldade (1 a 5) |
| `scripts/autoload/DefenseGenerator.gd` | Strings aceitas e rejeitadas da defesa procedural |
| `scripts/autoload/RegexValidator.gd` | Validação do ataque (busca) e da defesa (casamento completo ou busca) |
| `scripts/batalha/Hints.gd` | Dica exibida a partir do 2º erro numa batalha |
| `scripts/batalha/battle_scene.gd`, `battle_menu_control.gd` | Tela e lógica da batalha |
| `scripts/autoload/DialogueBox.gd`, `HUD.gd`, `scripts/interface/TitleScreen.gd`, `Menu.gd` | Interface: falas, faixa de objetivo e bússola, tela inicial, menu |
| `scripts/autoload/Grimorio.gd`, `MapaCampus.gd`, `BookReader.gd` | Grimório, mapa do campus e leitor dos livros |
| `scripts/autoload/I18n.gd`, `locale/`, `data/en/` | Idioma e tradução |
| `scripts/autoload/Audio.gd`, `assets/Audio/efeitos/` | Efeitos sonoros e jingles (gerados por `tests/tools_sfx.py`) |
| `scripts/autoload/Telemetry.gd` | Registro local das tentativas em CSV |

### Domínio e dificuldade

Cada acerto soma experiência no grupo do desafio: ataque de primeira +1, defesa de primeira +2, defesa depois de errar +1. Cada nível custa mais que o anterior (6, 16, 30 e 48 XP no total para os Lv 2 a 5). O domínio de cada grupo, de 1 a 5:

- deixa os Regexmons da grama daquele grupo mais complexos;
- faz a grama sortear com mais frequência o grupo em que a jogadora está mais fraca;
- é exigido pelos ginásios (Lv 3 no grupo do ginásio; Lv 3 nos três grupos para a final).

As batalhas obrigatórias da grama levam perto do Lv 2. Para o Lv 3, a jogadora treina na grama (encontros sem limite) ou faz as missões opcionais.

### Validação da defesa

Nos grupos de representantes e quantificadores, a regex precisa casar a **string inteira**. A partir das âncoras (e na final), a validação é por **busca**, como numa busca de texto real, para que `^`, `$` e `\b` façam diferença.

## Idioma e tradução

O texto em português é a referência; `locale/en/*.json` traz a tradução de cada frase para o inglês ("frase": "tradução"), carregada pelo jogo ao abrir. A escolha da tela inicial fica salva em `user://config.cfg`. Os padrões de regex e as palavras de exemplo dos desafios não são traduzidos, porque as respostas dependem deles.

Para traduzir frases novas:

```sh
python3 tests/tools_i18n.py extrair   # locale/en/*.json: frases novas entram com tradução vazia
# depois, preencher as traduções vazias
```

Para jogar ou testar em inglês sem mudar a configuração: `REGEXMON_LANG=en godot --path .`. Com `REGEXMON_I18N_LOG=1`, o jogo imprime cada frase em português que aparecer sem tradução.

## Telemetria

Cada resposta submetida gera uma linha em `telemetria.csv`, na pasta de dados do usuário:

- Linux: `~/.local/share/godot/app_userdata/Regexmon/` (ou `~/.var/app/org.godotengine.Godot/data/godot/app_userdata/Regexmon/` no Flatpak)
- Windows: `%APPDATA%\Godot\app_userdata\Regexmon\`

Colunas: data e hora, código do participante (informado na tela inicial), sessão, batalha, tipo, grupo, nível, turno, padrão, listas da defesa, resposta, acerto, tempo e domínio do grupo. Os exercícios da biblioteca, da trilha e das missões também são registrados. Nada é enviado pela rede. O código do participante permite cruzar os dados com pré/pós-testes e com o questionário IAQJEd.

## Testes

Os testes apagam o save e a telemetria locais e rodam sempre em português.

```sh
# Dados: desafios roteirizados, livros, trilha e missões
godot --headless --path . -s res://tests/validate_challenges.gd
godot --headless --path . -s res://tests/validate_library.gd

# Mapa por telas: alcance, bordas entre telas e alinhamento à grade
godot --headless --path . -s res://tests/test_mapa_telas.gd
godot --headless --path . -s res://tests/test_grade_telas.gd

# Bússola, missões e dicas do 2º erro
godot --headless --path . -s res://tests/test_compass_route.gd
godot --headless --path . -s res://tests/test_missoes.gd
godot --headless --path . -s res://tests/test_guardas.gd   # rival e guardiões bloqueiam a saída
godot --headless --path . -s res://tests/test_hints.gd

# Partida inteira simulando o teclado (leva alguns minutos)
godot --headless --path . -s res://tests/playthrough.gd

# A mesma partida em ritmo de leitura, com a janela aberta
godot --path . -s res://tests/demo.gd
```

Com a janela aberta (e `SHOTS=<pasta>` para gravar capturas): `test_library.gd`, `test_battle_ui.gd`, `test_hud_fade.gd`, `shot_doors.gd`, `shot_mapa_menu.gd`, `shot_grimorio.gd`, `shot_telas.gd` (todas as telas e salas), `shot_missoes.gd`, `shot_splash.gd` e `shot_idioma.gd` (com `REGEXMON_LANG=en`).

### Regravar o vídeo de demonstração

O roteiro do vídeo está em `tests/video_demo.gd`. A gravação usa o Movie Maker do Godot (tempo fixo, não depende da velocidade da máquina) e depois o ffmpeg:

```sh
REGEXMON_SOM=1 godot --path . --resolution 1280x720 --fixed-fps 30 \
      --write-movie build/demo/demo.avi -s res://tests/video_demo.gd

ffmpeg -i build/demo/demo.avi -vf "scale=960:540:flags=neighbor" -c:v libx264 -crf 26 \
       -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart docs/demo.mp4
```

O GIF do topo junta trechos do vídeo (0–5 s, 36–52 s, 84–108 s e 122–134 s) a 8 quadros por segundo.

## Créditos de arte

Cenário, interiores e personagens dos NPCs: Modern Exteriors e Modern Interiors (LimeZu); a versão gratuita do Modern Interiors só permite uso não comercial. Parte da interface de batalha, do sprite da jogadora e da fonte ainda vem de recursos de fãs baseados em Pokémon FireRed e deve ser substituída antes de uma distribuição pública.
