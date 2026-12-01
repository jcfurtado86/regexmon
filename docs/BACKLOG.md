# Backlog

## Ideias

(nenhuma pendente)


## Bugs achados na jogada completa (30/11/2026, código FINAL01)

Todos resolvidos em 01/12/2026 (ver "Feito").

## Feito (v2.0, branch mapa-telas)

- **Mapa por telas** no estilo Zelda de Game Boy: 25 telas de 40x22 tiles, numa grade 6x8 no formato do campus, com câmera que desliza entre as telas (ver `docs/MAPA_TELAS.md`). O mapa contínuo antigo e as ferramentas dele saíram do projeto.
- **Movimento de um tile por passo**: vira e anda no mesmo toque.
- **Interiores próprios** para cada prédio (uma tela cada, com o pacote Modern Interiors), no lugar da sala única com tom por prédio. As estantes da biblioteca estão gravadas na cena.
- **Trilha dos Laboratórios** (depois do ginásio 3): três salas, cada uma com um professor que ensina `\`, `|` e `( )`, com exercícios. No fim, os símbolos "outros" são liberados.
- **Rival na estrada oeste** (revisão), **três guardiões na estrada norte** e **final só contra o vilão** (Corrompemon).
- **Missões opcionais repetíveis**: vigia (placas), motorista (horários), porteiro (crachá) e locutora (rádio). A primeira vez vale +2 de domínio e as outras, +1 (`data/missoes.json`).
- **Dicas dos moradores**.
- **Menu MAPA**: visão geral do campus, com a jogadora e o objetivo marcados (`MapaCampus.gd`).
- **Bússola** aponta para a próxima tela no caminho mais curto até o objetivo.
- **Decoração** com o Modern Exteriors (pombos, fonte, bandeira, canteiros, lixeiras e placas), além de mais postes e bancos.
- Tela de grupo (Pokémon) removida.

## Feito (v1)

- **Bússola até a Medicina** com pontos intermediários (`HUD.ROUTES`): da Engenharia, a linha reta atravessava a mata. Os pontos são as viradas do menor caminho a pé (683 passos, subindo a calçada alta pela escada da esquerda), gerados por `tests/route.gd`. Quem só segue a bússola chega à porta pelo caminho mínimo (`tests/test_compass_route.gd`).
- **Seletor da batalha** sempre abre em LUTAR e ignora as setas enquanto houver fala. A fala do seletor muda conforme o momento ("X quer lutar!", "Agora X ataca!", "X resistiu.", "A defesa falhou.").
- **Lv de dois dígitos**: o "Lv" da caixa da jogadora virou texto e o número fica inteiro dentro da caixa.
- **"ing" virava "ina"**: as linhas do menu de ataque cortavam a perna do g, j, p, q, y. Testes em `tests/test_battle_ui.gd`.
- **Ordem de desenho (y-sort)**, gravada no mapa e nas cenas (nada em tempo de execução): as pastas Buildings, Extras e Lights não ordenavam por y (a jogadora parecia andar no teto do ônibus e dos prédios), e a origem dos objetos era o centro do desenho. Agora a origem de cada objeto fica 16 px acima da base e vale a regra: pés acima da base, atrás; abaixo, na frente. Grama alta e flores ficam fora do Node2D, sempre por baixo; o pórtico e os telhados girados do prédio em X, sempre por cima. Verificado em todos os objetos do mapa e em capturas de cada tipo (`tests/review_ysort.gd`; origens calculadas por `tests/ysort_origins.gd`).
- **"Travamento" depois de bater em árvore**: segurando a seta para cima contra a árvore, a esquerda era ignorada. Agora vale a última seta apertada (`tests/test_tree_bump.gd`).
- **Encontros na grama**: só o tufo sob o centro da jogadora sorteia o encontro, uma vez por passo (8%, ou 16% com encontros pendentes); antes, tufos duplicados ou fora da grade podiam sortear duas vezes no mesmo passo. A sequência de batalhas da jogada de teste não tem outra causa encontrada além da chance dobrada com encontros pendentes.
- **Alinhamento à grade**: o chão (tilemap) estava 3 px fora da grade da jogadora; prédios, veículos, postes, bancos e arquibancadas foram movidos (até 8 px) para a colisão cair em tiles inteiros, e as colisões passaram a ter tamanho múltiplo de 16 (`tests/align_grid.gd`). Peças de um mesmo prédio andam juntas. As árvores ficaram onde estavam: encaixá-las abria frestas na mata (comparação de área alcançável em `tests/reach.gd`).
- **Portas**: cada porta é um retângulo do tamanho da porta desenhada (as duas folhas nas duplas), na última fileira do prédio; só a porta principal de cada prédio leva para dentro. Testado em `tests/shot_doors.gd`, que entra por cada tile abaixo de cada porta e confere que os vizinhos não entram.
- **Medicina**: a calçada alta tem o degrau da frente bloqueado; sobe-se pelas escadas laterais, e as duas portas levam para dentro.
- **Nada sobre a grama alta** além de flores e árvores: 35 postes e 2 bancos foram movidos 1 tile (`tests/props_on_grass.gd`), e a grama sob os troncos foi tirada (`tests/grass_under_trees.gd`).
- **Sprite da jogadora no mapa** parecido com a menina da batalha: boné vermelho, cabelo comprido, camiseta branca e mochila verde. Em uso: cabelo rosa no mapa e na batalha (`Jogadora_Spritesheet_rosa.png`, `regexplayer_rosa.png`); a versão castanho-dourada continua salva (`Jogadora_Spritesheet.png`, `regexplayer.png`). Gerados por `tests/tools_make_girl_sprite.py` e `tests/tools_pink_battle_sprite.py`.
- **Grimório novo** (`Grimorio.gd`), em tela cheia, no estilo de enciclopédia: aba SÍMBOLOS (14 símbolos com explicação, exemplo e domínio; os não aprendidos aparecem como ???) e aba REGEXMONS (as 21 criaturas da história, com sprite, feitiço e situação: vencido, visto ou ???). Duas aparências, `livro` (em uso) e `aparelho`, trocadas pela variável `style`. O jogo passa a salvar os Regexmons já vistos (`GameState.seen`). Testado em `tests/shot_grimorio.gd`.
- **Biblioteca mais visível**: dica depois da primeira derrota, lembrete na Missão quando falta treino e aviso na tela na primeira passagem em frente ao prédio (além da fala da Vó Rita).
- **Flores** só no gramado normal: as 4 que estavam na grama alta saíram, e 313 foram plantadas em canteiros pelo gramado do mapa (`tests/flowers_plan.gd`).
- **Faixa de objetivo do HUD** mais alta, com o texto centrado na vertical.
- **Vô Chico atrás da faixa do HUD**: a faixa de objetivo fica quase transparente quando há um personagem embaixo dela (`tests/test_hud_fade.gd`).
- **Biblioteca Central (sala de estudos)** no prédio amarelo ao lado da Reitoria. Tem oito estantes, e cada uma guarda um livro de leitura em tela cheia, com 6 a 8 páginas: conceito, exemplos explicados, erros comuns e usos reais. Os livros são: O que é uma regex; Representantes: ponto e lista; Lista negada; Quantificadores ? e *; Quantificadores + e { }; Âncoras ^ e $; Borda de palavra; Escape, ou e grupo. Depois da leitura há 3 exercícios de múltipla escolha com placar, registrados na telemetria com o tipo `estudo`. O conteúdo fica em `data/biblioteca.json` e é validado por `tests/validate_library.gd`. O fluxo no jogo é testado por `tests/test_library.gd`.
- **Fonte:** o `$` foi desenhado na pkmnfl.ttf (antes saía `₽`). O `l` ganhou uma perna embaixo, o `1` ganhou base larga e o `0` ficou cortado, para não se confundirem com `1`, `l` e `O`.
