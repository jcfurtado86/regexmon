# Proposta: mapa por telas (estilo Zelda de Game Boy)

Branch `mapa-telas`. É só uma proposta: o jogo ainda não foi alterado.

![Mapa por telas](mapa_telas/mapa_telas.png)

Imagens: `mapa_telas/mapa_telas.png` (visão geral), `mapa_telas/mapa_telas_completo.png` (escala real) e `mapa_telas/tela_XX.png` (uma por tela). Geradas por `tests/tools_mapa_telas.py` a partir de recortes do mapa atual.

## Por que o mapa precisa mudar

No mapa atual, com telas do tamanho da janela (320x160), 79 dos 126 objetos grandes ficariam cortados entre duas telas. Além disso, 41 deles são maiores do que uma tela inteira: os prédios de tijolo, a Medicina, o campo e o prédio em X.

## Tamanho da tela

Cada tela tem **640x352 px (40x22 tiles)** e aparece com a câmera a 0,5 (cada pixel do jogo vira 2 pixels na janela, em vez de 4).

- Todos os prédios cabem inteiros. A Medicina perde só 48 px do telhado no topo.
- A interface (falas, HUD, batalha, grimório) fica do mesmo tamanho, porque é desenhada por cima da câmera.
- Sobra uma faixa de 8 px embaixo, que pode virar a barra de objetivo.
- Custo: a jogadora e o mapa aparecem com metade do tamanho na tela.

A alternativa seria manter a câmera atual com telas de 320x176. Para isso, todos os prédios teriam de ser trocados por versões com no máximo uns 8 tiles de altura.

## As telas

Linhas: A ao norte, D ao sul. Colunas: 1 a oeste, 5 a leste.

| | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| **A** | Mata (grama alta) | Medicina (final) | Estrada norte (grama alta) | Rádio | Engenharia (ginásio 3) |
| **B** | Grama alta | Laboratórios | Reitoria e Biblioteca | Grama alta e casa | Estacionamento leste |
| **C** | RU (ginásio 2) | Prédio em X | Praça central | DEPLA | Bloco de CC (início) |
| **D** | (fora do mapa) | Estacionamento sul | Entrada sul (pórtico) | Quadra (ginásio 1) | Campo de futebol |

São 19 telas, contra cerca de 120 de mata e caminho no mapa atual com a mesma câmera. A disposição segue a do mapa de hoje: o CC, a Engenharia e o campo a leste, a Medicina ao norte e a entrada ao sul.

## Caminho da história

1. **C5** CC (Vô Chico).
2. **D5** campo (a luz).
3. **C4** DEPLA (Vó Rita e treino).
4. **B4** grama alta.
5. **D4** Quadra (ginásio 1).
6. Pela praça **C3** e pelo prédio em X **C2** até o **C1** RU (ginásio 2), com grama em **B1**.
7. Pelo norte (**B3**, **A3**, **A4**) até a **A5** Engenharia (ginásio 3).
8. Volta pela estrada norte até a **A2** Medicina (final).

A Biblioteca fica em **B3**, no meio do caminho entre o RU e a Engenharia.

## O que muda no jogo

- **Câmera:** a câmera da jogadora para de seguir e fica fixa na tela atual. Ao passar da borda, a jogadora para, a câmera desliza até a tela vizinha (uns 0,4 s) e ela anda um tile para dentro.
- **Mapa:** um Town novo, montado tela a tela, com os prédios e objetos atuais nas posições da proposta. Tudo fica gravado na cena.
- **Portas e saídas:** as posições de portas, saídas, NPCs e pontos da história mudam (GameState.INTERIORS, Story).
- **Bússola:** fica mais simples. Aponta para a saída da tela atual que leva ao objetivo, então a lista de pontos intermediários deixa de ser necessária.
- **O que não muda:** salas, batalhas, grimório, biblioteca e telemetria.

## Em aberto

- Aceitar a câmera a 0,5 ou redesenhar os prédios para telas menores?
- Ordem e posição das telas: a disposição real do campus pesa mais do que a história?
- A faixa de 8 px embaixo vira uma barra de HUD?
