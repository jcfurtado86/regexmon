# Gera o ícone do jogo em pixel art (32x32, ampliado sem borrar):
# selo roxo com borda dourada e o símbolo [.*] no meio.
# Uso: python3 tests/tools_icone.py -> icon.png (256x256), assets/UI/icone_32.png e assets/UI/icone.ico (Windows)
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N = 32
BG_TOP, BG_BOT = (88, 60, 150), (46, 30, 92)
GOLD, GOLD_DARK = (246, 204, 84), (176, 120, 40)
CYAN, YELLOW, INK, WHITE = (140, 226, 255), (255, 220, 80), (24, 14, 44), (255, 255, 255)

img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
px = img.load()

# Selo: quadrado de cantos arredondados (raio 4), com degradê vertical e borda dourada.
def inside(x, y, r=4, m=0):
    lo, hi = m, N - 1 - m
    if x < lo or y < lo or x > hi or y > hi:
        return False
    cx = min(max(x, lo + r), hi - r)
    cy = min(max(y, lo + r), hi - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 1
for y in range(N):
    t = y / (N - 1)
    bg = tuple(int(BG_TOP[i] * (1 - t) + BG_BOT[i] * t) for i in range(3))
    for x in range(N):
        if inside(x, y):
            px[x, y] = GOLD + (255,)
        if inside(x, y, 3, 2):
            px[x, y] = bg + (255,)
# sombra da borda embaixo e à direita
for y in range(N):
    for x in range(N):
        if px[x, y][3] and px[x, y][:3] == GOLD and (not inside(x + 1, y + 1) ):
            px[x, y] = GOLD_DARK + (255,)

# Símbolo [.*] (desenho 1 = cor; contorno escuro em volta).
GLYPHS = {
    '[': ["111", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "1..", "111"],
    ']': ["111", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "..1", "111"],
    '.': ["11", "11"],
    '*': ["...1...", "1..1..1", ".1.1.1.", "..111..", ".1.1.1.", "1..1..1", "...1..."],
}
marks = {}
def put(ch, ox, oy, color):
    for j, row in enumerate(GLYPHS[ch]):
        for i, c in enumerate(row):
            if c == '1':
                marks[(ox + i, oy + j)] = color
y0 = 9
put('[', 4, y0, CYAN)
put('.', 10, y0 + 12, YELLOW)
put('*', 14, y0 + 3, YELLOW)
put(']', 24, y0, CYAN)
# contorno
for (x, y) in list(marks):
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            q = (x + dx, y + dy)
            if q not in marks and 0 <= q[0] < N and 0 <= q[1] < N:
                px[q] = INK + (255,)
for (x, y), c in marks.items():
    px[x, y] = c + (255,)
# brilho no canto
for (x, y) in [(25, 4), (24, 5), (25, 5), (26, 5), (25, 6)]:
    px[x, y] = WHITE + (255,)

img.save(os.path.join(ROOT, 'assets/UI/icone_32.png'))
big = img.resize((256, 256), Image.NEAREST)
big.save(os.path.join(ROOT, 'icon.png'))
big.save(os.path.join(ROOT, 'assets/UI/icone.ico'), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print('icon.png, assets/UI/icone_32.png, assets/UI/icone.ico')
