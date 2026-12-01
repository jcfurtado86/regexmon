# Backlog

## Ideias

(nenhuma pendente)


## Bugs achados na jogada completa (30/11/2026, código FINAL01)

Partida do início ao FIM só com teclado e bússola: 33 batalhas, 69 respostas, 3 erros (2 de digitação da ferramenta de teste, 1 causado pela fonte).

### Pedagógicos (prioridade alta)

- **Bússola em linha reta não leva à Medicina.** Do Prédio de Engenharia ela aponta para o norte, através da mata. O caminho real dá a volta pelo oeste, sobe e volta para o leste (cerca de 680 passos). Fiquei vários minutos em becos sem saída. Saídas possíveis: apontar para pontos intermediários (waypoints) ou abrir uma passagem mais direta.

### Batalha

- **Seletor vaza para SAIR.** As setas apertadas enquanto a fala de abertura ainda está na tela movem o cursor de LUTAR para SAIR. O seletor deve ignorar as setas enquanto houver fala e sempre abrir em LUTAR.
- **Fala do seletor fixa.** Todo inimigo diz "Ahhh... tente me decifrar se for capaz!" no seletor, mesmo depois de uma fala própria.
- **"Lv10" ou mais estoura a caixa** do MINI ME (o segundo dígito sai pela borda).
- **"ing" vira "ina"** na linha inferior "X utilizou:", porque a perna do "g" é cortada.

### Mapa e colisão

> Hipótese do Julio para os dois itens abaixo: a jogadora talvez não esteja em cima do ônibus ou do prédio, mas no chão, atrás deles. Ela só seria desenhada por cima por causa da ordem de desenho (o y-sort). Se for isso, o conserto é a origem do y-sort desses sprites, não mais colisão. Avaliar antes de mexer nas colisões.

- **Prédios altos com telhado atravessável.** É possível entrar 2 ou 3 tiles no telhado dos prédios azuis, amarelos e cinza de vários andares (a jogadora some atrás do sprite). Só a base tem colisão.
- **Teto do ônibus pisável.** Dá para andar na fileira de cima do ônibus amarelo (mesmo problema que os carros tinham).
- **Possível travamento depois de bater em árvore.** Depois de esbarrar num tronco, uma sequência de setas para a esquerda e para cima não moveu a personagem, e só voltou a andar com a seta para baixo. Ainda não sei se é o jogo ou o xdotool, então falta reproduzir à mão.
- **Taxa de encontros alta na grama.** Em alguns trechos houve uma batalha a cada 1 a 4 passos, e atravessar a grama até o RU custou várias batalhas seguidas. Vale avaliar se cansa (o jogo não deve ficar maçante).

### Visual menor

- No final, o sprite do Vô Chico fica escondido atrás da faixa de objetivo do HUD.

## Feito

- **Biblioteca Central (sala de estudos)** no prédio amarelo ao lado da Reitoria. Tem oito estantes, e cada uma guarda um livro de leitura em tela cheia, com 6 a 8 páginas: conceito, exemplos explicados, erros comuns e usos reais. Os livros são: O que é uma regex; Representantes: ponto e lista; Lista negada; Quantificadores ? e *; Quantificadores + e { }; Âncoras ^ e $; Borda de palavra; Escape, ou e grupo. Depois da leitura há 3 exercícios de múltipla escolha com placar, registrados na telemetria com o tipo `estudo`. O conteúdo fica em `data/biblioteca.json` e é validado por `tests/validate_library.gd`. O fluxo no jogo é testado por `tests/test_library.gd`.
- **Fonte:** o `$` foi desenhado na pkmnfl.ttf (antes saía `₽`). O `l` ganhou uma perna embaixo, o `1` ganhou base larga e o `0` ficou cortado, para não se confundirem com `1`, `l` e `O`.
