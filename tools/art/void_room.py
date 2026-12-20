# Вещи Комнаты сезона «Есть только война» (void, канон Warhammer 40 000 — см. docs/seasons/void-canon.md): uv run --with pillow python tools/art/void_room.py
# -> assets/seasons/void/room.png + room.txt (только Комната; атлас монстров рисуется отдельно)
import os, sys, math
from PIL import Image, ImageDraw, ImageChops
sys.path.insert(0, os.path.dirname(__file__))
from common import Iso, RoomAtlas, out_dir, sprite, shade, OUTLINE, HW, HH

OUT = OUTLINE
BONE = [(236, 224, 190), (222, 206, 170), (176, 158, 120)]
GOLD = [(240, 204, 96), (214, 170, 60), (150, 108, 32)]
BLOOD = [(190, 50, 40), (150, 30, 30), (96, 18, 22)]
STEEL = [(110, 116, 130), (70, 74, 86), (42, 44, 54)]
FLAME = [(255, 240, 170), (255, 214, 110), (230, 140, 50)]
VOID = [(180, 110, 220), (124, 58, 160), (70, 30, 100)]
ACID = [(190, 240, 100), (150, 210, 60), (80, 130, 30)]
OAK = [(122, 82, 52), (96, 62, 40), (66, 42, 28)]
IRON = [(96, 92, 104), (62, 58, 68), (44, 42, 50)]
STONE = [(150, 146, 152), (118, 114, 122), (84, 80, 90)]
RUST = [(190, 110, 60), (150, 80, 40), (100, 52, 30)]
OLIVE = [(120, 128, 70), (92, 100, 54), (66, 72, 40)]
KHAKI = [(196, 180, 128), (164, 148, 100), (124, 110, 74)]
LILAC = [(200, 150, 190), (180, 90, 140), (120, 56, 96)]

def A(c, a=255):
    return tuple(c[:3]) + (a,)

# ------------------------------------------------------------------ помощники
def ol(im, col=OUT):
    """Обводка вокруг непрозрачного (4 соседа), размер не меняется."""
    a = im.getchannel('A').point(lambda v: 255 if v > 0 else 0)
    d = a
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        d = ImageChops.lighter(d, ImageChops.offset(a, dx, dy))
    ring = ImageChops.subtract(d, a)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.paste(A(col), mask=ring)
    out.alpha_composite(im)
    return out

class C(Iso):
    """Iso + слои с обводкой и пиксельные помощники."""
    def layer(self):
        L = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        return L, ImageDraw.Draw(L)
    def put(self, L, outline=True):
        self.im.alpha_composite(ol(L) if outline else L)
        self.dr = ImageDraw.Draw(self.im)
    def xy(self, i, j, z=0):
        x, y = self.p(i, j, z)
        return int(round(x)), int(round(y))
    def dot(self, x, y, col, a=255):
        if 0 <= x < self.W and 0 <= y < self.H:
            self.im.putpixel((int(x), int(y)), A(col, a))
    def paste(self, sp, x, ybot):
        """Спрайт по центру x, низом на ybot."""
        self.im.alpha_composite(sp, (int(x - sp.width // 2), int(ybot - sp.height + 1)))
        self.dr = ImageDraw.Draw(self.im)
    def done(self):
        # невидимая точка в нижнем углу основания: игра ставит низ спрайта в этот угол
        x = self.W // 2; y = int(round(self.p(self.w, self.d, 0)[1]))
        y = min(y, self.H - 1)
        if self.im.getpixel((x, y))[3] == 0:
            self.im.putpixel((x, y), (0, 0, 0, 1))
        return self.im

def thick(dr, pts, col, w=1):
    """Линия с обводкой: тёмная толщиной w+2, поверх цвет."""
    dr.line(pts, fill=A(OUT), width=w + 2)
    dr.line(pts, fill=A(col), width=w)

def flame(c, x, y, big=False):
    """Огонёк свечи, низ в (x, y). Без обводки — светится."""
    c.dot(x, y, FLAME[2]); c.dot(x, y - 1, FLAME[1]); c.dot(x, y - 2, FLAME[0]); c.dot(x, y - 3, FLAME[1])
    c.dot(x - 1, y - 1, FLAME[2]); c.dot(x + 1, y - 1, FLAME[2])
    if big:
        c.dot(x, y - 4, FLAME[2]); c.dot(x - 1, y - 2, FLAME[1]); c.dot(x + 1, y - 2, FLAME[2])
    for dx, dy in ((-2, -1), (2, -1), (-1, -3), (1, -3), (0, -5 if big else -4), (-2, -2), (2, -2)):
        c.dot(x + dx, y + dy, FLAME[1], 70)

def candle(c, x, ybot, h, wide=3):
    """Свеча: восковой столбик с обводкой и наплывами, огонёк сверху."""
    L, d = c.layer()
    x0 = x - wide // 2
    d.rectangle([x0, ybot - h, x0 + wide - 1, ybot], fill=A(BONE[1]))
    d.line([(x0, ybot - h), (x0, ybot)], fill=A(BONE[0]))
    d.line([(x0 + wide - 1, ybot - h + 1), (x0 + wide - 1, ybot)], fill=A(BONE[2]))
    d.point((x0 + wide - 1, ybot - h + 2), fill=A(BONE[0]))
    d.point((x0, ybot - h + 3), fill=A(BONE[0]))
    c.put(L)
    c.dot(x, ybot - h - 1, OUT)   # фитиль
    flame(c, x, ybot - h - 2)

def cyl(c, i, j, z0, z1, r, col, top=None, line=True):
    """Вертикальный цилиндр радиуса r px."""
    x, y0 = c.p(i, j, z0); _, y1 = c.p(i, j, z1)
    ry = max(1, r / 2.0)
    L, d = c.layer()
    d.ellipse([x - r, y0 - ry, x + r, y0 + ry], fill=A(shade(col, 0.8)))
    d.rectangle([x - r, y1, x + r, y0], fill=A(shade(col, 0.9)))
    d.rectangle([x + r * 0.35, y1, x + r, y0], fill=A(shade(col, 0.7)))
    d.rectangle([x - r + 1, y1, x - r + 1 + max(0, r // 3), y0], fill=A(shade(col, 1.08)))
    d.ellipse([x - r, y0 - ry, x + r, y0 + ry], fill=None)
    d.ellipse([x - r, y1 - ry, x + r, y1 + ry], fill=A(top or shade(col, 1.15)))
    c.put(L, line)
    if line:
        c.dr.ellipse([x - r, y1 - ry, x + r, y1 + ry], outline=A(OUT))

def frontal(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def shear(im):
    """Фронтальный рисунок -> вид на левой стене (правый край выше, наклон 1:2)."""
    w, h = im.size
    out = Image.new('RGBA', (w, h + w // 2 + 1), (0, 0, 0, 0))
    for x in range(w):
        col = im.crop((x, 0, x + 1, h))
        out.alpha_composite(col, (x, (w - 1 - x) // 2))
    return out

def pad(im, n=1):
    out = Image.new('RGBA', (im.width + 2 * n, im.height + 2 * n), (0, 0, 0, 0))
    out.paste(im, (n, n))
    return out

def asc(rows, pal):
    return ol(pad(sprite(rows, pal)))

# ------------------------------------------------------------------ черепа
SKULL_PAL = {'B': BONE[0], 'b': BONE[1], 's': BONE[2], 'k': (58, 40, 38), 'r': (220, 40, 30), 'R': (255, 120, 90),
             'W': BONE[0], 'w': BONE[1], 'd': BONE[2], 'f': FLAME[1], 'F': FLAME[0], 'o': FLAME[2], 'g': GOLD[1]}
SKULL_S = """
.BBBBB.
BBbbbbs
bkkbkks
bkkbkks
.bbkbs.
.tktkt.
"""

def small_skull(eye=None):
    rows = SKULL_S
    pal = dict(SKULL_PAL); pal['t'] = BONE[0]
    if eye: pal['k'] = (58, 40, 38)
    return asc(rows, pal)

AQUILA_S = """
G.............G
GG...........GG
GGG..h...h..GGG
.GGGhhd.dhhGGG.
..GGGdgggdGGG..
...gGdgggdGg...
.....dgggd.....
......ggg......
......d.d......
"""
AQUILA_M = """
.......hh...hh.......
......hhd...dhh......
GG.......hdh.......GG
GGGG.....ddd.....GGGG
.GGGGGG..ggg..GGGGGG.
GGGGGGGGGgggGGGGGGGGG
.gGGGGGGGgggGGGGGGGg.
..ggGgGGgdgdgGGgGgg..
....g.g.ggdgg.g.g....
........gdgdg........
.........ddd.........
........dd.dd........
"""
def aquila(big=False, pal=None):
    p = {'G': GOLD[0], 'g': GOLD[1], 'h': (255, 236, 160), 'd': GOLD[2]}
    if pal: p.update(pal)
    return asc(AQUILA_M if big else AQUILA_S, p)

def purity_seal(c, x, y, n=2):
    """Печать чистоты: красная восковая печать и свисающие пергаментные ленты."""
    L, d = c.layer()
    for k in range(n):
        xx = x - 1 + k * 2
        d.line([(xx, y + 1), (xx + k - 1, y + 7 + k)], fill=A(BONE[0]), width=2)
    d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=A(BLOOD[0]))
    c.put(L)
    c.dot(x - 1, y - 1, (240, 110, 90)); c.dot(x, y, BLOOD[2])
    for k in range(n):
        c.dot(x - 1 + k * 2, y + 4 + k, (120, 100, 80))

# ================================================================== Корабль-собор
def candelabra():
    c = C(1, 1, 84)
    cx, cy = c.xy(0.5, 0.5, 0)
    L, d = c.layer()
    # ноги-треножник с когтями
    for fx, fy in ((cx - 12, cy + 4), (cx + 12, cy + 4), (cx, cy + 9)):
        d.line([(cx, cy - 10), (fx, fy)], fill=A(GOLD[1]), width=2)
        d.rectangle([fx - 1, fy - 1, fx + 1, fy], fill=A(GOLD[2]))
    d.line([(cx, cy - 62), (cx, cy - 9)], fill=A(GOLD[1]), width=3)
    for zz in (11, 24):
        d.ellipse([cx - 3, cy - zz - 2, cx + 3, cy - zz + 1], fill=A(GOLD[0]))
    # рожки-«менора»: пять чаш по дуге
    cups = [(-16, 44), (-8, 39), (0, 37), (8, 39), (16, 44)]
    d.line([(cx - 16, cy - 44), (cx - 14, cy - 33), (cx - 8, cy - 30), (cx, cy - 29), (cx + 8, cy - 30), (cx + 14, cy - 33), (cx + 16, cy - 44)], fill=A(GOLD[1]), width=2)
    d.line([(cx - 8, cy - 39), (cx - 8, cy - 30)], fill=A(GOLD[1]), width=2)
    d.line([(cx + 8, cy - 39), (cx + 8, cy - 30)], fill=A(GOLD[1]), width=2)
    for dx, h in cups:
        d.ellipse([cx + dx - 3, cy - h - 2, cx + dx + 3, cy - h + 1], fill=A(GOLD[0]))
    c.put(L)
    c.dr.line([(cx - 1, cy - 60), (cx - 1, cy - 12)], fill=A(GOLD[0]))
    c.dr.line([(cx + 1, cy - 60), (cx + 1, cy - 12)], fill=A(GOLD[2]))
    # аквила на верхушке
    aq = aquila(big=True)
    c.paste(aq, cx + 1, cy - 59)
    # свечи с потёками воска
    for k, (dx, h) in enumerate(cups):
        xx, yy = cx + dx, cy - h
        candle(c, xx, yy - 1, (7, 9, 11, 9, 7)[k], wide=3)
        c.dot(xx - 2, yy, BONE[0]); c.dot(xx - 2, yy + 1, BONE[1]); c.dot(xx - 2, yy + 2, BONE[2])
        c.dot(xx + 2, yy + 1, BONE[1]); c.dot(xx + 2, yy + 2, BONE[2])
    return c.done()

def skull_candle():
    rows = """
...WWWWw...
..WWWwwwd..
..WWwwwdd..
.WBBBBBBBs.
WBbWbbbbWbs
bbbWbbbbWbs
bbkWkbkkWbs
bbkkkbkkkss
bbkkbbbkkss
.bbbbkbbbs.
..sbkkkbs..
..tbtbtbs..
..ststsss..
"""
    pal = dict(SKULL_PAL); pal['t'] = BONE[0]; pal['W'] = (255, 246, 222); pal['w'] = (240, 226, 196)
    sk = asc(rows, pal)
    c = C(1, 1, 40)
    x, y = c.xy(0.5, 0.5, 0)
    c.paste(sk, x, y + 1)
    candle(c, x, y - sk.height + 3, 8, wide=5)
    return c.done()

def rose_window():
    W, H = 40, 46
    im, d = frontal(W, H)
    cx, cy = 20, 25
    pts = [(1, H - 2), (1, 16), (5, 8), (11, 3), (20, 0), (29, 3), (35, 8), (39, 16), (39, H - 2)]
    d.polygon(pts, fill=A(STONE[1]))
    d.line(pts[:5], fill=A(STONE[0]))
    d.rectangle([0, H - 4, 40, H - 1], fill=A(STONE[2]))
    for yy in (14, 26, 38):
        d.line([(2, yy), (5, yy)], fill=A(STONE[2])); d.line([(35, yy), (38, yy)], fill=A(STONE[2]))
    R = 17
    d.ellipse([cx - R - 1, cy - R - 1, cx + R + 1, cy + R + 1], fill=A(GOLD[2]))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=A((34, 30, 40)))
    # стёкла: синие сверху, красные снизу, лучи от нимба
    BL = [(70, 110, 210), (50, 80, 170)]
    RD = [BLOOD[0], (170, 40, 40)]
    n = 12
    for k in range(n):
        a0 = k * 2 * math.pi / n - math.pi / 2
        pp = [(cx, cy)]
        for t in range(5):
            a = a0 + (t / 4.0) * (2 * math.pi / n)
            pp.append((cx + (R - 1) * math.cos(a), cy + (R - 1) * math.sin(a)))
        mid = a0 + math.pi / n
        col = (RD if math.sin(mid) > 0.35 else BL)[k % 2]
        d.polygon(pp, fill=A(col))
        d.line([(cx, cy), (cx + (R - 1) * math.cos(a0), cy + (R - 1) * math.sin(a0))], fill=A((34, 30, 40)))
    # Император: нимб, золотой доспех, меч
    hx, hy = cx, cy - 8
    d.ellipse([hx - 7, hy - 7, hx + 7, hy + 7], fill=A((255, 236, 150)))
    d.ellipse([hx - 7, hy - 7, hx + 7, hy + 7], outline=A(GOLD[1]))
    for k in range(12):
        a = k * math.pi / 6
        d.point((hx + 8 * math.cos(a), hy + 8 * math.sin(a)), fill=A((255, 246, 200)))
    D = (40, 30, 34)
    # голова
    d.rectangle([hx - 2, hy - 3, hx + 2, hy + 2], fill=A((236, 200, 160)))
    d.rectangle([hx - 2, hy - 4, hx + 2, hy - 3], fill=A((60, 40, 30)))
    d.point((hx - 1, hy - 1), fill=A(D)); d.point((hx + 1, hy - 1), fill=A(D))
    # плечи-наплечники и торс
    d.ellipse([cx - 10, cy - 6, cx - 3, cy], fill=A(GOLD[0]))
    d.ellipse([cx + 3, cy - 6, cx + 10, cy], fill=A(GOLD[1]))
    d.polygon([(cx - 5, cy - 5), (cx + 5, cy - 5), (cx + 4, cy + 8), (cx - 4, cy + 8)], fill=A(GOLD[1]))
    d.line([(cx - 4, cy - 4), (cx - 3, cy + 7)], fill=A(GOLD[0]))
    d.point((cx, cy - 1), fill=A(BLOOD[0])); d.point((cx - 1, cy - 2), fill=A(GOLD[0])); d.point((cx + 1, cy - 2), fill=A(GOLD[0]))
    # плащ
    d.polygon([(cx - 6, cy + 1), (cx - 9, cy + 15), (cx - 4, cy + 15), (cx - 4, cy + 8)], fill=A(BLOOD[1]))
    d.polygon([(cx + 6, cy + 1), (cx + 9, cy + 15), (cx + 4, cy + 15), (cx + 4, cy + 8)], fill=A(BLOOD[2]))
    # ноги
    d.rectangle([cx - 4, cy + 8, cx - 1, cy + 15], fill=A(GOLD[1]))
    d.rectangle([cx + 1, cy + 8, cx + 4, cy + 15], fill=A(GOLD[2]))
    # меч: вверх, в правой руке
    d.line([(cx + 10, cy - 14), (cx + 10, cy + 4)], fill=A((240, 240, 255)))
    d.line([(cx + 11, cy - 13), (cx + 11, cy + 4)], fill=A((170, 180, 210)))
    d.line([(cx + 8, cy + 4), (cx + 13, cy + 4)], fill=A(GOLD[0]))
    d.rectangle([cx + 9, cy + 5, cx + 11, cy + 6], fill=A(GOLD[2]))
    d.line([(cx + 5, cy - 3), (cx + 9, cy + 4)], fill=A(GOLD[1]))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=A(GOLD[2]))
    for p in ((cx - 12, cy - 9), (cx - 13, cy - 8), (cx - 11, cy - 11)):
        d.point(p, fill=A((220, 235, 255)))
    return ol(pad(im))

def lectern():
    c = C(1, 1, 50)
    # основание и стойка
    c.box(0.28, 0.32, 0, 0.72, 0.76, 5, GOLD[2])
    c.box(0.42, 0.46, 5, 0.58, 0.62, 30, GOLD[1])
    c.dr.line([c.p(0.42, 0.62, 8), c.p(0.42, 0.62, 28)], fill=A(GOLD[0]))
    # наклонная доска (выше сзади)
    i0, i1, j0, j1 = 0.16, 0.84, 0.22, 0.82
    c.poly([(i0, j1, 30), (i1, j1, 30), (i1, j1, 26), (i0, j1, 26)], shade(OAK[1], 0.9))
    c.poly([(i1, j0, 40), (i1, j1, 30), (i1, j1, 26), (i1, j0, 36)], shade(OAK[1], 0.7))
    c.poly([(i0, j0, 40), (i1, j0, 40), (i1, j1, 30), (i0, j1, 30)], OAK[0])
    # книга: переплёт, страницы, корешок
    b0, b1, k0, k1 = 0.22, 0.78, 0.3, 0.76
    c.poly([(b0, k0, 40), (b1, k0, 40), (b1, k1, 31), (b0, k1, 31)], BLOOD[1])
    c.poly([(b0 + 0.03, k0 + 0.02, 42), (0.5, k0 + 0.02, 41), (0.5, k1 - 0.02, 32), (b0 + 0.03, k1 - 0.02, 33)], BONE[0])
    c.poly([(0.5, k0 + 0.02, 41), (b1 - 0.03, k0 + 0.02, 42), (b1 - 0.03, k1 - 0.02, 33), (0.5, k1 - 0.02, 32)], BONE[1])
    # строки текста
    for t in range(5):
        jj = k0 + 0.08 + t * 0.075
        zz = 40 - (jj - k0) / (k1 - k0) * 9
        c.dr.line([c.p(b0 + 0.07, jj, zz + 1), c.p(0.46, jj, zz)], fill=A((120, 100, 80)))
        c.dr.line([c.p(0.54, jj, zz), c.p(b1 - 0.08, jj, zz + 1)], fill=A((120, 100, 80)))
    # буквица
    x, y = c.xy(b0 + 0.08, k0 + 0.1, 39)
    c.dot(x, y, BLOOD[0]); c.dot(x + 1, y, BLOOD[0]); c.dot(x, y + 1, BLOOD[0])
    # лента-закладка свисает с края
    x, y = c.xy(0.52, k1, 31)
    c.dr.line([(x, y), (x, y + 9)], fill=A(BLOOD[0])); c.dr.line([(x + 1, y), (x + 1, y + 8)], fill=A(BLOOD[2]))
    c.dot(x, y + 10, BLOOD[2]); c.dot(x + 1, y + 9, BLOOD[0])
    # орёл-аквила держит книгу на крыльях
    aq = aquila(big=True)
    x, y = c.xy(0.5, 0.74, 22)
    c.paste(aq, x, y)
    # свеча на углу
    x, y = c.xy(0.82, 0.3, 38)
    candle(c, x, y, 6)
    # печать чистоты на корешке
    purity_seal(c, *c.xy(0.3, 0.8, 30), n=2)
    return c.done()

def pew():
    c = C(2, 1, 44)
    j_back0, j_back1 = 0.16, 0.3
    # спинка (выше)
    c.box(0, j_back0, 0, 2, j_back1, 34, OAK[1])
    # стрельчатые арки на лицевой стороне спинки
    for k in range(4):
        a0 = 0.12 + k * 0.47; a1 = a0 + 0.34; am = (a0 + a1) / 2
        pts = [(a0, j_back1, 14), (a1, j_back1, 14), (a1, j_back1, 25), (am, j_back1, 31), (a0, j_back1, 25)]
        c.dr.polygon([c.p(*q) for q in pts], fill=A(OAK[2]))
        c.dr.line([c.p(a0, j_back1, 14), c.p(a0, j_back1, 25), c.p(am, j_back1, 31)], fill=A(shade(OAK[2], 0.7)))
        c.dr.line([c.p(am, j_back1, 30), c.p(a1, j_back1, 25)], fill=A(OAK[0]))
        # крестовина-переплёт внутри арки
        c.dr.line([c.p(am, j_back1, 15), c.p(am, j_back1, 29)], fill=A(OAK[1]))
    # гребень спинки с навершиями
    c.box(0, j_back0 - 0.02, 34, 2, j_back1 + 0.02, 37, OAK[0])
    for k in range(5):
        ii = 0.04 + k * 0.48
        c.box(ii, 0.17, 37, ii + 0.06, 0.29, 41, OAK[0])
    # резная золотая аквила на гребне спинки
    aq = aquila(big=True)
    x, y = c.xy(1.0, j_back1, 37)
    c.paste(aq, x, y + 4)
    # левая боковина
    c.box(0, j_back1, 0, 0.07, 0.9, 18, OAK[1])
    # сиденье
    c.box(0.07, j_back1, 11, 1.93, 0.86, 14, OAK[0])
    c.box(0.07, 0.84, 2, 1.93, 0.88, 11, OAK[2])
    # правая боковина (видна)
    c.box(1.93, j_back1, 0, 2.0, 0.9, 18, OAK[1])
    c.box(1.93, 0.86, 18, 2.0, 0.92, 20, OAK[0])
    # медные уголки
    for (ii, jj, zz) in ((2.0, 0.9, 17), (2.0, 0.9, 1), (0.07, 0.9, 17), (2.0, j_back1 + 0.02, 36), (2.0, j_back0, 36)):
        x, y = c.xy(ii, jj, zz)
        c.dot(x, y, GOLD[0]); c.dot(x - 1, y, GOLD[1]); c.dot(x, y + 1, GOLD[2])
    return c.done()

def reliquary():
    c = C(1, 1, 38)
    i0, i1, j0, j1 = 0.28, 0.72, 0.34, 0.66
    for (ii, jj) in ((i0 + 0.03, j1 - 0.03), (i1 - 0.03, j1 - 0.03), (i1 - 0.03, j0 + 0.03)):
        c.box(ii - 0.03, jj - 0.03, 0, ii + 0.03, jj + 0.03, 3, GOLD[2])
    c.box(i0, j0, 3, i1, j1, 17, GOLD[1])
    # стеклянное окошко с бархатом и пальцем святого
    w0, w1 = i0 + 0.06, i1 - 0.06
    c.poly([(w0, j1, 5), (w1, j1, 5), (w1, j1, 15), (w0, j1, 15)], BLOOD[1])
    c.dr.line([c.p(w0, j1, 6), c.p(w1, j1, 6)], fill=A(BLOOD[2]))
    FL = (232, 200, 170); FD = (196, 150, 120)
    a = c.xy(w0 + 0.05, j1, 9)
    for k in range(9):
        x, y = a[0] + k, a[1] - (k * 4) // 9
        c.dot(x, y, FL); c.dot(x, y + 1, FD)
    c.dot(a[0] + 3, a[1] - 1, FD); c.dot(a[0] + 6, a[1] - 3, FD)   # суставы
    c.dot(a[0] + 9, a[1] - 4, (250, 236, 226)); c.dot(a[0] + 9, a[1] - 3, (250, 236, 226))  # ноготь
    c.dot(a[0] - 1, a[1], BONE[2])
    # блик стекла
    x, y = c.xy(w0 + 0.03, j1, 14); c.dot(x, y, (240, 250, 255)); c.dot(x + 1, y, (240, 250, 255)); c.dot(x + 2, y + 1, (200, 220, 240))
    # купол-крыша с аквилой
    c.poly([(i0 - 0.03, j1 + 0.03, 17), (i1 + 0.03, j1 + 0.03, 17), (i1 + 0.03, 0.5, 25), (i0 - 0.03, 0.5, 25)], GOLD[0])
    c.poly([(i1 + 0.03, j0 - 0.03, 17), (i1 + 0.03, j1 + 0.03, 17), (i1 + 0.03, 0.5, 25)], GOLD[2])
    x, y = c.xy(0.5, 0.5, 25)
    aq = aquila()
    c.paste(aq, x, y)
    # камни по углам
    for ii in (i0, i1):
        x, y = c.xy(ii, j1, 16); c.dot(x, y, BLOOD[0])
    purity_seal(c, *c.xy(i1, 0.45, 14), n=2)
    return c.done()

def order_banner():
    W, H = 30, 58
    im, d = frontal(W, H)
    UB = [(70, 110, 200), (40, 72, 160), (24, 44, 110)]
    WH = (240, 240, 236)
    d.rectangle([0, 2, W - 1, 4], fill=A(GOLD[1]))
    d.line([(0, 2), (W - 1, 2)], fill=A(GOLD[0]))
    for x in (0, W - 2):
        d.rectangle([x, 0, x + 1, 6], fill=A(GOLD[0]))
    d.rectangle([14, 0, 15, 2], fill=A(GOLD[0]))
    x0, x1 = 3, 26
    pts = [(x0, 5), (x1, 5), (x1, 45), (20, 51), (14, 46), (8, 51), (x0, 45)]
    d.polygon(pts, fill=A(UB[1]))
    d.line([(x0, 5), (x0, 45)], fill=A(UB[0]))
    d.line([(x1, 6), (x1, 45)], fill=A(UB[2]))
    # золотая кайма
    d.line([(x0 + 2, 8), (x1 - 2, 8)], fill=A(GOLD[1]))
    d.line([(x0 + 2, 8), (x0 + 2, 43)], fill=A(GOLD[1])); d.line([(x1 - 2, 8), (x1 - 2, 43)], fill=A(GOLD[1]))
    d.line([(x0 + 2, 43), (8, 48), (14, 43), (20, 48), (x1 - 2, 43)], fill=A(GOLD[1]))
    # перевёрнутая омега Ультрамаринов (белая)
    cx, cy = 14, 26
    d.ellipse([cx - 8, cy - 8, cx + 9, cy + 9], fill=A(WH))
    d.ellipse([cx - 4, cy - 4, cx + 5, cy + 5], fill=A(UB[1]))
    d.rectangle([cx - 3, cy - 9, cx + 4, cy - 1], fill=A(UB[1]))
    d.rectangle([cx - 8, cy - 10, cx - 3, cy - 7], fill=A(WH))
    d.rectangle([cx + 4, cy - 10, cx + 9, cy - 7], fill=A(WH))
    d.line([(cx + 8, cy - 6), (cx + 8, cy + 4)], fill=A((200, 204, 214)))
    d.line([(cx - 2, cy + 7), (cx + 6, cy + 7)], fill=A((200, 204, 214)))
    # лавровый венок снизу и надпись-лента сверху
    for k in range(5):
        d.point((cx - 9 + k, cy + 12 - k // 2), fill=A(GOLD[0])); d.point((cx + 10 - k, cy + 12 - k // 2), fill=A(GOLD[0]))
    # бахрома
    for x in range(x0, x1 + 1, 2):
        pass
    for (xx, yy) in ((x0, 45), (8, 51), (14, 46), (20, 51), (x1, 45)):
        d.line([(xx, yy), (xx, yy + 3)], fill=A(GOLD[0]))
    for x in (1, 28):
        d.line([(x, 5), (x, 24)], fill=A(GOLD[1]))
        d.rectangle([x - 1, 25, x + 1, 29], fill=A(GOLD[0]))
        d.point((x, 30), fill=A(GOLD[2]))
    return ol(pad(im))

EMPEROR_S = """
...........gLgLgLg...........
..........LBBBBBBBL..........
..........BBBbbbbbs..........
.........BBbbbbbbbss.........
.........BkkkbbbkkkS.........
.........bkkkbbbkkkS.........
.........bkkbbbbbkkS.........
..........bbbbkbbbs..........
...........bbkkkbs...........
...........tktktks...........
..........cc.sss.cc..........
...GGGGGGGc.HgggH.cGGGGGGG...
..GHHHHGGGGGHHgHHGGGGGGGGgd..
.GHHGGGGGGGGHgRgHGGGGGGGggdd.
.GHGGGGGGGGGGgggGGGGGGGGgddd.
.GGGGGGGG.GGHGgGHGG.GGGGgddd.
..GGGGGg..GHHgRgHGd..ggggdd..
...gggg...GHGgggGGd...dddd...
....bBs...GGGHgHGGd...sBb....
....bBs...GHGgggGGd...sBb....
....bBs...gGGGRGGgd...sBb....
....bBs...gGGgggGgd...sBb....
....bBs...RRRRRRRRR...sBb....
....bBs...GgHgGgHgd...sBb....
...bbBbs.GGGGGGGGGGd.sbBbb...
..bb.b.bsGHHHHHHHHGdsb.b.bb..
.........GHHHHHHHHGd.........
.........GHGGG.GHGGd.........
.........GHGGG.GHGGd.........
.........GHGGd.GHGGd.........
.........gGGGd.gGGGd.........
..........HGd...HGd..........
..........HGd...HGd..........
..........HGd...HGd..........
..........HGd...HGd..........
..........HGd...HGd..........
..........HGd...HGd..........
.........GHGGd.GHGGd.........
.........GGGGd.GGGGd.........
"""

def vigil_throne():
    c = C(2, 2, 128)
    c.box(0.05, 0.05, 0, 1.95, 1.95, 6, STONE[1])
    c.box(0.2, 0.2, 6, 1.8, 1.8, 10, STONE[0])
    c.dr.line([c.p(0.05, 1.95, 6), c.p(1.95, 1.95, 6)], fill=A(GOLD[1]))
    c.dr.line([c.p(1.95, 1.95, 6), c.p(1.95, 0.05, 6)], fill=A(GOLD[2]))
    # кабели к полу (сзади)
    for k, (ii, jj) in enumerate(((0.32, 0.9), (0.28, 1.3))):
        a = c.xy(0.5, 0.55, 40); b = c.xy(ii, jj, 10)
        thick(c.dr, [a, ((a[0] + b[0]) // 2 - 4, (a[1] + b[1]) // 2), b], IRON[1], 2)
    # трубы-машинерия за спинкой
    pipes = [(0.48, 86), (0.64, 98), (0.8, 108), (0.96, 118), (1.12, 108), (1.28, 98), (1.44, 86)]
    for ii, h in pipes:
        cyl(c, ii, 0.3, 40, h, 4, GOLD[1], top=GOLD[2])
        x, y = c.xy(ii, 0.3, h - 6)
        c.dr.line([(x - 1, y), (x + 1, y)], fill=A(GOLD[2])); c.dot(x, y + 1, OUT)
    # спинка
    c.box(0.4, 0.38, 10, 1.6, 0.56, 82, GOLD[1])
    c.poly([(0.52, 0.56, 22), (1.48, 0.56, 22), (1.48, 0.56, 72), (1.0, 0.56, 79), (0.52, 0.56, 72)], (40, 30, 34))
    # аквила на верхушке спинки
    aq = aquila(big=True)
    x, y = c.xy(1.0, 0.47, 82)
    c.paste(aq, x, y + 2)
    # нимб за головой Императора
    fx, fy = c.xy(0.95, 1.05, 33)
    hx, hy = fx + 1, fy - 16
    L = Image.new('RGBA', c.im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.ellipse([hx - 17, hy - 17, hx + 17, hy + 17], fill=(255, 230, 140, 70))
    d.ellipse([hx - 13, hy - 13, hx + 13, hy + 13], fill=(255, 240, 180, 110))
    c.im.alpha_composite(L)
    c.dr.ellipse([hx - 12, hy - 12, hx + 12, hy + 12], outline=A(GOLD[0]), width=2)
    for k in range(16):
        a = k * math.pi / 8
        c.dr.line([(hx + 13 * math.cos(a), hy + 13 * math.sin(a)), (hx + 16 * math.cos(a), hy + 16 * math.sin(a))], fill=A((255, 236, 160)))
    # левый подлокотник
    c.box(0.4, 0.56, 10, 0.6, 1.62, 40, GOLD[2])
    c.box(0.36, 0.54, 40, 0.64, 1.66, 44, GOLD[1])
    # сиденье
    c.box(0.6, 0.56, 10, 1.4, 1.6, 30, GOLD[1])
    c.box(0.62, 0.58, 30, 1.38, 1.5, 33, BLOOD[1])
    c.poly([(0.7, 1.6, 14), (1.3, 1.6, 14), (1.3, 1.6, 26), (0.7, 1.6, 26)], GOLD[2])
    # Император: иссохший скелет в золотом доспехе
    pal = dict(SKULL_PAL)
    pal.update({'G': GOLD[1], 'H': GOLD[0], 'g': GOLD[2], 'd': (120, 84, 28), 'L': (120, 170, 80), 'c': (50, 50, 60),
                'R': BLOOD[0], 'S': BONE[2], 't': BONE[0]})
    em = asc(EMPEROR_S, pal)
    # кабели из черепа в машинерию (за фигурой)
    for (dx, tx, ty) in ((-3, hx - 16, hy - 22), (3, hx + 14, hy - 26), (-4, hx - 19, hy - 4)):
        thick(c.dr, [(hx + dx, hy - 2), ((hx + dx + tx) // 2, (hy + ty) // 2 - 3), (tx, ty)], (52, 50, 60), 2)
    # правый подлокотник
    c.box(1.4, 0.56, 10, 1.6, 1.62, 40, GOLD[1])
    c.box(1.36, 0.54, 40, 1.64, 1.66, 44, GOLD[0])
    for ii in (0.5, 1.5):
        x, y = c.xy(ii, 1.5, 44)
        candle(c, x, y, 6)
    c.paste(em, fx, fy + 15)
    # кабели вперёд в пол
    a = c.xy(1.6, 1.0, 14); b = c.xy(1.92, 1.4, 6)
    thick(c.dr, [a, (a[0] + 6, a[1] + 6), b], IRON[1], 2)
    a = c.xy(1.6, 0.8, 16); b = c.xy(1.9, 0.6, 6)
    thick(c.dr, [a, (a[0] + 8, a[1] + 2), b], STEEL[1], 1)
    a = c.xy(0.4, 1.2, 14); b = c.xy(0.1, 1.7, 6)
    thick(c.dr, [a, (a[0] - 6, a[1] + 8), b], IRON[1], 2)
    return c.done()

# ================================================================== Кузня-мир
MECH_SKULL = """
.....BBBBMMMM.....
...BBBBBBMMMMMM...
..BBbbbbbMmmmmmn..
.BBbbbbbbMmmmmmnn.
.Bbbbbbbbmmmmmmmn.
.Bbkkkkbbmnkkkkmn.
.bbkkkkkbmmkRRkmn.
.bbkkkkkbmmkRrknn.
.bbbkkbbbmmmkknnn.
..bbbbbkkmmmmnnn..
...bbbbkkmmmmnn...
....bbbbbmmmmn....
....btbtbmtmtn....
....bkbkbmkmkn....
.....bbbbmmmn.....
"""

def wall_cog():
    W = H = 44
    im, d = frontal(W, H)
    cx, cy = 22, 22
    n = 10; R1, R2 = 21, 16
    pts = []
    for k in range(n * 4):
        a = k * 2 * math.pi / (n * 4) + math.pi / (n * 4)
        r = R1 if (k % 4) in (1, 2) else R2
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    DK = [(70, 70, 78), (44, 44, 52), (28, 28, 34)]
    WT = [(246, 244, 236), (214, 212, 204), (170, 168, 160)]
    d.polygon(pts, fill=A(DK[1]))
    right = Image.new('RGBA', (W, H), (0, 0, 0, 0)); dr = ImageDraw.Draw(right)
    dr.polygon(pts, fill=A(WT[1]))
    dr.ellipse([cx - 15, cy - 15, cx + 15, cy + 15], outline=A(WT[2]))
    mask = Image.new('L', (W, H), 0); ImageDraw.Draw(mask).rectangle([cx, 0, W, H], fill=255)
    im.paste(right, (0, 0), ImageChops.multiply(mask, right.getchannel('A')))
    d = ImageDraw.Draw(im)
    d.arc([cx - 15, cy - 15, cx + 15, cy + 15], 90, 270, fill=A(DK[0]))
    # блики на зубцах
    for k in range(n):
        a = (k + 0.5) * 2 * math.pi / n
        x, y = cx + 19 * math.cos(a), cy + 19 * math.sin(a)
        d.point((x, y), fill=A(DK[0] if x < cx else (255, 255, 255)))
    pal = {'B': WT[0], 'b': WT[1], 's': WT[2], 'k': DK[2], 'M': DK[0], 'm': DK[1], 'n': DK[2], 'R': (255, 70, 50), 'r': (190, 30, 30), 't': WT[0]}
    sk = sprite(MECH_SKULL, pal)
    im.alpha_composite(sk, (cx - sk.width // 2, cy - sk.height // 2))
    # заклёпки и провод на мех. половине
    d.point((cx + 6, cy - 6), fill=A((140, 140, 150)))
    d.point((cx + 7, cy + 4), fill=A((140, 140, 150)))
    return ol(pad(im))

def drone_lamp():
    rows = """
...........r...
...........a...
....BBBBBBBa...
...BBbbbbbbbs..
..BBbbbbbbbbss.
..BkkkbbgggggS.
vvbkkkbbgRRRgsvv
..bkkbbbgRrRgs.
..bbbbbkbgggbs.
...sbbkkkbbbs..
...tktktktkts..
....gssssssg...
.....aaaaaa....
......aRa......
"""
    pal = dict(SKULL_PAL); pal['a'] = STEEL[0]; pal['v'] = STEEL[1]; pal['t'] = BONE[0]; pal['R'] = (255, 90, 70); pal['r'] = (220, 40, 30)
    pal['g'] = GOLD[1]; pal['S'] = BONE[2]
    sk = asc(rows, pal)
    c = C(1, 1, 40)
    x, y = c.xy(0.5, 0.5, 0)
    # подставка
    c.box(0.38, 0.38, 0, 0.62, 0.62, 3, STEEL[1])
    c.box(0.46, 0.46, 3, 0.54, 0.54, 6, GOLD[2])
    # отсвет и антиграв-луч
    L = Image.new('RGBA', c.im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.ellipse([x - 9, y - 9, x + 9, y - 3], fill=(255, 80, 60, 50))
    for k in range(7, 13):
        d.point((x, y - k), fill=(255, 140, 110, 140))
        d.point((x - 1, y - k), fill=(255, 110, 90, 80)); d.point((x + 1, y - k), fill=(255, 110, 90, 80))
    c.im.alpha_composite(L)
    c.paste(sk, x, y - 13)
    return c.done()

def grate():
    c = C(2, 2, 2)
    c.poly([(0, 0, 0), (2, 0, 0), (2, 2, 0), (0, 2, 0)], STEEL[2])
    # жёлто-чёрная полоса по краю
    e = 0.16
    outer = [(0, 0), (2, 0), (2, 2), (0, 2)]
    inner = [(e, e), (2 - e, e), (2 - e, 2 - e), (e, 2 - e)]
    YEL = (226, 186, 50)
    for s in range(4):
        A0, B0 = outer[s], outer[(s + 1) % 4]
        A1, B1 = inner[s], inner[(s + 1) % 4]
        N = 12
        for k in range(N):
            t0, t1 = k / float(N), (k + 1) / float(N)
            lerp = lambda P, Q, t: (P[0] + (Q[0] - P[0]) * t, P[1] + (Q[1] - P[1]) * t)
            q = [lerp(A0, B0, t0), lerp(A0, B0, t1), lerp(A1, B1, min(1, t1 + 0.06)), lerp(A1, B1, min(1, t0 + 0.06))]
            col = YEL if k % 2 == 0 else BLOOD[1]
            c.dr.polygon([c.p(qq[0], qq[1], 0) for qq in q], fill=A(col))
    # решётка
    c.dr.polygon([c.p(x, y, 0) for x, y in inner], fill=A((30, 32, 38)))
    k = e
    while k < 2 - e + 0.001:
        c.dr.line([c.p(k, e, 0), c.p(k, 2 - e, 0)], fill=A(STEEL[1]))
        c.dr.line([c.p(e, k, 0), c.p(2 - e, k, 0)], fill=A(STEEL[1]))
        k += 0.12
    # блики на прутьях
    k = e + 0.06
    while k < 2 - e:
        x, y = c.xy(k, e + 0.06, 0)
        k += 0.24
    c.dr.polygon([c.p(x, y, 0) for x, y in inner], outline=A(STEEL[0]))
    c.dr.polygon([c.p(x, y, 0) for x, y in outer], outline=A(OUT))
    # заклёпки по углам
    for (ii, jj) in ((0.08, 0.08), (1.92, 0.08), (1.92, 1.92), (0.08, 1.92), (1.0, 0.08), (1.92, 1.0), (1.0, 1.92), (0.08, 1.0)):
        x, y = c.xy(ii, jj, 0)
        c.dot(x, y, STEEL[0]); c.dot(x + 1, y, STEEL[1])
    return c.done()

def tool_rack():
    c = C(1, 1, 66)
    # опора
    c.box(0.12, 0.18, 0, 0.88, 0.58, 4, STEEL[1])
    # стойки
    c.box(0.16, 0.26, 4, 0.24, 0.36, 60, STEEL[1])
    c.box(0.76, 0.26, 4, 0.84, 0.36, 60, STEEL[1])
    # перфорированная панель
    c.box(0.24, 0.27, 12, 0.76, 0.33, 56, STEEL[1], left=(84, 90, 104))
    for zz in range(16, 54, 5):
        for t in range(6):
            ii = 0.28 + t * 0.085
            x, y = c.xy(ii, 0.33, zz)
            c.dot(x, y, (30, 32, 38))
    c.box(0.16, 0.25, 58, 0.84, 0.37, 61, STEEL[0])
    # заклёпки на стойках
    for zz in (10, 30, 50):
        for ii in (0.2, 0.8):
            x, y = c.xy(ii, 0.36, zz); c.dot(x, y, STEEL[0])
    # лента перфокарт, свисающая с гребня
    x, y = c.xy(0.42, 0.33, 58)
    L, d = c.layer()
    d.polygon([(x, y), (x + 4, y + 2), (x + 4, y + 30), (x, y + 28)], fill=A(BONE[1]))
    c.put(L)
    for k in range(6):
        c.dot(x + 1 + (k % 2), y + 4 + k * 4, (80, 60, 40)); c.dot(x + 3 - (k % 2), y + 5 + k * 4, (80, 60, 40))
    def hook(ii, zz):
        x, y = c.xy(ii, 0.33, zz)
        c.dot(x, y, OUT); c.dot(x, y + 1, STEEL[0])
        return x, y + 2
    # гаечный ключ
    x, y = hook(0.32, 52)
    L, d = c.layer()
    d.rectangle([x - 1, y, x + 1, y + 14], fill=A(STEEL[0]))
    d.ellipse([x - 3, y + 13, x + 3, y + 19], fill=A(STEEL[0]))
    d.rectangle([x - 1, y + 16, x + 1, y + 19], fill=(0, 0, 0, 0))
    c.put(L)
    c.dr.line([(x - 1, y + 1), (x - 1, y + 13)], fill=A((170, 176, 190)))
    # молот
    x, y = hook(0.5, 54)
    L, d = c.layer()
    d.rectangle([x - 1, y, x, y + 15], fill=A(OAK[0]))
    d.rectangle([x - 4, y + 15, x + 4, y + 20], fill=A(STEEL[1]))
    c.put(L)
    c.dr.line([(x - 4, y + 15), (x + 4, y + 15)], fill=A(STEEL[0]))
    c.dot(x, y + 3, OAK[2]); c.dot(x - 1, y + 7, OAK[2])
    # свиток с печатью
    x, y = hook(0.66, 50)
    L, d = c.layer()
    d.rectangle([x - 3, y, x + 3, y + 3], fill=A(BONE[1]))
    d.rectangle([x - 2, y + 3, x + 2, y + 13], fill=A(BONE[0]))
    d.polygon([(x - 2, y + 13), (x + 2, y + 13), (x + 2, y + 15), (x, y + 14), (x - 2, y + 15)], fill=A(BONE[0]))
    c.put(L)
    for k in (5, 7, 9):
        c.dr.line([(x - 1, y + k), (x + 1, y + k)], fill=A(BONE[2]))
    c.dot(x - 3, y + 1, BONE[2]); c.dot(x + 3, y + 1, BONE[2])
    L, d = c.layer()
    d.ellipse([x + 1, y + 2, x + 5, y + 6], fill=A(BLOOD[1]))
    d.line([(x + 3, y + 6), (x + 3, y + 11)], fill=A(BONE[1]))
    d.line([(x + 4, y + 6), (x + 5, y + 10)], fill=A(BONE[1]))
    c.put(L)
    c.dot(x + 2, y + 3, BLOOD[0])
    # кадило на цепи с дымком
    x, y = hook(0.74, 44)
    for k in range(0, 10, 2):
        c.dot(x, y + k, GOLD[1]); c.dot(x, y + k + 1, GOLD[2])
    L, d = c.layer()
    d.polygon([(x - 3, y + 11), (x + 3, y + 11), (x + 4, y + 15), (x + 2, y + 18), (x - 2, y + 18), (x - 4, y + 15)], fill=A(GOLD[1]))
    c.put(L)
    c.dr.line([(x - 3, y + 14), (x + 3, y + 14)], fill=A(GOLD[2]))
    c.dot(x - 1, y + 15, FLAME[1]); c.dot(x + 1, y + 15, FLAME[2]); c.dot(x - 2, y + 12, GOLD[0])
    for k, (dx, dy) in enumerate(((1, 20), (2, 22), (1, 24), (-1, 20))):
        c.dot(x + dx + 2, y + dy - 12 - k * 2, (220, 220, 230), 150 - k * 30)
    return c.done()

def terminal():
    c = C(1, 1, 76)
    CH = [(244, 246, 252), (196, 202, 216), (128, 134, 150)]
    # тумба
    c.box(0.18, 0.22, 0, 0.82, 0.8, 30, (120, 30, 28))
    c.box(0.16, 0.2, 0, 0.84, 0.82, 3, STEEL[2])
    c.box(0.15, 0.19, 30, 0.85, 0.83, 33, GOLD[2], top=GOLD[1])
    # шестерня Механикус на дверце
    x, y = c.xy(0.5, 0.8, 17)
    c.dr.ellipse([x - 6, y - 6, x + 6, y + 6], fill=A((44, 44, 52)), outline=A(OUT))
    for k in range(8):
        a = k * math.pi / 4
        c.dot(x + round(7 * math.cos(a)), y + round(7 * math.sin(a)), (44, 44, 52))
    c.dr.rectangle([x - 2, y - 2, x + 2, y + 2], fill=A(BONE[0]))
    c.dot(x - 1, y - 1, OUT); c.dot(x + 1, y - 1, (230, 40, 30)); c.dot(x, y + 2, OUT)
    # хромированный тостер
    i0, i1, j0, j1, z0, z1 = 0.2, 0.8, 0.34, 0.66, 33, 47
    c.box(i0, j0, z0, i1, j1, z1, CH[1], top=CH[0], left=CH[1], right=CH[2])
    c.dr.line([c.p(i0 + 0.04, j1, z0 + 3), c.p(i0 + 0.04, j1, z1 - 2)], fill=A((255, 255, 255)))
    c.dr.line([c.p(i0 + 0.08, j1, z0 + 3), c.p(i0 + 0.08, j1, z1 - 4)], fill=A((255, 255, 255)))
    c.dr.line([c.p(i0, j1, z0 + 2), c.p(i1, j1, z0 + 2)], fill=A(CH[2]))
    # ножки
    for ii in (i0 + 0.04, i1 - 0.04):
        x, y = c.xy(ii, j1, z0); c.dot(x, y + 1, OUT); c.dot(x + 1, y + 1, OUT)
    # прорези и тосты
    for jj in (0.42, 0.56):
        c.dr.line([c.p(i0 + 0.08, jj, z1), c.p(i1 - 0.08, jj, z1)], fill=A(OUT), width=2)
    TO = [(230, 176, 96), (196, 132, 64), (140, 84, 40)]
    for jj in (0.42, 0.56):
        L, d = c.layer()
        a0 = c.p(i0 + 0.14, jj, z1); a1 = c.p(i1 - 0.14, jj, z1)
        top0 = c.p(i0 + 0.14, jj, z1 + 9); top1 = c.p(i1 - 0.14, jj, z1 + 9)
        d.polygon([a0, a1, top1, top0], fill=A(TO[1]))
        d.ellipse([top0[0] - 1, top0[1] - 3, top0[0] + 6, top0[1] + 3], fill=A(TO[1]))
        d.ellipse([top1[0] - 6, top1[1] - 3, top1[0] + 1, top1[1] + 3], fill=A(TO[1]))
        c.put(L)
        c.dr.line([(top0[0] + 1, top0[1] - 2), (top1[0] - 1, top1[1] - 2)], fill=A(TO[0]))
        c.dr.line([(a0[0] + 2, a0[1] - 3), (a1[0] - 2, a1[1] - 3)], fill=A(TO[2]))
    # рычаг на правой грани
    x, y = c.xy(i1, 0.5, 44)
    c.dr.rectangle([x + 1, y - 1, x + 4, y + 1], fill=A(OUT))
    c.dr.rectangle([x + 2, y - 1, x + 3, y], fill=A(BLOOD[0]))
    # печать чистоты на боку
    purity_seal(c, *c.xy(0.34, j1, 43), n=3)
    # свеча на тумбе
    x, y = c.xy(0.78, 0.28, 33)
    candle(c, x, y, 8)
    # дымок ладана над тостами
    L = Image.new('RGBA', c.im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    x, y = c.xy(0.5, 0.5, 62)
    for k, (dx, dy) in enumerate(((0, 0), (-1, -2), (-2, -4), (-1, -6), (1, -8), (2, -10), (1, -12), (-1, -14))):
        d.point((x + dx, y + dy), fill=(230, 230, 240, 170 - k * 15))
        d.point((x + dx + 1, y + dy), fill=(200, 200, 215, 120 - k * 12))
    for k, (dx, dy) in enumerate(((5, -2), (6, -4), (5, -6), (4, -8))):
        d.point((x + dx, y + dy), fill=(220, 220, 235, 120 - k * 20))
    c.im.alpha_composite(L)
    return c.done()

def trophy_helm():
    rows = """
.....hhhhhh.....
...hhHHHHHHhh...
..hHHHHmmmmmhh..
.hHHmmmmmmmmmhs.
.hHmmmmmmmmmmms.
hHmmmmmmmmmmmmss
hmmmmmmmmmmmmmss
heRRRemmmmeRRRss
hmeRrRemmeRrResss
hmmeeemmmmeeemss
OmmmmmmGGmmmmmsO
OOmmmgGGGGgmmsOO
OOOmgkgkgkkgmsOO
OOOmgkgkgkkgssOO
.OOmmgggggggss..
...mmgkgkgkss...
....mssssssss...
"""
    U = [(90, 130, 220), (44, 84, 170), (24, 46, 110)]
    pal = {'h': U[0], 'H': (150, 180, 240), 'm': U[1], 's': U[2], 'e': (30, 30, 40), 'R': (255, 70, 50), 'r': (180, 20, 20),
           'g': (150, 150, 160), 'G': (200, 200, 210), 'k': (24, 24, 28), 'O': (60, 60, 70)}
    hm = asc(rows, pal)
    c = C(1, 1, 40)
    c.box(0.32, 0.32, 0, 0.68, 0.68, 4, OAK[1])
    c.box(0.45, 0.45, 4, 0.55, 0.55, 8, OAK[0])
    x, y = c.xy(0.5, 0.5, 8)
    c.paste(hm, x, y + 1)
    x, y = c.xy(0.5, 0.68, 2)
    c.dot(x - 1, y, GOLD[0]); c.dot(x, y, GOLD[1]); c.dot(x + 1, y - 1, GOLD[1])
    return c.done()

def wheel(c, ii, jj, zc, R, tire=(40, 40, 46), rim=RUST[1]):
    def ring(rad, j_):
        pts = []
        for k in range(28):
            a = k * 2 * math.pi / 28
            pts.append(c.p(ii + rad * math.cos(a) / 30.2, j_, zc + rad * math.sin(a)))
        return pts
    c.dr.polygon(ring(R, jj - 0.08), fill=A((28, 28, 32)), outline=A(OUT))
    c.dr.polygon(ring(R, jj + 0.08), fill=A(tire), outline=A(OUT))
    c.dr.polygon(ring(R - 4, jj + 0.08), fill=A(rim), outline=A(OUT))
    c.dr.polygon(ring(R - 7, jj + 0.08), fill=A(RUST[2]))
    for k in range(6):
        a = k * math.pi / 3
        c.dr.line([c.p(ii, jj + 0.08, zc), c.p(ii + (R - 4) * math.cos(a) / 30.2, jj + 0.08, zc + (R - 4) * math.sin(a))], fill=A(RUST[0]))
    x, y = c.xy(ii, jj + 0.08, zc)
    c.dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill=A(STEEL[0]), outline=A(OUT))
    # протектор — зубцы
    for k in range(14):
        a = k * 2 * math.pi / 14
        x, y = c.xy(ii + (R + 1) * math.cos(a) / 30.2, jj + 0.08, zc + (R + 1) * math.sin(a))
        c.dot(x, y, OUT)

def scrap_bike():
    c = C(2, 1, 54)
    J = 0.5
    # задний «вилочный» каркас и выхлоп за мотоциклом
    wheel(c, 0.4, J, 16, 16, rim=BLOOD[1])
    # двигатель
    c.box(0.7, 0.36, 8, 1.2, 0.64, 24, STEEL[1])
    for zz in (12, 16, 20):
        c.dr.line([c.p(0.72, 0.64, zz), c.p(1.18, 0.64, zz)], fill=A(STEEL[2]))
    # бак и сиденье
    c.box(0.38, 0.4, 22, 0.86, 0.6, 27, (46, 40, 38))
    c.box(0.3, 0.4, 27, 0.52, 0.6, 32, BLOOD[1])
    c.box(0.82, 0.36, 24, 1.48, 0.64, 36, BLOOD[0])
    c.dr.line([c.p(0.86, 0.64, 34), c.p(1.44, 0.64, 34)], fill=A((236, 100, 80)))
    # нарисованное пламя: «красные едут быстрее»
    for k in range(5):
        ii = 0.9 + k * 0.11
        a = c.xy(ii, 0.64, 25); b = c.xy(ii + 0.08, 0.64, 32 - (k % 2) * 2); e = c.xy(ii + 0.11, 0.64, 25)
        c.dr.polygon([a, b, e], fill=A(FLAME[1]))
        m = c.xy(ii + 0.05, 0.64, 25); n_ = c.xy(ii + 0.08, 0.64, 29 - (k % 2))
        c.dr.line([m, n_], fill=A(FLAME[2]))
    # клыки на носу
    for t in range(3):
        x, y = c.xy(1.4 + t * 0.03, 0.64, 26)
        c.dr.polygon([(x, y), (x + 2, y + 1), (x + 1, y + 4)], fill=A(BONE[0]))
    # выхлопные трубы вдоль левого бока, вверх сзади
    for k, jj in enumerate((0.7, 0.78)):
        a = c.xy(1.05, jj, 12); b = c.xy(0.45, jj, 16); t = c.xy(0.16, jj, 30 - k * 5)
        thick(c.dr, [a, b, t], STEEL[0], 2)
        c.dr.ellipse([t[0] - 2, t[1] - 3, t[0] + 2, t[1] + 1], fill=A((30, 28, 30)), outline=A(OUT))
    # копоть
    for (dx, dy) in ((0, -6), (2, -8), (-1, -10)):
        x, y = c.xy(0.16, 0.7, 30); c.dot(x + dx, y + dy, (70, 66, 70), 180)
    # передняя вилка и колесо
    wheel(c, 1.68, J, 16, 16, rim=BLOOD[1])
    a = c.xy(1.66, 0.6, 14); b = c.xy(1.42, 0.6, 42)
    thick(c.dr, [a, b], STEEL[0], 2)
    # руль
    a = c.xy(1.42, 0.24, 44); b = c.xy(1.42, 0.8, 42)
    thick(c.dr, [a, b], STEEL[1], 2)
    c.dr.rectangle([b[0] - 2, b[1] - 1, b[0] + 1, b[1] + 2], fill=A((40, 38, 36)), outline=A(OUT))
    # фара
    x, y = c.xy(1.5, 0.5, 38)
    c.dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=A((255, 230, 140)), outline=A(OUT))
    c.dot(x - 1, y - 1, (255, 255, 230))
    # клыкастый череп на руле
    rows = """
.BBBBB.
BBbbbbs
bkkbkks
bkkbkks
.bbkbs.
.WbbbW.
.W...W.
"""
    pal = dict(SKULL_PAL)
    sk = asc(rows, pal)
    x, y = c.xy(1.5, 0.6, 33)
    c.paste(sk, x, y)
    return c.done()

def part(c, poly=None, ell=None, col=(0, 0, 0), light=None, dark=None):
    """Деталь 2D-фигуры: заливка, тень справа, блик слева, обводка."""
    L, d = c.layer()
    if poly: d.polygon(poly, fill=A(col))
    if ell: d.ellipse(ell, fill=A(col))
    bb = L.getbbox()
    if bb:
        x0, y0, x1, y1 = bb
        m = Image.new('L', L.size, 0); md = ImageDraw.Draw(m)
        md.rectangle([x0 + (x1 - x0) * 0.62, y0, x1, y1], fill=255)
        sh = Image.new('RGBA', L.size, A(dark or shade(col, 0.72)))
        a = ImageChops.multiply(L.getchannel('A'), m)
        L.paste(sh, mask=a)
        m2 = Image.new('L', L.size, 0); ImageDraw.Draw(m2).rectangle([x0, y0, x0 + max(1, (x1 - x0) * 0.22), y1], fill=255)
        hl = Image.new('RGBA', L.size, A(light or shade(col, 1.18)))
        L.paste(hl, mask=ImageChops.multiply(L.getchannel('A'), m2))
    c.put(L)

def crux(c, x, y):
    """Крукс Терминатус: каменный крест-патте с черепом в центре."""
    L, d = c.layer()
    S = (196, 196, 190)
    d.polygon([(x - 2, y - 6), (x + 2, y - 6), (x + 1, y - 2), (x + 5, y - 3), (x + 5, y + 2), (x + 1, y + 1), (x + 2, y + 5), (x - 2, y + 5), (x - 1, y + 1), (x - 5, y + 2), (x - 5, y - 3), (x - 1, y - 2)], fill=A(S))
    c.put(L)
    c.dr.rectangle([x - 1, y - 2, x + 1, y + 1], fill=A(BONE[0]))
    c.dot(x - 1, y - 1, OUT); c.dot(x + 1, y - 1, OUT); c.dot(x, y + 1, OUT)
    c.dot(x - 4, y - 2, (240, 240, 236)); c.dot(x - 1, y - 5, (240, 240, 236))
    c.dot(x, y - 4, BLOOD[0])

def armor_stand():
    c = C(1, 1, 116)
    PS = (74, 80, 98); PL = (110, 118, 140); PD = (46, 50, 62)
    c.box(0.1, 0.1, 0, 0.9, 0.9, 6, OAK[1])
    c.dr.line([c.p(0.1, 0.9, 6), c.p(0.9, 0.9, 6)], fill=A(GOLD[1]))
    bx, by = c.xy(0.5, 0.5, 6)
    # выхлопные трубы ранца над плечами
    for x in (bx - 10, bx + 6):
        part(c, poly=[(x, by - 100), (x + 5, by - 100), (x + 5, by - 80), (x, by - 80)], col=STEEL[0])
        c.dr.rectangle([x + 1, by - 100, x + 4, by - 99], fill=A((26, 26, 30)))
    part(c, poly=[(bx - 15, by - 86), (bx + 15, by - 86), (bx + 15, by - 66), (bx - 15, by - 66)], col=PD)
    # ноги: короткие и толстые
    for s_ in (-1, 1):
        x0 = bx + (2 if s_ > 0 else -14)
        part(c, poly=[(x0, by - 36), (x0 + 12, by - 36), (x0 + 12, by - 6), (x0, by - 6)], col=PS, light=PL, dark=PD)
        part(c, poly=[(x0 - 3, by - 8), (x0 + 15, by - 8), (x0 + 15, by), (x0 - 3, by)], col=PD)
        part(c, ell=[x0 - 1, by - 24, x0 + 13, by - 14], col=GOLD[1], light=GOLD[0], dark=GOLD[2])
    # набедренник-табард
    part(c, poly=[(bx - 5, by - 40), (bx + 5, by - 40), (bx + 4, by - 20), (bx, by - 17), (bx - 4, by - 20)], col=BLOOD[1], light=BLOOD[0], dark=BLOOD[2])
    # пояс
    part(c, poly=[(bx - 15, by - 44), (bx + 15, by - 44), (bx + 15, by - 36), (bx - 15, by - 36)], col=PD)
    c.dr.rectangle([bx - 2, by - 43, bx + 2, by - 38], fill=A(GOLD[0]), outline=A(OUT))
    # торс
    part(c, poly=[(bx - 16, by - 74), (bx + 16, by - 74), (bx + 14, by - 44), (bx - 14, by - 44)], col=PS, light=PL, dark=PD)
    aq = aquila(big=True)
    c.paste(aq, bx, by - 54)
    # голова — низко, утоплена между плечами
    part(c, poly=[(bx - 6, by - 82), (bx + 6, by - 82), (bx + 7, by - 72), (bx + 4, by - 68), (bx - 4, by - 68), (bx - 7, by - 72)], col=PS, light=PL, dark=PD)
    c.dot(bx - 3, by - 77, (255, 70, 50)); c.dot(bx - 4, by - 77, (255, 70, 50))
    c.dot(bx + 3, by - 77, (255, 70, 50)); c.dot(bx + 2, by - 77, (255, 70, 50))
    for k in range(3):
        c.dot(bx - 2 + k * 2, by - 71, OUT)
    # левая рука: штурмболтер
    part(c, poly=[(bx - 28, by - 62), (bx - 18, by - 62), (bx - 18, by - 40), (bx - 28, by - 40)], col=PS, light=PL, dark=PD)
    part(c, poly=[(bx - 31, by - 44), (bx - 15, by - 44), (bx - 15, by - 34), (bx - 31, by - 34)], col=(52, 52, 58))
    for x in (bx - 29, bx - 25):
        part(c, poly=[(x, by - 52), (x + 3, by - 52), (x + 3, by - 44), (x, by - 44)], col=(40, 40, 46))
    c.dot(bx - 28, by - 52, OUT); c.dot(bx - 24, by - 52, OUT)
    c.dr.line([(bx - 30, by - 40), (bx - 16, by - 40)], fill=A(GOLD[1]))
    # правая рука: силовой кулак
    part(c, poly=[(bx + 18, by - 62), (bx + 28, by - 62), (bx + 28, by - 46), (bx + 18, by - 46)], col=PS, light=PL, dark=PD)
    part(c, poly=[(bx + 15, by - 48), (bx + 31, by - 48), (bx + 32, by - 30), (bx + 14, by - 30)], col=PS, light=PL, dark=PD)
    for k in range(4):
        x = bx + 16 + k * 4
        c.dr.line([(x, by - 34), (x, by - 30)], fill=A(OUT))
    c.dr.line([(bx + 15, by - 40), (bx + 31, by - 40)], fill=A(GOLD[1]))
    for (dx, dy) in ((33, -44), (34, -42), (33, -39), (13, -36), (12, -34)):
        c.dot(bx + dx, by + dy, (150, 210, 255))
    # огромные наплечники
    for s_ in (-1, 1):
        x0, x1 = (bx - 32, bx - 12) if s_ < 0 else (bx + 12, bx + 32)
        part(c, ell=[x0, by - 84, x1, by - 58], col=PS, light=PL, dark=PD)
        c.dr.arc([x0, by - 84, x1, by - 58], 150, 30, fill=A(GOLD[1]), width=2)
    crux(c, bx - 22, by - 72)
    x, y = bx + 22, by - 72
    c.dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill=A(GOLD[1]), outline=A(OUT))
    c.dot(x, y, BLOOD[0]); c.dot(x - 1, y - 1, GOLD[0])
    return c.done()

# ================================================================== Город-шпиль
CARNI_S = """
PPP...........................
PppPP.........................
PpppPPPP......................
PppppppPPP....................
PPppppppppPPP.................
.PpppppppppppPPPP.............
..PPppppppppppPPPPP...........
...PPpppppppppBBBBBBBBBB......
....PPppppppBBBbbbbbbbbbBB....
.....PPpppBBbbkkbbbbbbbbbbBB..
......PPPBbbbkRkbbbbbbbbbbbbBB
.......BbbbbbbkbbbbbbbbbbbbbsB
.......Bbbbbbbbbbbbbbbbbbbbsss
.......sbbbbbbbbsssssssssssss.
........sbbbbbbWkWkWkWkWkWkW..
........ksssbbbkkkkkkkkkkkkk..
.........sbbbbbWkWkWkWkWkW....
..........sbbbbbbbbbbbbbbbs...
...........ssssssssssssss.....
"""

def chitin_skull():
    W, H = 38, 40
    im, d = frontal(W, H)
    # деревянный щит
    d.polygon([(3, 2), (30, 2), (32, 6), (32, 26), (17, 38), (2, 26), (1, 6)], fill=A(OAK[1]))
    d.polygon([(5, 4), (28, 4), (30, 7), (30, 25), (17, 35), (4, 25), (3, 7)], fill=A(OAK[0]))
    d.line([(3, 2), (30, 2)], fill=A(OAK[0]))
    for y in (12, 22):
        d.line([(5, y), (29, y)], fill=A(OAK[2]))
    d.point((7, 6), fill=A(GOLD[0])); d.point((26, 6), fill=A(GOLD[0])); d.point((17, 31), fill=A(GOLD[0]))
    im = ol(pad(im))
    pal = {'P': (150, 80, 170), 'p': (196, 120, 210), 'B': BONE[0], 'b': BONE[1], 's': BONE[2], 'k': (50, 30, 40),
           'R': (255, 210, 80), 'W': (250, 246, 230)}
    sk = asc(CARNI_S, pal)
    out = Image.new('RGBA', (W + 6, H + 2), (0, 0, 0, 0))
    out.alpha_composite(im, (0, 0))
    out.alpha_composite(sk, (W + 6 - sk.width, 6))
    return out

STEALER_CURL = """
....PPPPP.....
...PppppPP....
..PpppppppP...
..PpppppppP...
..PPpppppPP...
...PyPPyPP....
...FFkkkFF....
..cFfWWWfFc...
.cc.FffffF.cc.
c...FffffF...c
....FFffFF....
...cFF..FFc...
...FF....FF...
"""

def specimen_jar():
    c = C(1, 1, 40)
    x, y = c.xy(0.5, 0.5, 0)
    L, d = c.layer()
    d.ellipse([x - 9, y - 3, x + 9, y + 3], fill=A((90, 120, 90)))
    d.rectangle([x - 9, y - 26, x + 9, y], fill=A((120, 170, 110)))
    c.put(L)
    c.dr.rectangle([x - 8, y - 21, x + 8, y], fill=A(ACID[1]))
    c.dr.ellipse([x - 8, y - 2, x + 8, y + 2], fill=A(ACID[1]))
    c.dr.ellipse([x - 8, y - 23, x + 8, y - 19], fill=A(ACID[0]))
    c.dr.rectangle([x + 5, y - 21, x + 8, y], fill=A(ACID[2]))
    pal = {'P': (60, 50, 140), 'p': (110, 96, 200), 'y': (255, 230, 80), 'F': (150, 90, 150), 'f': (196, 130, 186), 'c': BONE[0], 'k': (40, 20, 40), 'W': (255, 250, 240)}
    st = sprite(STEALER_CURL, pal)
    # чуть приглушить жидкостью
    tint = Image.new('RGBA', st.size, (150, 210, 60, 30))
    st.alpha_composite(Image.composite(tint, Image.new('RGBA', st.size, (0, 0, 0, 0)), st.getchannel('A')))
    c.im.alpha_composite(st, (x - 7, y - 20))
    c.dr = ImageDraw.Draw(c.im)
    for (dx, dy) in ((5, -14), (4, -18), (-6, -8), (6, -6)):
        c.dot(x + dx, y + dy, (220, 255, 180))
    c.dr.line([(x - 7, y - 24), (x - 7, y - 2)], fill=(240, 255, 240, 200))
    L, d = c.layer()
    d.rectangle([x - 10, y - 30, x + 10, y - 26], fill=A(GOLD[1]))
    d.ellipse([x - 10, y - 32, x + 10, y - 28], fill=A(GOLD[0]))
    c.put(L)
    c.dr.line([(x + 6, y - 30), (x + 10, y - 27)], fill=A(GOLD[2]))
    # бирка Инквизиции
    c.dr.rectangle([x - 4, y - 5, x + 3, y - 1], fill=A(BONE[0]), outline=A(OUT))
    c.dot(x - 1, y - 4, BLOOD[0]); c.dot(x - 1, y - 3, BLOOD[0]); c.dot(x - 2, y - 4, BLOOD[0]); c.dot(x, y - 4, BLOOD[0])
    return c.done()

def bag(c, i0, j0, z0, i1, j1, z1, col=KHAKI[1]):
    c.box(i0, j0, z0, i1, j1, z1, col)
    # перевязки и шов
    for t in (0.18, 0.82):
        ii = i0 + (i1 - i0) * t
        c.dr.line([c.p(ii, j1, z0 + 2), c.p(ii, j1, z1 - 1)], fill=A(KHAKI[2]))
        x, y = c.xy(ii, (j0 + j1) / 2, z1); c.dot(x, y, KHAKI[2])
    c.dr.line([c.p(i0 + 0.05, (j0 + j1) / 2, z1), c.p(i1 - 0.05, (j0 + j1) / 2, z1)], fill=A(KHAKI[0]))
    # скругление углов — срезать угловые пиксели обводкой
    for (ii, jj, zz) in ((i0, j1, z1), (i1, j1, z1), (i1, j1, z0), (i0, j1, z0), (i1, j0, z1)):
        x, y = c.xy(ii, jj, zz)
        c.dot(x, y, (0, 0, 0), 0)

LASGUN = """
..s..
..s..
.sgs.
.sgs.
.kgk.
.kmk.
.kmk.
kkmkk
.kmkr
.kmkr
.kmkr
.kkk.
..o..
.ooO.
.ooO.
.ooO.
.oOO.
"""
def lasgun(angle=0):
    pal = {'s': (90, 90, 100), 'g': (140, 140, 150), 'k': (40, 40, 46), 'm': (70, 72, 80), 'r': (200, 90, 40), 'o': OAK[0], 'O': OAK[1]}
    im = sprite(LASGUN, pal)
    if angle:
        im = im.rotate(angle, resample=Image.NEAREST, expand=True)
    return ol(pad(im))

def sandbags():
    c = C(2, 1, 40)
    # задний ряд — два слоя, передний — один
    for k in range(3):
        bag(c, k * 0.66 + 0.02, 0.1, 0, k * 0.66 + 0.64, 0.48, 10)
    for k in range(3):
        bag(c, k * 0.66 + 0.02, 0.52, 0, k * 0.66 + 0.64, 0.9, 10, KHAKI[0] if k == 1 else KHAKI[1])
    for k in range(2):
        bag(c, 0.35 + k * 0.66, 0.12, 10, 0.97 + k * 0.66, 0.48, 20)
    # колючая проволока
    pts = []
    for k in range(9):
        ii = 0.4 + k * 0.14
        x, y = c.xy(ii, 0.3, 24)
        c.dr.ellipse([x - 3, y - 4, x + 3, y + 2], outline=A(STEEL[0]))
        c.dot(x - 3, y - 2, OUT); c.dot(x + 2, y - 4, OUT)
    # обрывок, торчащий вбок
    a = c.xy(1.7, 0.3, 24)
    c.dr.line([a, (a[0] + 6, a[1] - 5), (a[0] + 9, a[1] - 3)], fill=A(STEEL[0]))
    c.dot(a[0] + 6, a[1] - 6, OUT); c.dot(a[0] + 4, a[1] - 3, OUT)
    # колышек
    x, y = c.xy(0.38, 0.3, 20)
    c.dr.rectangle([x - 1, y - 9, x, y], fill=A(OAK[1]), outline=A(OUT))
    # воткнутый лазган и кадианская каска
    x, y = c.xy(1.75, 0.3, 20)
    c.paste(lasgun(-20), x, y + 2)
    x, y = c.xy(0.5, 0.7, 10)
    L, d = c.layer()
    d.chord([x - 6, y - 6, x + 6, y + 4], 180, 360, fill=A(OLIVE[1]))
    d.rectangle([x - 7, y - 1, x + 7, y], fill=A(OLIVE[2]))
    c.put(L)
    c.dr.arc([x - 5, y - 5, x + 3, y + 3], 200, 260, fill=A(OLIVE[0]))
    return c.done()

def ammo_crate():
    c = C(1, 1, 30)
    i0, i1, j0, j1 = 0.16, 0.84, 0.2, 0.8
    c.box(i0, j0, 0, i1, j1, 13, OLIVE[1])
    # жёлтые полосы-маркировка
    c.dr.polygon([c.p(i0, j1, 9), c.p(i1, j1, 9), c.p(i1, j1, 11), c.p(i0, j1, 11)], fill=A((226, 186, 50)))
    c.dr.polygon([c.p(i1, j0, 9), c.p(i1, j1, 9), c.p(i1, j1, 11), c.p(i1, j0, 11)], fill=A((176, 140, 36)))
    for k in range(3):
        x, y = c.xy(i0 + 0.08 + k * 0.08, j1, 5)
        c.dr.rectangle([x, y - 1, x + 1, y + 1], fill=A((226, 214, 160)))
    # трафарет
    for k, ii in enumerate((0.56, 0.62, 0.68, 0.74)):
        x, y = c.xy(ii, j1, 8)
        c.dr.line([(x, y - 2), (x, y + 1)], fill=A((226, 214, 160)))
        if k % 2 == 0: c.dot(x + 1, y - 2, (226, 214, 160))
    # ручка-верёвка на правой грани
    a, b = c.xy(i1, 0.38, 9), c.xy(i1, 0.62, 9)
    c.dr.line([a, (a[0] + 3, a[1] + 4), (b[0] + 1, b[1] + 3), b], fill=A(KHAKI[1]))
    # открытая крышка, прислонённая сзади
    c.poly([(i0, j0, 13), (i1, j0, 13), (i1, j0 - 0.08, 30), (i0, j0 - 0.08, 30)], OLIVE[0])
    c.poly([(i0, j0, 13), (i1, j0, 13), (i1, j0, 13), (i0, j0, 13)], OLIVE[0])
    x, y = c.xy(0.5, j0 - 0.04, 22)
    c.paste(aquila(pal={'G': (226, 214, 160), 'g': (200, 190, 140), 'h': (240, 230, 190), 'd': (170, 160, 110)}), x, y + 3)
    # внутри — лазганы-«фонарики»
    c.poly([(i0 + 0.03, j0 + 0.03, 13), (i1 - 0.03, j0 + 0.03, 13), (i1 - 0.03, j1 - 0.03, 13), (i0 + 0.03, j1 - 0.03, 13)], (40, 38, 30))
    for (ii, ang) in ((0.32, 14), (0.5, 0), (0.68, -12)):
        x, y = c.xy(ii, 0.5, 13)
        c.paste(lasgun(ang), x, y + 2)
    # кромка ящика поверх прикладов
    c.dr.line([c.p(i0, j1, 13), c.p(i1, j1, 13), c.p(i1, j0, 13)], fill=A(OUT))
    c.dr.line([c.p(i0, j1, 12), c.p(i1, j1, 12)], fill=A(OLIVE[0]))
    # гильзы на полу
    for (ii, jj) in ((0.92, 0.86), (0.84, 0.94)):
        x, y = c.xy(ii, jj, 0)
        c.dr.line([(x - 1, y), (x + 1, y - 1)], fill=A(GOLD[0]))
    return c.done()

def hive_lamp():
    c = C(1, 1, 86)
    # основание
    c.box(0.34, 0.34, 0, 0.66, 0.66, 4, IRON[1])
    c.box(0.4, 0.4, 4, 0.6, 0.6, 10, IRON[1])
    # столб
    c.box(0.46, 0.46, 10, 0.54, 0.54, 62, IRON[1])
    x, y = c.xy(0.46, 0.54, 12); c.dr.line([(x + 1, y), (x + 1, y - 48)], fill=A(IRON[0]))
    for zz in (24, 44):
        c.box(0.43, 0.43, zz, 0.57, 0.57, zz + 2, IRON[0])
    # завитки-кронштейны
    x, y = c.xy(0.5, 0.5, 62)
    for s in (-1, 1):
        c.dr.arc([x + (0 if s > 0 else -8), y - 6, x + (8 if s > 0 else 0), y + 2], 0 if s > 0 else 90, 180 if s > 0 else 270, fill=A(OUT), width=2)
    # фонарь
    i0, i1 = 0.38, 0.62
    c.box(i0 - 0.02, i0 - 0.02, 62, i1 + 0.02, i1 + 0.02, 64, IRON[1])
    GL = (222, 196, 100); GD = (176, 146, 70)
    c.box(i0, i0, 64, i1, i1, 78, IRON[1], left=GL, right=GD, top=IRON[1])
    # готическая решётка на стёклах
    for jj, ii_ in ((i1, None),):
        pass
    for t in (0.33, 0.66):
        a = i0 + (i1 - i0) * t
        c.dr.line([c.p(a, i1, 64), c.p(a, i1, 78)], fill=A(IRON[2]))
        c.dr.line([c.p(i1, a, 64), c.p(i1, a, 78)], fill=A(IRON[2]))
    c.dr.line([c.p(i0, i1, 72), c.p(i1, i1, 72)], fill=A(IRON[2]))
    c.dr.line([c.p(i1, i1, 72), c.p(i1, i0, 72)], fill=A(IRON[2]))
    x, y = c.xy(0.5, i1, 70); c.dot(x, y, (255, 240, 170)); c.dot(x, y - 1, (255, 230, 150))
    # крыша-пирамида со шпилем
    top = (0.5, 0.5, 90)
    c.poly([(i0 - 0.04, i1 + 0.04, 78), (i1 + 0.04, i1 + 0.04, 78), top], IRON[0])
    c.poly([(i1 + 0.04, i0 - 0.04, 78), (i1 + 0.04, i1 + 0.04, 78), top], IRON[2])
    x, y = c.xy(*top)
    c.dr.line([(x, y), (x, y - 5)], fill=A(OUT))
    c.dot(x, y - 6, IRON[0])
    # мутный свет вокруг — редкие тёплые пиксели
    cx, cy = c.xy(0.5, 0.5, 71)
    for (dx, dy) in ((-9, -3), (-10, 2), (9, -4), (10, 1), (-8, 6), (8, 6), (0, 10), (-7, -8), (7, -9)):
        c.dot(cx + dx, cy + dy, (255, 220, 120), 70)
    return c.done()

def egg(c, x, y, rx, ry, cracked=False):
    L, d = c.layer()
    d.ellipse([x - rx, y - 2 * ry, x + rx, y], fill=A((150, 132, 160)))
    c.put(L)
    c.dr.ellipse([x - rx + 1, y - 2 * ry + 1, x + rx - 1, y - 1], outline=None, fill=A((150, 132, 160)))
    c.dr.chord([x - rx + 1, y - 2 * ry + 1, x + rx - 1, y - 1], 300, 90, fill=A((112, 96, 126)))
    c.dot(x - rx + 2, y - 2 * ry + 3, (200, 186, 210)); c.dot(x - rx + 3, y - 2 * ry + 2, (200, 186, 210)); c.dot(x - rx + 2, y - 2 * ry + 4, (176, 160, 188))
    # прожилки
    c.dr.line([(x - 1, y - 2 * ry + 4), (x - 2, y - ry), (x, y - 3)], fill=A(VOID[2]))
    if cracked:
        top = y - 2 * ry
        c.dr.polygon([(x - rx + 1, top + 5), (x - 2, top + 3), (x, top + 6), (x + 2, top + 2), (x + rx - 1, top + 5), (x + rx, top - 1), (x - rx, top - 1)], fill=(0, 0, 0, 0))
        c.dr.ellipse([x - rx + 2, top + 3, x + rx - 2, top + 8], fill=A((40, 22, 50)))
        c.dr.line([(x - rx + 1, top + 5), (x - 2, top + 3), (x, top + 6), (x + 2, top + 2), (x + rx - 1, top + 5)], fill=A(OUT))
        c.dr.line([(x + 1, top + 7), (x + 2, top + 11), (x + 1, top + 13)], fill=A(OUT))

SPORE_S = """
........PPPP........
......PPpppPkk......
.....PpppppPkkk.....
....PppppppPkkkkP...
....PpppppPPkkkPPP..
...PPpppPPFFFkPPpP..
...PpppPFFffFFPppP..
...PPPPFffffffFPPP..
..PppPFfffffffFPppP.
..PpppPFffffffPpppP.
..PppppPFfffFPppppP.
..PPppppPPPPPppppPP.
...PPppppppppppPPP..
...rPPPPPPPPPPPPPr..
..rr.rPPPPPPPPPr.rr.
.rr...r.r..r.r...rr.
rr....r..........r.r
"""

def egg_cluster():
    c = C(1, 1, 50)
    x, y = c.xy(0.5, 0.5, 0)
    L, d = c.layer()
    d.ellipse([x - 18, y - 6, x + 18, y + 7], fill=A((108, 92, 110)))
    c.put(L)
    c.dr.ellipse([x - 15, y - 4, x + 13, y + 5], fill=A((126, 108, 128)))
    for (dx, dy) in ((-12, 2), (9, 4), (-4, 5), (13, -1)):
        c.dot(x + dx, y + dy, (150, 132, 150))
    # корни-щупальца у основания
    L, d = c.layer()
    for (ex, ey) in ((-15, 3), (-9, 6), (8, 6), (15, 2), (2, 7)):
        d.line([(x + ex * 0.3, y - 3), (x + ex * 0.7, y + ey * 0.5 - 1), (x + ex, y + ey)], fill=A((110, 90, 116)), width=2)
    c.put(L)
    # капсула: высокий кокон с хитиновыми пластинами
    egg(c, x, y, 11, 17, cracked=True)
    # хитиновые пластины-лепестки по бокам, как у мицетической споры
    PL = [(150, 112, 170), (112, 80, 134), (80, 56, 98)]
    for s in (-1, 1):
        L, d = c.layer()
        d.polygon([(x + s * 4, y - 30), (x + s * 13, y - 22), (x + s * 13, y - 8), (x + s * 9, y - 2), (x + s * 8, y - 14)], fill=A(PL[1] if s < 0 else PL[2]))
        c.put(L)
        c.dr.line([(x + s * 5, y - 28), (x + s * 11, y - 20), (x + s * 11, y - 9)], fill=A(PL[0]))
    # венчик-трещина сверху и щупальце наружу
    c.dr.line([(x - 1, y - 30), (x - 6, y - 36), (x - 9, y - 35)], fill=A(OUT), width=3)
    c.dr.line([(x - 1, y - 30), (x - 6, y - 36), (x - 9, y - 35)], fill=A((170, 110, 160)), width=1)
    # прожилки
    c.dr.line([(x - 3, y - 20), (x - 1, y - 12), (x - 3, y - 4)], fill=A((92, 72, 108)))
    # засохшие нити слизи
    c.dr.line([(x - 10, y - 20), (x - 13, y - 6)], fill=(200, 180, 210, 200))
    c.dr.polygon([(x + 12, y + 3), (x + 16, y + 2), (x + 14, y + 5)], fill=A((150, 132, 160)), outline=A(OUT))
    return c.done()

FONT = {
    'Д': [".###.", ".#.#.", ".#.#.", "#####", "#...#"],
    'Е': ["###", "#..", "##.", "#..", "###"],
    'Р': ["###", "#.#", "###", "#..", "#.."],
    'Ж': ["#.#.#", "#.#.#", ".###.", "#.#.#", "#.#.#"],
    'И': ["#..#", "#..#", "#.##", "##.#", "#..#"],
    'У': ["#.#", "#.#", ".##", "..#", "##."],
    'Б': ["###", "#..", "###", "#.#", "###"],
    'М': ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
    'П': ["###", "#.#", "#.#", "#.#", "#.#"],
    'А': [".#.", "#.#", "###", "#.#", "#.#"],
    'Т': ["###", ".#.", ".#.", ".#.", ".#."],
    'О': ["###", "#.#", "#.#", "#.#", "###"],
    'З': ["##.", "..#", ".#.", "..#", "##."],
    'Щ': ["#.#.#.", "#.#.#.", "#.#.#.", "######", ".....#"],
}

def text(d, s, x, y, col):
    for ch in s:
        g = FONT[ch]
        for yy, row in enumerate(g):
            for xx, v in enumerate(row):
                if v == '#': d.point((x + xx, y + yy), fill=A(col))
        x += len(g[0]) + 1
    return x

def text_w(s):
    return sum(len(FONT[ch][0]) + 1 for ch in s) - 1

def poster():
    W, H = 42, 52
    im, d = frontal(W, H)
    PAPER = (226, 206, 150); PD = (196, 172, 116)
    d.polygon([(0, 0), (W - 1, 0), (W - 1, H - 6), (W - 5, H - 1), (0, H - 1)], fill=A(PAPER))
    d.polygon([(W - 1, H - 6), (W - 5, H - 1), (W - 5, H - 6)], fill=A(PD))
    # верх: ИМПЕРАТОР на красной полосе
    d.rectangle([1, 1, W - 2, 9], fill=A(BLOOD[1]))
    s1 = 'ИМПЕРАТОР'
    text(d, s1, (W - text_w(s1)) // 2, 3, PAPER)
    # лучи за гвардейцем
    cx, cy = 21, 28
    for k in range(16):
        a = k * math.pi / 8
        d.line([(cx, cy), (cx + 22 * math.cos(a), cy + 16 * math.sin(a))], fill=A((226, 170, 90)))
    d.rectangle([0, 10, 1, 44], fill=A(PAPER)); d.rectangle([W - 2, 10, W - 1, 44], fill=A(PAPER))
    d.rectangle([0, 10, W - 1, 11], fill=A(PAPER))
    # аквила
    aq = aquila()
    im.alpha_composite(aq, (cx - aq.width // 2, 12))
    d = ImageDraw.Draw(im)
    # кадианский гвардеец с лазганом
    OL = [(130, 140, 80), (96, 104, 56), (60, 66, 36)]
    SKN = (230, 186, 150)
    d.chord([cx - 5, 23, cx + 5, 33], 180, 360, fill=A(OL[1]))      # каска
    d.rectangle([cx - 6, 28, cx + 6, 28], fill=A(OL[2]))
    d.rectangle([cx - 3, 29, cx + 3, 33], fill=A(SKN))                # лицо
    d.point((cx - 2, 30), fill=A((40, 30, 30))); d.point((cx + 1, 30), fill=A((40, 30, 30)))
    d.line([(cx - 1, 32), (cx + 1, 32)], fill=A((150, 90, 70)))
    d.polygon([(cx - 8, 34), (cx + 8, 34), (cx + 7, 44), (cx - 7, 44)], fill=A(OL[1]))   # бронежилет
    d.rectangle([cx - 5, 35, cx + 5, 39], fill=A(OL[0]))
    d.point((cx, 37), fill=A(BONE[0]))
    # лазган наискось
    d.line([(cx - 10, 44), (cx + 11, 26)], fill=A((40, 40, 46)), width=2)
    d.line([(cx + 11, 26), (cx + 14, 23)], fill=A((90, 90, 100)))
    d.line([(cx - 11, 45), (cx - 7, 42)], fill=A(OAK[0]), width=2)
    d.point((cx + 2, 33), fill=A((200, 90, 40)))
    # низ: ЗАЩИЩАЕТ
    d.rectangle([1, 44, W - 6, 50], fill=A(PAPER))
    s2 = 'ЗАЩИЩАЕТ'
    text(d, s2, (W - 4 - text_w(s2)) // 2, 45, BLOOD[1])
    for p in ((5, 40), (6, 41), (35, 20), (3, 15)):
        d.point(p, fill=A(PD))
    for p in ((1, 1), (W - 2, 1)):
        d.point(p, fill=A(STEEL[0]))
    return ol(pad(im))

def limb(d, pts, col, w):
    d.line(pts, fill=A(col), width=w)
    for (x, y) in pts:
        d.ellipse([x - w // 2, y - w // 2, x + w // 2, y + w // 2], fill=A(col))

def reaper_mount():
    c = C(2, 2, 110)
    c.box(0.3, 0.3, 0, 1.7, 1.7, 12, OAK[1])
    c.box(0.24, 0.24, 12, 1.76, 1.76, 15, OAK[0])
    # латунная табличка «Скиталец, 999.М41»
    c.poly([(0.7, 1.7, 3), (1.3, 1.7, 3), (1.3, 1.7, 10), (0.7, 1.7, 10)], GOLD[1])
    for t in range(5):
        x, y = c.xy(0.76 + t * 0.1, 1.7, 7); c.dot(x, y, GOLD[2]); c.dot(x + 1, y, GOLD[2])
    bx, by = c.xy(1.0, 1.0, 15)
    CA = [(120, 110, 220), (76, 62, 168), (44, 34, 110)]     # панцирь: сине-фиолетовый
    SK = [(214, 140, 200), (170, 96, 164), (116, 60, 116)]    # кожа: лилово-розовая
    CL = [(250, 244, 224), (214, 204, 176)]
    L1, d1 = c.layer(); L2, d2 = c.layer(); L3, d3 = c.layer(); L4, d4 = c.layer()
    for s in (-1, 1):
        # ноги: «собачьи», присел
        limb(d1, [(bx + s * 6, by - 38), (bx + s * 21, by - 30), (bx + s * 13, by - 10), (bx + s * 20, by - 1)], SK[2], 6)
        # верхние руки вскинуты
        limb(d1, [(bx + s * 10, by - 62), (bx + s * 22, by - 70), (bx + s * 25, by - 88)], SK[1], 5)
        # нижние руки-хваталки
        limb(d2, [(bx + s * 9, by - 52), (bx + s * 18, by - 46), (bx + s * 21, by - 38)], SK[1], 4)
    # тело — сгорбленное
    d2.ellipse([bx - 12, by - 64, bx + 12, by - 34], fill=A(SK[1]))
    # голова — вытянутый купол
    d3.ellipse([bx - 9, by - 96, bx + 9, by - 64], fill=A(CA[1]))
    d3.ellipse([bx - 7, by - 76, bx + 7, by - 60], fill=A(SK[1]))
    # наплечные пластины
    for s in (-1, 1):
        d3.ellipse([bx + s * 12 - 6, by - 68, bx + s * 12 + 6, by - 56], fill=A(CA[1]))
    # когти-«рвачи»: по три длинных костяных когтя
    for s in (-1, 1):
        wx, wy = bx + s * 25, by - 88
        for (dx, dy) in ((-6, -20), (2, -24), (10, -17)):
            mx, my = wx + s * dx * 0.4, wy + dy * 0.6
            d4.polygon([(wx - 2, wy), (wx + 2, wy), (mx + 2, my), (wx + s * dx + s * 3, wy + dy), (mx - 1, my)], fill=A(CL[1]))
        d4.ellipse([wx - 3, wy - 3, wx + 3, wy + 3], fill=A(SK[1]))
        hx, hy = bx + s * 21, by - 38
        for dx in (-2, 1, 3):
            d4.line([(hx, hy), (hx + s * dx, hy + 5)], fill=A(CL[1]), width=1)
    c.put(L1); c.put(L2); c.put(L3); c.put(L4)
    # тени и блики
    c.dr.ellipse([bx - 6, by - 92, bx - 2, by - 82], fill=A(CA[0]))
    for k in range(3):
        c.dr.arc([bx - 9, by - 96 + k * 7, bx + 9, by - 64 + k * 7], 200, 340, fill=A(CA[2]))
    c.dr.line([(bx, by - 95), (bx, by - 78)], fill=A(CA[2]))
    for k in range(4):
        c.dr.line([(bx - 8 + k, by - 54 + k * 5), (bx + 8 - k, by - 54 + k * 5)], fill=A(SK[2]))
    c.dr.line([(bx - 10, by - 58), (bx - 9, by - 42)], fill=A(SK[0]))
    for s in (-1, 1):
        c.dr.arc([bx + s * 12 - 6, by - 68, bx + s * 12 + 6, by - 56], 200, 300, fill=A(CA[0]))
        wx, wy = bx + s * 25, by - 88
        c.dr.line([(wx, wy - 2), (wx + s * 2 + 1, wy - 17)], fill=A(CL[0]))
    # глаза и пасть с клыками, язык
    for dx in (-4, 3):
        c.dot(bx + dx, by - 72, (255, 230, 60)); c.dot(bx + dx + 1, by - 72, (255, 200, 40))
    c.dr.rectangle([bx - 4, by - 67, bx + 4, by - 64], fill=A((50, 16, 40)))
    for dx in (-3, -1, 1, 3):
        c.dot(bx + dx, by - 67, CL[0]); c.dot(bx + dx, by - 64, CL[0])
    c.dr.line([(bx, by - 64), (bx + 1, by - 58), (bx - 1, by - 54)], fill=A((230, 90, 120)), width=2)
    # шипы на спине
    for (dx, dy) in ((-12, -48), (12, -48), (-11, -42), (11, -42)):
        c.dot(bx + dx, by + dy, CL[0])
    return c.done()

# ------------------------------------------------------------------ сборка
ITEMS = [
    # Корабль-собор
    ('vd_candelabra', candelabra), ('vd_skull_candle', skull_candle), ('vd_lectern', lectern), ('vd_pew', pew),
    ('vd_reliquary', reliquary), ('vd_vigil_throne', vigil_throne),
    # Кузня-мир
    ('vd_drone_lamp', drone_lamp), ('vd_grate', grate), ('vd_tool_rack', tool_rack), ('vd_terminal', terminal),
    ('vd_trophy_helm', trophy_helm), ('vd_scrap_bike', scrap_bike), ('vd_armor_stand', armor_stand),
    # Город-шпиль
    ('vd_specimen_jar', specimen_jar), ('vd_sandbags', sandbags), ('vd_ammo_crate', ammo_crate), ('vd_hive_lamp', hive_lamp),
    ('vd_egg_cluster', egg_cluster), ('vd_reaper_mount', reaper_mount),
]
WALLS = [
    ('vd_rose_window', rose_window), ('vd_order_banner', order_banner),
    ('vd_wall_cog', wall_cog),
    ('vd_chitin_skull', chitin_skull), ('vd_poster', poster),
]

def build():
    ra = RoomAtlas()
    for id_, fn in ITEMS:
        ra.add(id_, fn())
    for id_, fn in WALLS:
        # свой вид для каждой стены (не зеркало): надписи и эмблемы читаются на обеих
        front = fn()
        ra.items.append((id_ + '_r', shear(front)))
        ra.items.append((id_ + '_l', shear(front.transpose(Image.FLIP_LEFT_RIGHT)).transpose(Image.FLIP_LEFT_RIGHT)))
    d = out_dir('void')
    n = ra.save(os.path.join(d, 'room.png'), os.path.join(d, 'room.txt'))
    print('room:', n, 'sprites')
    return ra

if __name__ == '__main__':
    build()
