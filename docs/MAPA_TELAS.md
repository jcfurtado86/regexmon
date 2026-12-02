# Mapa do campus (por telas)

O campus (`scenes/mapa/Town.tscn`) é dividido em telas, no estilo Zelda de Game Boy. A câmera fica parada na tela onde a jogadora está. Quando ela passa da borda, a câmera desliza até a tela vizinha (0,4 s) e a jogadora espera parada (`scripts/mapa/ScreenCamera.gd`).

Tudo fica gravado nas cenas: chão, prédios, mata, grama alta, flores, decoração e paredes. Só as portas e os personagens são postos pelo código (`GameState.INTERIORS`, `Story.TOWN_NPCS`).

## Tamanho da tela

- Cada tela tem **640x352 px (40x22 tiles)** e aparece com zoom 0,5. A janela de 320x180 mostra 640x360; a sobra de 8 px embaixo fica coberta por uma faixa preta (`BarraRodape`), para nada da tela de baixo vazar.
- A interface (falas, HUD, batalha, grimório) é desenhada por cima da câmera e não muda de tamanho.
- A jogadora anda um tile por passo e vira e anda no mesmo toque.

## Grade

São 6 colunas e 8 linhas, com 25 telas. As linhas vão de A (norte) a H (sul) e as colunas de 1 (oeste) a 6 (leste). A tela `XN` começa em (8 + (N-1)·640, 8 + linha·352). As saídas de cada tela e as ruas que as ligam estão em `scripts/mapa/MapaTelas.gd`.

| | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| **A** | | | Medicina (final) | | | |
| **B** | Estrada norte | Estrada norte | Estrada norte | | | |
| **C** | Estrada oeste | | | | | |
| **D** | Laboratório dos Grupos | Laboratório do Ou | Laboratório do Escape | | | Engenharia (ginásio 3) |
| **E** | Rádio e casa | Prédios | Fonte e grama alta | Centro | | Estrada leste |
| **F** | Prédios cinza | RU (ginásio 2) | Reitoria e Biblioteca | Ônibus | DEPLA | Bloco de CC (início) |
| **G** | | | Estacionamento sul | Quadra (ginásio 1) | Piscina | Campo de futebol |
| **H** | | | Entrada sul | | | |

## Regras do mapa

- Mata só nas bordas do mapa e onde havia mata no campus. As quinas são fechadas, para não haver softlock na troca de tela.
- Uma troca de tela nunca deixa a jogadora de frente para uma colisão.
- Na borda de baixo do mapa há uma fileira extra de árvores, sem colisão e fora da tela, para só as copas aparecerem.
- Nada fica sobre a grama alta, além de flores e árvores.
- Tudo o que a jogadora toca fica na grade dela: tiles com bordas em 16k + 8 (`tests/test_grade_telas.gd`). A origem de cada objeto fica 16 px acima da base da colisão (regra do y-sort).

## Interiores

Cada prédio tem a sua sala (`scenes/interiores/<id>.tscn`), com uma tela de 20x11 tiles e câmera fixa. A porta fica embaixo, no meio, e a jogadora entra em `GameState.INTERIOR_SPAWN`. As salas são montadas com o pacote Modern Interiors (`assets/Interiores/`): CC, DEPLA, RU, Engenharia, Medicina, Biblioteca e os três laboratórios da trilha.

## Caminho da história

1. **F6** CC (Vô Chico).
2. **G6** campo (a luz).
3. **F5** DEPLA (Vó Rita e treino).
4. Grama alta e **G4** Quadra (ginásio 1).
5. **F2** RU (ginásio 2), passando pela Reitoria e Biblioteca em **F3**.
6. **D6** Engenharia (ginásio 3), subindo pela **E6**.
7. Trilha dos Laboratórios: **D3** escape, **D2** ou e **D1** grupos.
8. Rival na **C1**, guardiões em **B1**, **B2** e **B3** e, por fim, **A3** Medicina (final).

## Testes e ferramentas

- `tests/test_mapa_telas.gd`: alcance a partir do início, nada fora das telas, bordas coerentes entre telas e personagens em tiles livres.
- `tests/test_grade_telas.gd`: alinhamento à grade.
- `tests/test_compass_route.gd`: a bússola leva ao objetivo pela tela vizinha certa.
- `tests/shot_telas.gd`: captura de cada tela e de cada sala.
- `tests/tools_minimapa.py`: gera o minimapa do menu MAPA (`assets/UI/mapa_campus.png`).
