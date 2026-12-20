# Вещи Комнаты сезона «Школа магии» (24 шт., по 8 на башню).
# uv run --with pillow python tools/art/magic_room.py -> assets/seasons/magic/room.png|txt
import os, sys, math, random
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from common import Iso, RoomAtlas, sprite, outline, flip, shade, out_dir, OUTLINE

O = OUTLINE
WALNUT = (96, 60, 36)
WOOD = (138, 92, 54)
PARCH, PARCH_D = (226, 206, 160), (176, 150, 104)
GOLD, GOLD_D, GOLD_L = (244, 186, 72), (196, 128, 40), (255, 228, 140)
WINE, WINE_L = (122, 34, 52), (170, 60, 72)
INDIGO, INDIGO_M = (28, 26, 54), (58, 52, 120)
GREEN, GREEN_D, GREEN_L = (62, 152, 96), (32, 92, 60), (120, 200, 120)
GHOST, GHOST_D = (150, 214, 230), (92, 150, 180)
VIOLET, VIOLET_D = (150, 92, 196), (88, 52, 132)
BRONZE, BRONZE_D, BRONZE_L = (168, 112, 58), (110, 70, 36), (214, 160, 92)
STONE, STONE_L = (74, 78, 104), (118, 124, 150)
FLAME, FLAME_C = (244, 186, 72), (255, 244, 190)

def C(c, a=255):
    return tuple(c[:3]) + (a,)

def outline_in(im, col=O, thr=100):
    """Обводка снаружи непрозрачных пикселей, холст не меняется."""
    w, h = im.size
    sp = im.copy().load(); op = im.load()
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] >= thr: continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and sp[xx, yy][3] >= thr:
                    op[x, y] = C(col); break
    return im

def layer(iso):
    im = Image.new('RGBA', iso.im.size, (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def put(im, x, y, col, a=255):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < im.width and 0 <= y < im.height:
        if a >= 255: im.putpixel((x, y), C(col))
        else:
            base = Image.new('RGBA', (1, 1), C(col, a))
            im.alpha_composite(base, (x, y))

def glow(im, cx, cy, r, col, amax=110):
    g = Image.new('RGBA', im.size, (0, 0, 0, 0)); gp = g.load()
    for y in range(int(cy - r), int(cy + r) + 1):
        for x in range(int(cx - r), int(cx + r) + 1):
            if 0 <= x < im.width and 0 <= y < im.height:
                d = math.hypot(x - cx, (y - cy) * 1.0) / r
                if d < 1:
                    a = int(amax * (1 - d) ** 1.5)
                    a = (a // 24) * 24  # ступеньки, как в пиксель-арте
                    if a > 0: gp[x, y] = C(col, a)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.alpha_composite(g); out.alpha_composite(im)
    return out

def under(im, back):
    """Положить back под im."""
    out = back.copy(); out.alpha_composite(im); return out

def cyl(iso, i, j, z0, z1, rx, col, top=None, line=O, ry=None):
    x, y0 = iso.p(i, j, z0); _, y1 = iso.p(i, j, z1)
    ry = ry or rx / 2.0
    dr = iso.dr
    dr.ellipse([x - rx, y0 - ry, x + rx, y0 + ry], fill=C(shade(col, 0.75)), outline=C(line))
    # тело: три полосы
    dr.rectangle([x - rx, y1, x + rx, y0], fill=C(shade(col, 0.75)))
    dr.rectangle([x - rx, y1, x - rx * 0.35, y0], fill=C(shade(col, 0.92)))
    dr.rectangle([x + rx * 0.45, y1, x + rx, y0], fill=C(shade(col, 0.6)))
    dr.line([x - rx, y1, x - rx, y0], fill=C(line)); dr.line([x + rx, y1, x + rx, y0], fill=C(line))
    dr.ellipse([x - rx, y1 - ry, x + rx, y1 + ry], fill=C(top or shade(col, 1.12)), outline=C(line))
    return x, y1

def shear_wall(flat, depth=2, edge=None):
    """Плоский рисунок -> вид на ЛЕВОЙ стене (правый край выше, наклон 1:2), с торцом толщиной depth слева."""
    w, h = flat.size
    H = h + w // 2 + depth + 2
    out = Image.new('RGBA', (w + depth + 1, H), (0, 0, 0, 0))
    sp = flat.load(); op = out.load()
    for x in range(w):
        dy = (w - x) // 2
        for y in range(h):
            if sp[x, y][3]: op[x + depth, y + dy] = sp[x, y]
    # торец: под левым краем рамки
    if depth and edge:
        for x in range(w):
            dy = (w - x) // 2
            col = [y for y in range(h) if sp[x, y][3]]
            if not col: continue
        # левый торец
        col0 = [y for y in range(h) if sp[0, y][3]]
        if col0:
            for d in range(depth):
                for y in range(col0[0], col0[-1] + 1):
                    op[d, y + w // 2 + (depth - d) // 2] = C(edge if d else O)
        # нижний торец
        for x in range(w):
            col = [y for y in range(h) if sp[x, y][3]]
            if not col: continue
            yb = col[-1] + (w - x) // 2 + 1
            if yb < H: op[x + depth, yb] = C(O)
    return out

# ---------------------------------------------------------------- мелкий шрифт и наклон
FONT = {
    'З': ["##.", "..#", ".#.", "..#", "##."], 'А': [".#.", "#.#", "###", "#.#", "#.#"],
    'П': ["###", "#.#", "#.#", "#.#", "#.#"], 'Р': ["##.", "#.#", "##.", "#..", "#.."],
    'Е': ["###", "#..", "##.", "#..", "###"], 'Т': ["###", ".#.", ".#.", ".#.", ".#."],
    'Н': ["#.#", "#.#", "###", "#.#", "#.#"], 'О': [".#.", "#.#", "#.#", "#.#", ".#."],
    'И': ["#..#", "#..#", "#.##", "##.#", "#..#"], 'Х': ["#.#", "#.#", ".#.", "#.#", "#.#"],
    '!': ["#", "#", "#", ".", "#"], ' ': ["..", "..", "..", "..", ".."],
}

def text_w(s):
    return sum(len(FONT[ch][0]) + 1 for ch in s) - 1

def text(im, s, x, y, col, slope=0.0):
    """Надпись шрифтом 3×5; slope — наклон строки (0.5 — по левой грани изометрии)."""
    cx = 0
    for ch in s:
        g = FONT[ch]
        for fy, row in enumerate(g):
            for fx, c in enumerate(row):
                if c == '#': put(im, x + cx + fx, y + fy + math.floor((cx + 1) * slope), col)
        cx += len(g[0]) + 1

def shear(flat, slope):
    """Сдвиг столбцов: x -> y + floor(x*slope) (slope>0 — вниз вправо, как левая грань). Верх-лево = верх-лево плоской картинки."""
    w, h = flat.size
    ext = int(abs(slope) * w) + 1
    out = Image.new('RGBA', (w, h + ext), (0, 0, 0, 0))
    for x in range(w):
        dy = math.floor(x * slope) if slope >= 0 else math.floor((x - w) * slope) - ext + 1
        out.paste(flat.crop((x, 0, x + 1, h)), (x, max(0, dy)))
    return out

def chain(im, a, b, sag, light=(176, 180, 192), dark=(96, 98, 112)):
    """Провисшая цепь в пикселях холста от a до b."""
    dr = ImageDraw.Draw(im)
    n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
    pts = [(a[0] + (b[0] - a[0]) * t / float(n), a[1] + (b[1] - a[1]) * t / float(n) + math.sin(math.pi * t / float(n)) * sag) for t in range(n + 1)]
    dr.line(pts, fill=C(O), width=3)
    for k, (x, y) in enumerate(pts):
        put(im, x, y, light if k % 2 == 0 else dark)
        if k % 2 == 0: put(im, x, y - 1, dark)
    return pts

def padlock(im, x, y):
    dr = ImageDraw.Draw(im)
    dr.arc([x - 3, y - 6, x + 3, y + 1], 180, 360, fill=C(O), width=3)
    dr.arc([x - 2, y - 5, x + 2, y], 180, 360, fill=C((176, 180, 192)), width=1)
    dr.rectangle([x - 4, y - 2, x + 4, y + 5], fill=C(GOLD_D), outline=C(O))
    dr.line([(x - 3, y - 1), (x + 3, y - 1)], fill=C(GOLD))
    put(im, x, y + 1, O); put(im, x, y + 2, O)

# ======================================================================= БИБЛИОТЕКА
SPINES = [WINE, (70, 64, 140), (44, 108, 74), PARCH_D, (140, 86, 50), (90, 40, 80), (52, 86, 130), (176, 70, 52)]

def bookcase():
    rnd = random.Random(3)
    DO = (70, 46, 34)
    SP = [(40, 34, 40), (92, 30, 36), (34, 62, 46), (58, 44, 64), (110, 84, 60), (28, 40, 58), (70, 26, 30)]
    iso = Iso(2, 1, 150)
    H = 132
    iso.box(0, 0.3, 0, 2, 1, 6, shade(DO, 0.8))
    iso.box(0, 0.3, 6, 2, 1, H, DO)
    # ниша на левой грани
    a, b = 0.1, 1.9
    iso.poly([(a, 1, 12), (b, 1, 12), (b, 1, H - 8), (a, 1, H - 8)], shade(DO, 0.38))
    shelves = [12, 35, 58, 81, 104, H - 8]
    for k in range(5):
        z0, z1 = shelves[k], shelves[k + 1]
        # тень под верхней доской
        iso.poly([(a, 1, z1 - 3), (b, 1, z1 - 3), (b, 1, z1), (a, 1, z1)], shade(DO, 0.25), None)
        i = a + 0.03
        candle_at = 1.3 if k == 2 else (0.4 if k == 4 else None)
        while i < b - 0.06:
            if candle_at and i >= candle_at:
                candle_at = None
                # свеча в подсвечнике
                x, y = iso.p(i + 0.1, 1, z0)
                iso.dr.rectangle([x - 3, y - 2, x + 3, y], fill=C(BRONZE), outline=C(O))
                iso.dr.rectangle([x - 1, y - 11, x + 2, y - 2], fill=C((236, 228, 206)), outline=C(O))
                iso.im.putpixel((int(x) + 1, int(y) - 10), C((200, 190, 165)))
                for (dx, dy, c) in ((0, -13, FLAME), (1, -13, FLAME), (0, -14, FLAME), (1, -14, FLAME_C), (1, -15, FLAME), (1, -16, FLAME_C)):
                    iso.im.putpixel((int(x) + dx, int(y) + dy), C(c))
                iso.im = glow(iso.im, x + 1, y - 14, 9, FLAME, 70); iso.dr = ImageDraw.Draw(iso.im)
                i += 0.24; continue
            if rnd.random() < 0.08:
                i += 0.09; continue
            bw = rnd.choice([0.07, 0.08, 0.1, 0.11])
            hgt = rnd.randint(13, 19)
            col = rnd.choice(SP)
            if rnd.random() < 0.1 and i < b - 0.3:
                # лежачая стопка
                for t in range(3):
                    cc = rnd.choice(SP)
                    iso.poly([(i, 1, z0 + t * 4), (i + 0.26, 1, z0 + t * 4), (i + 0.26, 1, z0 + t * 4 + 4), (i, 1, z0 + t * 4 + 4)], cc, shade(cc, 0.45))
                i += 0.3; continue
            iso.poly([(i, 1, z0), (i + bw, 1, z0), (i + bw, 1, z0 + hgt), (i, 1, z0 + hgt)], col, None)
            iso.line((i, 1, z0), (i, 1, z0 + hgt), shade(col, 0.45))
            iso.line((i, 1, z0 + hgt), (i + bw, 1, z0 + hgt), shade(col, 1.3))
            if rnd.random() < 0.7:
                iso.line((i + 0.02, 1, z0 + hgt - 3), (i + bw - 0.01, 1, z0 + hgt - 3), GOLD)
            if rnd.random() < 0.5:
                iso.line((i + 0.02, 1, z0 + 4), (i + bw - 0.01, 1, z0 + 4), GOLD_D)
            i += bw + 0.005
        # доска полки
        iso.poly([(a, 1, z0 - 1), (b, 1, z0 - 1), (b, 1, z0 + 1), (a, 1, z0 + 1)], shade(DO, 1.25), None)
    # рамка ниши
    for (p, q) in (((a, 1, 12), (b, 1, 12)), ((b, 1, 12), (b, 1, H - 8)), ((b, 1, H - 8), (a, 1, H - 8)), ((a, 1, H - 8), (a, 1, 12))):
        iso.line(p, q, O)
    # резной верх: карниз и фронтон
    iso.box(-0.04, 0.26, H, 2.0, 1.04, H + 5, shade(DO, 1.2))
    crest = [(0.5, 0.98, H + 5)]
    for t in range(9):
        a = math.pi - t * math.pi / 8
        crest.append((1.0 + math.cos(a) * 0.5, 0.98, H + 5 + math.sin(a) * 9))
    crest.append((1.5, 0.98, H + 5))
    iso.poly(crest, shade(DO, 1.15))
    x, y = iso.p(1.0, 0.98, H + 9)
    iso.dr.polygon([(x - 3, y), (x, y - 3), (x + 3, y), (x, y + 3)], fill=C(GOLD), outline=C(O))
    for dz in (0,):
        iso.line((0.62, 0.98, H + 7), (0.82, 0.98, H + 10), shade(DO, 0.6))
        iso.line((1.18, 0.98, H + 10), (1.38, 0.98, H + 7), shade(DO, 0.6))
    # цепи поперёк полок и замок — Запретная секция
    for k in range(5):
        z0, z1 = shelves[k], shelves[k + 1]
        zc = z0 + (z1 - z0) * 0.55
        chain(iso.im, iso.p(a + 0.02, 1, zc + 3), iso.p(b - 0.02, 1, zc + 3), 4)
    lx, ly = iso.p(1.0, 1, 62)
    chain(iso.im, iso.p(a + 0.02, 1, 100), (lx, ly - 4), 2)
    chain(iso.im, (lx, ly - 4), iso.p(b - 0.02, 1, 24), 2)
    padlock(iso.im, lx, ly)
    # табличка «ЗАПРЕТНО» на карнизе
    iso.poly([(0.3, 1.05, H + 13), (1.7, 1.05, H + 13), (1.7, 1.05, H + 2), (0.3, 1.05, H + 2)], PARCH, O)
    iso.line((0.33, 1.05, H + 3), (1.67, 1.05, H + 3), PARCH_D)
    tx, ty = iso.p(0.3, 1.05, H + 13)
    text(iso.im, 'ЗАПРЕТНО', tx + 4, ty + 4, (150, 20, 28), 0.5)
    # ножки
    for ii in (0.05, 1.85):
        iso.poly([(ii, 1, 0), (ii + 0.1, 1, 0), (ii + 0.1, 1, 6), (ii, 1, 6)], shade(DO, 0.6))
    return iso.image()

def lectern():
    iso = Iso(1, 1, 76)
    iso.box(0.28, 0.28, 0, 0.72, 0.72, 4, shade(WALNUT, 0.9))
    iso.box(0.34, 0.34, 4, 0.66, 0.66, 8, WALNUT)
    iso.box(0.44, 0.44, 8, 0.56, 0.56, 40, WOOD)
    iso.box(0.41, 0.41, 20, 0.59, 0.59, 24, WALNUT)
    iso.box(0.40, 0.40, 38, 0.60, 0.60, 42, WALNUT)
    # наклонная доска (выше сзади)
    iso.poly([(0.14, 0.78, 40), (0.86, 0.78, 40), (0.86, 0.78, 43), (0.14, 0.78, 43)], shade(WALNUT, 0.85))
    iso.poly([(0.86, 0.22, 56), (0.86, 0.78, 40), (0.86, 0.78, 43), (0.86, 0.22, 59)], shade(WALNUT, 0.6))
    iso.poly([(0.14, 0.22, 59), (0.86, 0.22, 59), (0.86, 0.78, 43), (0.14, 0.78, 43)], shade(WOOD, 1.1))
    # толстая книга записей
    iso.poly([(0.2, 0.3, 59), (0.5, 0.28, 60), (0.5, 0.74, 46), (0.2, 0.72, 45)], (40, 60, 44))
    iso.poly([(0.5, 0.28, 60), (0.8, 0.3, 59), (0.8, 0.72, 45), (0.5, 0.74, 46)], (40, 60, 44))
    iso.poly([(0.22, 0.3, 61), (0.5, 0.3, 62), (0.5, 0.72, 48), (0.22, 0.7, 47)], PARCH)
    iso.poly([(0.5, 0.3, 62), (0.78, 0.3, 61), (0.78, 0.7, 47), (0.5, 0.72, 48)], shade(PARCH, 0.9))
    iso.line((0.5, 0.3, 62), (0.5, 0.72, 48), PARCH_D)
    for t in range(5):
        jj = 0.36 + t * 0.07; zz = 59.5 - t * 2.3
        iso.line((0.26, jj, zz), (0.44, jj, zz), (150, 120, 90))
        iso.line((0.56, jj, zz), (0.74, jj, zz), (150, 120, 90))
    # перо в чернильнице
    x, y = iso.p(0.2, 0.26, 59)
    iso.dr.rectangle([x - 2, y - 4, x + 2, y], fill=C((40, 40, 60)), outline=C(O))
    iso.dr.line([(x, y - 4), (x + 5, y - 14)], fill=C(O), width=3)
    iso.dr.line([(x, y - 4), (x + 5, y - 14)], fill=C((236, 236, 236)), width=1)
    # колокольчик мадам Пинс
    bx, by = iso.p(0.84, 0.3, 59)
    iso.dr.ellipse([bx - 4, by - 4, bx + 4, by + 2], fill=C(GOLD_D), outline=C(O))
    iso.dr.pieslice([bx - 4, by - 8, bx + 4, by], 180, 360, fill=C(GOLD), outline=C(O))
    put(iso.im, bx - 2, by - 5, GOLD_L); put(iso.im, bx, by - 9, O)
    # табличка «ТИХО!» на передней кромке
    w = text_w('ТИХО!') + 4
    x0, y0 = iso.p(0.14, 0.78, 43)
    plate = Image.new('RGBA', (w, 9), (0, 0, 0, 0)); pd = ImageDraw.Draw(plate)
    pd.rectangle([0, 0, w - 1, 8], fill=C((240, 232, 210)), outline=C(O))
    text(plate, 'ТИХО!', 2, 2, (176, 24, 32))
    sp = shear(plate, 0.5)
    iso.im.alpha_composite(sp, (int(x0) + 1, int(y0) + 1))
    return iso.image()

def candles():
    im = Image.new('RGBA', (40, 70), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    # тени на полу — свечи висят в воздухе
    for (x, w) in ((9, 4), (20, 5), (31, 4)):
        dr.ellipse([x - w, 64, x + w, 67], fill=(20, 14, 30, 110))
    W1, W2, W3 = (246, 240, 222), (222, 212, 186), (180, 168, 140)
    for (x, top, h) in ((9, 30, 16), (20, 12, 22), (31, 24, 14)):
        dr.rectangle([x - 3, top, x + 2, top + h], fill=C(W2), outline=C(O))
        dr.rectangle([x - 2, top + 1, x - 1, top + h - 1], fill=C(W1))
        dr.line([(x + 1, top + 1), (x + 1, top + h - 1)], fill=C(W3))
        # оплывший воск
        for (dx, L) in ((-2, 3), (0, 5), (1, 2)):
            dr.line([(x + dx, top), (x + dx, top + L)], fill=C(W1))
        put(im, x - 3, top + 4, W1); put(im, x - 4, top + 4, O); put(im, x - 4, top + 3, O); put(im, x - 3, top + 5, O)
        put(im, x, top - 1, (60, 40, 30))
        for (dx, dy, c) in ((0, -2, FLAME), (-1, -3, FLAME), (0, -3, FLAME_C), (1, -3, FLAME), (0, -4, FLAME_C), (0, -5, FLAME), (-1, -4, FLAME), (1, -4, FLAME), (0, -6, FLAME)):
            put(im, x + dx, top + dy, c)
    for (x, top) in ((9, 30), (20, 12), (31, 24)):
        im = glow(im, x, top - 4, 8, FLAME, 70)
    # искорки — волшебство
    for (x, y) in ((4, 20), (36, 12), (14, 6), (27, 44)):
        put(im, x, y, GOLD_L)
    return im

def tomes():
    iso = Iso(1, 1, 40)
    LIL = [(176, 128, 206), (150, 100, 190), (196, 150, 220), (164, 112, 200)]
    books = [((0.32, 0.22, 0.8, 0.6), 0, 5, LIL[1]), ((0.36, 0.2, 0.76, 0.56), 5, 9, LIL[0]),
             ((0.3, 0.26, 0.74, 0.6), 9, 13, LIL[3]), ((0.38, 0.24, 0.74, 0.54), 13, 16, LIL[2])]
    for (i0, j0, i1, j1), z0, z1, col in books:
        iso.poly([(i0, j1, z0), (i1, j1, z0), (i1, j1, z1), (i0, j1, z1)], PARCH)
        iso.line((i0 + 0.04, j1, (z0 + z1) / 2.0), (i1 - 0.04, j1, (z0 + z1) / 2.0), PARCH_D)
        iso.poly([(i1, j0, z0), (i1, j1, z0), (i1, j1, z1), (i1, j0, z1)], shade(col, 0.8))
        iso.line((i1, j0 + 0.1, (z0 + z1) / 2.0), (i1, j1 - 0.1, (z0 + z1) / 2.0), GOLD)
        iso.poly([(i0, j0, z1), (i1, j0, z1), (i1, j1, z1), (i0, j1, z1)], shade(col, 1.1))
    # книга стоймя обложкой к нам: портрет Локонса
    i0, i1, j, z1 = 0.14, 0.62, 0.86, 30
    iso.box(i0, j - 0.1, 0, i1, j, z1, LIL[0], left=LIL[0], top=PARCH, right=shade(LIL[0], 0.7))
    cw = int(round((i1 - i0) * 27)) - 3
    cov = Image.new('RGBA', (cw, z1 - 3), (0, 0, 0, 0)); d = ImageDraw.Draw(cov)
    d.rectangle([0, 0, cw - 1, z1 - 4], outline=C(GOLD))
    d.rectangle([2, 2, cw - 3, 17], fill=C((120, 170, 210)), outline=C(GOLD_D))
    HAIR, HAIR_D, SKIN = (252, 214, 90), (214, 160, 50), (244, 200, 164)
    cx = cw // 2
    d.ellipse([cx - 4, 3, cx + 4, 11], fill=C(HAIR))            # кудри
    d.rectangle([cx - 3, 6, cx + 3, 12], fill=C(SKIN))            # лицо
    d.line([(cx - 4, 5), (cx - 4, 11)], fill=C(HAIR_D)); d.line([(cx + 4, 5), (cx + 4, 11)], fill=C(HAIR_D))
    d.line([(cx - 3, 5), (cx + 3, 5)], fill=C(HAIR)); put(cov, cx + 2, 4, (255, 245, 200))
    put(cov, cx - 2, 8, O); put(cov, cx + 1, 8, O)                  # глаза
    d.line([(cx - 2, 10), (cx + 1, 10)], fill=C((255, 255, 255)))   # улыбка
    d.rectangle([cx - 4, 13, cx + 4, 17], fill=C(LIL[2]))           # сиреневая мантия
    put(cov, cx - 1, 13, (255, 255, 255)); put(cov, cx, 13, (255, 255, 255))
    for yy in (20, 22):
        d.line([(3, yy), (cw - 4, yy)], fill=C(GOLD))                # название
    put(cov, cx + 5, 3, (255, 255, 255)); put(cov, cx + 5, 2, (255, 255, 255)); put(cov, cx + 6, 3, (255, 255, 255))
    x0, y0 = iso.p(i0, j, z1)
    iso.im.alpha_composite(shear(cov, 0.5), (int(x0) + 2, int(y0) + 2))
    return iso.image()

def ladder():
    iso = Iso(1, 1, 96)
    def rail(j, back=False):
        col = shade(WOOD, 0.8 if back else 1.0)
        a0, a1 = iso.p(0.78, j, 0), iso.p(0.34, j, 92)
        iso.dr.line([a0, a1], fill=C(O), width=5)
        iso.dr.line([a0, a1], fill=C(col), width=3)
        iso.dr.line([(a0[0] - 1, a0[1]), (a1[0] - 1, a1[1])], fill=C(shade(col, 1.25)), width=1)
    # задняя опора
    b0, b1 = iso.p(0.18, 0.5, 0), iso.p(0.32, 0.5, 86)
    iso.dr.line([b0, b1], fill=C(O), width=4); iso.dr.line([b0, b1], fill=C(shade(WOOD, 0.6)), width=2)
    rail(0.22, True)
    for t in range(6):
        f = (t + 0.5) / 6.0
        i = 0.78 + (0.34 - 0.78) * f; z = 92 * f
        p0, p1 = iso.p(i, 0.22, z), iso.p(i, 0.78, z)
        iso.dr.line([p0, p1], fill=C(O), width=4)
        iso.dr.line([p0, p1], fill=C(shade(WOOD, 1.15)), width=2)
    rail(0.78)
    # площадка наверху
    iso.box(0.24, 0.18, 88, 0.46, 0.82, 92, shade(WOOD, 1.05))
    # книга на ступеньке
    x, y = iso.p(0.56, 0.5, 46)
    iso.dr.rectangle([x - 5, y - 4, x + 4, y], fill=C(WINE), outline=C(O))
    iso.dr.line([(x - 4, y - 1), (x + 3, y - 1)], fill=C(PARCH))
    put(iso.im, x - 1, y - 3, GOLD)
    # колёсики
    for j in (0.22, 0.78):
        x, y = iso.p(0.8, j, 3)
        iso.dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=C((60, 60, 70)), outline=C(O))
        iso.im.putpixel((int(x), int(y)), C(BRONZE_L))
    return iso.image()

def globe():
    """Телескоп с Астрономической башни."""
    iso = Iso(1, 1, 84)
    hub = iso.p(0.5, 0.5, 36)
    feet = [iso.p(0.18, 0.62, 0), iso.p(0.62, 0.18, 0), iso.p(0.8, 0.8, 0)]
    for f in feet[:2]:
        iso.dr.line([hub, f], fill=C(O), width=4); iso.dr.line([hub, f], fill=C(WOOD), width=2)
    f = feet[2]; iso.dr.line([hub, f], fill=C(O), width=4); iso.dr.line([hub, f], fill=C(shade(WOOD, 1.15)), width=2)
    for f in feet:
        iso.dr.ellipse([f[0] - 2, f[1] - 1, f[0] + 2, f[1] + 1], fill=C(BRONZE_D), outline=C(O))
    hx, hy = hub
    iso.dr.rectangle([hx - 3, hy - 6, hx + 3, hy + 1], fill=C(BRONZE), outline=C(O))
    # труба: окуляр слева внизу, объектив справа вверху
    A = (hx - 20, hy - 2); B = (hx + 18, hy - 30)
    dx, dy = B[0] - A[0], B[1] - A[1]; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L; nx, ny = -uy, ux
    def P(t, s): return (A[0] + dx * t + nx * s, A[1] + dy * t + ny * s)
    def r(t): return 3.0 + 3.5 * t
    body = [P(t / 10.0, -r(t / 10.0)) for t in range(11)] + [P(t / 10.0, r(t / 10.0)) for t in range(10, -1, -1)]
    iso.dr.polygon(body, fill=C(BRONZE), outline=C(O))
    iso.dr.polygon([P(t / 10.0, r(t / 10.0) * 0.2) for t in range(11)] + [P(t / 10.0, r(t / 10.0) - 0.5) for t in range(10, -1, -1)], fill=C(BRONZE_D))
    iso.dr.line([P(t / 10.0, -r(t / 10.0) * 0.55) for t in range(1, 10)], fill=C(GOLD_L), width=1)
    for t in (0.18, 0.5, 0.82):
        iso.dr.line([P(t, -r(t) - 1), P(t, r(t) + 1)], fill=C(O), width=3)
        iso.dr.line([P(t, -r(t)), P(t, r(t))], fill=C(GOLD), width=1)
    # объектив
    ex, ey = P(1.0, 0)
    iso.dr.ellipse([ex - 4, ey - 7, ex + 4, ey + 7], fill=C(BRONZE_D), outline=C(O))
    iso.dr.ellipse([ex - 2, ey - 5, ex + 3, ey + 5], fill=C((60, 90, 160)))
    put(iso.im, ex, ey - 3, (220, 240, 255)); put(iso.im, ex + 1, ey - 2, (160, 200, 255))
    # окуляр
    ax, ay = P(-0.08, 0)
    iso.dr.line([P(0, 0), (ax, ay)], fill=C(O), width=5); iso.dr.line([P(0, 0), (ax, ay)], fill=C(BRONZE_D), width=3)
    # опора от треноги к трубе
    iso.dr.line([(hx, hy - 4), P(0.45, 0)], fill=C(O), width=4); iso.dr.line([(hx, hy - 4), P(0.45, 0)], fill=C(BRONZE), width=2)
    im = iso.image()
    for (x, y) in ((ex + 8, ey - 6), (ex + 2, ey - 14), (ex + 12, ey + 4)):
        put(im, x, y, GOLD_L)
        for (a, b) in ((1, 0), (-1, 0), (0, 1), (0, -1)): put(im, x + a, y + b, (200, 210, 255), 160)
    return im

def floatbooks():
    """Распределяющая шляпа на полке (настенная, высоко): полка по стене, шляпа прямо."""
    w = 34
    sf = Image.new('RGBA', (w, 10), (0, 0, 0, 0)); d = ImageDraw.Draw(sf)
    d.rectangle([0, 0, w - 1, 3], fill=C(WOOD), outline=C(O))
    d.line([(1, 1), (w - 2, 1)], fill=C(shade(WOOD, 1.25)))
    for x in (4, w - 8):
        d.polygon([(x, 4), (x + 4, 4), (x + 4, 9)], fill=C(WALNUT), outline=C(O))
    shelf = shear_wall(sf, 2, WOOD)
    HAT, HAT_D, HAT_DD, HAT_L = (128, 94, 60), (94, 68, 44), (60, 42, 28), (162, 124, 82)
    f = Image.new('RGBA', (34, 38), (0, 0, 0, 0)); d = ImageDraw.Draw(f)
    d.ellipse([1, 29, 32, 37], fill=C(HAT_D), outline=C(O))
    d.arc([2, 29, 31, 36], 190, 350, fill=C(HAT_L))
    cone = [(7, 33), (9, 24), (11, 16), (13, 10), (16, 5), (20, 2), (25, 2), (29, 5), (31, 9), (29, 10), (26, 7), (23, 7), (21, 10), (21, 16), (23, 23), (26, 29), (26, 33)]
    d.polygon(cone, fill=C(HAT), outline=C(O))
    d.polygon([(19, 33), (20, 23), (21, 16), (23, 23), (26, 29), (26, 33)], fill=C(HAT_D))
    d.line([(10, 24), (12, 15), (15, 8), (19, 4)], fill=C(HAT_L))
    # заплаты со стежками
    d.rectangle([9, 27, 13, 31], fill=C((100, 108, 72)), outline=C(HAT_DD))
    for (x, y) in ((10, 26), (12, 26), (14, 28), (8, 29)): put(f, x, y, PARCH)
    d.polygon([(22, 3), (26, 3), (26, 6), (23, 6)], fill=C((156, 104, 84)))
    put(f, 24, 2, PARCH); put(f, 27, 4, PARCH)
    # складки-глаза (нахмуренные)
    d.line([(11, 15), (15, 17)], fill=C(O)); d.line([(12, 17), (14, 18)], fill=C(HAT_DD))
    d.line([(17, 17), (21, 15)], fill=C(O)); d.line([(18, 18), (20, 17)], fill=C(HAT_DD))
    # прореха-рот, приоткрыт
    mouth = [(10, 22), (12, 21), (15, 23), (18, 21), (21, 22), (19, 25), (16, 26), (12, 25)]
    d.polygon(mouth, fill=C((24, 14, 12)), outline=C(O))
    d.line([(11, 23), (19, 23)], fill=C((70, 30, 26)))
    out = Image.new('RGBA', (shelf.width, shelf.height + 34), (0, 0, 0, 0))
    out.alpha_composite(shelf, (0, 34))
    cx = 2 + w // 2
    top_y = 34 + 1 + (w - w // 2) // 2
    out.alpha_composite(f, (cx - 17, top_y - 32))
    return out

def chained():
    """Тайны наитемнейшего искусства: чёрный фолиант на цепи, зелёный дымок."""
    iso = Iso(1, 1, 92)
    DS, DS_L = (50, 50, 62), (84, 84, 100)
    iso.box(0.18, 0.18, 0, 0.82, 0.82, 6, shade(DS, 0.9))
    iso.box(0.28, 0.28, 6, 0.72, 0.72, 38, DS)
    for t in range(4):
        z = 12 + t * 7
        iso.line((0.3, 0.72, z), (0.7, 0.72, z), shade(DS, 0.7))
    iso.line((0.45, 0.72, 30), (0.5, 0.72, 24), O); iso.line((0.5, 0.72, 24), (0.48, 0.72, 18), O)
    iso.box(0.2, 0.2, 38, 0.8, 0.8, 44, DS_L)
    BK, BK_L = (26, 24, 30), (52, 48, 60)
    TOX, TOX_L = (70, 220, 110), (170, 255, 180)
    i0, j0, i1, j1 = 0.24, 0.28, 0.76, 0.74
    iso.poly([(i0, j1, 44), (i1, j1, 44), (i1, j1, 54), (i0, j1, 54)], (190, 176, 140))
    for z in (46, 48, 50, 52): iso.line((i0 + 0.05, j1, z), (i1 - 0.03, j1, z), (140, 126, 96))
    iso.poly([(i1, j0, 44), (i1, j1, 44), (i1, j1, 54), (i1, j0, 54)], BK)
    iso.poly([(i0, j0, 54), (i1, j0, 54), (i1, j1, 54), (i0, j1, 54)], BK_L)
    iso.poly([(i0 + 0.05, j0 + 0.05, 54), (i1 - 0.05, j0 + 0.05, 54), (i1 - 0.05, j1 - 0.05, 54), (i0 + 0.05, j1 - 0.05, 54)], BK, (120, 124, 140))
    for (ci, cj) in ((i0, j0), (i1, j0), (i0, j1), (i1, j1)):
        x, y = iso.p(ci, cj, 54)
        iso.dr.polygon([(x - 3, y), (x, y - 2), (x + 3, y), (x, y + 2)], fill=C((150, 154, 170)), outline=C(O))
    # череп на обложке
    x, y = iso.p(0.5, 0.51, 54)
    sk = sprite("""
.www.
wwwww
wkwkw
.www.
.w.w.
""", {'w': (230, 230, 220), 'k': TOX})
    iso.im.alpha_composite(sk, (int(x) - 2, int(y) - 3))
    # застёжка и цепь к кольцу
    x, y = iso.p(0.5, j1, 49); iso.dr.rectangle([x - 2, y - 4, x + 2, y + 2], fill=C((150, 154, 170)), outline=C(O))
    rx, ry = iso.p(0.55, 0.72, 24)
    iso.dr.ellipse([rx - 2, ry - 2, rx + 2, ry + 2], outline=C((150, 154, 170)), width=1)
    chain(iso.im, (x, y + 2), (rx - 6, ry - 2), 3)
    chain(iso.im, (rx - 6, ry - 2), (rx, ry), 1)
    im = iso.image()
    sx, sy = iso.p(0.5, 0.5, 64)
    im = glow(im, sx, sy, 18, TOX, 80)
    # зелёный дымок
    d2 = ImageDraw.Draw(im)
    for k, (dx, dy, r) in enumerate(((-3, -2, 3), (2, -8, 3), (-2, -15, 2), (3, -21, 2), (0, -27, 1))):
        d2.ellipse([sx + dx - r, sy + dy - r, sx + dx + r, sy + dy + r], fill=C(TOX, 120 - k * 18), outline=C(TOX_L, 150 - k * 20))
    return im

# ======================================================================= ТЕПЛИЦЫ
def frond(dr, x0, y0, x1, y1, bend, cols, leaf=5):
    n = 14
    prev = None
    pts = []
    for t in range(n + 1):
        f = t / float(n)
        x = x0 + (x1 - x0) * f
        y = y0 + (y1 - y0) * f - math.sin(f * 3.14) * bend
        pts.append((x, y))
    for t in range(1, n + 1):
        x, y = pts[t]; px_, py_ = pts[t - 1]
        dx, dy = x - px_, y - py_; L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        ln = leaf * (1 - t / float(n + 2))
        c = cols[t % len(cols)]
        dr.line([(x, y), (x + nx * ln + dx * 0.3, y + ny * ln + dy * 0.3 + 1)], fill=C(c), width=2)
        dr.line([(x, y), (x - nx * ln + dx * 0.3, y - ny * ln + dy * 0.3 + 1)], fill=C(c), width=2)
    dr.line(pts, fill=C(GREEN_D), width=1)

BULB, BULB_D, BULB_L = (150, 92, 76), (100, 58, 48), (196, 136, 104)
def bulb_sprite():
    return outline(sprite("""
....lg..
...gG...
...bb...
..bhbB..
.bhbbbB.
.bhbbbB.
.bbbbBB.
..BBBB..
..r..r..
""", {'b': BULB, 'B': BULB_D, 'h': BULB_L, 'g': GREEN, 'G': GREEN_D, 'l': GREEN_L, 'r': (200, 180, 150)}))

def fern():
    """Прыгающие луковицы в кадке."""
    iso = Iso(1, 1, 70)
    x, y = cyl(iso, 0.5, 0.5, 0, 17, 12, WOOD)
    for z in (3, 13):
        _, yy = iso.p(0.5, 0.5, z)
        iso.dr.arc([x - 12, yy - 6, x + 12, yy + 6], 0, 180, fill=C(O), width=1)
        iso.dr.arc([x - 12, yy - 5, x + 12, yy + 7], 10, 170, fill=C(BRONZE_L), width=1)
    iso.dr.ellipse([x - 10, y - 4, x + 10, y + 4], fill=C((70, 48, 34)), outline=C(O))
    b = bulb_sprite()
    im = iso.image()
    # сидят в земле
    for (dx, dy) in ((-8, -6), (0, -5), (5, -8)):
        im.alpha_composite(b, (int(x + dx - 5), int(y + dy - 3)))
    # прыгают
    d = ImageDraw.Draw(im)
    for (dx, dy, ax) in ((-13, -20, 1), (10, -28, -1), (-1, -38, 1)):
        bx, by = int(x + dx), int(y + dy)
        im.alpha_composite(b, (bx - 5, by - 6))
        # дуга прыжка
        d.arc([bx - 9 + ax * 6, by + 2, bx + 9 + ax * 6, by + 18], 200 if ax > 0 else 250, 290 if ax > 0 else 340, fill=(240, 240, 255, 170))
        put(im, bx - 4, by + 6, (240, 240, 255), 120); put(im, bx + 4, by + 6, (240, 240, 255), 120)
    return im

def mandrake_sprite(arms=True):
    S, Sd, Sl = (176, 160, 112), (128, 112, 74), (206, 192, 146)
    return outline(sprite("""
...l.G.l....
..lgGgGgl...
...gGlGg....
....GgG.....
...ssssS....
s.sSkskSS.s.
sssssssssss.
.sssmmmsSs..
...smpmsS...
...ssmssS...
...sssssS...
....sSsS....
""", {'s': S, 'S': Sd, 'k': O, 'm': (40, 16, 20), 'p': (210, 96, 110), 'g': (78, 150, 70), 'G': (46, 98, 52), 'l': (130, 190, 90)}))

def seedbox():
    """Ящик с мандрагорами: листья в земле, одна вытащена и орёт, рядом наушники."""
    iso = Iso(2, 1, 50)
    rnd = random.Random(4)
    iso.box(0.06, 0.18, 0, 1.94, 0.86, 14, WOOD)
    for z in (5, 10):
        iso.line((0.06, 0.86, z), (1.94, 0.86, z), shade(WOOD, 0.65))
        iso.line((1.94, 0.18, z), (1.94, 0.86, z), shade(WOOD, 0.45))
    for i in (0.1, 0.95, 1.9):
        iso.line((i, 0.86, 1), (i, 0.86, 13), shade(WOOD, 0.6))
    iso.poly([(0.14, 0.26, 14), (1.86, 0.26, 14), (1.86, 0.78, 14), (0.14, 0.78, 14)], (74, 52, 36))
    for _ in range(40):
        put(iso.im, *iso.p(rnd.uniform(0.2, 1.8), rnd.uniform(0.3, 0.75), 14), (98, 70, 48))
    LG, LD, LL, LP = (78, 150, 70), (46, 98, 52), (130, 190, 90), (120, 70, 120)
    def tuft(x, y):
        for (dx, h, c) in ((-3, 5, LD), (-1, 8, LG), (1, 7, LL), (3, 5, LD), (0, 9, LG)):
            iso.dr.line([(x, y), (x + dx, y - h)], fill=C(c), width=2)
        put(iso.im, x, y - 3, LP); put(iso.im, x - 1, y - 6, LP)
    spots = []
    for j in (0.4, 0.64):
        i = 0.3
        while i < 1.8:
            if not (1.05 < i < 1.45 and j < 0.6): spots.append((i, j))
            i += 0.26
    for (i, j) in sorted(spots, key=lambda t: t[0] + t[1]):
        x, y = iso.p(i, j, 14); tuft(x, y)
    im = iso.image()
    # вытащенная мандрагора — орёт
    mx, my = iso.p(1.25, 0.45, 14)
    m = mandrake_sprite()
    im.alpha_composite(m, (int(mx) - 7, int(my) - 20))
    d = ImageDraw.Draw(im)
    for r in (8, 12):
        d.arc([mx - r - 1, my - 14 - r, mx + r - 1, my - 14 + r], 300, 350, fill=(255, 255, 255, 200))
        d.arc([mx - r - 1, my - 14 - r, mx + r - 1, my - 14 + r], 190, 240, fill=(255, 255, 255, 200))
    # наушники из розового меха на краю ящика
    ex, ey = iso.p(0.3, 0.86, 14)
    PK, PKL = (236, 140, 186), (255, 200, 224)
    d.arc([ex - 1, ey - 12, ex + 13, ey + 2], 180, 360, fill=C(O), width=3)
    d.arc([ex, ey - 11, ex + 12, ey + 1], 180, 360, fill=C((150, 150, 160)), width=1)
    for cx_ in (ex, ex + 12):
        d.ellipse([cx_ - 4, ey - 6, cx_ + 4, ey + 2], fill=C(PK), outline=C(O))
        d.ellipse([cx_ - 3, ey - 5, cx_, ey - 2], fill=C(PKL))
    return im

def wateringcan():
    pal = {'b': BRONZE, 'B': BRONZE_D, 'h': BRONZE_L, 'H': (250, 214, 150), 'd': (80, 50, 28),
           'p': (150, 150, 140), 'P': (110, 110, 104), 'k': (40, 36, 30), 'x': (70, 42, 24)}
    s = sprite("""
......hhhhh..........
.....h.....B.........
....h.......B........
...hbbbbbbbbBB.......
...hHbbbbbbbbB.....dd
..hhHbbxbbbbbBB..hBd.
..hbbbbxxbbbbBB.hbB..
..hbbbbbxbbbbBBhbB...
..hbppppbbbbbBbbB....
..hbpkPkbbbbbBbB.....
..hbpPPpbbxbbBB......
..hbppppbbbxbBB......
..hBBBBBBBBBBBB......
...BBBBBBBBBBB.......
""", pal)
    return outline(s)

def glowshrooms():
    """Бубонтюберы в горшке: чёрные толстые ростки с жёлто-зелёными гнойными пузырями."""
    pal = {'k': (40, 36, 44), 'K': (22, 20, 26), 'h': (78, 72, 88), 'y': (200, 230, 80), 'Y': (250, 255, 170),
           'c': (184, 96, 64), 'C': (132, 64, 44), 'H': (220, 140, 100), 'e': (70, 50, 36)}
    s = sprite("""
.....hkk.............
....hkkyk....hkk.....
....kyYkk...hkkyk....
....kkkkK...kyYkK....
.hk.kkkyK...kkkkK....
hkyk.kyYK.hkkkkyK....
kkkK.kkkK.kyYkkkK....
kyYK.kkkK.kkkkkkK....
kkkK.kkkK.kkkkyKK....
.kkK.kkkKkkyYkkK.....
HcccccccccccccccC....
HHeeeeeeeeeeeeeCC....
.HccccccccccccccC....
.HccccccccccccccC....
..HcccccccccccC......
..HcccccccccccC......
...CCCCCCCCCCC.......
""", pal)
    s = outline(s)
    im = Image.new('RGBA', (s.width + 8, s.height + 4), (0, 0, 0, 0)); im.alpha_composite(s, (4, 4))
    for (x, y) in ((11, 7), (23, 9), (8, 12)):
        im = glow(im, x, y, 4, (220, 255, 120), 60)
    return im

def mossrug():
    """Ковёр из Запретного леса: мох, папоротник по краю, следы копыт кентавра."""
    iso = Iso(3, 2, 4)
    rnd = random.Random(12)
    MOSS, MOSS_D, MOSS_L = (66, 116, 60), (44, 84, 46), (102, 152, 78)
    iso.box(0, 0, 0, 3, 2, 2, MOSS, top=MOSS)
    for _ in range(260):
        i, j = rnd.uniform(0.05, 2.95), rnd.uniform(0.05, 1.95)
        x, y = iso.p(i, j, 2)
        iso.dr.rectangle([x, y, x + 1, y], fill=C(rnd.choice([MOSS_D, MOSS_D, MOSS_L, (80, 132, 64)])))
    # следы копыт кентавра — цепочка по диагонали
    HOOF, HOOF_L = (52, 38, 28), (84, 64, 44)
    for k in range(7):
        f = (k + 0.5) / 7.0
        i, j = 0.3 + f * 2.4, 1.6 - f * 1.2 + (0.18 if k % 2 else -0.18)
        x, y = iso.p(i, j, 2)
        x, y = int(x), int(y)
        for (dx, dy) in ((-2, 0), (-2, 1), (-1, 2), (0, 2), (1, 2), (2, 1), (2, 0), (-1, -1), (1, -1)):
            put(iso.im, x + dx, y + dy, HOOF)
        put(iso.im, x, y, HOOF_L); put(iso.im, x, y + 1, HOOF_L)
    # опавшие листья и грибы
    for _ in range(18):
        x, y = iso.p(rnd.uniform(0.2, 2.8), rnd.uniform(0.2, 1.8), 2)
        c = rnd.choice([(196, 120, 40), (220, 170, 60), (160, 70, 40)])
        put(iso.im, x, y, c); put(iso.im, x + 1, y, c); put(iso.im, x + 1, y - 1, shade(c, 0.7))
    for _ in range(5):
        x, y = iso.p(rnd.uniform(0.3, 2.7), rnd.uniform(0.3, 1.7), 2)
        iso.dr.rectangle([x - 1, y - 4, x + 1, y - 3], fill=C((200, 40, 40)), outline=C(O))
        put(iso.im, x, y - 2, (240, 230, 210)); put(iso.im, x, y - 1, (240, 230, 210)); put(iso.im, x, y - 4, (255, 255, 255))
    # папоротник по краю (на передних кромках)
    L, dr = layer(iso)
    for (i, j, dx, dy) in ((0.15, 1.9, -14, -6), (0.6, 1.95, -8, -10), (2.9, 0.15, 14, -6), (2.95, 0.7, 12, -10), (1.5, 1.98, -6, -10), (2.95, 1.3, 10, -8)):
        x, y = iso.p(i, j, 2)
        frond(dr, x, y, x + dx, y + dy, 3, [GREEN, GREEN_L], 4)
    outline_in(L)
    iso.im.alpha_composite(L)
    for t in range(120):
        f = t / 120.0
        for (i, j) in ((f * 3, 0.04), (f * 3, 1.96), (0.04, f * 2), (2.96, f * 2)):
            if rnd.random() < 0.6: put(iso.im, *iso.p(i, j, 2), MOSS_D)
    return iso.image()

def terrarium():
    """Ящик Хагрида с соплохвостами: бледные панцирные твари, из хвоста бьют искры."""
    iso = Iso(1, 1, 70)
    PL = (150, 104, 62)
    iso.box(0.12, 0.12, 0, 0.88, 0.88, 26, PL)
    for z in (8, 17):
        iso.line((0.12, 0.88, z), (0.88, 0.88, z), shade(PL, 0.6))
        iso.line((0.88, 0.12, z), (0.88, 0.88, z), shade(PL, 0.45))
    # крест-накрест на передних гранях
    iso.line((0.14, 0.88, 2), (0.86, 0.88, 24), shade(PL, 0.75)); iso.line((0.88, 0.14, 2), (0.88, 0.86, 24), shade(PL, 0.55))
    for (i, j) in ((0.14, 0.88), (0.86, 0.88), (0.88, 0.14)):
        iso.line((i, j, 1), (i, j, 25), shade(PL, 0.5))
    # открытый верх: тёмное нутро
    iso.poly([(0.18, 0.18, 26), (0.82, 0.18, 26), (0.82, 0.82, 26), (0.18, 0.82, 26)], (40, 30, 22))
    # солома
    for k in range(14):
        x, y = iso.p(0.2 + (k * 0.37) % 0.6, 0.2 + (k * 0.53) % 0.6, 26)
        iso.dr.line([(x, y), (x + 3, y - 1)], fill=C((214, 186, 100)))
    # надпись мелом «ХАГРИД»? — просто клеймо: лапа
    fx, fy = iso.p(0.5, 0.88, 13)
    for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1), (-2, -2), (0, -3), (2, -3), (3, -1)):
        put(iso.im, fx + dx, fy + dy + (dx // 2), (70, 44, 26))
    SK, SKD, SKL = (214, 186, 178), (160, 130, 128), (240, 222, 214)
    skrewt = outline(sprite("""
.l..l...l.........
..l.l..l......oo..
.ssSssSssSs..oOo..
sLsSLsSLsSsSsSo...
ssSssSssSssSsS....
.sSssSssSssSs.....
l.l.l..l.l..l.....
.l...l....l.......
""", {'s': SK, 'S': SKD, 'L': SKL, 'l': SKD, 'o': (230, 120, 60), 'O': (255, 200, 90)}))
    im = iso.image()
    x0, y0 = iso.p(0.5, 0.5, 26)
    im.alpha_composite(flip(skrewt), (int(x0) - 19, int(y0) - 13))
    im.alpha_composite(skrewt, (int(x0) - 6, int(y0) - 8))
    # искры из хвоста
    tx, ty = int(x0) + 9, int(y0) - 7
    im = glow(im, tx + 2, ty - 6, 12, (255, 160, 60), 110)
    d = ImageDraw.Draw(im)
    for (dx, dy, c) in ((3, -4, FLAME_C), (5, -9, GOLD), (8, -6, (255, 140, 50)), (2, -13, (255, 140, 50)), (9, -14, GOLD), (6, -18, FLAME_C), (12, -10, (255, 110, 40))):
        put(im, tx + dx, ty + dy, c)
        put(im, tx + dx + 1, ty + dy, c, 160)
    d.line([(tx, ty), (tx + 4, ty - 6)], fill=C(FLAME_C)); d.line([(tx, ty), (tx + 7, ty - 3)], fill=C(GOLD))
    # дымок
    for (dx, dy, r, a) in ((10, -22, 3, 110), (14, -28, 2, 80)):
        d.ellipse([tx + dx - r, ty + dy - r, tx + dx + r, ty + dy + r], fill=(120, 116, 120, a))
    return im

def rootpot():
    """Горшок с мандрагорой: корень-младенец по пояс из земли, орёт."""
    pal = {'c': (184, 96, 64), 'C': (132, 64, 44), 'h': (220, 140, 100), 'e': (70, 50, 36),
           's': (176, 160, 112), 'S': (128, 112, 74), 'L': (206, 192, 146), 'k': O, 'm': (40, 16, 20), 'p': (210, 96, 110),
           'g': (78, 150, 70), 'G': (46, 98, 52), 'l': (130, 190, 90), 'v': (120, 70, 120)}
    s = sprite("""
....l..G..l.......
...lgl.Gg.lgl.....
....lgGgvGgl......
.....GgvgG........
......GgG.........
.....LsssSS.......
s...LsksksSS...s..
sS..sssssssS..sS..
.sS.sssmmmsS.sS...
..sSsssmpmssSS....
...ssssmmmssS.....
....sssssssSS.....
....LsssssssS.....
.hcccccccccccC....
.hheeeeeeeeeeCC...
..hcccccccccccC...
..hcccccccccccC...
..hcccccccccccC...
...hccccccccC.....
...hcccccccC......
....CCCCCCCC......
""", pal)
    s = outline(s)
    im = Image.new('RGBA', (s.width + 12, s.height + 4), (0, 0, 0, 0)); im.alpha_composite(s, (6, 4))
    d = ImageDraw.Draw(im)
    cx, cy = 6 + 1 + 9, 4 + 1 + 10
    for r in (9, 13):
        d.arc([cx - r, cy - r, cx + r, cy + r], 300, 345, fill=(255, 255, 255, 210))
        d.arc([cx - r, cy - r, cx + r, cy + r], 195, 240, fill=(255, 255, 255, 210))
    return im

def moontree():
    """Гремучая ива (саженец): кривой ствол, ветки-кулаки размахивают, у корней лаз, сбитые листья."""
    iso = Iso(2, 2, 130)
    rnd = random.Random(21)
    cx, cy = iso.p(1, 1, 0); cx, cy = int(cx), int(cy)
    BK, BK_D, BK_L = (104, 76, 54), (70, 50, 36), (140, 106, 76)
    LV, LV_D, LV_L = (92, 140, 64), (58, 100, 48), (140, 186, 90)
    # земля и сбитые листья
    iso.dr.ellipse([cx - 40, cy - 14, cx + 40, cy + 14], fill=C((86, 70, 48)), outline=C(O))
    iso.dr.ellipse([cx - 36, cy - 12, cx + 30, cy + 9], fill=C((100, 82, 56)))
    for _ in range(40):
        a = rnd.random() * 6.28; r = rnd.random() ** 0.5
        x, y = cx + math.cos(a) * r * 36, cy + math.sin(a) * r * 12
        c = rnd.choice([LV, LV_D, LV_L, (170, 150, 60)])
        put(iso.im, x, y, c); put(iso.im, x + 1, y, c)
    L, dr = layer(iso)
    # задние ветки с листвой-плетями
    def branch(pts, w=5, fist=True):
        dr.line(pts, fill=C(O), width=w + 2, joint='curve')
        dr.line(pts, fill=C(BK), width=w, joint='curve')
        dr.line([(x - 1, y - 1) for (x, y) in pts], fill=C(BK_L), width=1)
        if fist:
            x, y = pts[-1]
            dr.ellipse([x - 5, y - 4, x + 5, y + 5], fill=C(BK), outline=C(O))
            dr.ellipse([x - 3, y - 3, x + 1, y + 1], fill=C(BK_L))
            for k in (-2, 0, 2):  # костяшки
                put(L, x + k + 1, y + 3, O)
            put(L, x + 3, y - 1, BK_D)
    def strands(pts, n, ln):
        for k in range(n):
            t = (k + 0.5) / n
            seg = min(len(pts) - 2, int(t * (len(pts) - 1)))
            f = t * (len(pts) - 1) - seg
            x = pts[seg][0] + (pts[seg + 1][0] - pts[seg][0]) * f
            y = pts[seg][1] + (pts[seg + 1][1] - pts[seg][1]) * f
            h = ln * (0.6 + 0.4 * ((k * 7) % 5) / 4.0)
            sway = 3 if k % 2 else -2
            dr.line([(x, y), (x + sway * 0.5, y + h * 0.5), (x + sway, y + h)], fill=C(LV_D), width=2)
            for q in range(2, int(h), 3):
                put(L, x + sway * q / h + (1 if q % 2 else -1), y + q, LV_L if q % 6 == 2 else LV)
    B = [
        [(cx - 4, cy - 50), (cx - 20, cy - 66), (cx - 38, cy - 66), (cx - 46, cy - 58)],
        [(cx + 4, cy - 58), (cx + 16, cy - 82), (cx + 32, cy - 88), (cx + 44, cy - 80)],
        [(cx, cy - 60), (cx - 6, cy - 86), (cx - 2, cy - 104), (cx + 8, cy - 112)],
        [(cx + 4, cy - 42), (cx + 24, cy - 52), (cx + 40, cy - 48), (cx + 48, cy - 38)],
        [(cx - 6, cy - 38), (cx - 26, cy - 42), (cx - 40, cy - 34)],
    ]
    # листва-шапка позади
    for _ in range(70):
        a = rnd.random() * 6.28; rr = rnd.random() ** 0.6
        x, y = cx + 2 + math.cos(a) * rr * 40, cy - 80 + math.sin(a) * rr * 22
        r = rnd.randint(3, 6)
        dr.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=C(rnd.choice([LV_D, LV_D, LV, (40, 76, 40)])))
    lp = L.load()
    for _ in range(160):
        x, y = rnd.randint(cx - 46, cx + 50), rnd.randint(cy - 112, cy - 46)
        if 0 <= x < L.width and 0 <= y < L.height and lp[x, y][3]:
            lp[x, y] = C(rnd.choice([LV_L, LV, LV_D, (40, 76, 40)]))
    # ствол: толстый, кривой, с дуплом-лазом у корней
    trunk = [(cx - 16, cy + 3), (cx - 9, cy - 6), (cx - 8, cy - 26), (cx - 12, cy - 44), (cx - 6, cy - 56), (cx + 2, cy - 62),
             (cx + 8, cy - 54), (cx + 6, cy - 40), (cx + 9, cy - 20), (cx + 8, cy - 6), (cx + 17, cy + 3), (cx + 4, cy + 1), (cx - 4, cy + 4)]
    dr.polygon(trunk, fill=C(BK), outline=C(O))
    dr.polygon([(cx + 1, cy - 58), (cx + 8, cy - 54), (cx + 6, cy - 40), (cx + 9, cy - 20), (cx + 8, cy - 6), (cx + 17, cy + 3), (cx + 4, cy + 1), (cx + 2, cy - 20), (cx + 1, cy - 40)], fill=C(BK_D))
    for (y0, y1, x0) in ((-12, -22, -5), (-28, -36, -7), (-44, -50, -6), (-20, -30, 4)):
        dr.line([(cx + x0, cy + y0), (cx + x0 + 2, cy + y1)], fill=C(BK_L if x0 < 0 else BK))
    dr.ellipse([cx - 9, cy - 30, cx - 3, cy - 24], fill=C(BK_D), outline=C(O))  # сучок
    dr.ellipse([cx - 6, cy - 9, cx + 4, cy + 2], fill=C((24, 16, 12)), outline=C(O))  # лаз
    for k, pts in enumerate(B):
        branch(pts, 5 if k < 4 else 4)
        strands(pts, 9, 22 + (k % 3) * 5)
    outline_in(L)
    iso.im.alpha_composite(L)
    im = iso.image()
    # размах веток: дуги-«вжух»
    d = ImageDraw.Draw(im)
    for (x, y, r, a0, a1) in ((cx + 44, cy - 80, 14, 200, 280), (cx - 46, cy - 58, 12, 280, 350), (cx + 48, cy - 38, 10, 230, 300)):
        d.arc([x - r, y - r, x + r, y + r], a0, a1, fill=(255, 255, 255, 200), width=2)
        d.arc([x - r - 4, y - r - 4, x + r + 4, y + r + 4], a0 + 10, a1 - 10, fill=(255, 255, 255, 120), width=1)
    return im

# ======================================================================= ЗАЛЫ
def armor():
    iso = Iso(1, 1, 92)
    iso.box(0.24, 0.24, 0, 0.76, 0.76, 6, shade(STONE, 0.9))
    x, y = iso.p(0.5, 0.5, 6)
    x = int(x); y = int(y)
    S1, S2, S3, S4 = (200, 206, 224), STONE_L, STONE, (50, 52, 72)
    dr = iso.dr
    # алебарда — древко позади руки
    px0 = x + 11
    dr.rectangle([px0 - 1, y - 82, px0 + 1, y - 1], fill=C((120, 78, 44)), outline=C(O))
    dr.polygon([(px0 + 1, y - 78), (px0 + 9, y - 82), (px0 + 10, y - 72), (px0 + 1, y - 70)], fill=C(S2), outline=C(O))
    dr.line([(px0 + 3, y - 78), (px0 + 8, y - 80)], fill=C(S1))
    dr.polygon([(px0 - 1, y - 76), (px0 - 6, y - 74), (px0 - 1, y - 72)], fill=C(S3), outline=C(O))
    dr.polygon([(px0 - 1, y - 82), (px0, y - 91), (px0 + 1, y - 82)], fill=C(S1), outline=C(O))
    # ноги
    for sx in (-6, 1):
        dr.rectangle([x + sx, y - 30, x + sx + 5, y - 2], fill=C(S2), outline=C(O))
        dr.rectangle([x + sx + 3, y - 30, x + sx + 5, y - 2], fill=C(S3))
        dr.rectangle([x + sx - 1, y - 18, x + sx + 6, y - 14], fill=C(S1), outline=C(O))
        dr.rectangle([x + sx - 1, y - 3, x + sx + 7, y], fill=C(S3), outline=C(O))
    # юбка из пластин
    dr.polygon([(x - 9, y - 40), (x + 9, y - 40), (x + 11, y - 28), (x - 11, y - 28)], fill=C(S2), outline=C(O))
    dr.line([(x - 10, y - 34), (x + 10, y - 34)], fill=C(S4))
    dr.polygon([(x + 2, y - 40), (x + 9, y - 40), (x + 11, y - 28), (x + 3, y - 28)], fill=C(S3))
    dr.line([(x - 10, y - 34), (x + 10, y - 34)], fill=C(O))
    # кираса
    dr.polygon([(x - 10, y - 62), (x + 10, y - 62), (x + 9, y - 46), (x + 6, y - 40), (x - 6, y - 40), (x - 9, y - 46)], fill=C(S2), outline=C(O))
    dr.polygon([(x + 1, y - 62), (x + 10, y - 62), (x + 9, y - 46), (x + 6, y - 40), (x + 1, y - 40)], fill=C(S3))
    dr.line([(x, y - 60), (x, y - 42)], fill=C(S1))
    dr.line([(x - 7, y - 58), (x - 7, y - 50)], fill=C(S1))
    dr.rectangle([x - 9, y - 42, x + 9, y - 40], fill=C(BRONZE), outline=C(O))
    # руки
    dr.rectangle([x - 15, y - 60, x - 11, y - 40], fill=C(S2), outline=C(O))
    dr.rectangle([x + 11, y - 60, x + 15, y - 50], fill=C(S3), outline=C(O))
    dr.rectangle([x + 9, y - 52, x + 14, y - 46], fill=C(S3), outline=C(O))
    # наплечники
    dr.ellipse([x - 18, y - 66, x - 6, y - 56], fill=C(S1), outline=C(O))
    dr.ellipse([x + 6, y - 66, x + 18, y - 56], fill=C(S2), outline=C(O))
    dr.arc([x - 18, y - 66, x - 6, y - 56], 200, 300, fill=C((236, 240, 250)))
    # кисть на древке
    dr.rectangle([px0 - 3, y - 50, px0 + 2, y - 44], fill=C(S3), outline=C(O))
    dr.rectangle([x - 16, y - 41, x - 11, y - 36], fill=C(S3), outline=C(O))
    # шлем
    dr.rectangle([x - 2, y - 66, x + 2, y - 62], fill=C(S3), outline=C(O))
    dr.polygon([(x - 7, y - 66), (x - 7, y - 77), (x - 4, y - 81), (x + 4, y - 81), (x + 7, y - 77), (x + 7, y - 66)], fill=C(S2), outline=C(O))
    dr.polygon([(x + 1, y - 81), (x + 4, y - 81), (x + 7, y - 77), (x + 7, y - 66), (x + 1, y - 66)], fill=C(S3))
    dr.rectangle([x - 6, y - 75, x + 6, y - 73], fill=C((16, 16, 24)))
    dr.line([(x, y - 72), (x, y - 67)], fill=C(S4))
    dr.line([(x - 5, y - 79), (x - 2, y - 80)], fill=C(S1))
    # алый плюмаж
    dr.polygon([(x - 2, y - 81), (x + 2, y - 81), (x + 4, y - 88), (x - 1, y - 92), (x - 6, y - 90), (x - 4, y - 85)], fill=C((196, 30, 40)), outline=C(O))
    dr.line([(x - 4, y - 89), (x, y - 90), (x + 2, y - 87)], fill=C((240, 90, 90)))
    return iso.image()

def portrait():
    """Портрет Полной Дамы: золотая рама, полная дама в розовом шёлке."""
    w, h = 30, 38
    f = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(f)
    d.rectangle([0, 0, w - 1, h - 1], fill=C(GOLD_D), outline=C(O))
    d.rectangle([1, 1, w - 3, h - 3], fill=C(GOLD))
    d.line([(1, 1), (w - 3, 1)], fill=C(GOLD_L)); d.line([(1, 1), (1, h - 3)], fill=C(GOLD_L))
    d.rectangle([4, 4, w - 5, h - 5], fill=C((70, 92, 78)), outline=C(GOLD_D))
    d.rectangle([5, 5, w - 6, 14], fill=C((96, 122, 120)))       # небо-пейзаж
    d.rectangle([5, 22, w - 6, h - 6], fill=C((58, 80, 56)))
    PK, PK_D, PK_L = (236, 140, 170), (184, 90, 128), (252, 190, 212)
    SKIN, SKIN_D, HAIR = (248, 214, 190), (220, 170, 150), (74, 44, 30)
    cx = w // 2
    # пышное платье
    d.ellipse([5, 19, w - 6, h + 6], fill=C(PK), outline=C(PK_D))
    d.polygon([(cx + 2, 20), (w - 6, 26), (w - 6, h - 5), (cx + 4, h - 5)], fill=C(PK_D))
    d.line([(8, 24), (10, h - 6)], fill=C(PK_L)); d.line([(12, 22), (13, h - 6)], fill=C(PK_L))
    # декольте и жемчуг
    d.polygon([(cx - 4, 19), (cx + 4, 19), (cx, 23)], fill=C(SKIN))
    for x in range(cx - 3, cx + 4, 2): put(f, x, 19 + (1 if abs(x - cx) < 2 else 0), (255, 255, 255))
    # пухлое лицо, румянец
    d.ellipse([cx - 5, 8, cx + 5, 19], fill=C(SKIN), outline=C(SKIN_D))
    put(f, cx - 3, 15, (240, 130, 140)); put(f, cx + 3, 15, (240, 130, 140))
    put(f, cx - 2, 12, O); put(f, cx + 2, 12, O)
    d.line([(cx - 1, 16), (cx + 1, 16)], fill=C((200, 60, 80)))
    # тёмные кудри, высокая причёска
    d.ellipse([cx - 6, 4, cx + 6, 11], fill=C(HAIR))
    d.ellipse([cx - 7, 8, cx - 3, 14], fill=C(HAIR)); d.ellipse([cx + 3, 8, cx + 7, 14], fill=C(HAIR))
    put(f, cx - 2, 6, (120, 80, 50)); put(f, cx + 1, 5, (120, 80, 50))
    # бокал вина в руке
    d.rectangle([w - 10, 22, w - 8, 25], fill=C((150, 20, 40)), outline=C(O))
    d.line([(w - 9, 26), (w - 9, 28)], fill=C((220, 220, 230)))
    d.ellipse([w - 12, 27, w - 8, 30], fill=C(SKIN))
    for (x, y) in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
        f.putpixel((x, y), C(GOLD_L))
    im = shear_wall(f, 2, GOLD_D)
    return im

def banner():
    """Знамя Гриффиндора: алое, золотой лев."""
    w, h = 24, 56
    f = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(f)
    RED, RED_D, RED_L = (176, 26, 34), (120, 14, 22), (214, 58, 54)
    cloth = [(1, 3), (w - 2, 3), (w - 2, h - 1), (w // 2, h - 8), (1, h - 1)]
    d.polygon(cloth, fill=C(RED), outline=C(O))
    inner = [(3, 5), (w - 4, 5), (w - 4, h - 5), (w // 2, h - 11), (3, h - 5)]
    d.line(inner + [inner[0]], fill=C(GOLD), width=1)
    for x in (6, 17):
        d.line([(x, 7), (x, h - 12)], fill=C(RED_D))
    d.line([(12, 7), (12, 12)], fill=C(RED_L))
    lion = sprite("""
.....DGGD.........
....DGGgGGD.......
...DGGGGGGGD......
...GGkGGGgGGD.....
..GGGGGGGGGGG.....
..GGG.GGGGGGGD....
.GG...GGGGGGGG..G.
GG....GGGGGGGG.GD.
G.....GGGGGGGGGG..
.....GGGGGGGGGD...
....GGGGGGGGD.....
....GGGGGGGG......
....GGD..DGGG.....
...GGD.....GGD....
..GGD......DGGD...
.GGGD.......GGGD..
""", {'G': GOLD, 'g': GOLD_L, 'k': RED_D, 'D': GOLD_D})
    lion = flip(lion)
    f.alpha_composite(lion, (3, 15))
    # древко с навершиями
    d.rectangle([0, 0, w - 1, 2], fill=C(BRONZE), outline=C(O))
    for x in (1, w - 2):
        d.line([(x, h - 1), (x, h)], fill=C(GOLD))
    return shear_wall(f, 1, RED)

def cauldron():
    iso = Iso(1, 1, 50)
    x, y = iso.p(0.5, 0.5, 0)
    dr = iso.dr
    # угли и поленья
    dr.ellipse([x - 12, y - 5, x + 12, y + 3], fill=C((60, 40, 32)), outline=C(O))
    dr.line([(x - 9, y - 1), (x + 7, y - 4)], fill=C(O), width=4); dr.line([(x - 9, y - 1), (x + 7, y - 4)], fill=C(WALNUT), width=2)
    dr.line([(x - 6, y - 4), (x + 9, y)], fill=C(O), width=4); dr.line([(x - 6, y - 4), (x + 9, y)], fill=C(WOOD), width=2)
    for (dx, dy, c) in ((-3, -3, (255, 130, 40)), (2, -2, (255, 180, 60)), (-6, -1, (230, 80, 40)), (5, -3, (255, 130, 40)), (0, -5, FLAME_C), (-1, -6, FLAME)):
        put(iso.im, x + dx, y + dy, c)
    # ножки треноги
    for dx in (-13, 13):
        dr.line([(x + dx, y - 2), (x + dx * 0.7, y - 16)], fill=C(O), width=4)
        dr.line([(x + dx, y - 2), (x + dx * 0.7, y - 16)], fill=C((70, 70, 80)), width=2)
    # котёл
    IRON = (54, 54, 64)
    cy = y - 24
    dr.ellipse([x - 16, cy - 12, x + 16, cy + 14], fill=C(IRON), outline=C(O))
    dr.chord([x - 16, cy - 12, x + 16, cy + 14], 300, 60, fill=C((40, 40, 48)))
    dr.chord([x - 16, cy - 12, x + 16, cy + 14], 30, 160, fill=C((40, 40, 48)))
    dr.arc([x - 13, cy - 9, x + 11, cy + 10], 150, 230, fill=C((96, 98, 116)), width=2)
    dr.ellipse([x - 15, cy - 16, x + 15, cy - 6], fill=C((70, 72, 84)), outline=C(O))
    MUD, MUD_D, MUD_L = (112, 88, 46), (78, 60, 32), (152, 124, 70)
    dr.ellipse([x - 12, cy - 14, x + 12, cy - 7], fill=C(MUD), outline=C(O))
    dr.ellipse([x - 9, cy - 13, x + 5, cy - 9], fill=C(MUD_L))
    dr.arc([x - 7, cy - 12, x + 9, cy - 8], 0, 180, fill=C(MUD_D))
    for (dx, dy, r) in ((-5, -11, 1), (3, -10, 1), (7, -11, 0)):
        dr.ellipse([x + dx - r - 1, cy + dy - r - 1, x + dx + r + 1, cy + dy + r + 1], fill=C((176, 150, 90)), outline=C(MUD_D))
    # ручки
    dr.arc([x - 19, cy - 10, x - 12, cy - 2], 90, 270, fill=C(O), width=2)
    dr.arc([x + 12, cy - 10, x + 19, cy - 2], 270, 90, fill=C(O), width=2)
    im = iso.image()
    im = glow(im, x, y - 2, 12, (255, 140, 50), 70)
    # пар-пузыри
    for (dx, dy, a) in ((-4, -46, 160), (2, -50, 120), (6, -44, 180)):
        d2 = ImageDraw.Draw(im)
        d2.ellipse([x + dx - 2, y + dy - 2, x + dx + 2, y + dy + 2], fill=C((150, 140, 110), a // 2), outline=C((176, 160, 120), a))
    # волосок для зелья свисает с края
    d2 = ImageDraw.Draw(im)
    d2.line([(x + 10, cy - 13), (x + 13, cy - 9), (x + 12, cy - 5)], fill=C((60, 40, 30)))
    im = glow(im, x, cy - 14, 12, (170, 150, 90), 50)
    return im

def runner():
    iso = Iso(4, 1, 4)
    W2 = WINE
    iso.box(0, 0.08, 0, 4, 0.92, 2, W2, top=W2)
    # золотая кайма
    def band(m, col):
        iso.dr.line([iso.p(m, 0.08 + m * 0.6, 2), iso.p(4 - m, 0.08 + m * 0.6, 2), iso.p(4 - m, 0.92 - m * 0.6, 2), iso.p(m, 0.92 - m * 0.6, 2), iso.p(m, 0.08 + m * 0.6, 2)], fill=C(col))
    band(0.14, GOLD); band(0.2, GOLD_D)
    # ромбики по центру
    for k in range(7):
        i = 0.5 + k * 0.5
        x, y = iso.p(i, 0.5, 2)
        iso.dr.polygon([(x - 5, y), (x, y - 3), (x + 5, y), (x, y + 3)], fill=C(WINE_L), outline=C(GOLD))
        put(iso.im, x, y, GOLD_L)
        if k < 6:
            x2, y2 = iso.p(i + 0.25, 0.5, 2)
            put(iso.im, x2, y2, GOLD_D)
    # бахрома на торцах
    for t in range(9):
        jj = 0.12 + t * 0.095
        a = iso.p(0, jj, 1); b = (a[0] - 2, a[1] - 1)
        iso.dr.line([a, (a[0] - 3, a[1] - 1)], fill=C(PARCH))
        a = iso.p(4, jj, 1)
        iso.dr.line([a, (a[0] + 3, a[1] + 1)], fill=C(PARCH))
    return iso.image()

def hourglass():
    """Часы факультетских очков: четыре колбы с рубинами, изумрудами, сапфирами и топазами."""
    gems = [((206, 36, 48), (255, 120, 120), 8), ((40, 168, 90), (140, 240, 170), 6), ((48, 90, 210), (140, 170, 255), 5), ((236, 186, 40), (255, 240, 150), 7)]
    tw, th = 7, 22
    im = Image.new('RGBA', (4 * (tw + 1) + 5, th + 8), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    GL, GLD = (210, 236, 246), (150, 196, 214)
    for k, (gc, gl, lvl) in enumerate(gems):
        x0 = 2 + k * (tw + 1)
        top, bot = 2, th
        # стекло: верхняя колба, перехват, нижняя колба
        d.rectangle([x0, top, x0 + tw - 1, bot], fill=C(GL, 70), outline=C(O))
        for y in range(top + 1, bot):
            put(im, x0 + 1, y, GL, 150)
        # верх: немного камней
        for y in range(top + 1, top + 4):
            for x in range(x0 + 1, x0 + tw - 1):
                put(im, x, y, gc if (x + y) % 3 else gl)
        # перехват
        mid = (top + bot) // 2 - 2
        d.line([(x0, mid), (x0 + 2, mid + 1)], fill=C(O)); d.line([(x0 + tw - 1, mid), (x0 + tw - 3, mid + 1)], fill=C(O))
        put(im, x0 + 3, mid + 2, gl); put(im, x0 + 3, mid + 4, gc)
        # низ: уровень очков
        for y in range(bot - lvl, bot):
            for x in range(x0 + 1, x0 + tw - 1):
                put(im, x, y, gc if (x * 3 + y) % 4 else gl)
        d.rectangle([x0 - 1, top - 2, x0 + tw, top], fill=C(BRONZE), outline=C(O))
    # общее основание
    W = im.width
    d.rectangle([0, th, W - 1, th + 4], fill=C(BRONZE), outline=C(O))
    d.line([(1, th + 1), (W - 2, th + 1)], fill=C(BRONZE_L))
    d.line([(1, th + 3), (W - 2, th + 3)], fill=C(BRONZE_D))
    return im

OWL = """
.....wwwwwwww.....
...wwwwwwwwwwwW...
..wwwwwwwwwwwwwW..
.wwwwwwwwwwwwwwWW.
.wwyyywwwwwyyywWW.
.wwykywwwwwykywWW.
.wwyyywwbwwyyywWW.
.wwwwwwwbwwwwwwWW.
..wwwwwwwwwwwwWW..
.wWwwwwwwwwwwwWWW.
wwWwwkwwwwkwwwWWWW
wwWwwwwwwwwwwkWWWW
wwWkwwwkwwwwwwWkWW
wwWwwwwwwwkwwwWWWW
.wWwkwwwwwwwkwWWW.
.wWwwwwkwwwwwwWWW.
..WwwwwwwwwwwWWW..
...WWwwwwwwwWWW...
.....bbb..bbb.....
"""
OWL_BACK = """
.....wwwwwwww.....
...wwwwwwwwwwwW...
..wwwwkwwwwkwwwW..
.wwwwwwwwwwwwwwWW.
.wwwkwwwwwwkwwwWW.
.wwwwwwwwwwwwwwWW.
.wwwwwkwwkwwwwwWW.
.wwwwwwwwwwwwwwWW.
..wwkwwwwwwkwwWW..
.wWwwwwwwwwwwwWWW.
wWWwkwwkwwkwwkWWWW
wWWwwwwwwwwwwwWWWW
wWWkwwkwwkwwkwWWWW
wWWwwwwwwwwwwwWWWW
.wWwkwwkwwkwwkWWW.
.wWwwwwwwwwwwwWWW.
..WWwkwwkwwkwWWW..
...WWWwwwwwWWWW...
.....bbb..bbb.....
"""
def owlperch(back=False):
    iso = Iso(1, 1, 80)
    pal = {'w': (246, 246, 242), 'W': (196, 202, 216), 'k': (46, 46, 56), 'y': (250, 196, 40), 'b': (40, 36, 34)}
    # основание-крест и шест
    iso.box(0.3, 0.3, 0, 0.7, 0.7, 4, WALNUT)
    iso.box(0.46, 0.46, 4, 0.54, 0.54, 48, WOOD)
    # перекладина вдоль i
    iso.box(0.18, 0.46, 48, 0.82, 0.54, 51, WOOD)
    # чашечка с водой на конце
    x, y = iso.p(0.8, 0.5, 51)
    iso.dr.rectangle([x - 2, y - 3, x + 2, y], fill=C(BRONZE), outline=C(O))
    owl = outline(sprite(OWL_BACK if back else OWL, pal))
    ox, oy = iso.p(0.45, 0.5, 51)
    iso.im.alpha_composite(owl, (int(ox - owl.width / 2), int(oy - owl.height + 2)))
    if not back:
        # письмо в клюве
        top = int(oy - owl.height + 2); left = int(ox - owl.width / 2)
        lx, ly = left + 10, top + 9
        iso.dr.polygon([(lx, ly), (lx + 8, ly + 3), (lx + 6, ly + 8), (lx - 2, ly + 5)], fill=C((240, 228, 196)), outline=C(O))
        iso.dr.line([(lx - 1, ly + 4), (lx + 3, ly + 4), (lx + 6, ly + 7)], fill=C(PARCH_D))
        iso.dr.rectangle([lx + 2, ly + 3, lx + 3, ly + 4], fill=C((190, 24, 32)))
    return iso.image()

def fireplace():
    iso = Iso(2, 1, 116)
    rnd = random.Random(9)
    ST, STL = (104, 108, 130), (140, 146, 168)
    j0 = 0.36
    iso.box(0, j0, 0, 2, 1, 64, ST)
    # кладка на левой грани
    for r_, z in enumerate(range(8, 64, 8)):
        iso.line((0, 1, z), (2, 1, z), shade(ST, 0.7))
        off = 0.0 if r_ % 2 else 0.12
        i = off + 0.24
        while i < 2:
            iso.line((i, 1, z), (i, 1, z + 8 if z + 8 <= 64 else 64), shade(ST, 0.7)); i += 0.24
    for r_, z in enumerate(range(8, 64, 8)):
        iso.line((2, j0, z), (2, 1, z), shade(ST, 0.5))
    # топка-арка
    def P(i, z): return iso.p(i, 1, z)
    arch = [P(0.45, 0), P(0.45, 34)]
    for t in range(9):
        a = math.pi - t * math.pi / 8
        arch.append(P(1.0 + math.cos(a) * 0.55, 34 + math.sin(a) * 12))
    arch += [P(1.55, 34), P(1.55, 0)]
    iso.dr.polygon(arch, fill=C((30, 20, 22)), outline=C(O))
    # замковый камень
    iso.poly([(0.92, 1, 44), (1.08, 1, 44), (1.1, 1, 52), (0.9, 1, 52)], STL)
    # поленья и огонь
    L, dr = layer(iso)
    for (a, b) in (((0.6, 1, 3), (1.3, 1, 5)), ((0.8, 1, 5), (1.45, 1, 3))):
        dr.line([iso.p(*a), iso.p(*b)], fill=C(O), width=5); dr.line([iso.p(*a), iso.p(*b)], fill=C(WOOD), width=3)
    fx, fy = iso.p(1.0, 1, 6)
    flames = [((0, 0), 30, 8, (24, 130, 64)), ((-6, 1), 20, 5, (40, 180, 90)), ((7, 2), 22, 5, (40, 180, 90)), ((0, 0), 20, 4, (100, 230, 140)), ((-1, -1), 10, 2, (210, 255, 220))]
    for (dx, dy), hgt, wd, col in flames:
        bx, by = fx + dx, fy + dy
        dr.polygon([(bx - wd, by), (bx - wd + 1, by - hgt * 0.5), (bx - 1, by - hgt * 0.75), (bx + 1, by - hgt), (bx + wd - 1, by - hgt * 0.45), (bx + wd, by)], fill=C(col))
    iso.im.alpha_composite(L)
    iso.im = glow(iso.im, fx, fy - 10, 26, (60, 220, 120), 100); iso.dr = ImageDraw.Draw(iso.im)
    # очаг (порог)
    iso.box(0.3, 0.92, 0, 1.7, 1.0, 3, STL)
    # каминная полка
    iso.box(-0.02, 0.28, 64, 2.0, 1.06, 70, WALNUT)
    iso.line((0, 1.06, 66), (2.0, 1.06, 66), shade(WALNUT, 1.3))
    # дымоход
    iso.box(0.3, 0.42, 70, 1.7, 0.92, 112, ST)
    for z in range(78, 112, 8):
        iso.line((0.3, 0.92, z), (1.7, 0.92, z), shade(ST, 0.7))
        iso.line((1.7, 0.42, z), (1.7, 0.92, z), shade(ST, 0.5))
    # герб Хогвартса: щит на четыре поля (алое, зелёное, жёлтое, синее) и буква H
    gx, gy = iso.p(1.0, 0.92, 92)
    gx, gy = int(gx), int(gy)
    crest = Image.new('RGBA', (19, 22), (0, 0, 0, 0)); cd = ImageDraw.Draw(crest)
    shp = [(0, 0), (18, 0), (18, 12), (9, 21), (0, 12)]
    cd.polygon(shp, fill=C((176, 26, 34)))
    cd.rectangle([10, 0, 18, 10], fill=C((40, 130, 70)))
    cd.polygon([(0, 11), (9, 11), (9, 21), (0, 12)], fill=C((236, 186, 40)))
    cd.polygon([(10, 11), (18, 11), (18, 12), (10, 20)], fill=C((48, 80, 190)))
    cd.polygon(shp, outline=C(GOLD))
    cd.line([(9, 0), (9, 20)], fill=C(GOLD)); cd.line([(0, 10), (18, 10)], fill=C(GOLD))
    hb = sprite("""
GG.GG
GG.GG
GGGGG
GG.GG
GG.GG
""", {'G': GOLD_L})
    hb = outline(hb)
    crest.alpha_composite(hb, (6, 6))
    iso.im.alpha_composite(shear(crest, 0.5), (gx - 10, gy - 16))
    iso.dr = ImageDraw.Draw(iso.im)
    # свечи и часы на полке
    for (i, h) in ((0.2, 10), (0.34, 7), (1.82, 9)):
        x, y = iso.p(i, 0.75, 70)
        iso.dr.rectangle([x - 2, y - 2, x + 2, y], fill=C(BRONZE), outline=C(O))
        iso.dr.rectangle([x - 1, y - h, x + 1, y - 2], fill=C((236, 228, 206)), outline=C(O))
        put(iso.im, x, y - h - 2, FLAME); put(iso.im, x, y - h - 3, FLAME_C); put(iso.im, x, y - h - 1, FLAME)
    # горшочек с летучим порохом
    x, y = iso.p(1.8, 0.62, 70)
    x, y = int(x), int(y)
    iso.dr.ellipse([x - 5, y - 9, x + 5, y + 1], fill=C((90, 110, 150)), outline=C(O))
    iso.dr.rectangle([x - 3, y - 11, x + 3, y - 8], fill=C((70, 86, 120)), outline=C(O))
    iso.dr.ellipse([x - 2, y - 7, x, y - 5], fill=C((140, 160, 200)))
    iso.dr.ellipse([x - 2, y - 13, x + 2, y - 11], fill=C((110, 220, 150)), outline=C(O))
    iso.im = glow(iso.im, x, y - 15, 7, (80, 240, 140), 90); iso.dr = ImageDraw.Draw(iso.im)
    for (dx, dy) in ((-2, -16), (2, -19), (0, -22), (3, -15)): put(iso.im, x + dx, y + dy, (180, 255, 200))
    return iso.image()

# ======================================================================= сборка
def build():
    ra = RoomAtlas()
    # библиотека
    ra.add('mg_r_bookcase', bookcase())
    ra.add('mg_r_lectern', lectern())
    ra.add('mg_r_candles', candles())
    ra.add('mg_r_tomes', tomes())
    ra.add('mg_r_ladder', ladder())
    ra.add('mg_r_globe', globe())
    ra.add_wall('mg_r_floatbooks', floatbooks())
    ra.add('mg_r_chained', chained())
    # теплицы
    ra.add('mg_r_fern', fern())
    ra.add('mg_r_seedbox', seedbox())
    ra.add('mg_r_wateringcan', wateringcan())
    ra.add('mg_r_glowshrooms', glowshrooms())
    ra.add('mg_r_mossrug', mossrug())
    ra.add('mg_r_terrarium', terrarium())
    ra.add('mg_r_rootpot', rootpot())
    ra.add('mg_r_moontree', moontree())
    # залы
    ra.add('mg_r_armor', armor())
    ra.add_wall('mg_r_portrait', portrait())
    ra.add_wall('mg_r_banner', banner())
    ra.add('mg_r_cauldron', cauldron())
    ra.add('mg_r_runner', runner())
    ra.add('mg_r_hourglass', hourglass())
    ra.add('mg_r_owlperch', owlperch())
    # вид со спины (back = true): поворот 2 и 3
    for suf, im in (('_bl', owlperch(True)), ('_br', flip(owlperch(True)))):
        b = im.getbbox(); m = min(b[0], im.width - b[2])
        ra.items.append(('mg_r_owlperch' + suf, im.crop((m, b[1], im.width - m, b[3]))))
    ra.add('mg_r_fireplace', fireplace())
    d = out_dir('magic')
    n = ra.save(os.path.join(d, 'room.png'), os.path.join(d, 'room.txt'))
    print('room:', n, 'sprites')

if __name__ == '__main__':
    build()
