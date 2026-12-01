# RegexMon

Jogo RPG 2D de apoio ao ensino-aprendizagem de **expressões regulares**, ambientado no campus Marco Zero da UNIFAP. Desenvolvido em **Godot 4.7** como Trabalho de Conclusão de Curso de Lorena Roberta Nunes Guimarães (Ciência da Computação, UNIFAP, 2026), com orientação do Prof. Dr. Julio Cezar Costa Furtado.

A jogadora, Mini me, herda dos avós a missão de proteger o campus dos Regexmons. Cada batalha tem dois turnos:

- **Ataque (reconhecimento):** digitar uma string que case com o feitiço (regex) do Regexmon.
- **Defesa (síntese):** escrever uma regex que aceite um conjunto de strings e rejeite outro.

![Demonstração do RegexMon: tela inicial, batalha com ataque e defesa, dica após o 2º erro e Grimório](docs/demo.gif)

[Vídeo completo da demonstração (2min40s)](docs/demo.mp4): tela inicial, despertar no Bloco de CC, Vô Chico, a luz no campo, batalha na grama, ginásio da Quadra com a dica, Grimório, porta trancada pelo domínio, batalha final e encerramento.

A progressão segue os grupos de metacaracteres: **representantes** (ginásio da Quadra), **quantificadores** (ginásio do RU) e **âncoras** (ginásio do prédio de Engenharia), terminando na batalha final no Bloco de Medicina.

## Como rodar

1. Instale o Godot 4.7 (a versão do Flathub serve: `flatpak install flathub org.godotengine.Godot`).
2. Abra o projeto pela pasta do repositório e rode a cena principal (`SceneManager.tscn`), ou pela linha de comando:

```sh
godot --path .
```

Controles: setas para andar, **ENTER** para conversar e confirmar, **ESC** para o menu (Grimório, Missão, Salvar, Tela inicial).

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

| Arquivo | Responsabilidade |
|---|---|
| `SceneManager.gd` | Cena principal: tela inicial, troca de mapas, entrada e saída de batalhas |
| `GameState.gd` | Progresso (etapa da história, grupos liberados, maestria), requisitos dos ginásios, save/load |
| `Story.gd` | Roteiro: portas, NPCs e diálogos criados em tempo de execução; batalhas roteirizadas |
| `data/challenges.json` | Os 21 desafios roteirizados (treino, grama, ginásios e final) |
| `RegexGenerator.gd` | Padrões procedurais da grama, por nível (1 a 3) e dificuldade (1 a 5) |
| `DefenseGenerator.gd` | Strings aceitas e rejeitadas da defesa procedural |
| `RegexValidator.gd` | Validação do ataque (busca) e da defesa (casamento completo ou busca) |
| `Hints.gd` | Dica exibida a partir do 2º erro numa batalha |
| `battle_scene.gd`, `battle_menu_control.gd` | Tela e lógica da batalha |
| `DialogueBox.gd`, `TitleScreen.gd`, `Menu.gd` | Interface do overworld |
| `Telemetry.gd` | Registro local das tentativas em CSV |

### Maestria e dificuldade

Cada acerto soma experiência no grupo do desafio (vale mais quando é de primeira). O domínio de cada grupo, de 1 a 5:

- deixa os Regexmons da grama daquele grupo mais complexos;
- faz a grama sortear com mais frequência o grupo em que a jogadora está mais fraca;
- é exigido pelos ginásios (Lv 2 no grupo do ginásio; Lv 2 nos três grupos para a final).

### Validação da defesa

Nos grupos de representantes e quantificadores, a regex precisa casar a **string inteira**. A partir das âncoras (e na final), a validação é por **busca**, como numa busca de texto real, para que `^`, `$` e `\b` façam diferença.

## Telemetria

Cada resposta submetida gera uma linha em `telemetria.csv`, na pasta de dados do usuário:

- Linux: `~/.local/share/godot/app_userdata/Regexmon/` (ou `~/.var/app/org.godotengine.Godot/data/godot/app_userdata/Regexmon/` no Flatpak)
- Windows: `%APPDATA%\Godot\app_userdata\Regexmon\`

Colunas: data e hora, código do participante (informado na tela inicial), sessão, batalha, tipo, grupo, nível, turno, padrão, listas da defesa, resposta, acerto, tempo e domínio do grupo. Nada é enviado pela rede. O código do participante permite cruzar os dados com pré/pós-testes e com o questionário IAQJEd.

## Testes

```sh
# Desafios roteirizados: solução, construtos permitidos por etapa, necessidade das âncoras
godot --headless --path . -s res://tests/validate_challenges.gd

# Dicas do 2º erro
godot --headless --path . -s res://tests/test_hints.gd

# Partida inteira simulando o teclado (apaga o save local; leva alguns minutos)
godot --headless --path . -s res://tests/playthrough.gd

# A mesma partida em ritmo de leitura, com a janela aberta
godot --path . -s res://tests/demo.gd
```

### Regravar o vídeo de demonstração

O roteiro do vídeo está em `tests/video_demo.gd`. A gravação usa o Movie Maker do Godot (tempo fixo, não depende da velocidade da máquina) e depois o ffmpeg:

```sh
godot --path . --resolution 640x360 --fixed-fps 30 \
      --write-movie build/demo/demo.avi -s res://tests/video_demo.gd

ffmpeg -i build/demo/demo.avi -vf "scale=960:540:flags=neighbor" \
       -c:v libx264 -crf 26 -pix_fmt yuv420p -movflags +faststart -an docs/demo.mp4
```

O GIF do topo junta trechos do vídeo (0–7 s, 40–55 s, 72–88 s e 102–108 s) a 8 quadros por segundo.

## Créditos de arte

Cenário e personagens dos NPCs: Modern Exteriors e Modern Interiors (LimeZu). Parte da interface de batalha, do sprite da jogadora e da fonte ainda vem de recursos de fãs baseados em Pokémon FireRed e deve ser substituída antes de uma distribuição pública.
