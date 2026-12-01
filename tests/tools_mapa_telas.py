# Proposta de mapa por telas (estilo Zelda de Game Boy): monta uma imagem do
# campus dividido em telas de 640x352 px (40x22 tiles, vistas com a câmera a
# 0,5), usando recortes reais do mapa atual. Não altera o jogo.
# Uso: python tests/tools_mapa_telas.py <mapa.png de tests/render_map.gd com SCALE=1> <pasta de saída>
import sys
from PIL import Image, ImageDraw, ImageFont
import glob
Image.MAX_IMAGE_PIXELS = None
SRC, OUT = sys.argv[1], sys.argv[2]
MAP = Image.open(SRC).convert('RGB')
ORIGIN = (-3096, -1992)          # canto do mapa renderizado (coordenadas do mundo)
TW, TH = 640, 352                 # tamanho de uma tela
PATH_W, GAP, FOREST = 48, 96, 48  # largura do caminho, vão nas bordas, faixa de mata

def crop(x, y, w, h):
    return MAP.crop((x - ORIGIN[0], y - ORIGIN[1], x - ORIGIN[0] + w, y - ORIGIN[1] + h))

def tex(wx, wy, size=16, src=None):
    t = crop(wx, wy, size, size)
    return t
LAWN = crop(3016, 904, 16, 16)
SAND = crop(3192, 1000, 64, 64)
TALL = crop(3016, 1000, 16, 16)
WOOD = crop(-3000, -504, 128, 128)

def fill(img, r, t):
    x0, y0, w, h = r
    for y in range(y0, y0 + h, t.height):
        for x in range(x0, x0 + w, t.width):
            img.paste(t.crop((0, 0, min(t.width, x0 + w - x), min(t.height, y0 + h - y))), (x, y))

# Telas: linha (A = norte ... D = sul) e coluna (1 = oeste ... 5 = leste).
# exits: lado -> posição do vão (x para N/S, y para L/O); hub: onde os caminhos se encontram.
# build: [(recorte no mapa atual x, y, w, h), (posição na tela x, y)]; grass: retângulos de grama alta.
T = {
 'A1': dict(name='Mata (grama alta)', exits={'E': 336, 'S': 320}, hub=(320, 336),
            grass=[(64, 64, 224, 128), (384, 160, 192, 112)]),
 'A2': dict(name='Medicina (final)', exits={'W': 336, 'E': 336}, hub=(320, 336),
            build=[((-736, -1833, 384, 320), (128, 0))]),
 'A3': dict(name='Estrada norte (grama alta)', exits={'W': 336, 'E': 176, 'S': 320}, hub=(320, 176),
            grass=[(64, 48, 192, 96), (400, 224, 176, 80)]),
 'A4': dict(name='Rádio', exits={'W': 176, 'E': 232}, hub=(320, 232),
            build=[((-2024, -8, 96, 160), (120, 40)), ((-344, -40, 96, 176), (424, 24))]),
 'A5': dict(name='Engenharia (ginásio 3)', exits={'W': 232, 'S': 320}, hub=(320, 232),
            build=[((3064, 0, 288, 176), (176, 16))]),
 'B1': dict(name='Grama alta', exits={'N': 320, 'E': 280, 'S': 320}, hub=(320, 176),
            grass=[(64, 48, 208, 112), (400, 40, 176, 96)]),
 'B2': dict(name='Laboratórios', exits={'W': 280, 'E': 248}, hub=(320, 248),
            build=[((-2215, 392, 288, 176), (176, 24))]),
 'B3': dict(name='Reitoria e Biblioteca', exits={'N': 320, 'W': 248, 'E': 248, 'S': 320}, hub=(320, 248),
            build=[((-536, 488, 160, 160), (240, 40))]),
 'B4': dict(name='Grama alta e casa', exits={'W': 248, 'E': 176, 'S': 64}, hub=(320, 248),
            build=[((1544, 822, 96, 128), (440, 32))],
            grass=[(80, 40, 256, 112), (120, 296, 176, 48)]),
 'B5': dict(name='Estacionamento leste', exits={'N': 320, 'W': 176, 'S': 576}, hub=(320, 176),
            build=[((1271, 857, 224, 128), (64, 32)), ((3380, 690, 72, 300), (440, 24))]),
 'C1': dict(name='RU (ginásio 2)', exits={'N': 320, 'E': 320}, hub=(400, 320),
            build=[((-1856, 560, 464, 256), (88, 8))]),
 'C2': dict(name='Prédio em X', exits={'W': 320, 'E': 320}, hub=(320, 320),
            build=[((-2456, 1024, 400, 280), (120, 8))]),
 'C3': dict(name='Praça central', exits={'N': 320, 'W': 320, 'E': 280, 'S': 320}, hub=(320, 280),
            grass=[]),
 'C4': dict(name='DEPLA', exits={'N': 64, 'W': 280, 'E': 280, 'S': 256}, hub=(256, 280),
            build=[((1767, 700, 228, 243), (206, 0))]),
 'C5': dict(name='Bloco de CC (início)', exits={'N': 576, 'W': 280, 'S': 96}, hub=(256, 280),
            build=[((3111, 668, 228, 243), (206, 0))]),
 'D2': dict(name='Estacionamento sul', exits={'E': 176}, hub=(560, 176),
            build=[((-1000, 1060, 520, 300), (16, 26))]),
 'D3': dict(name='Entrada sul (pórtico)', exits={'N': 320, 'W': 176, 'E': 176}, hub=(320, 176),
            build=[((-200, 2060, 272, 172), (184, 176))], paths=[(320, 176, 320, 250)]),
 'D4': dict(name='Quadra (ginásio 1)', exits={'N': 256, 'W': 176, 'E': 330}, hub=(256, 330),
            build=[((872, 1300, 304, 244), (300, 40))]),
 'D5': dict(name='Campo de futebol', exits={'N': 96, 'W': 330}, hub=(96, 330),
            build=[((2460, 1160, 440, 340), (196, 6))]),
}
ROWS, COLS = 'ABCD', 5
OPP = {'N': 'S', 'S': 'N', 'E': 'W', 'W': 'E'}
def neighbor(code, side):
    r, c = ROWS.index(code[0]), int(code[1])
    dr, dc = {'N': (-1, 0), 'S': (1, 0), 'E': (0, 1), 'W': (0, -1)}[side]
    if 0 <= r + dr < len(ROWS) and 1 <= c + dc <= COLS:
        return ROWS[r + dr] + str(c + dc)
    return None

# Confere que as saídas casam dos dois lados.
for code, t in T.items():
    for side, pos in t['exits'].items():
        n = neighbor(code, side)
        assert n in T, (code, side, 'sem tela vizinha')
        assert T[n]['exits'].get(OPP[side]) == pos, (code, side, n, T[n]['exits'])

def screen(code):
    t = T[code]
    img = Image.new('RGB', (TW, TH))
    fill(img, (0, 0, TW, TH), LAWN)
    d = ImageDraw.Draw(img)
    # mata nas bordas, com vão nas saídas
    for side in 'NSEW':
        horiz = side in 'NS'
        L = TW if horiz else TH
        segs = [(0, L)]
        if side in t['exits']:
            p = t['exits'][side]
            a, b = max(0, p - GAP // 2), min(L, p + GAP // 2)
            segs = [(0, a), (b, L)]
        for a, b in segs:
            if b <= a: continue
            if side == 'N': r = (a, 0, b - a, FOREST)
            if side == 'S': r = (a, TH - FOREST, b - a, FOREST)
            if side == 'W': r = (0, a, FOREST, b - a)
            if side == 'E': r = (TW - FOREST, a, FOREST, b - a)
            fill(img, r, WOOD)
    # caminhos: de cada saída até o ponto de encontro
    hx, hy = t['hub']
    hw = PATH_W // 2
    for side, p in t['exits'].items():
        if side == 'N': segs = [(p, 0, p, hy), (p, hy, hx, hy)]
        if side == 'S': segs = [(p, TH, p, hy), (p, hy, hx, hy)]
        if side == 'W': segs = [(0, p, hx, p), (hx, p, hx, hy)]
        if side == 'E': segs = [(TW, p, hx, p), (hx, p, hx, hy)]
        for x0, y0, x1, y1 in segs:
            r = (min(x0, x1) - hw, min(y0, y1) - hw, abs(x1 - x0) + PATH_W, abs(y1 - y0) + PATH_W)
            r = (max(0, r[0]), max(0, r[1]), min(TW, r[0] + r[2]) - max(0, r[0]), min(TH, r[1] + r[3]) - max(0, r[1]))
            fill(img, r, SAND)
    for x0, y0, x1, y1 in t.get('paths', []):   # trechos extras (até uma porta, por exemplo)
        fill(img, (min(x0, x1) - hw, min(y0, y1) - hw, abs(x1 - x0) + PATH_W, abs(y1 - y0) + PATH_W), SAND)
    for g in t.get('grass', []):
        fill(img, g, TALL)
    for (wx, wy, w, h), (lx, ly) in t.get('build', []):
        img.paste(crop(wx, wy, w, h), (lx, ly))
    return img

font = ImageFont.truetype(glob.glob('/usr/share/fonts/**/*Bold*.ttf', recursive=True)[0], 26)
big = Image.new('RGB', (TW * COLS, TH * len(ROWS)), (40, 40, 48))
for code in T:
    s = screen(code)
    s.save(f'{OUT}/tela_{code}.png')
    r, c = ROWS.index(code[0]), int(code[1]) - 1
    big.paste(s, (c * TW, r * TH))
d = ImageDraw.Draw(big, 'RGBA')
for c in range(COLS + 1):
    d.line((c * TW, 0, c * TW, big.height), fill=(255, 0, 255, 220), width=3)
for r in range(len(ROWS) + 1):
    d.line((0, r * TH, big.width, r * TH), fill=(255, 0, 255, 220), width=3)
for code, t in T.items():
    r, c = ROWS.index(code[0]), int(code[1]) - 1
    label = f'{code}  {t["name"]}'
    tb = d.textbbox((c * TW + 12, r * TH + 10), label, font=font)
    d.rectangle((tb[0] - 6, tb[1] - 4, tb[2] + 6, tb[3] + 4), fill=(0, 0, 0, 200))
    d.text((c * TW + 12, r * TH + 10), label, fill=(255, 230, 90), font=font)
big.save(f'{OUT}/mapa_telas_completo.png')
big.resize((big.width // 2, big.height // 2), Image.LANCZOS).save(f'{OUT}/mapa_telas.png')
print('telas:', len(T), 'mapa:', big.size)
