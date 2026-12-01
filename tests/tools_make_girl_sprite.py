# Gera a folha de sprites da jogadora (menina da batalha) a partir da folha do menino.
# Uso: python tests/tools_make_girl_sprite.py <Male_Spritesheet.png> <saída.png> [rosa]
from PIL import Image
import sys
SRC,DST=sys.argv[1],sys.argv[2]
s=Image.open(SRC).convert('RGBA')
o=s.copy()
OUT=(15,20,28,255)
HAIR=(35,36,45); HAIR_HI=(85,77,75)
SHIRT=(172,57,64); SHIRT_D=(104,37,70); BELT=(229,112,67)
CAP=(206,48,40,255); CAP_D=(140,28,32,255); CAP_HI=(236,96,72,255)
G=(198,144,60,255); G_D=(140,92,38,255); G_HI=(228,180,92,255)
# Terceiro argumento "rosa": versão com o cabelo rosa.
if len(sys.argv) > 3 and sys.argv[3] == 'rosa':
    G=(226,112,166,255); G_D=(164,62,116,255); G_HI=(246,168,204,255)
WHITE=(238,238,232,255); WHITE_D=(182,186,198,255)
JEANS=(78,104,168,255)
PACK=(112,160,72,255); PACK_D=(70,112,48,255); PACK_HI=(160,200,104,255)
STRAP=(120,74,40,255)
def g(x,y): return o.getpixel((x,y))
def p(x,y,c): o.putpixel((x,y),c)
def frame_px(fx,fy):
    for y in range(32):
        for x in range(16):
            yield x,y,fx*16+x,fy*32+y
for fy in range(3):
    for fx in range(3):
        # topo da cabeça: primeira fileira com pixel
        rows=[y for x,y,X,Y in frame_px(fx,fy) if s.getpixel((X,Y))[3]>0]
        top=min(rows)
        cap_end=top+4   # 4 fileiras de boné (contando o contorno de cima)
        for x,y,X,Y in frame_px(fx,fy):
            c=s.getpixel((X,Y))
            if c[3]==0: continue
            rgb=c[:3]
            if rgb in (HAIR,HAIR_HI):
                # cabelo vs. sapato: o cabelo fica na cabeça (até a fileira ~10)
                if y<=top+10:
                    if y<cap_end:
                        p(X,Y, CAP_HI if rgb==HAIR_HI and y<=top+2 else (CAP if rgb==HAIR_HI else CAP_D))
                    else:
                        p(X,Y, G_HI if rgb==HAIR_HI else G)
                else:
                    p(X,Y,(52,46,48,255))   # tênis escuro
            elif rgb==SHIRT: p(X,Y,WHITE)
            elif rgb==SHIRT_D: p(X,Y,WHITE_D)
            elif rgb==BELT: p(X,Y,JEANS)
        # faixa da aba do boné: a última fileira do boné mais escura
        for x in range(16):
            X,Y=fx*16+x,fy*32+cap_end-1
            if o.getpixel((X,Y))[:3]==CAP[:3] or o.getpixel((X,Y))[:3]==CAP_HI[:3]:
                p(X,Y,CAP_D)
        ox,oy=fx*16,fy*32
        def hair(x,y,shade=0):
            if 0<=x<16:
                p(ox+x,oy+top+y,[G,G_D,G_HI][shade])
        def outline(x,y):
            if 0<=x<16 and o.getpixel((ox+x,oy+top+y))[3]==0:
                p(ox+x,oy+top+y,OUT)
        if fy==0:      # de frente: mechas compridas dos dois lados do rosto, passando dos ombros
            for y in range(4,13):
                for x,sh in ((1,1),(2,0),(13,0),(14,1)):
                    if y>=10 and x in (2,13):
                        continue            # deixa o braço aparecer por dentro da mecha
                    hair(x,y,sh if y<10 else 1)
                if y>=5:
                    p(ox+0,oy+top+y,OUT); p(ox+15,oy+top+y,OUT)
            for x in (1,14):
                p(ox+x,oy+top+13,OUT)
            for y in (12,13):          # alças da mochila
                for x in (4,11):
                    if o.getpixel((ox+x,oy+top+y))[3]>0: p(ox+x,oy+top+y,STRAP)
        elif fy==1:    # de costas: mochila e cabelo largo cobrindo a nuca e o topo da mochila
            for y in range(11,16):
                for x in range(4,12):
                    edge = x in (4,11) or y==15
                    p(ox+x,oy+top+y, PACK_D if edge else (PACK_HI if y==12 else PACK))
            for x in range(5,11):
                p(ox+x,oy+top+14,(200,170,110,255))
            for y in range(4,12):
                x0,x1=(2,13) if y<6 else (1,14)
                for x in range(x0,x1+1):
                    sh = 1 if x in (x0,x1) else (2 if (y==5 and 6<=x<=9) else 0)
                    hair(x,y,sh)
                outline(x0-1,y); outline(x1+1,y)
                p(ox+x0-1,oy+top+y,OUT); p(ox+x1+1,oy+top+y,OUT)
            for x in range(1,15):      # pontas onduladas sobre a mochila
                if x%2==0:
                    hair(x,12,1)
                else:
                    p(ox+x,oy+top+12,OUT) if o.getpixel((ox+x,oy+top+12))[3]==0 else None
            for x in (0,15):
                outline(x,12)
        else:          # de lado (olhando para a esquerda): cabelo atrás até o ombro e mochila
            for y in range(11,16):
                for x in (10,11,12):
                    p(ox+x,oy+top+y, PACK_D if x==12 or y in (11,15) else PACK)
            for y in range(4,13):
                for x in range(8,14):
                    if y>=8 and x<9:
                        continue
                    if y==12 and x<11:
                        continue
                    sh = 1 if x==13 or y>=11 else (2 if y==5 and x in (9,10) else 0)
                    hair(x,y,sh)
                p(ox+14,oy+top+y,OUT)
            for x in range(11,15):
                outline(x,13)

o.save(DST)
