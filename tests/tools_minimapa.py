# Gera assets/UI/mapa_campus.png, a imagem do mapa do menu: o mapa do campus
# renderizado (tests/render_map.gd com SCALE=0.25) e, fora das telas
# (MapaTelas.gd), mata no lugar do vazio.
# Uso: python tests/tools_minimapa.py <mapa.png renderizado a 0.25>
import sys, re
from PIL import Image
SRC = sys.argv[1]
SCALE = 0.25
src = open('scripts/mapa/MapaTelas.gd').read()
TW, TH = [int(v) for v in re.search(r'SCREEN := Vector2\((\d+), (\d+)\)', src).groups()]
rows = re.search(r'ROWS := "([A-Z]+)"', src).group(1)
screens = re.findall(r'^\t"([A-Z]\d+)": \{', src, re.M)
im = Image.open(SRC).convert('RGB')
tree = Image.open('assets/Trees/ME_Singles_City_Props_16x16_Tree_12.png').convert('RGBA')
# mata em miniatura: árvores de 16 px reduzidas a 1/4, em fileiras desencontradas
tile = Image.new('RGBA', (16, 16), (54, 128, 72, 255))
small = tree.resize((max(1, tree.width // 4), max(1, tree.height // 4)), Image.LANCZOS)
for dx, dy in [(0, 0), (8, 4), (4, 8), (12, 12)]:
    tile.alpha_composite(small, (dx % 16, dy % 16))
forest = Image.new('RGB', im.size)
for y in range(0, im.height, 16):
    for x in range(0, im.width, 16):
        forest.paste(tile.convert('RGB'), (x, y))
mask = Image.new('L', im.size, 0)
sw, sh = int(TW * SCALE), int(TH * SCALE)
for code in screens:
    r = rows.index(code[0]); c = int(code[1:]) - 1
    mask.paste(255, (c * sw, r * sh, c * sw + sw, r * sh + sh))
out = Image.composite(im, forest, mask)
out.save('assets/UI/mapa_campus.png')
print('mapa do menu:', out.size)
