# Вещи Комнаты сезона «Всадники драконов» (dragons): 24 изометрические вещи, по 8 на башню.
# Запуск: uv run --with pillow python tools/art/dragons_room.py  -> assets/seasons/dragons/room.png|txt
import os, sys, math, random
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from common import Iso, RoomAtlas, out_dir, shade, flip, OUTLINE, HW, HH

# ---------------------------------------------------------------- палитра
GOLD = (226, 182, 64); GOLD_D = (168, 122, 36); GOLD_L = (250, 222, 124)
CRIM = (150, 36, 40); CRIM_D = (104, 24, 30); CRIM_L = (190, 62, 58)
NAVY = (40, 54, 104); NAVY_D = (26, 34, 70); NAVY_L = (64, 84, 146)
WOOD = (124, 82, 48); WOOD_D = (86, 56, 34); WOOD_L = (156, 108, 64)
DARKW = (74, 50, 36)
STEEL = (92, 96, 112); STEEL_L = (150, 156, 172); STEEL_D = (58, 60, 72)
LEATH = (148, 104, 42); LEATH_D = (104, 70, 30); LEATH_L = (178, 134, 66)
STRAW = (214, 172, 74); STRAW_D = (170, 128, 48); STRAW_L = (238, 210, 120)
BONE = (206, 198, 178); BONE_D = (160, 154, 146); BONE_L = (232, 226, 210)
STONE = (118, 120, 128); STONE_D = (84, 86, 96); STONE_L = (150, 152, 160)
PARCH = (222, 200, 150); PARCH_D = (186, 158, 108)
WOOL = (118, 120, 128)
EMBER = (238, 146, 58); FLAME = (255, 210, 100)
VIOLET = (150, 96, 188)
BLACK = (40, 38, 48); BLACK_L = (66, 62, 80); BLACK_D = (26, 24, 32)

def A(c, a=255):
    return tuple(c[:3]) + (a,)

# ---------------------------------------------------------------- помощники
def anchor(iso):
    """Почти прозрачная точка в нижнем углу основания: обрезка атласа не поднимет низ спрайта,
    и вещь, стоящая в середине клетки, будет стоять в середине, а не на переднем углу."""
    x, y = iso.p(iso.w, iso.d, 0)
    iso.im.putpixel((int(round(x)), int(y)), (0, 0, 0, 1))

def fj(iso, j, i0, i1, z0, z1, col, line=OUTLINE):
    """Прямоугольник в плоскости j = const (лицевая левая грань)."""
    iso.poly([(i0, j, z0), (i1, j, z0), (i1, j, z1), (i0, j, z1)], col, line)

def fi(iso, i, j0, j1, z0, z1, col, line=OUTLINE):
    iso.poly([(i, j0, z0), (i, j1, z0), (i, j1, z1), (i, j0, z1)], col, line)

def ft(iso, z, i0, i1, j0, j1, col, line=OUTLINE):
    iso.poly([(i0, j0, z), (i1, j0, z), (i1, j1, z), (i0, j1, z)], col, line)

def tone3(col, dx, r):
    """Три тона по горизонтали: слева светлее, справа темнее."""
    t = (dx + r) / (2.0 * r + 1e-6)
    if t < 0.34: return shade(col, 1.08)
    if t < 0.7: return shade(col, 0.9)
    return shade(col, 0.7)

def layer(iso):
    return Image.new('RGBA', iso.im.size, (0, 0, 0, 0))

def stamp(iso, lay, col=OUTLINE):
    """Наложить слой с обводкой силуэта (снаружи, 4 соседа, в пределах холста)."""
    w, h = lay.size
    sp = lay.load()
    out = lay.copy(); op = out.load()
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] > 0: continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and sp[xx, yy][3] > 0:
                    op[x, y] = A(col); break
    iso.im.alpha_composite(out)

def lathe(lay, x, y, prof, col, top=None, step=0.5):
    """Тело вращения: prof — [(z, r)] снизу вверх; рисуется стопкой эллипсов с тремя тонами по горизонтали."""
    dr = ImageDraw.Draw(lay)
    zs = []
    for k in range(len(prof) - 1):
        (za, ra), (zb, rb) = prof[k], prof[k + 1]
        n = max(1, int(abs(zb - za) / step))
        for s in range(n + 1):
            f = s / float(n); zs.append((za + (zb - za) * f, ra + (rb - ra) * f))
    for z, r in zs:
        ri = int(round(r))
        if ri < 1: continue
        for dx in range(-ri, ri + 1):
            h = (r / 2.0) * math.sqrt(max(0.0, 1 - (dx / (r + 0.01)) ** 2))
            c = tone3(col, dx, ri)
            dr.line([(x + dx, y - z - h), (x + dx, y - z + h)], fill=A(c))
    if top is not None:
        z, r = zs[-1]
        dr.ellipse([x - r, y - z - r / 2.0, x + r, y - z + r / 2.0], fill=A(top))

def cyl(iso, ci, cj, z0, z1, r, col, top=None, line=OUTLINE):
    """Вертикальный цилиндр с обводкой."""
    x, y = iso.p(ci, cj, 0)
    lay = layer(iso)
    lathe(lay, x, y, [(z0, r), (z1, r)], col, top or shade(col, 1.18))
    dr = ImageDraw.Draw(lay)
    if line:
        dr.ellipse([x - r, y - z1 - r / 2.0, x + r, y - z1 + r / 2.0], outline=A(line))
    stamp(iso, lay)

def disc_j(iso, ci, j, cz, r, fill, line=OUTLINE, n=24):
    """Круг в плоскости j = const (смотрит влево-вниз), r — в пикселях."""
    pts = [(ci + r * math.cos(2 * math.pi * k / n) / (HW * 1.0), j, cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
    iso.poly(pts, fill, line)

def disc_i(iso, i, cj, cz, r, fill, line=OUTLINE, n=24):
    pts = [(i, cj + r * math.cos(2 * math.pi * k / n) / (HW * 1.0), cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
    iso.poly(pts, fill, line)

def floor_ring(iso, ci, cj, r, z=0, n=48):
    return [(ci + r * math.cos(2 * math.pi * k / n), cj + r * math.sin(2 * math.pi * k / n), z) for k in range(n)]

# ---- настенные: рисуем плоско, потом перекос 1:2 под левую стену (правый край выше)
def skew_wall(flat):
    W, H = flat.size
    out = Image.new('RGBA', (W, H + W // 2 + 1), (0, 0, 0, 0))
    for x in range(W):
        col = flat.crop((x, 0, x + 1, H))
        out.alpha_composite(col, (x, (W - 1 - x) // 2))
    return out

def flat_canvas(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def outline_flat(im, col=OUTLINE):
    """Обводка силуэта плоской картинки (холст расширяется на 1 px)."""
    w, h = im.size
    big = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0)); big.paste(im, (1, 1))
    sp = big.load(); out = big.copy(); op = out.load()
    for y in range(h + 2):
        for x in range(w + 2):
            if sp[x, y][3] > 0: continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w + 2 and 0 <= yy < h + 2 and sp[xx, yy][3] > 0:
                    op[x, y] = A(col); break
    return out

def P(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((int(x), int(y)), A(c))

# ================================================================ Утёс отбора
def dr_dummy():
    # Чучело Джека Барлоу: соломенный мешок в чёрной форме всадника, светлый ёжик, злая ухмылка, три кинжала Вайолет в груди
    iso = Iso(1, 1, 84)
    iso.box(0.12, 0.44, 0, 0.88, 0.56, 4, WOOD_D)
    iso.box(0.44, 0.12, 0, 0.56, 0.88, 4, WOOD_D)
    iso.box(0.46, 0.46, 4, 0.54, 0.54, 22, WOOD)          # стойка
    iso.box(0.08, 0.47, 42, 0.32, 0.53, 46, BLACK)         # рукав (задний)
    # тело — мешок в чёрной кожаной форме
    iso.box(0.3, 0.36, 16, 0.7, 0.64, 48, BLACK, top=BLACK_L, left=(52, 50, 62), right=BLACK_D)
    # штаны/низ, торчит солома
    rnd = random.Random(3)
    for k in range(12):
        x, y = iso.p(0.3 + rnd.random() * 0.4, 0.64, 16)
        P(iso.im, x, y + rnd.randint(0, 3), rnd.choice((STRAW, STRAW_L, STRAW_D)))
    # ремни-портупея крест-накрест и пряжка
    iso.line((0.32, 0.64, 46), (0.68, 0.64, 22), LEATH_D)
    iso.line((0.68, 0.64, 46), (0.32, 0.64, 22), LEATH_D)
    iso.line((0.3, 0.64, 22), (0.7, 0.64, 22), (30, 28, 36))
    x, y = iso.p(0.5, 0.64, 22); P(iso.im, x, y, STEEL_L); P(iso.im, x + 1, y, STEEL_L)
    # нашивка крыла на плече: багряный ромб
    x, y = iso.p(0.38, 0.64, 43)
    for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1), (1, -1), (0, 2)):
        P(iso.im, x + dx, y + dy, CRIM_L)
    iso.box(0.68, 0.47, 42, 0.92, 0.53, 46, BLACK)        # рукав (передний)
    for (i, j, z) in ((0.08, 0.5, 44), (0.92, 0.5, 44)):
        x, y = iso.p(i, j, z)
        for k in range(8):
            P(iso.im, x + rnd.randint(-3, 3), y + rnd.randint(-2, 3), rnd.choice((STRAW, STRAW_L, STRAW_D)))
    # голова — мешок
    x, y = iso.p(0.5, 0.5, 60)
    lay = layer(iso); d = ImageDraw.Draw(lay)
    d.ellipse([x - 9, y - 9, x + 9, y + 8], fill=A((210, 176, 132)))
    d.ellipse([x - 9, y - 9, x + 1, y + 0], fill=A((228, 196, 152)))
    d.polygon([(x - 4, y + 7), (x + 4, y + 7), (x + 3, y + 11), (x - 3, y + 11)], fill=A((170, 140, 92)))
    # светлый ёжик-парик
    HAIR, HAIR_L, HAIR_D = (240, 214, 110), (255, 240, 170), (196, 160, 70)
    d.chord([x - 10, y - 12, x + 10, y + 2], 180, 360, fill=A(HAIR))
    for k in range(-9, 10, 2):
        d.polygon([(x + k - 1, y - 6 - abs(k) // 3), (x + k + 1, y - 13 + abs(k) // 2 - (k % 4 == 1)), (x + k + 2, y - 6 - abs(k) // 3)], fill=A(HAIR))
    stamp(iso, lay)
    for k in range(-8, 9, 2):
        P(iso.im, x + k, y - 8 - (k % 3 == 0), HAIR_L)
        P(iso.im, x + k + 1, y - 5, HAIR_D)
    # злое лицо: сведённые брови, глазки, кривая ухмылка
    INK = (40, 30, 30)
    d = iso.dr
    d.line([(x - 6, y - 3), (x - 2, y - 1)], fill=A(INK)); d.line([(x + 6, y - 3), (x + 2, y - 1)], fill=A(INK))
    P(iso.im, x - 4, y + 1, INK); P(iso.im, x + 4, y + 1, INK)
    d.line([(x - 5, y + 5), (x - 1, y + 5), (x + 4, y + 3)], fill=A(CRIM_D))
    # три кинжала в груди (рукоять наружу, к зрителю)
    for (i, z, dx, dy) in ((0.4, 41, -6, -3), (0.6, 35, 6, -2), (0.44, 27, -6, 2)):
        bx, by = iso.p(i, 0.64, z)
        ex, ey = bx + dx, by + dy
        gx, gy = bx + dx * 1.6, by + dy * 1.6
        d.line([(bx, by), (gx, gy)], fill=A(OUTLINE), width=4)
        d.line([(bx, by), (ex, ey)], fill=A(STEEL_L), width=2)
        d.line([(ex, ey), (gx, gy)], fill=A(LEATH_D), width=2)
        nx, ny = (-dy / 3.0, dx / 3.0)
        d.line([(ex - nx, ey - ny), (ex + nx, ey + ny)], fill=A(GOLD), width=1)
        P(iso.im, gx, gy, GOLD_L)
        P(iso.im, bx, by, CRIM_L); P(iso.im, bx, by + 1, CRIM)
    anchor(iso)
    return iso.image()

def dr_weapon_rack():
    # Стойка кинжалов Вайолет: деревянная рама, на перекладинах два ряда метательных кинжалов остриём вниз, мишень сбоку
    iso = Iso(2, 1, 80)
    iso.box(0.1, 0.32, 0, 1.9, 0.68, 4, WOOD_D)
    iso.box(0.14, 0.44, 4, 0.26, 0.56, 58, WOOD)
    iso.box(0.15, 0.45, 26, 1.85, 0.55, 30, WOOD)
    iso.box(0.15, 0.45, 52, 1.85, 0.55, 56, WOOD)
    iso.box(1.74, 0.44, 4, 1.86, 0.56, 58, WOOD)
    d = iso.dr
    def dagger(i, z):
        x, y = iso.p(i, 0.56, z)
        # рукоять над перекладиной, клинок вниз
        d.rectangle([x - 1, y - 6, x + 1, y - 1], fill=A(BLACK_L), outline=A(OUTLINE))
        P(iso.im, x, y - 7, GOLD)
        d.line([(x - 3, y), (x + 3, y)], fill=A(OUTLINE), width=3)
        d.line([(x - 2, y), (x + 2, y)], fill=A(GOLD))
        d.polygon([(x - 2, y + 1), (x + 2, y + 1), (x, y + 13)], fill=A(STEEL_L), outline=A(OUTLINE))
        d.line([(x, y + 2), (x, y + 10)], fill=A(STEEL))
        P(iso.im, x - 1, y + 2, (236, 240, 248))
    for k in range(7):
        dagger(0.36 + k * 0.205, 54)
    for k in range(6):
        dagger(0.46 + k * 0.205, 28)
    # пара кинжалов в ножнах на крюке и брошенный на основании
    x, y = iso.p(1.0, 0.6, 4)
    d.line([(x - 10, y - 2), (x + 2, y - 5)], fill=A(OUTLINE), width=3)
    d.line([(x - 10, y - 2), (x - 2, y - 4)], fill=A(STEEL_L))
    d.line([(x - 2, y - 4), (x + 2, y - 5)], fill=A(LEATH_D))
    anchor(iso)
    return iso.image()

def dr_bunk():
    iso = Iso(1, 2, 60)
    I0, I1 = 0.12, 0.88
    # ножки
    for (i, j) in ((I0, 0.06), (I1 - 0.06, 0.06), (I0, 1.46), (I1 - 0.06, 1.46)):
        iso.box(i, j, 0, i + 0.06, j + 0.06, 12, STEEL_D)
    # изголовье с прутьями (сзади)
    iso.box(I0, 0.04, 12, I1, 0.1, 34, STEEL_D, top=STEEL)
    for k in range(5):
        i = I0 + 0.12 + k * 0.13
        iso.line((i, 0.1, 14), (i, 0.1, 32), STEEL)
    # рама
    iso.box(I0, 0.1, 8, I1, 1.52, 12, STEEL)
    # матрас
    iso.box(I0 + 0.02, 0.1, 12, I1 - 0.02, 1.5, 17, (212, 206, 190))
    # подушка
    iso.box(I0 + 0.08, 0.16, 17, I1 - 0.08, 0.5, 21, (236, 232, 220))
    # шерстяное одеяло с полосами
    iso.box(I0, 0.56, 13, I1, 1.52, 20, WOOL, top=(136, 138, 146), left=(112, 114, 122), right=(86, 88, 96))
    for j in (0.72, 1.3):
        iso.poly([(I0, j, 20), (I1, j, 20), (I1, j + 0.07, 20), (I0, j + 0.07, 20)], (96, 98, 106), None)
        iso.poly([(I1, j, 13), (I1, j + 0.07, 13), (I1, j + 0.07, 20), (I1, j, 20)], (70, 72, 80), None)
    iso.line((I0, 0.56, 20), (I1, 0.56, 20), (150, 152, 160))
    # изножье
    iso.box(I0, 1.52, 8, I1, 1.58, 24, STEEL_D, top=STEEL)
    # сундучок в ногах
    iso.box(0.2, 1.64, 0, 0.8, 1.96, 12, WOOD)
    iso.box(0.2, 1.64, 12, 0.8, 1.96, 15, WOOD_D, top=WOOD_L)
    for i in (0.32, 0.68):
        iso.line((i, 1.96, 0), (i, 1.96, 15), STEEL_D)
        iso.line((0.8, 1.64 + 0, 0), (0.8, 1.64, 0), STEEL_D)
    for j in (1.72, 1.88):
        iso.line((0.8, j, 0), (0.8, j, 15), STEEL_D)
    x, y = iso.p(0.5, 1.96, 9)
    iso.dr.rectangle([x - 1, y - 1, x + 1, y + 1], fill=A(GOLD), outline=A(OUTLINE))
    anchor(iso)
    return iso.image()

def dr_banner():
    # Знамя Четвёртого крыла: чёрное полотнище, золотое крыло и цифра «4»
    W, H = 22, 46
    im, d = flat_canvas(W + 4, H + 4)
    ox = 2
    d.rectangle([0, 1, W + 3, 3], fill=A(DARKW), outline=A(OUTLINE))
    d.rectangle([0, 0, 2, 4], fill=A(GOLD), outline=A(OUTLINE))
    d.rectangle([W + 1, 0, W + 3, 4], fill=A(GOLD), outline=A(OUTLINE))
    cl = [(ox, 4), (ox + W - 1, 4), (ox + W - 1, H - 10), (ox + W // 2, H), (ox, H - 10)]
    d.polygon(cl, fill=A(BLACK), outline=A(OUTLINE))
    for x in (ox + 6, ox + 15):
        d.line([(x, 5), (x, H - 10 + 3)], fill=A(BLACK_D))
    d.line([(ox + 1, 5), (ox + 1, H - 11)], fill=A(BLACK_L))
    d.line([(ox + 2, 7), (ox + W - 3, 7)], fill=A(GOLD_D))
    d.line([(ox + 2, H - 12), (ox + W // 2, H - 4), (ox + W - 3, H - 12)], fill=A(GOLD_D))
    # крыло: три пера-ступеньки, раскрыто вправо-вверх
    wing = [
        "...........ggg..",
        ".........gggggg.",
        ".......gggggggg.",
        ".....ggggggggg..",
        "...gggggggggg...",
        "..gggggggggg....",
        ".gggg.gggggg....",
        "gggg.ggg.gggg...",
        "ggg.ggg..ggg....",
        "gg..gg...gg.....",
        "g...g....g......",
    ]
    em = Image.new('RGBA', (16, 11), (0, 0, 0, 0))
    for y, row in enumerate(wing):
        for x, ch in enumerate(row):
            if ch == 'g': P(em, x, y, GOLD)
    for (x, y) in ((12, 0), (10, 1), (8, 2), (6, 3), (4, 4), (3, 5), (2, 6), (11, 1), (9, 2)):
        P(em, x, y, GOLD_L)
    for (x, y) in ((4, 6), (7, 6), (8, 7), (4, 7), (11, 7), (12, 6)):
        P(em, x, y, GOLD_D)
    # цифра 4 крупно
    four = [
        "gg..gg.",
        "gg..gg.",
        "gg..gg.",
        "gg..gg.",
        "ggggggg",
        "ggggggg",
        "....gg.",
        "....gg.",
        "....gg.",
        "....gg.",
    ]
    f4 = Image.new('RGBA', (7, 10), (0, 0, 0, 0))
    for y, row in enumerate(four):
        for x, ch in enumerate(row):
            if ch == 'g': P(f4, x, y, GOLD_L if x == 4 else GOLD)
    # эмблемы рисуются после перекоса и не зеркалятся (цифра «4» не должна читаться наоборот), см. build()
    base = skew_wall(im)
    def views():
        r = base.copy(); l = flip(base)
        for (e, ex, ey) in ((em, ox + 3, 9), (f4, ox + 7, 23)):
            yy = ey + (im.width - 1 - (ex + e.width // 2)) // 2
            r.alpha_composite(e, (ex, yy))
            lx = base.width - ex - e.width
            l.alpha_composite(flip(e) if e is em else e, (lx, yy))
        return l, r
    base.info['views'] = views
    return base

def dr_mat():
    # Мат для спаррингов: синий, с меловым кругом
    B, BD, BL = (52, 76, 138), (36, 54, 104), (74, 100, 164)
    iso = Iso(2, 2, 6)
    iso.box(0.04, 0.04, 0, 1.96, 1.96, 3, BD, top=B)
    iso.poly([(0.16, 0.16, 3), (1.84, 0.16, 3), (1.84, 1.84, 3), (0.16, 1.84, 3)], shade(B, 0.92), BD)
    for r, c in ((0.62, (232, 226, 214)), (0.58, (196, 200, 210))):
        pts = floor_ring(iso, 1, 1, r, 3, 64)
        iso.dr.line([iso.p(*q) for q in pts + [pts[0]]], fill=A(c), width=1)
    iso.line((1, 0.42, 3), (1, 0.6, 3), (232, 226, 214))
    iso.line((1, 1.4, 3), (1, 1.58, 3), (232, 226, 214))
    rnd = random.Random(5)
    for k in range(70):
        i, j = 0.2 + rnd.random() * 1.6, 0.2 + rnd.random() * 1.6
        x, y = iso.p(i, j, 3)
        P(iso.im, x, y, rnd.choice((BL, BD, (64, 88, 150))))
    # тёмное пятно (кровь после поединка)
    for (i, j) in ((1.25, 0.8), (1.28, 0.84), (1.22, 0.86)):
        x, y = iso.p(i, j, 3); P(iso.im, x, y, CRIM_D); P(iso.im, x + 1, y, CRIM_D)
    for k in range(1, 20):
        f = k / 20.0
        for (a, b) in (((0.1, 0.1), (1.9, 0.1)), ((1.9, 0.1), (1.9, 1.9)), ((1.9, 1.9), (0.1, 1.9)), ((0.1, 1.9), (0.1, 0.1))):
            if k % 2:
                x, y = iso.p(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, 3)
                P(iso.im, x, y, BL)
    return iso.image()

def dr_rank_board():
    # Список погибших: на доске прибит свиток с именами, часть зачёркнута красным
    W, H = 28, 36
    im, d = flat_canvas(W, H)
    d.rectangle([0, 2, W - 1, H - 1], fill=A(DARKW), outline=A(OUTLINE))
    d.rectangle([2, 4, W - 3, H - 3], fill=A(WOOD), outline=A(WOOD_D))
    # свиток
    d.rectangle([5, 3, W - 6, H - 3], fill=A(PARCH), outline=A(OUTLINE))
    d.rectangle([4, 1, W - 5, 4], fill=A(PARCH_D), outline=A(OUTLINE))       # верхний валик
    d.rectangle([4, H - 4, W - 5, H - 1], fill=A(PARCH_D), outline=A(OUTLINE))
    d.line([(6, 5), (6, H - 5)], fill=A((236, 222, 184)))
    # заголовок
    d.line([(9, 7), (W - 10, 7)], fill=A(OUTLINE))
    rnd = random.Random(7)
    INK = (70, 54, 44)
    y = 10
    while y < H - 6:
        w = rnd.randint(8, 13)
        d.line([(8, y), (8 + w, y)], fill=A(INK))
        if rnd.random() < 0.5:
            d.line([(7, y), (9 + w, y)], fill=A((196, 40, 40)))
            P(im, 7, y - 1, (196, 40, 40)) if rnd.random() < 0.3 else None
        y += 2
    # гвоздь сверху
    P(im, W // 2, 2, STEEL_L); P(im, W // 2, 3, STEEL_D)
    # кинжал, воткнутый в доску сбоку
    d.line([(W - 4, 12), (W - 1, 20)], fill=A(STEEL_L))
    d.line([(W - 5, 10), (W - 2, 11)], fill=A(GOLD))
    return skew_wall(im)

def dr_archive_shelf():
    iso = Iso(2, 1, 130)
    J0, J1 = 0.12, 0.62
    I0, I1 = 0.04, 1.96
    Z = 108
    rnd = random.Random(11)
    iso.box(I0, J0, 0, I1, J1, Z, DARKW, top=(98, 68, 48), left=(80, 54, 38), right=(56, 38, 28))
    # внутренность полок
    levels = [(4, 26), (29, 51), (54, 76), (79, 104)]
    for li, (z0, z1) in enumerate(levels):
        fj(iso, J1, I0 + 0.08, I1 - 0.08, z0, z1, (36, 26, 22), None)
        if li in (1, 2):
            # ячейки со свитками
            for k in range(7):
                i = I0 + 0.16 + k * 0.25
                for zz in (z0 + 5, z0 + 15):
                    x, y = iso.p(i, J1, zz)
                    iso.dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=A(PARCH), outline=A(OUTLINE))
                    P(iso.im, x, y, PARCH_D)
                    if rnd.random() < 0.4: P(iso.im, x - 1, y + 2, CRIM)
            continue
        i = I0 + 0.1
        while i < I1 - 0.16:
            bw = rnd.choice((3, 3, 4, 5)) / float(HW)
            if rnd.random() < 0.08:
                i += bw; continue
            h = z1 - z0 - rnd.randint(2, 7)
            col = rnd.choice(((222, 206, 166), (200, 180, 136), (236, 224, 190), (120, 86, 52), (170, 140, 96), (110, 40, 36), (214, 196, 150)))
            fj(iso, J1, i, i + bw, z0, z0 + h, col, OUTLINE)
            if rnd.random() < 0.6:
                iso.line((i + 0.5 / HW, J1, z0 + h - 4), (i + bw - 0.5 / HW, J1, z0 + h - 4), GOLD_D)
            i += bw + 0.02
        # кладём книгу плашмя
        if li in (0, 3):
            ip = I1 - 0.38
            iso.box(ip, J0 + 0.1, z0, ip + 0.24, J1 - 0.02, z0 + 3, (110, 40, 36))
            iso.box(ip + 0.02, J0 + 0.12, z0 + 3, ip + 0.22, J1 - 0.04, z0 + 6, (64, 82, 52))
    # полки — доски
    for (z0, z1) in levels:
        fj(iso, J1, I0, I1, z0 - 3, z0, WOOD, OUTLINE)
    fj(iso, J1, I0, I1, 104, Z, (98, 68, 48), OUTLINE)
    # боковины
    fj(iso, J1, I0, I0 + 0.08, 0, Z, (98, 68, 48))
    fj(iso, J1, I1 - 0.08, I1, 0, Z, (98, 68, 48))
    # карниз
    iso.box(I0 - 0.02, J0 - 0.02, Z, I1 + 0.02, J1 + 0.04, Z + 4, DARKW, top=(110, 78, 54))
    x, y = iso.p(1.0, J1 + 0.04, Z + 2)
    P(iso.im, x, y, GOLD); P(iso.im, x + 1, y, GOLD)
    # лесенка сбоку: прислонена к лицевой стороне справа
    a0, a1 = (1.62, 0.98, 0), (1.62, J1 + 0.02, 100)
    b0, b1 = (1.86, 0.98, 0), (1.86, J1 + 0.02, 100)
    for k in range(1, 11):
        f = k / 11.0
        pa = tuple(a0[t] + (a1[t] - a0[t]) * f for t in range(3)); pb = tuple(b0[t] + (b1[t] - b0[t]) * f for t in range(3))
        iso.line(pa, pb, WOOD_L)
    iso.line(a0, a1, WOOD, 2); iso.line(b0, b1, WOOD, 2)
    for (p0, p1) in ((a0, a1), (b0, b1)):
        x0, y0 = iso.p(*p0); x1, y1 = iso.p(*p1)
        iso.dr.line([(x0 + 1, y0), (x1 + 1, y1)], fill=A(OUTLINE))
    anchor(iso)
    return iso.image()

def dr_bell():
    iso = Iso(2, 2, 140)
    iso.box(0.06, 0.06, 0, 1.94, 1.94, 6, STONE_D, top=STONE)
    iso.poly([(0.3, 1.3, 6), (1.3, 0.3, 6), (1.7, 0.7, 6), (0.7, 1.7, 6)], (128, 130, 138), None)   # плиты под колоколом
    def R(a, v, z): return (1 + a + v, 1 - a + v, z)
    def pillar(i0, j0, s=0.32):
        i1, j1 = i0 + s, j0 + s
        iso.box(i0, j0, 6, i1, j1, 106, STONE)
        for z in range(16, 106, 10):
            iso.line((i0, j1, z), (i1, j1, z), STONE_D)
            iso.line((i1, j0, z), (i1, j1, z), (64, 66, 76))
            off = 0.5 if (z // 10) % 2 else 0.25
            zt = min(z + 10, 106)
            iso.line((i0 + s * off, j1, z), (i0 + s * off, j1, zt), STONE_D)
            iso.line((i1, j0 + s * (1 - off), z), (i1, j0 + s * (1 - off), zt), (64, 66, 76))
        iso.box(i0 - 0.03, j0 - 0.03, 6, i1 + 0.03, j1 + 0.03, 12, STONE_D, top=STONE)
        rnd = random.Random(int(i0 * 100))
        for k in range(7):
            x, y = iso.p(i0 + rnd.random() * s, j1, 12 + rnd.randint(0, 4))
            P(iso.im, x, y, (92, 118, 70))
    pillar(0.22, 1.42)
    pillar(1.42, 0.22)
    # перекладина вдоль диагонали (лицом к зрителю)
    A0, A1, V, Z0, Z1 = -0.82, 0.82, 0.16, 104, 118
    iso.poly([R(A0, -V, Z1), R(A1, -V, Z1), R(A1, V, Z1), R(A0, V, Z1)], STONE_L)
    iso.poly([R(A0, V, Z0), R(A1, V, Z0), R(A1, V, Z1), R(A0, V, Z1)], STONE)
    for a in (-0.5, -0.17, 0.17, 0.5):
        iso.line(R(a, V, Z0), R(a, V, Z1), STONE_D)
    # крыша: задний и передний скаты
    E = 0.26
    iso.poly([R(A0 - 0.06, -E, Z1), R(A1 + 0.06, -E, Z1), R(A1 + 0.06, 0, Z1 + 12), R(A0 - 0.06, 0, Z1 + 12)], STONE_D)
    iso.poly([R(A0 - 0.06, 0, Z1 + 12), R(A1 + 0.06, 0, Z1 + 12), R(A1 + 0.06, E, Z1 - 1), R(A0 - 0.06, E, Z1 - 1)], STONE)
    for k in range(1, 8):
        a = A0 - 0.06 + (A1 - A0 + 0.12) * k / 8.0
        iso.line(R(a, 0, Z1 + 12), R(a, E, Z1 - 1), STONE_D)
    iso.line(R(A0 - 0.06, 0, Z1 + 12), R(A1 + 0.06, 0, Z1 + 12), STONE_L)
    # ярмо и колокол
    x, y = iso.p(1.0, 1.0, 0)
    iso.poly([R(-0.5, 0.05, 96), R(0.5, 0.05, 96), R(0.5, 0.05, 101), R(-0.5, 0.05, 101)], WOOD_D)
    iso.line(R(0, 0.05, 104), R(0, 0.05, 101), OUTLINE, 2)
    iso.dr.ellipse([x - 3, y - 44, x + 3, y - 38], fill=A(GOLD_D), outline=A(OUTLINE))
    lay = layer(iso)
    prof = [(44, 22), (46, 21), (50, 17.5), (57, 15), (68, 13.5), (80, 12.5), (88, 10.5), (93, 6)]
    lathe(lay, x, y, prof, (186, 120, 58), top=(222, 162, 90))
    stamp(iso, lay)
    dr = iso.dr
    def band(z, r, col):
        pts = []
        for k in range(0, 181, 6):
            a = math.radians(k)
            pts.append((x + r * math.cos(a), y - z + r / 2.0 * math.sin(a)))
        dr.line(pts, fill=A(col))
    band(47, 19.5, (128, 78, 36)); band(57, 15, (128, 78, 36)); band(80, 12.5, (128, 78, 36))
    BR = (128, 84, 26)
    for k in range(-13, 14):
        a = math.radians(90 - k * 6.0)
        r = 16.8
        zz = 51.5 + 2.5 * math.sin(k * 0.8)
        px_, py_ = x + r * math.cos(a), y - zz + r / 2.0 * math.sin(a)
        P(iso.im, px_, py_, BR); P(iso.im, px_, py_ + 1, BR); P(iso.im, px_, py_ - 1, GOLD_L)
    hx, hy = int(x + 14), int(y - 52 + 5)
    dr.polygon([(hx, hy), (hx + 4, hy - 3), (hx + 6, hy), (hx + 2, hy + 2)], fill=A(BR), outline=A(OUTLINE))
    P(iso.im, hx + 3, hy - 1, (255, 90, 40))
    for zz in range(60, 88, 3):
        P(iso.im, x - 8, y - zz, (236, 186, 120))
    P(iso.im, x - 16, y - 49, (236, 186, 120)); P(iso.im, x - 15, y - 48, (236, 186, 120))
    # патина
    rnd = random.Random(17)
    for k in range(14):
        P(iso.im, x + rnd.randint(-14, 12), y - rnd.randint(50, 84), (96, 150, 120))
    anchor(iso)
    return iso.image()

# ================================================================ Долина драконов
def dr_saddle_stand():
    # Седло Тэйрна: чёрная кожа, много ремней-фиксаторов с пряжками (Ксейден сделал для хрупких костей Вайолет)
    iso = Iso(1, 1, 64)
    BZ = 26
    SL, SM, SD = (128, 104, 88), (78, 60, 52), (50, 38, 34)
    a, b = (0.12, 0.88), (0.88, 0.12)
    def legs(front):
        for (i, j) in (a, b):
            di = 0.12 if front else -0.12
            iso.line((i, j, BZ), (i + di, j + di, 0), OUTLINE, 3)
            iso.line((i, j, BZ), (i + di, j + di, 0), WOOD if front else WOOD_D, 1)
    legs(False)
    x0, y0 = iso.p(a[0], a[1], BZ); x1, y1 = iso.p(b[0], b[1], BZ)
    iso.dr.rectangle([x0 - 1, y0 - 3, x1 + 1, y0 + 1], fill=A(WOOD), outline=A(OUTLINE))
    iso.dr.line([(x0, y0 - 2), (x1, y0 - 2)], fill=A(WOOD_L))
    cx, cy = iso.p(0.5, 0.5, BZ + 3)
    def q(pts): return [(cx + x, cy + y) for (x, y) in pts]
    lay = layer(iso); d = ImageDraw.Draw(lay)
    d.polygon(q([(-18, -4), (16, -4), (17, 9), (14, 11), (-15, 11), (-19, 8)]), fill=A(SD))
    seat = [(-19, -15), (-16, -16), (-12, -10), (-4, -8), (6, -9), (12, -12), (14, -20), (17, -20), (18, -12), (16, -4), (-18, -4)]
    d.polygon(q(seat), fill=A(SM))
    d.polygon(q([(-12, -5), (10, -5), (11, 12), (8, 15), (-9, 15), (-12, 12)]), fill=A(SD))
    stamp(iso, lay)
    d = iso.dr
    d.line(q([(-17, 9), (15, 9)]), fill=A(GOLD_D))
    d.line(q([(-16, -15), (-12, -9), (-4, -7), (6, -8), (12, -11), (14, -19)]), fill=A(SL))
    d.polygon(q([(-12, -5), (10, -5), (11, 12), (8, 15), (-9, 15), (-12, 12)]), outline=A(OUTLINE))
    # ремни-фиксаторы для бёдер и пояса: свисают с пряжками
    for (sx, ln) in ((-15, 24), (13, 24)):
        d.line(q([(sx, -6), (sx, -6 + ln)]), fill=A(OUTLINE), width=3)
        d.line(q([(sx, -6), (sx, -6 + ln)]), fill=A(LEATH))
        bx, by = cx + sx, cy - 6 + ln - 4
        d.rectangle([bx - 1, by - 1, bx + 1, by + 1], outline=A(STEEL_L))
    # поясной ремень поперёк сиденья
    d.line(q([(-14, -11), (12, -12)]), fill=A(LEATH), width=2)
    d.rectangle(q([(-2, -13), (1, -10)]), outline=A(STEEL_L))
    # золотые шляпки на луке
    P(iso.im, cx + 15, cy - 19, GOLD_L); P(iso.im, cx + 16, cy - 18, GOLD)
    P(iso.im, cx - 17, cy - 14, GOLD)
    legs(True)
    anchor(iso)
    return iso.image()

def dr_scale_frame():
    # Чешуйка Сгаэль: тёмно-синяя, с переливом, в золотой рамке
    W, H = 24, 28
    im, d = flat_canvas(W, H)
    d.rectangle([0, 0, W - 1, H - 1], fill=A((60, 40, 30)), outline=A(OUTLINE))
    d.rectangle([1, 1, W - 2, H - 2], outline=A(GOLD_D))
    d.rectangle([2, 2, W - 3, H - 3], fill=A((200, 190, 160)), outline=A(GOLD_D))
    cx = W // 2
    pts = [(cx - 7, 7), (cx - 3, 4), (cx + 3, 4), (cx + 7, 7), (cx + 7, 14), (cx, 23), (cx - 7, 14)]
    d.polygon(pts, fill=A(NAVY), outline=A(OUTLINE))
    d.polygon([(cx - 5, 8), (cx - 2, 6), (cx, 6), (cx - 3, 15)], fill=A(NAVY_L))
    d.polygon([(cx + 2, 7), (cx + 6, 8), (cx + 6, 13), (cx + 1, 19)], fill=A(NAVY_D))
    d.line([(cx, 6), (cx, 20)], fill=A(NAVY_D))
    for (x, y) in ((cx - 4, 7), (cx - 4, 8), (cx - 3, 9)):
        P(im, x, y, (150, 180, 230))
    # искорка (дар Сгаэль — молнии Вайолет)
    for (x, y) in ((cx + 3, 9), (cx + 2, 10), (cx + 3, 11), (cx + 2, 12)):
        P(im, x, y, (190, 220, 255))
    for k in range(4):
        P(im, 4 + k, 22 - k, (240, 236, 220))
    d.rectangle([cx - 4, H - 4, cx + 4, H - 3], fill=A(GOLD))
    return skew_wall(im)

def dr_eggshell():
    # Скорлупа Андарны: золотые переливчатые осколки и пёрышко
    im = Image.new('RGBA', (20, 24), (0, 0, 0, 0))
    cx, rx = 8.5, 7.5
    zig = [0, 1, 2, 1, 2, 3, 1, 0, 2, 3, 1, 2, 1, 2, 3, 1, 1, 0, 1, 0]
    G0, G1, G2 = GOLD_L, GOLD, GOLD_D
    IN0, IN1, RIM = (190, 150, 70), (140, 100, 40), (255, 248, 210)
    zig2 = [0, 1, 0, 1, 2, 1, 0, 1, 1, 0, 2, 1, 0, 1, 0, 1, 0, 0]
    cy = 9
    for x in range(20):
        u = (x - cx) / rx
        if abs(u) > 1: continue
        s = math.sqrt(1 - u * u)
        back = cy - 2.0 * s; front = cy + 2.0 * s
        bottom = cy + 13.0 * s ** 0.7
        top = back - zig[x]
        for y in range(24):
            if y < top or y > bottom: continue
            fr = front + zig2[x]
            if y < top + 1: c = RIM
            elif y < back: c = IN0
            elif y < fr: c = IN1
            elif y < fr + 1: c = RIM
            else: c = G0 if u < -0.35 else (G1 if u < 0.4 else G2)
            P(im, x, y, c)
    # перелив: розовые, бирюзовые, фиолетовые блики
    for (x, y, c) in ((3, 13, (240, 150, 170)), (4, 15, (120, 210, 200)), (7, 14, (170, 140, 220)), (10, 17, (240, 150, 170)),
                      (12, 13, (120, 210, 200)), (6, 18, (120, 210, 200)), (11, 20, (170, 140, 220)), (13, 16, (240, 150, 170))):
        if im.getpixel((x, y))[3]: P(im, x, y, c)
    # пёрышко торчит из скорлупы (вправо-вверх)
    for k in range(9):
        x, y = 11 + k * 0.8, 8 - k
        P(im, x, y, (250, 240, 200))
        if k > 1:
            P(im, x - 1, y, GOLD); P(im, x + 1, y + 1, (120, 210, 200) if k % 2 else GOLD_L)
    # осколок рядом
    for (x, y) in ((16, 20), (17, 20), (18, 21), (17, 21), (16, 21)):
        P(im, x, y, GOLD)
    P(im, 17, 20, GOLD_L)
    return outline_flat(im)

def dr_flight_map():
    # Карта Наварры: слева зелёная Наварра, справа бурый Поромиэль, горы, красная граница, звезда Басгиата
    W, H = 34, 26
    im, d = flat_canvas(W, H)
    pts = [(1, 3), (8, 2), (16, 3), (24, 2), (33, 4), (32, 12), (33, 23), (22, 24), (13, 25), (5, 24), (0, 22), (1, 11)]
    d.polygon(pts, fill=A(PARCH), outline=A(OUTLINE))
    # Наварра — зелёная (полуостров слева), Поромиэль — бурый справа
    NAV = (128, 156, 96); NAV_D = (96, 122, 70)
    POR = (186, 146, 98); POR_D = (150, 112, 70)
    d.polygon([(3, 6), (10, 4), (17, 6), (19, 10), (17, 16), (19, 21), (12, 22), (6, 21), (3, 15)], fill=A(NAV))
    d.line([(3, 15), (6, 21), (12, 22)], fill=A(NAV_D))
    d.polygon([(20, 5), (30, 6), (31, 14), (30, 21), (21, 22), (19, 16), (21, 10)], fill=A(POR))
    d.line([(31, 14), (30, 21), (21, 22)], fill=A(POR_D))
    # горы вдоль границы
    for (x, y, s) in ((19, 6, 2), (20, 10, 2), (18, 14, 2), (20, 18, 2)):
        d.polygon([(x - s, y + s), (x, y), (x + s, y + s)], fill=A((120, 98, 74)))
        P(im, x, y, (240, 236, 226))
    # красная граница (пунктир)
    for y in range(4, 23):
        if y % 3 != 2:
            P(im, 20 + (1 if 8 < y < 16 else 0), y, (200, 30, 30))
    # море слева
    for (x, y) in ((1, 9), (2, 12), (1, 17), (2, 19)):
        P(im, x, y, (84, 118, 160))
    # Басгиат — чёрная звёздочка/башня
    for (x, y) in ((9, 12), (8, 13), (9, 13), (10, 13), (9, 14), (9, 11)):
        P(im, x, y, OUTLINE)
    P(im, 9, 13, (200, 30, 30))
    # Аретия — точка
    P(im, 14, 8, OUTLINE); P(im, 15, 8, OUTLINE)
    # пометки чернилами на Поромиэле
    for (x, y) in ((24, 9), (26, 12), (25, 17), (28, 15)):
        P(im, x, y, (110, 80, 50))
    big = Image.new('RGBA', (W, H + 6), (0, 0, 0, 0)); big.alpha_composite(im, (0, 6))
    dd = ImageDraw.Draw(big)
    # кинжал Вайолет прибил карту к стене
    dd.line([(14, 6), (17, 13)], fill=A(STEEL_L)); dd.line([(15, 6), (18, 13)], fill=A(STEEL))
    dd.line([(11, 6), (16, 4)], fill=A(GOLD), width=2)
    dd.line([(11, 1), (13, 5)], fill=A(LEATH_D), width=2)
    P(big, 11, 0, GOLD)
    return skew_wall(outline_flat(big))

def dr_bone_stool():
    # Табурет из овечьих костей — «остатки обеда Тэйрна»: ножки-кости, сиденье, овечий череп с закрученными рогами
    iso = Iso(1, 1, 50)
    B, BD, BL = (214, 204, 180), (160, 148, 126), (236, 230, 212)
    def bone_leg(i, j):
        x0, y0 = iso.p(i, j, 0); x1, y1 = iso.p(0.5 + (i - 0.5) * 0.6, 0.5 + (j - 0.5) * 0.6, 20)
        iso.dr.line([(x0, y0), (x1, y1)], fill=A(OUTLINE), width=4)
        iso.dr.line([(x0, y0), (x1, y1)], fill=A(B), width=2)
        for (x, y) in ((x0, y0), (x1, y1)):
            iso.dr.ellipse([x - 2, y - 2, x + 2, y + 1], fill=A(BL), outline=A(OUTLINE))
    bone_leg(0.15, 0.15)
    bone_leg(0.85, 0.15)
    bone_leg(0.15, 0.85)
    bone_leg(0.85, 0.85)
    # сиденье: связанные рёбра
    x, y = iso.p(0.5, 0.5, 20)
    iso.dr.ellipse([x - 15, y - 7, x + 15, y + 7], fill=A(B), outline=A(OUTLINE))
    iso.dr.ellipse([x - 15, y - 9, x + 15, y + 5], fill=A(BL), outline=A(OUTLINE))
    for k in range(-12, 13, 4):
        iso.dr.line([(x + k, y - 8 + abs(k) // 4), (x + k + 2, y + 4 - abs(k) // 4)], fill=A(BD))
    iso.dr.line([(x - 13, y - 2), (x + 13, y - 2)], fill=A(LEATH_D))
    # овечий череп спереди сиденья, закрученные рога
    sx, sy = x - 2, y + 6
    lay = layer(iso); d = ImageDraw.Draw(lay)
    d.polygon([(sx - 5, sy - 3), (sx + 5, sy - 3), (sx + 4, sy + 4), (sx + 2, sy + 9), (sx - 2, sy + 9), (sx - 4, sy + 4)], fill=A(B))
    for side in (-1, 1):
        cxh = sx + side * 7
        d.ellipse([cxh - 4, sy - 5, cxh + 4, sy + 3], fill=A((190, 170, 130)))
    stamp(iso, lay)
    d = iso.dr
    for side in (-1, 1):
        cxh = sx + side * 7
        d.arc([cxh - 3, sy - 4, cxh + 3, sy + 2], 0, 300, fill=A((140, 116, 80)))
        P(iso.im, cxh, sy - 1, (140, 116, 80))
    d.rectangle([sx - 3, sy - 1, sx - 2, sy + 1], fill=A((50, 40, 40))); d.rectangle([sx + 2, sy - 1, sx + 3, sy + 1], fill=A((50, 40, 40)))
    P(iso.im, sx - 1, sy + 7, (70, 58, 50)); P(iso.im, sx + 1, sy + 7, (70, 58, 50))
    P(iso.im, sx - 3, sy - 2, BL)
    # клок шерсти
    for (dx, dy) in ((10, -3), (11, -4), (12, -3), (11, -2)):
        P(iso.im, x + dx, y + dy, (248, 246, 240))
    anchor(iso)
    return iso.image()

def dr_nest_rug():
    iso = Iso(3, 3, 10)
    rnd = random.Random(9)
    lay = layer(iso); d = ImageDraw.Draw(lay)
    c = 1.5
    # основа — круг из веток
    d.polygon([iso.p(*q) for q in floor_ring(iso, c, c, 1.42, 0, 72)], fill=A((96, 66, 40)))
    d.polygon([iso.p(*q) for q in floor_ring(iso, c, c, 1.1, 4, 72)], fill=A(STRAW_D))
    stamp(iso, lay)
    # ветки по кольцу
    for k in range(260):
        a = rnd.random() * 2 * math.pi
        r = 1.12 + rnd.random() * 0.28
        L = 0.15 + rnd.random() * 0.25
        b = a + math.pi / 2 + (rnd.random() - 0.5) * 0.9
        p0 = (c + r * math.cos(a), c + r * math.sin(a), 2 + rnd.random() * 3)
        p1 = (p0[0] + L * math.cos(b), p0[1] + L * math.sin(b), p0[2])
        if math.hypot(p1[0] - c, p1[1] - c) > 1.42: continue
        col = rnd.choice(((122, 86, 52), (86, 58, 36), (148, 108, 66), (70, 46, 30)))
        iso.line(p0, p1, col)
    # солома
    for k in range(220):
        a = rnd.random() * 2 * math.pi
        r = 0.55 + rnd.random() * 0.55
        b = a + math.pi / 2 + (rnd.random() - 0.5) * 0.6
        L = 0.08 + rnd.random() * 0.12
        p0 = (c + r * math.cos(a), c + r * math.sin(a), 4)
        p1 = (p0[0] + L * math.cos(b), p0[1] + L * math.sin(b), 4)
        iso.line(p0, p1, rnd.choice((STRAW, STRAW_L, STRAW_D)))
    # пух в центре
    d = iso.dr
    d.polygon([iso.p(*q) for q in floor_ring(iso, c, c, 0.55, 4, 40)], fill=A((236, 228, 210)))
    for k in range(60):
        a = rnd.random() * 2 * math.pi; r = rnd.random() * 0.55
        x, y = iso.p(c + r * math.cos(a), c + r * math.sin(a), 4)
        P(iso.im, x, y, rnd.choice(((250, 246, 236), (214, 204, 184), (236, 228, 210))))
    # пара пёрышек
    for (i, j, col) in ((1.2, 1.7, GOLD_L), (1.85, 1.35, (120, 210, 200)), (1.5, 1.0, GOLD), (0.95, 1.25, (240, 150, 170))):
        iso.line((i, j, 5), (i + 0.25, j - 0.05, 5), col, 2)
        iso.line((i, j, 5), (i + 0.25, j - 0.05, 5), shade(col, 0.6))
    return iso.image()

def dr_signal_lamp():
    iso = Iso(1, 1, 100)
    c = 0.5
    # задняя нога
    iso.line((c, 0.12, 0), (c, c, 60), DARKW, 2)
    iso.line((0.12, c + 0.2, 0), (c, c, 60), STEEL_D, 2)
    # фонарь
    Z0, Z1 = 58, 82
    i0, i1, j0, j1 = 0.36, 0.64, 0.36, 0.64
    iso.box(i0 - 0.03, j0 - 0.03, Z0 - 4, i1 + 0.03, j1 + 0.03, Z0, STEEL_D, top=STEEL)
    fj(iso, j1, i0, i1, Z0, Z1, EMBER)
    fi(iso, i1, j0, j1, Z0, Z1, (200, 110, 40))
    # пламя
    x, y = iso.p(0.5, j1, Z0)
    iso.dr.polygon([(x - 3, y - 2), (x, y - 13), (x + 3, y - 2)], fill=A(FLAME))
    iso.dr.polygon([(x - 1, y - 2), (x, y - 8), (x + 1, y - 2)], fill=A((255, 246, 200)))
    # решётка
    for k in (0.43, 0.5, 0.57):
        iso.line((k, j1, Z0), (k, j1, Z1), STEEL_D)
    for z in (66, 74):
        iso.line((i0, j1, z), (i1, j1, z), STEEL_D)
        iso.line((i1, j0, z), (i1, j1, z), STEEL_D)
    iso.line((i1, (j0 + j1) / 2, Z0), (i1, (j0 + j1) / 2, Z1), STEEL_D)
    # рамка
    for (i, j) in ((i0, j1), (i1, j1), (i1, j0)):
        iso.line((i, j, Z0), (i, j, Z1), OUTLINE)
    # крышка-пирамида
    iso.box(i0 - 0.03, j0 - 0.03, Z1, i1 + 0.03, j1 + 0.03, Z1 + 3, STEEL_D, top=STEEL)
    top = (c, c, Z1 + 13)
    iso.poly([(i0 - 0.02, j1 + 0.02, Z1 + 3), (i1 + 0.02, j1 + 0.02, Z1 + 3), top], STEEL)
    iso.poly([(i1 + 0.02, j1 + 0.02, Z1 + 3), (i1 + 0.02, j0 - 0.02, Z1 + 3), top], STEEL_D)
    x, y = iso.p(*top)
    iso.dr.ellipse([x - 3, y - 6, x + 3, y], outline=A(OUTLINE))
    iso.dr.ellipse([x - 2, y - 5, x + 2, y - 1], outline=A(STEEL_L))
    # отсвет
    x, y = iso.p(0.5, j1, 70)
    P(iso.im, x - 5, y + 3, FLAME)
    # передние ноги
    iso.line((0.9, c + 0.1, 0), (c, c, Z0 - 4), STEEL_D, 2)
    iso.line((c + 0.2, 0.88, 0), (c, c, Z0 - 4), STEEL_D, 2)
    for (i, j) in ((0.9, 0.6), (0.7, 0.88), (0.12, 0.7), (0.5, 0.12)):
        x, y = iso.p(i, j, 0)
        iso.dr.rectangle([x - 1, y - 1, x + 1, y], fill=A(OUTLINE))
    anchor(iso)
    return iso.image()

def dr_sleeping_dragon():
    iso = Iso(3, 2, 80)
    rnd = random.Random(21)
    ci, cj = 1.5, 1.0
    RI, RJ = 0.82, 0.52
    N = 72
    segs = []
    t0 = math.radians(122)
    for k in range(N):
        f = k / float(N - 1)
        t = t0 + f * math.radians(318)
        rr = 0.9 + 0.3 * f
        i = ci + RI * rr * math.cos(t); j = cj + RJ * rr * math.sin(t)
        r = 17.0 if f < 0.45 else 17.0 - 13.5 * ((f - 0.45) / 0.55) ** 0.8
        x, y = iso.p(i, j, 0)
        segs.append((x, y, r, f, i + j))
    MEMB = (48, 46, 56); MEMB_D = (34, 32, 40)
    HL = (80, 76, 100)
    def body(part):
        lay = layer(iso); d = ImageDraw.Draw(lay)
        fx, fy = iso.p(ci, cj + 0.15, 0)
        d.ellipse([fx - 34, fy - 26, fx + 30, fy + 2], fill=A(BLACK_D))
        for (x, y, r, f, dep) in sorted(part, key=lambda s: s[4]):
            zc = r * 0.85
            d.ellipse([x - r * 1.05, y - zc - r * 0.85, x + r * 1.05, y - zc + r * 0.85], fill=A(BLACK))
            d.ellipse([x - r * 0.95, y - zc + r * 0.1, x + r * 0.9, y - zc + r * 0.85], fill=A(BLACK_D))
            d.ellipse([x - r * 0.8, y - zc - r * 0.75, x + r * 0.45, y - zc - r * 0.05], fill=A(BLACK_L))
            d.ellipse([x - r * 0.5, y - zc - r * 0.6, x - r * 0.1, y - zc - r * 0.35], fill=A(HL))
        for (x, y, r, f, dep) in part[::2]:
            zc = r * 0.85
            P(lay, x - r * 0.3, y - zc - r * 0.2, (96, 92, 116))
            P(lay, x + r * 0.4, y - zc + r * 0.2, BLACK_L)
        stamp(iso, lay)
    body(segs)
    # гребень шипов вдоль спины (на хвосте)
    for k in range(40, N - 2, 4):
        x, y, r, f, dep = segs[k]
        top = y - r * 0.85 - r * 0.85
        iso.dr.polygon([(x - 2, top + 1), (x + 1, top - 5), (x + 2, top + 1)], fill=A(BLACK_L), outline=A(OUTLINE))
        P(iso.im, x, top - 3, GOLD_D)
    # хвост-булава с шипами на конце
    # хвост-моргенштерн: шипастый шар
    x, y, r, f, dep = segs[-1]
    zc = r * 0.85
    mx, my = x - 6, y - zc - 1
    lay = layer(iso); d = ImageDraw.Draw(lay)
    for ang in range(0, 360, 45):
        a_ = math.radians(ang)
        d.polygon([(mx + 4 * math.cos(a_ - 0.5), my + 4 * math.sin(a_ - 0.5)), (mx + 10 * math.cos(a_), my + 10 * math.sin(a_)),
                   (mx + 4 * math.cos(a_ + 0.5), my + 4 * math.sin(a_ + 0.5))], fill=A(BONE_D))
    d.ellipse([mx - 6, my - 6, mx + 6, my + 6], fill=A(BLACK))
    stamp(iso, lay)
    iso.dr.ellipse([mx - 5, my - 5, mx + 1, my + 0], fill=A(BLACK_L))
    P(iso.im, mx - 3, my - 3, HL)
    for ang in range(0, 360, 45):
        a_ = math.radians(ang)
        P(iso.im, mx + 9 * math.cos(a_), my + 9 * math.sin(a_), BONE_L)
    # сложенное крыло на передней дуге
    def top_of(k, lift=0):
        x, y, r, f, dep = segs[k]
        return (x, y - r * 1.7 - lift)
    def side_of(k, s=0.15):
        x, y, r, f, dep = segs[k]
        return (x, y - r * 0.85 + r * s)
    K = lambda f: int(round(f * (N - 1)))
    sh = top_of(K(0.12), 0); el = top_of(K(0.28), 7); wr = top_of(K(0.44), 1)
    trail = [side_of(K(0.45), -0.2), side_of(K(0.38), 0.1), side_of(K(0.3), 0.25), side_of(K(0.22), 0.2), side_of(K(0.15), -0.1)]
    lay = layer(iso); d = ImageDraw.Draw(lay)
    d.polygon([sh, el, wr] + trail, fill=A(MEMB))
    stamp(iso, lay)
    d = iso.dr
    # фестоны по краю: тёмные дуги
    for q in range(len(trail) - 1):
        (x0, y0), (x1, y1) = trail[q], trail[q + 1]
        mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0 - 3
        d.line([(x0, y0), (mx, my), (x1, y1)], fill=A(OUTLINE))
    # золотые прожилки от локтя и запястья
    for (a, b) in ((el, trail[1]), (el, trail[2]), (el, trail[3]), (wr, trail[0]), (sh, trail[4])):
        d.line([(a[0], a[1] + 1), (b[0], b[1] - 2)], fill=A(BLACK_L))
    d.line([sh, el, wr], fill=A(BLACK_L), width=3)
    d.line([sh, el, wr], fill=A(OUTLINE), width=1)
    d.line([(sh[0], sh[1] - 1), (el[0], el[1] - 1), (wr[0], wr[1] - 1)], fill=A(HL))
    d.polygon([(el[0] - 1, el[1] - 1), (el[0] + 2, el[1] - 6), (el[0] + 2, el[1])], fill=A(BONE), outline=A(OUTLINE))
    # голова лежит на передней части кольца, морда влево
    x, y, r, f, dep = segs[0]
    hx, hy = x - 6, y - 6
    lay = layer(iso); d = ImageDraw.Draw(lay)
    # рога назад-вверх
    d.polygon([(hx + 2, hy - 19), (hx + 8, hy - 21), (hx + 22, hy - 30), (hx + 12, hy - 18)], fill=A(BLACK_L))
    d.polygon([(hx + 6, hy - 15), (hx + 12, hy - 15), (hx + 24, hy - 20), (hx + 13, hy - 11)], fill=A(BLACK))
    # череп и морда
    d.polygon([(hx - 30, hy - 9), (hx - 26, hy - 13), (hx - 12, hy - 17), (hx - 2, hy - 21), (hx + 10, hy - 18),
               (hx + 14, hy - 9), (hx + 8, hy - 2), (hx - 6, hy), (hx - 28, hy - 3)], fill=A(BLACK))
    d.polygon([(hx - 26, hy - 13), (hx - 12, hy - 17), (hx - 2, hy - 21), (hx + 6, hy - 19), (hx - 4, hy - 13), (hx - 24, hy - 10)], fill=A(BLACK_L))
    d.line([(hx - 28, hy - 4), (hx - 6, hy - 2)], fill=A(BLACK_D))
    stamp(iso, lay)
    d = iso.dr
    # надбровный гребень
    d.line([(hx - 12, hy - 16), (hx - 2, hy - 20)], fill=A((90, 86, 106)))
    # один глаз приоткрыт: золотой, с вертикальным зрачком, тяжёлое веко сверху
    d.polygon([(hx - 11, hy - 12), (hx - 7, hy - 15), (hx - 2, hy - 14), (hx - 1, hy - 11), (hx - 6, hy - 10)], fill=A(GOLD), outline=A(OUTLINE))
    d.line([(hx - 10, hy - 13), (hx - 3, hy - 15)], fill=A(BLACK_L))
    P(iso.im, hx - 8, hy - 13, GOLD_L); P(iso.im, hx - 9, hy - 12, GOLD_L)
    d.line([(hx - 5, hy - 14), (hx - 5, hy - 11)], fill=A((20, 16, 22)))
    P(iso.im, hx - 3, hy - 12, GOLD_D)
    # шрамы на роге
    for (dx, dy) in ((14, -22), (16, -24), (18, -25)):
        P(iso.im, hx + dx, hy + dy, (120, 116, 132))
    # ноздря и дымок
    P(iso.im, hx - 27, hy - 9, (20, 16, 22)); P(iso.im, hx - 26, hy - 9, (20, 16, 22))
    # клубы дыма из ноздрей
    lay = layer(iso); d2 = ImageDraw.Draw(lay)
    for (dx, dy, rr) in ((-33, -12, 2.5), (-37, -16, 3.5), (-36, -23, 4.5), (-40, -30, 3.5)):
        d2.ellipse([hx + dx - rr, hy + dy - rr, hx + dx + rr, hy + dy + rr], fill=A((150, 150, 160)))
    stamp(iso, lay, (96, 94, 108))
    for (dx, dy) in ((-38, -17), (-37, -24), (-38, -25), (-41, -31), (-34, -13)):
        P(iso.im, hx + dx, hy + dy, (196, 196, 206))
    # клыки
    P(iso.im, hx - 22, hy - 3, BONE_L); P(iso.im, hx - 17, hy - 2, BONE_L)
    # передняя лапа под мордой
    d.polygon([(hx - 8, hy - 1), (hx + 4, hy - 2), (hx + 5, hy + 4), (hx - 9, hy + 4)], fill=A(BLACK_L), outline=A(OUTLINE))
    for k in range(4):
        P(iso.im, hx - 8 + k * 4, hy + 4, BONE)
    # золотые прожилки на чешуе шеи
    for k in range(4):
        P(iso.im, hx + 12 + k * 3, hy - 6 + (k % 2), GOLD_D)
    anchor(iso)
    return iso.image()

# ================================================================ Пограничная застава
def dr_map_table():
    iso = Iso(2, 2, 60)
    I0, I1, J0, J1 = 0.14, 1.86, 0.14, 1.86
    T = 24
    for (i, j) in ((I0 + 0.06, J0 + 0.06), (I1 - 0.16, J0 + 0.06), (I0 + 0.06, J1 - 0.16)):
        iso.box(i, j, 0, i + 0.1, j + 0.1, T - 4, WOOD_D)
    # царга
    iso.box(I0 + 0.06, J0 + 0.06, T - 7, I1 - 0.06, J1 - 0.06, T - 3, DARKW)
    iso.box(I1 - 0.16, J1 - 0.16, 0, I1 - 0.06, J1 - 0.06, T - 4, WOOD_D)
    # столешница из досок
    iso.box(I0, J0, T - 4, I1, J1, T, WOOD, top=WOOD_L)
    for k in range(1, 5):
        i = I0 + k * (I1 - I0) / 5.0
        iso.line((i, J0, T), (i, J1, T), WOOD)
        iso.line((i, J1, T - 4), (i, J1, T), WOOD_D)
    # карта
    iso.poly([(0.44, 0.38, T), (1.5, 0.34, T), (1.56, 1.34, T), (0.48, 1.42, T)], PARCH, PARCH_D)
    for (a, b) in (((0.6, 0.6), (0.9, 0.7)), ((0.9, 0.7), (1.1, 1.0)), ((1.1, 1.0), (1.35, 1.15))):
        iso.line((a[0], a[1], T), (b[0], b[1], T), (150, 116, 72))
    iso.line((0.55, 1.2, T), (1.4, 0.55, T), (84, 118, 160))
    rnd = random.Random(4)
    for k in range(9):
        i, j = 0.6 + rnd.random() * 0.8, 0.5 + rnd.random() * 0.8
        x, y = iso.p(i, j, T)
        P(iso.im, x, y, PARCH_D)
    # фишки
    for (i, j, c) in ((0.7, 0.8, CRIM), (0.85, 1.1, CRIM), (1.25, 0.6, NAVY_L), (1.3, 0.9, NAVY_L), (1.05, 0.55, GOLD)):
        x, y = iso.p(i, j, T)
        iso.dr.rectangle([x - 1, y - 3, x + 1, y], fill=A(c), outline=A(OUTLINE))
        P(iso.im, x, y - 2, shade(c, 1.3))
    # свеча
    cyl(iso, 1.62, 0.4, T, T + 3, 4, (180, 150, 90))
    cyl(iso, 1.62, 0.4, T + 3, T + 11, 2, (236, 230, 210))
    x, y = iso.p(1.62, 0.4, T + 11)
    P(iso.im, x, y - 2, FLAME); P(iso.im, x, y - 3, FLAME); P(iso.im, x, y - 4, (255, 246, 200)); P(iso.im, x, y - 1, EMBER)
    # кружка
    cyl(iso, 0.4, 1.55, T, T + 6, 3, STEEL)
    anchor(iso)
    return iso.image()

def dr_arrow_barrel():
    iso = Iso(1, 1, 70)
    x, y = iso.p(0.5, 0.5, 0)
    rnd = random.Random(8)
    # стрелы сзади (торчат из бочки)
    arrows = []
    for k in range(9):
        dx = rnd.randint(-9, 9); dz = rnd.randint(-2, 3)
        lean = rnd.uniform(-5, 5)
        top = 42 + rnd.randint(0, 6)
        arrows.append((dx, dz, lean, top))
    arrows.sort(key=lambda a: a[1])
    lay = layer(iso)
    lathe(lay, x, y, [(0, 12), (6, 14), (15, 15), (24, 14), (30, 12)], WOOD, top=(50, 34, 26))
    stamp(iso, lay)
    d = iso.dr
    # клёпки-доски
    for dx in (-8, -3, 2, 7):
        d.line([(x + dx, y - 28 + 6), (x + dx, y + 3)], fill=A(WOOD_D))
    # обручи
    for z in (6, 24):
        r = 14 if z == 6 else 14
        d.arc([x - r - 1, y - z - r / 2.0, x + r + 1, y - z + r / 2.0], 0, 180, fill=A(STEEL_D), width=2)
    # стрелы
    for dx, dz, lean, top in arrows:
        bx, by = x + dx * 0.8, y - 30 + dz
        tx, ty = bx + lean, y - top
        d.line([(bx, by), (tx, ty)], fill=A(OUTLINE), width=3)
        d.line([(bx, by), (tx, ty)], fill=A((120, 90, 56)))
        d.polygon([(tx - 2, ty + 1), (tx, ty - 2), (tx + 2, ty + 1), (tx + 1, ty + 4), (tx - 1, ty + 4)], fill=A(BLACK_L), outline=A(OUTLINE))
        P(iso.im, tx, ty, (120, 116, 132))
    # край бочки поверх
    d.ellipse([x - 12, y - 30 - 6, x + 12, y - 30 + 6], outline=A(OUTLINE))
    d.arc([x - 11, y - 30 - 5, x + 11, y - 30 + 5], 0, 180, fill=A(WOOD_L))
    anchor(iso)
    return iso.image()

def dr_border_flag():
    # Флаг Тиррендора: тёмно-синий, серебряный дракон
    W, H = 20, 42
    im, d = flat_canvas(W + 4, H + 6)
    d.rectangle([0, 1, W + 3, 3], fill=A(DARKW), outline=A(OUTLINE))
    P(im, 0, 0, STEEL_L); P(im, W + 3, 0, STEEL_L)
    ox = 2
    d.polygon([(ox, 4), (ox + W - 1, 4), (ox + W - 1, H), (ox + W // 2, H - 7), (ox, H)], fill=A(NAVY_D), outline=A(OUTLINE))
    d.line([(ox + 1, 5), (ox + 1, H - 2)], fill=A(NAVY))
    d.line([(ox + W - 3, 5), (ox + W - 3, H - 3)], fill=A((20, 26, 52)))
    d.line([(ox + 2, 6), (ox + W - 3, 6)], fill=A(STEEL_L))
    drag = [
        "......s..s......",
        "......ssss......",
        "s.....ssss.....s",
        "ss.....ss.....ss",
        "sss...ssss...sss",
        "ssss.ssssss.ssss",
        ".ssssssssssssss.",
        "..ssssssssssss..",
        "...s.ssssss.s...",
        "......ssss......",
        "......ssss......",
        ".......ss.......",
        "........ss..s...",
        ".........sss....",
    ]
    SIL, SIL_L, SIL_D = (190, 198, 214), (236, 240, 248), (130, 138, 158)
    em = Image.new('RGBA', (16, 14), (0, 0, 0, 0))
    for y, row in enumerate(drag):
        for x, ch in enumerate(row):
            if ch == 's': P(em, x, y, SIL)
    for (x, y) in ((7, 3), (8, 3), (7, 6), (8, 7), (3, 5), (12, 5), (1, 3), (14, 3)):
        P(em, x, y, SIL_L)
    for (x, y) in ((9, 8), (10, 7), (5, 7), (8, 10)):
        P(em, x, y, SIL_D)
    P(em, 7, 1, NAVY_D); P(em, 8, 1, NAVY_D)
    out = skew_wall(im)
    ex = ox + 2
    out.alpha_composite(em, (ex, 10 + (im.width - 1 - (ex + 8)) // 2))
    return out

def dr_ward_pebble():
    im, d = flat_canvas(18, 15)
    d.polygon([(1, 9), (3, 4), (8, 1), (13, 2), (16, 6), (16, 11), (12, 14), (4, 14)], fill=A(STONE))
    d.polygon([(3, 4), (8, 1), (13, 2), (10, 6), (4, 7)], fill=A(STONE_L))
    d.polygon([(16, 6), (16, 11), (12, 14), (11, 9)], fill=A(STONE_D))
    # руна
    for (x, y) in ((7, 6), (7, 7), (7, 8), (7, 9), (7, 10), (8, 7), (9, 8), (8, 9), (10, 6)):
        P(im, x, y, GOLD_L)
    for (x, y) in ((6, 6), (6, 10), (8, 6), (10, 7), (9, 9), (8, 10)):
        if im.getpixel((x, y))[:3] != GOLD_L: P(im, x, y, GOLD_D)
    P(im, 14, 12, (92, 118, 70)); P(im, 13, 13, (92, 118, 70))
    return outline_flat(im)

def dr_bedroll():
    iso = Iso(1, 1, 40)
    rr = 8
    i0, i1 = 0.16, 0.84
    jc = 0.55
    BL = (176, 156, 116)
    lay = layer(iso); d = ImageDraw.Draw(lay)
    steps = 40
    for s in range(steps + 1):
        i = i0 + (i1 - i0) * s / float(steps)
        pts = [iso.p(i, jc + rr * math.cos(t) / 30.0, rr + rr * math.sin(t)) for t in [2 * math.pi * k / 20 for k in range(20)]]
        d.polygon(pts, fill=A(BL))
    stamp(iso, lay)
    # светлая верхняя линия и тень снизу
    iso.line((i0, jc - 0.05, 2 * rr - 1), (i1, jc - 0.05, 2 * rr - 1), shade(BL, 1.25))
    iso.line((i0, jc + 0.12, rr - 4), (i1, jc + 0.12, rr - 4), shade(BL, 0.75))
    iso.line((i0, jc + 0.1, 2), (i1, jc + 0.1, 2), shade(BL, 0.6))
    # торец со спиралью
    disc_i(iso, i1, jc, rr, rr, shade(BL, 0.85))
    x, y = iso.p(i1, jc, rr)
    for (dx, dy) in ((0, 0), (1, 0), (1, 1), (0, 2), (-1, 2), (-2, 1), (-2, 0), (-2, -1), (-1, -2), (0, -3), (2, -3), (3, -2), (3, 0), (3, 2), (2, 4)):
        P(iso.im, x + dx, y + dy, CRIM)
    # подпалины (Рессон горел)
    rnd = random.Random(13)
    for (ii, zz, rr_) in ((0.24, 11, 4), (0.56, 7, 5), (0.74, 13, 3), (0.42, 3, 3)):
        x, y = iso.p(ii, jc + 0.2, zz)
        for k in range(18):
            dx, dy = rnd.randint(-rr_, rr_), rnd.randint(-rr_ // 2 - 1, rr_ // 2 + 1)
            if dx * dx + dy * dy * 3 <= rr_ * rr_ + 2:
                P(iso.im, x + dx, y + dy, rnd.choice(((40, 36, 32), (58, 50, 40), (30, 26, 24))))
        P(iso.im, x + rr_, y, EMBER); P(iso.im, x - rr_ + 1, y + 1, (200, 90, 40))
    # ремни
    for i in (0.32, 0.66):
        pts = [iso.p(i, jc + (rr + 1) * math.cos(t) / 30.0, rr + (rr + 1) * math.sin(t)) for t in [math.radians(a) for a in range(-100, 100, 10)]]
        iso.dr.line(pts, fill=A(LEATH_D), width=2)
        x, y = iso.p(i, jc + (rr + 1) / 30.0, rr)
        iso.dr.rectangle([x - 1, y - 1, x + 1, y + 1], fill=A(GOLD), outline=A(OUTLINE))
    # котелок сверху
    x, y = iso.p(0.48, jc - 0.02, 2 * rr - 2)
    lay = layer(iso)
    lathe(lay, x, y, [(0, 5), (3, 7), (7, 7)], STEEL_D, top=(30, 30, 36))
    stamp(iso, lay)
    iso.dr.arc([x - 7, y - 16, x + 7, y - 4], 180, 360, fill=A(OUTLINE))
    P(iso.im, x - 5, y - 5, STEEL_L)
    anchor(iso)
    return iso.image()

def dr_ward_stone():
    iso = Iso(1, 1, 110)
    # стоящий камень: сужается кверху, скошенная вершина
    b = (0.24, 0.76, 0.28, 0.72)
    t = (0.32, 0.68, 0.36, 0.66)
    Zt = 84
    L = [(b[0], b[3], 0), (b[1], b[3], 0), (t[1], t[3], Zt - 4), (0.5, t[3], Zt + 8), (t[0], t[3], Zt)]
    R = [(b[1], b[3], 0), (b[1], b[2], 0), (t[1], t[2], Zt - 10), (t[1], t[3], Zt - 4)]
    T = [(t[0], t[3], Zt), (0.5, t[3], Zt + 8), (t[1], t[3], Zt - 4), (t[1], t[2], Zt - 10), (0.5, t[2], Zt + 4), (t[0], t[2], Zt + 2)]
    iso.poly(L, STONE)
    iso.poly(R, STONE_D)
    iso.poly(T, STONE_L)
    # сколы и трещины
    iso.line((0.36, b[3] - 0.02, 30), (0.42, b[3] - 0.03, 44), STONE_D)
    iso.line((b[1] - 0.02, 0.4, 20), (b[1] - 0.04, 0.5, 34), (64, 66, 76))
    # вязь рун — золотые, со свечением
    runes = [
        [(0, 0), (0, 6), (2, 3), (4, 6), (4, 0)],
        [(0, 0), (4, 3), (0, 6)],
        [(2, 0), (2, 6), (0, 2), (4, 4)],
        [(0, 6), (2, 0), (4, 6), (1, 3), (3, 3)],
    ]
    zz = 64
    glow = (120, 190, 255)
    for n, rn in enumerate(runes):
        x0, y0 = iso.p(0.5, b[3] - 0.03 - n * 0.008, zz)
        x0 -= 2; y0 -= 3
        pts = [(x0 + px_, y0 + py_) for (px_, py_) in rn]
        iso.dr.line(pts, fill=A((50, 100, 180)), width=3)
        iso.dr.line(pts, fill=A((200, 236, 255)), width=1)
        zz -= 13
    # свечение у основания
    rnd = random.Random(6)
    for k in range(12):
        x, y = iso.p(b[0] + rnd.random() * (b[1] - b[0]), b[3], rnd.randint(1, 5))
        P(iso.im, x, y, (92, 118, 70) if k % 3 else (120, 150, 86))
    for k in range(6):
        x, y = iso.p(0.5, b[3], 66 - k * 12)
        P(iso.im, x - 4, y, glow); P(iso.im, x + 4, y + 1, glow)
    anchor(iso)
    return iso.image()

def dr_staff_trophy():
    W, H = 30, 40
    im, d = flat_canvas(W, H)
    cx = W // 2
    # щит: тёмная сталь по краю, дерево внутри
    sh = [(4, 9), (cx, 6), (W - 5, 9), (W - 5, 23), (cx, H - 3), (4, 23)]
    d.polygon(sh, fill=A(STEEL_D), outline=A(OUTLINE))
    d.polygon([(6, 10), (cx, 8), (W - 7, 10), (W - 7, 22), (cx, H - 6), (6, 22)], fill=A(WOOD))
    d.polygon([(cx, 8), (W - 7, 10), (W - 7, 22), (cx, H - 6)], fill=A(WOOD_D))
    for (x, y) in ((6, 10), (W - 7, 10), (6, 22), (W - 7, 22), (cx, H - 6), (cx, 8)):
        P(im, x, y, STEEL_L)
    # кинжал: от левого верха к правому низу
    d.line([(7, 9), (23, 31)], fill=A(OUTLINE), width=4)
    d.line([(7, 9), (23, 31)], fill=A(STEEL_L), width=2)
    d.line([(8, 9), (23, 30)], fill=A(STEEL))
    d.line([(3, 13), (10, 6)], fill=A(OUTLINE), width=4)
    d.line([(3, 13), (10, 6)], fill=A(GOLD), width=2)
    d.line([(2, 4), (5, 8)], fill=A(OUTLINE), width=4)
    d.line([(2, 4), (5, 8)], fill=A(LEATH_D), width=2)
    P(im, 1, 3, GOLD)
    # сломанный чёрный посох: от правого верха вниз, с изломом посередине
    d.line([(25, 6), (16, 19)], fill=A(OUTLINE), width=4)
    d.line([(25, 6), (16, 19)], fill=A(BLACK), width=2)
    d.line([(13, 23), (6, 34)], fill=A(OUTLINE), width=4)
    d.line([(13, 23), (6, 34)], fill=A(BLACK), width=2)
    P(im, 16, 20, BLACK_L); P(im, 13, 22, BLACK_L)
    d.line([(24, 7), (17, 17)], fill=A(BLACK_L))
    # погасший кристалл на навершии
    d.polygon([(23, -1), (28, -1), (30, 4), (28, 9), (23, 8), (21, 3)], fill=A((96, 76, 116)), outline=A(OUTLINE))
    d.polygon([(23, 0), (26, 0), (24, 5), (22, 3)], fill=A((134, 112, 156)))
    d.line([(26, 1), (25, 4), (27, 7)], fill=A((50, 38, 60)))
    P(im, 28, 5, (66, 48, 84)); P(im, 24, 1, (176, 156, 196))
    # оплётка у навершия
    P(im, 23, 8, GOLD_D); P(im, 24, 9, GOLD_D)
    return skew_wall(outline_flat(im))

def dr_bone_skull():
    iso = Iso(2, 2, 100)
    # постамент
    iso.box(0.14, 0.14, 0, 1.86, 1.86, 6, STONE_D, top=STONE)
    iso.box(0.26, 0.26, 6, 1.74, 1.74, 16, STONE, top=STONE_L)
    iso.box(0.2, 0.2, 16, 1.8, 1.8, 20, STONE_D, top=STONE)
    for i in (0.6, 1.0, 1.4):
        iso.line((i, 1.74, 6), (i, 1.74, 16), STONE_D)
        iso.line((1.74, i, 6), (1.74, i, 16), (64, 66, 76))
    rnd = random.Random(12)
    for k in range(14):
        x, y = iso.p(0.3 + rnd.random() * 1.4, 1.74, 7 + rnd.randint(0, 8))
        P(iso.im, x, y, STONE_L if k % 2 else STONE_D)
    cx, cy = iso.p(1.0, 1.05, 20)
    S = 0.9
    def q(pts): return [(cx + x * S, cy + y * S) for (x, y) in pts]
    def horn(a, c, b, r0, col, colD):
        lay = layer(iso); d = ImageDraw.Draw(lay)
        pts = []
        for k in range(30):
            t = k / 29.0
            x = (1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0]
            y = (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1]
            pts.append((cx + x * S, cy + y * S, r0 * (1 - t) + 0.8))
        for (x, y, r) in pts:
            d.ellipse([x - r, y - r, x + r, y + r], fill=A(col))
        for k, (x, y, r) in enumerate(pts):
            if r > 1.5:
                P(lay, x - r * 0.3, y - r * 0.6, BONE_L)
            if k % 4 == 2 and r > 2:
                P(lay, x + r * 0.5, y + r * 0.4, colD); P(lay, x + r * 0.2, y + r * 0.7, colD)
        stamp(iso, lay)
    horn((12, -33), (38, -40), (46, -66), 5.5, BONE_D, (130, 124, 116))
    # череп
    lay = layer(iso); d = ImageDraw.Draw(lay)
    d.polygon(q([(-38, -3), (-10, 1), (14, -1), (18, -7), (8, -9), (-34, -8)]), fill=A(BONE_D))   # нижняя челюсть
    d.polygon(q([(-44, -12), (-42, -18), (-22, -23), (-8, -29), (4, -35), (18, -35), (28, -29), (31, -19),
                 (25, -11), (14, -9), (-4, -10), (-20, -10), (-42, -9)]), fill=A(BONE))
    stamp(iso, lay)
    d = iso.dr
    d.polygon(q([(-41, -17), (-22, -22), (-8, -28), (4, -34), (18, -34), (16, -31), (4, -30), (-8, -25), (-22, -20), (-40, -15)]), fill=A(BONE_L))
    d.polygon(q([(31, -19), (25, -11), (14, -9), (15, -15), (25, -21)]), fill=A(BONE_D))
    d.polygon(q([(-38, -3), (-10, 1), (14, -1), (14, -3), (-10, -1), (-36, -5)]), fill=A((140, 134, 126)))
    # зубы: верхний ряд вниз, нижний вверх
    for x in range(-39, 10, 4):
        d.polygon(q([(x - 1, -10), (x + 1, -10), (x, -6)]), fill=A((244, 240, 228)), outline=A(OUTLINE))
    for x in range(-34, 8, 5):
        d.polygon(q([(x - 1, -6), (x + 1, -6), (x, -9)]), fill=A((226, 220, 204)))
    # глазница с золотыми углями
    d.polygon(q([(-9, -24), (2, -28), (7, -21), (1, -15), (-8, -17)]), fill=A((30, 24, 26)), outline=A(OUTLINE))
    ex, ey = cx - 1 * S, cy - 21 * S
    d.rectangle([ex - 1, ey - 1, ex + 1, ey + 1], fill=A(VIOLET))
    P(iso.im, ex, ey, (220, 180, 255)); P(iso.im, ex - 2, ey + 2, (110, 60, 150)); P(iso.im, ex + 2, ey - 1, (110, 60, 150)); P(iso.im, ex - 3, ey - 1, (80, 40, 110))
    # височное окно и скула
    d.polygon(q([(10, -27), (17, -28), (20, -21), (13, -19)]), fill=A((54, 46, 46)), outline=A(OUTLINE))
    d.line(q([(-6, -13), (12, -14)]), fill=A(BONE_D))
    # ноздря
    d.polygon(q([(-40, -16), (-36, -17), (-36, -14), (-39, -14)]), fill=A((40, 32, 32)))
    # шипы по затылку
    for (x, y) in ((22, -34), (27, -30), (30, -24)):
        d.polygon(q([(x - 2, y + 1), (x + 4, y - 3), (x + 1, y + 3)]), fill=A(BONE_D), outline=A(OUTLINE))
    # трещины
    d.line(q([(-2, -32), (2, -27)]), fill=A(BONE_D))
    d.line(q([(-26, -20), (-22, -15), (-24, -12)]), fill=A(BONE_D))
    # угли на постаменте у челюсти
    horn((22, -28), (52, -30), (60, -54), 6.5, BONE, BONE_D)
    anchor(iso)
    return iso.image()

# ================================================================ сборка
FLOOR = [dr_dummy, dr_weapon_rack, dr_bunk, dr_archive_shelf, dr_bell,
         dr_saddle_stand, dr_bone_stool, dr_signal_lamp, dr_sleeping_dragon,
         dr_map_table, dr_arrow_barrel, dr_bedroll, dr_ward_stone, dr_bone_skull]
CARPET = [dr_mat, dr_nest_rug]
SMALL = [dr_eggshell, dr_ward_pebble]
WALL = [dr_banner, dr_rank_board, dr_scale_frame, dr_flight_map, dr_border_flag, dr_staff_trophy]

def build():
    ra = RoomAtlas()
    for f in FLOOR + CARPET + SMALL:
        ra.add(f.__name__, f())
    for f in WALL:
        im = f()
        if 'views' in im.info:
            l, r = im.info['views']()
            b = r.getbbox()
            ra.items.append((f.__name__ + '_r', r.crop(b)))
            ra.items.append((f.__name__ + '_l', l.crop((l.width - b[2], b[1], l.width - b[0], b[3]))))
        else:
            ra.add_wall(f.__name__, im)
    d = out_dir('dragons')
    n = ra.save(os.path.join(d, 'room.png'), os.path.join(d, 'room.txt'))
    print('room', n)
    return ra

if __name__ == '__main__':
    build()
