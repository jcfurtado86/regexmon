# Proposta de mapa por telas (estilo Zelda de Game Boy) que respeita a
# disposição real do campus: cada lugar fica na tela que corresponde à posição
# dele no mapa atual (de scroll contínuo), e as telas se ligam pelas mesmas ruas.
# Telas de 640x352 px (40x22 tiles), vistas com a câmera a 0,5.
# Monta a imagem com recortes reais do mapa atual. Não altera o jogo.
# Uso: python tests/tools_mapa_telas.py <mapa.png de tests/render_map.gd com SCALE=1> <pasta de saída> <alcance.json de tests/reach.gd>
import sys, glob, json
from PIL import Image, ImageDraw, ImageFont
Image.MAX_IMAGE_PIXELS = None
SRC, OUT = sys.argv[1], sys.argv[2]
# Tiles andáveis do mapa atual (canto de cada tile), para saber onde havia mata
# entre dois lugares vizinhos.
WALK = {tuple(p) for p in json.load(open(sys.argv[3]))}
CELL_W, CELL_H = 1120, 526        # célula do mapa atual que cada tela representa (6x8)
MAP = Image.open(SRC).convert('RGB')
ORIGIN = (-3096, -1992)          # canto do mapa renderizado (coordenadas do mundo)
TW, TH = 640, 352                 # tamanho de uma tela
PATH_W, FOREST = 48, 48           # largura do caminho, faixa de mata nas bordas do mapa
VX = 80                           # coluna dos caminhos norte-sul (à esquerda, longe dos prédios)
ROW_Y = {'A': 320, 'B': 176, 'C': 176, 'D': 300, 'E': 300, 'F': 300, 'G': 316, 'H': 176}   # linha dos caminhos leste-oeste
ROWS, COLS = 'ABCDEFGH', 6

def crop(x, y, w, h):
    return MAP.crop((x - ORIGIN[0], y - ORIGIN[1], x - ORIGIN[0] + w, y - ORIGIN[1] + h))
LAWN = crop(3016, 904, 16, 16)
SAND = crop(3192, 1000, 64, 64)
TALL = crop(3016, 1000, 16, 16)
WOOD = crop(-3000, -504, 128, 128)

def fill(img, r, t):
    x0, y0, w, h = [int(v) for v in r]
    x0, y0 = max(0, x0), max(0, y0)
    w, h = min(TW - x0, w), min(TH - y0, h)
    for y in range(y0, y0 + h, t.height):
        for x in range(x0, x0 + w, t.width):
            img.paste(t.crop((0, 0, min(t.width, x0 + w - x), min(t.height, y0 + h - y))), (x, y))

# Lugares do campus (recorte no mapa atual: x, y, largura, altura). A posição
# na grade segue a posição real: a grade de 6x8 telas tem a mesma proporção do
# mapa atual (coluna 1 = oeste ... 6 = leste; A = norte ... H = sul), e cada lugar
# está na célula que corresponde à sua posição. Células só de mata ficam de fora.
MEDICINA = (-736, -1833, 384, 320)
T = {
 # A: extremo norte
 'A3': dict(name='Medicina (final)', exits='S', build=[MEDICINA], door=False),
 # B e C: estrada norte e estrada oeste
 'B1': dict(name='Estrada norte', exits='ES', grass=[(176, 40, 224, 96)]),
 'B2': dict(name='Estrada norte', exits='WE', grass=[(160, 232, 320, 96)]),
 'B3': dict(name='Estrada norte', exits='WN', grass=[(176, 232, 288, 96)]),
 'C1': dict(name='Estrada oeste', exits='NS', grass=[(176, 40, 320, 112), (176, 216, 320, 96)]),
 # D: laboratórios (noroeste) e Engenharia (nordeste)
 'D1': dict(name='Laboratórios oeste', exits='NES', build=[(-2199, -248, 288, 176)]),
 'D2': dict(name='Laboratórios', exits='WE', build=[(-1473, -452, 228, 243)]),
 'D3': dict(name='Prédio genérico', exits='WS', build=[(-344, -40, 96, 176)]),
 'D6': dict(name='Engenharia (ginásio 3)', exits='S', build=[(3064, 0, 288, 176)], grass=[(96, 40, 96, 160), (512, 40, 96, 160)]),
 # E
 'E1': dict(name='Laboratórios e prédios', exits='NES', build=[(-2215, 392, 288, 176)]),
 'E2': dict(name='Laboratório', exits='WE', build=[(-911, 384, 96, 176)], grass=[(384, 40, 208, 176)]),
 'E3': dict(name='Reitoria e Biblioteca', exits='WNES', build=[(-536, 488, 160, 160)]),
 'E4': dict(name='Centro', exits='WS', build=[(263, 428, 444, 290)], door=False),
 'E6': dict(name='Estrada leste', exits='NS', grass=[(176, 40, 384, 112), (176, 232, 384, 80)]),
 # F: faixa central, de oeste a leste
 'F1': dict(name='Prédio em X', exits='NE', build=[(-2456, 1024, 400, 280)], door=False),
 'F2': dict(name='RU (ginásio 2)', exits='WE', build=[(-1856, 560, 464, 256)]),
 'F3': dict(name='Grama alta', exits='WNES', grass=[(176, 40, 384, 176)]),
 'F4': dict(name='Ônibus', exits='WNES', build=[(1271, 857, 224, 128)], grass=[(400, 40, 192, 176)], door=False),
 'F5': dict(name='DEPLA', exits='WES', build=[(1767, 700, 228, 243)]),
 'F6': dict(name='Bloco de CC (início)', exits='WNS', build=[(3111, 668, 228, 243)]),
 # G: sul
 'G3': dict(name='Estacionamento sul', exits='NES', build=[(-1000, 1060, 520, 270)], door=False, vx={'S': 360}),
 'G4': dict(name='Quadra (ginásio 1)', exits='WNE', build=[(872, 1300, 304, 244)]),
 'G5': dict(name='Piscina', exits='WNE', build=[(1500, 1255, 332, 165)], door=False, pos=(154, 72)),
 'G6': dict(name='Campo de futebol', exits='WN', build=[(2472, 1224, 416, 272)], door=False),
 # H: extremo sul
 'H3': dict(name='Entrada sul (pórtico)', exits='N', build=[(-200, 2060, 272, 156)], door=False,
            vx={'N': 360}, pos=(224, 196)),   # rua de cima direto até o portal
}
OPP = {'N': 'S', 'S': 'N', 'E': 'W', 'W': 'E'}
def neighbor(code, side):
    r, c = ROWS.index(code[0]), int(code[1])
    dr, dc = {'N': (-1, 0), 'S': (1, 0), 'E': (0, 1), 'W': (0, -1)}[side]
    return ROWS[r + dr] + str(c + dc) if 0 <= r + dr < len(ROWS) and 1 <= c + dc <= COLS else None
for code, t in T.items():
    for side in t['exits']:
        n = neighbor(code, side)
        assert n in T and OPP[side] in T[n]['exits'], (code, side, n)
        if side in 'NS':   # a rua norte-sul tem de estar na mesma coluna dos dois lados
            assert t.get('vx', {}).get(side, VX) == T[n].get('vx', {}).get(OPP[side], VX), (code, side, n)

def origin(code):
    r, c = ROWS.index(code[0]), int(code[1]) - 1
    return -3096 + c * CELL_W, -1992 + r * CELL_H

def edge_blocked(code, side):
    """Trechos (em px da tela) da borda que eram bloqueados no mapa atual."""
    x0, y0 = origin(code)
    horiz = side in 'NS'
    line = {'N': y0, 'S': y0 + CELL_H, 'W': x0, 'E': x0 + CELL_W}[side]
    span = CELL_W if horiz else CELL_H
    L = TW if horiz else TH
    open_at = []
    step = 16
    for k in range(0, span, step):
        a = (x0 if horiz else y0) + k
        ok = False
        for d in range(-32, 33, 16):
            tile = (a - (a - 8) % 16, line + d - (line + d - 8) % 16) if horiz else \
                   (line + d - (line + d - 8) % 16, a - (a - 8) % 16)
            ok = ok or tile in WALK
        open_at.append(ok)
    runs, start = [], None
    for i, ok in enumerate(open_at + [True]):
        if not ok and start is None:
            start = i
        elif ok and start is not None:
            runs.append((int(start * step / span * L), int(i * step / span * L)))
            start = None
    return [(a, b) for a, b in runs if b - a >= 40]   # ignora trechos curtos (ruído)

def cut_out(runs, a, b):
    out = []
    for x, y in runs:
        if y <= a or x >= b:
            out.append((x, y))
        else:
            if x < a: out.append((x, a))
            if y > b: out.append((b, y))
    return [(x, y) for x, y in out if y - x >= 24]   # sem pontas finas depois do corte

def screen(code):
    t = T[code]
    ry = ROW_Y[code[0]]
    img = Image.new('RGB', (TW, TH))
    fill(img, (0, 0, TW, TH), LAWN)
    ex = t['exits']
    # mata nas bordas onde o mapa acaba e, entre telas vizinhas, onde a mesma
    # fronteira no mapa atual não era andável (mata, prédio, cerca). A rua que
    # liga as telas fica sempre aberta.
    for side in 'NSEW':
        horiz = side in 'NS'
        L = TW if horiz else TH
        if neighbor(code, side) not in T:
            blocked = [(0, L)]
        else:
            blocked = edge_blocked(code, side)
            if side in ex:
                p = t.get('vx', {}).get(side, VX) if horiz else ry
                blocked = cut_out(blocked, p - PATH_W, p + PATH_W)
        th = FOREST if neighbor(code, side) not in T else FOREST // 2
        for a0, b0 in blocked:
            r = {'N': (a0, 0, b0 - a0, th), 'S': (a0, TH - th, b0 - a0, th),
                 'W': (0, a0, th, b0 - a0), 'E': (TW - th, a0, th, b0 - a0)}[side]
            fill(img, r, WOOD)
    hw = PATH_W // 2
    # prédios: centralizados no alto da tela
    placed = []
    for (wx, wy, w, h) in t.get('build', []):
        lx = (TW - w) // 2 + (40 if w < 300 else 0)
        ly = 8 if h <= ry - 40 else max(0, ry - 40 - h)
        if code == 'A3':
            lx, ly = 128, 0
        if 'pos' in t:
            lx, ly = t['pos']
        placed.append((wx, wy, w, h, lx, ly))
    # caminho leste-oeste na linha da tela, do ponto mais a oeste ao mais a leste
    vxs = {sd: t.get('vx', {}).get(sd, VX) for sd in 'NS' if sd in ex}
    xs = list(vxs.values()) or [VX]
    if 'W' in ex: xs.append(0)
    if 'E' in ex: xs.append(TW)
    doors = [lx + w // 2 for (_, _, w, h, lx, ly) in placed] if t.get('door', True) else []
    xs += doors
    if len(xs) > 1 or 'N' in ex or 'S' in ex:
        fill(img, (min(xs) - hw, ry - hw, max(xs) - min(xs) + PATH_W, PATH_W), SAND)
    # caminho norte-sul na coluna VX
    if 'N' in ex: fill(img, (vxs['N'] - hw, 0, PATH_W, ry + hw), SAND)
    if 'S' in ex: fill(img, (vxs['S'] - hw, ry - hw, PATH_W, TH - ry + hw), SAND)
    # da porta de cada prédio até o caminho
    for (wx, wy, w, h, lx, ly) in placed:
        if t.get('door', True):
            fill(img, (lx + w // 2 - hw, ly + h - 8, PATH_W, ry - (ly + h) + 8), SAND)
    for g in t.get('grass', []):
        fill(img, g, TALL)
    for (wx, wy, w, h, lx, ly) in placed:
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
    d.line((c * TW, 0, c * TW, big.height), fill=(255, 0, 255, 160), width=3)
for r in range(len(ROWS) + 1):
    d.line((0, r * TH, big.width, r * TH), fill=(255, 0, 255, 160), width=3)
for code, t in T.items():
    r, c = ROWS.index(code[0]), int(code[1]) - 1
    label = f'{code}  {t["name"]}'
    tb = d.textbbox((c * TW + 12, r * TH + 10), label, font=font)
    d.rectangle((tb[0] - 6, tb[1] - 4, tb[2] + 6, tb[3] + 4), fill=(0, 0, 0, 200))
    d.text((c * TW + 12, r * TH + 10), label, fill=(255, 230, 90), font=font)
big.save(f'{OUT}/mapa_telas_completo.png')
big.resize((big.width // 3, big.height // 3), Image.LANCZOS).save(f'{OUT}/mapa_telas.png')
print('telas:', len(T), 'mapa:', big.size)
