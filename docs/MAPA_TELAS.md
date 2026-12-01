# Proposta: mapa por telas (estilo Zelda de Game Boy)

Branch `mapa-telas`. É só uma proposta: o jogo ainda não foi alterado.

![Mapa por telas](mapa_telas/mapa_telas.png)

Imagens: `mapa_telas/mapa_telas.png` (visão geral), `mapa_telas/mapa_telas_completo.png` (escala real) e `mapa_telas/tela_XX.png` (uma por tela). Geradas por `tests/tools_mapa_telas.py` a partir de recortes do mapa atual e dos tiles andáveis dele (`tests/reach.gd`).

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

A grade tem 6 colunas e 8 linhas, com a mesma proporção do mapa atual. Cada lugar fica na célula que corresponde à sua posição real no mapa de scroll contínuo, e as telas se ligam pelas mesmas ruas, então o formato do campus se mantém. As células que eram só mata ficam de fora, e os prédios podem ficar cortados. São 25 telas. Há mata nas bordas onde o mapa acaba e, entre telas vizinhas, onde a mesma fronteira no mapa atual tinha mata ou bloqueio (calculado a partir dos tiles andáveis, `mapa_telas/alcance_mapa_atual.json`). As ruas que ligam as telas ficam sempre abertas.

Linhas: A ao norte, H ao sul. Colunas: 1 a oeste, 6 a leste.

| | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| **A** | | | Medicina (final) | | | |
| **B** | Estrada norte | Estrada norte | Estrada norte | | | |
| **C** | Estrada oeste | | | | | |
| **D** | Laboratórios oeste | Laboratórios | Prédio genérico | | | Engenharia (ginásio 3) |
| **E** | Laboratórios e prédios | Laboratório | Reitoria e Biblioteca | Centro | | Estrada leste |
| **F** | Prédio em X | RU (ginásio 2) | Grama alta | Ônibus | DEPLA | Bloco de CC (início) |
| **G** | | | Estacionamento sul | Quadra (ginásio 1) | Piscina | Campo de futebol |
| **H** | | | Entrada sul | | | |

## Caminho da história

1. **F6** CC (Vô Chico).
2. **G6** campo (a luz).
3. **F5** DEPLA (Vó Rita e treino).
4. Grama alta em **F4** e **F3**.
5. **G4** Quadra (ginásio 1).
6. **F2** RU (ginásio 2), passando pela grama de **F3**.
7. Volta a leste e sobe por **E6** até a **D6** Engenharia (ginásio 3).
8. Pela Reitoria **E3**, os laboratórios (**D3**, **D2**, **D1**) e as estradas oeste e norte (**C1**, **B1**, **B2**, **B3**) até a **A3** Medicina (final).

A Biblioteca fica em **E3**, no centro do mapa.

![Comparação com o mapa atual](mapa_telas/comparacao_formato.png)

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
