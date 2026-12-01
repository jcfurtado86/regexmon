# Versão da arte de batalha da jogadora com o cabelo rosa: troca o tom só dos
# pixels de cabelo (dourado e castanho saturados, na região da cabeça), sem
# mexer na pele, no boné, nas alças nem na mochila.
# Uso: python tests/tools_pink_battle_sprite.py <regexplayer.png> <saída.png>
import colorsys, sys
from PIL import Image
SRC, DST = sys.argv[1], sys.argv[2]
im = Image.open(SRC).convert('RGBA')
px = im.load()
W, H = im.size
PINK = 330 / 360.0
n = 0
for y in range(600, 980):
    for x in range(160, 740):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        hd = h * 360
        # alças da mochila (marrom-escuro) na faixa dos ombros: ali só as pontas
        # claras do cabelo mudam de cor
        if y > 880 and 240 <= x <= 580 and v < 0.55:
            continue
        if 18 <= hd <= 55 and s >= 0.45 and 0.12 <= v:
            nr, ng, nb = colorsys.hsv_to_rgb(PINK, min(1, s * 0.75), min(1, v * 1.04))
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            n += 1
im.save(DST)
print('pixels de cabelo:', n)
