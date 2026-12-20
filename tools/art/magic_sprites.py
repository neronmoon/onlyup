# Монстры, боссы и иконки сезона «Школа магии»: маски материалов -> объём, свет, контур, анимация (pixkit.py). Собирает tools/art/magic.py.
import math
from PIL import Image
from pixkit import Scene as _Scene, Layer as _Layer, Mat, ramp, mix, bright

# ---------------------------------------------------------------- холст с запасом
# Рисуем в логических координатах кадра (SIZES), но на холсте с полями PAD: то, что вылезает за кадр
# (крылья, волосы, оружие на вдохе), не срезается. anim()/icon() потом берут кадр SIZES и расширяют
# его по общему для всех кадров bbox: сверху и по бокам остаётся ≥1 px пустоты.
PAD = 10

class Layer(_Layer):
    def __init__(self, W, H, dx=0, dy=0, cast=True, edge=False, ox=0, oy=0):
        _Layer.__init__(self, W, H, dx, dy, cast, edge)
        self.ox, self.oy = ox, oy
    def set(self, x, y, ch): _Layer.set(self, x + self.ox, y + self.oy, ch)
    def get(self, x, y): return _Layer.get(self, int(round(x)) + self.ox, int(round(y)) + self.oy)
    def g_erase(self, x, y): _Layer.g_erase(self, x + self.ox, y + self.oy)
    def recolor(self, a, b, box=None):
        if box: box = (box[0] + self.ox, box[1] + self.oy, box[2] + self.ox, box[3] + self.oy)
        return _Layer.recolor(self, a, b, box)
    def shift_rows(self, fn): return _Layer.shift_rows(self, lambda y: fn(y - self.oy))
    def shift_cols(self, fn): return _Layer.shift_cols(self, lambda x: fn(x - self.ox))
    def erase(self, fn): return _Layer.erase(self, lambda x, y: fn(x - self.ox, y - self.oy))

class Scene(_Scene):
    def __init__(self, W, H, materials, light=(-0.55, -1.0)):
        _Scene.__init__(self, W + 2 * PAD, H + 2 * PAD, materials, light)
        self.LW, self.LH = W, H
    def layer(self, dx=0, dy=0, cast=True, edge=False):
        L = Layer(self.W, self.H, dx, dy, cast, edge, PAD, PAD); self.layers.append(L); return L
    def px(self, x, y, col, a=255): _Scene.px(self, x + PAD, y + PAD, col, a)
    def glow(self, x, y, col, r=1, a=110): _Scene.glow(self, x + PAD, y + PAD, col, r, a)
    def part(self, x, y, col, a=255): _Scene.part(self, x + PAD, y + PAD, col, a)
    def mist(self, x, y, col, a=90): _Scene.mist(self, x + PAD, y + PAD, col, a)

def fit(ims, W, H):
    """Кадры с полями PAD -> кадр W x H, расширенный по общему bbox: сверху и по бокам ≥1 px пустоты, снизу — без среза."""
    box = None
    for im in ims:
        b = im.getbbox()
        if b: box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    x0, y0, x1, y1 = PAD, PAD, PAD + W, PAD + H
    if box:
        x0 = min(x0, box[0] - 1); y0 = min(y0, box[1] - 1)
        x1 = max(x1, box[2] + 1); y1 = max(y1, box[3])
    x0, y0 = max(0, x0), max(0, y0)
    return [im.crop((x0, y0, x1, y1)) for im in ims]

SIZES = {
 'mg_book': (24, 18), 'mg_inkling': (17, 23), 'mg_shusher': (23, 20), 'mg_bookworm': (20, 14), 'mg_gargoyle': (19, 22),
 'mg_mimicbook': (20, 16), 'mg_quill': (17, 21), 'mg_ghost': (20, 24), 'mg_vine': (20, 17), 'mg_pod': (16, 20),
 'mg_bramble': (18, 18), 'mg_toad': (19, 15), 'mg_wisp': (13, 19), 'mg_wolf': (16, 22), 'mg_armor': (17, 21),
 'mg_portrait': (18, 18), 'mg_duelist': (17, 21), 'mg_acolyte': (20, 20),
 'mg_bookgolem': (32, 32), 'mg_archivist': (28, 32), 'mg_strangler': (30, 28), 'mg_packlord': (27, 29),
 'mg_stoneguard': (41, 26), 'mg_phantom': (30, 28), 'mg_keeper': (36, 27), 'mg_rootking': (36, 18), 'mg_darkmaster': (34, 26),
}

# ---------------------------------------------------------------- палитра материалов
def R(c, **kw): return ramp(c, **kw)
RAMPS = {
    'skin': [(92, 44, 40), (184, 116, 88), (228, 168, 128), (246, 204, 164), (255, 232, 204)],
    'sallow': [(66, 50, 40), (150, 128, 96), (196, 178, 136), (222, 208, 168), (240, 232, 200)],
    'pale': [(54, 56, 70), (150, 162, 168), (206, 216, 210), (234, 240, 232), (252, 255, 250)],
    'black': [(16, 12, 24), (36, 32, 50), (60, 56, 80), (94, 92, 124), (140, 144, 180)],
    'hairblk': [(14, 12, 20), (28, 26, 38), (44, 42, 58), (72, 76, 100), (110, 120, 150)],
    'wood': [(54, 30, 22), (110, 66, 40), (152, 98, 58), (190, 136, 82), (226, 186, 120)],
    'gold': [(92, 52, 24), (176, 112, 36), (226, 170, 58), (250, 214, 104), (255, 246, 196)],
    'silver': [(40, 42, 60), (104, 110, 134), (160, 168, 188), (208, 214, 228), (250, 252, 255)],
    'fur': [(58, 30, 20), (118, 70, 40), (160, 104, 60), (196, 144, 90), (226, 186, 132)],
    'redc': [(70, 16, 24), (140, 30, 38), (196, 52, 52), (230, 98, 80), (255, 170, 140)],
    'lilac': [(50, 26, 74), (104, 56, 148), (150, 96, 200), (192, 148, 232), (230, 208, 250)],
    'blond': [(110, 70, 20), (196, 140, 44), (240, 196, 80), (255, 230, 130), (255, 250, 210)],
    'stone': [(40, 40, 52), (88, 90, 106), (132, 134, 148), (172, 174, 184), (210, 212, 220)],
    'dement': [(12, 10, 18), (30, 30, 40), (48, 48, 60), (78, 80, 98), (118, 124, 146)],
    'bone': [(52, 50, 58), (120, 118, 122), (170, 168, 164), (206, 204, 196), (236, 234, 226)],
    'snake': [(16, 40, 28), (36, 84, 52), (64, 128, 72), (110, 170, 96), (180, 220, 150)],
    'green': [(20, 50, 30), (40, 100, 52), (70, 150, 70), (130, 200, 96), (200, 240, 160)],
    'teeth': [(110, 96, 80), (200, 190, 170), (236, 230, 214), (250, 248, 240), (255, 255, 255)],
    'tongue': [(80, 20, 30), (150, 40, 56), (200, 70, 80), (230, 120, 120), (255, 180, 170)],
    'leather': [(46, 22, 20), (92, 48, 34), (130, 76, 50), (168, 110, 70), (200, 150, 100)],
    'mauve': [(38, 24, 30), (70, 46, 52), (102, 72, 74), (138, 108, 104), (176, 150, 140)],
}
GLOW = {
    'avada': (130, 255, 140), 'avada2': (40, 200, 80), 'stup': (255, 96, 70), 'stup2': (255, 200, 120),
    'lumos': (255, 252, 214), 'blue': (150, 220, 255), 'fire': (255, 200, 80), 'fire2': (255, 120, 40),
    'eyered': (255, 40, 40), 'eyeyel': (255, 230, 80), 'white': (255, 255, 255), 'cold': (190, 230, 255),
}
def M(name, **kw): return Mat(RAMPS[name], **kw)
def T(name, t, **kw):
    """Плоский тон t (0 линия .. 4 блик) из рампы — для лиц и мелких деталей, где тон ставится руками."""
    return Mat(RAMPS[name], flat=True, bias=t - 2, **kw)

def sin(i, k=1, ph=0.0): return math.sin(i * math.pi / 2 * k + ph)
def cos(i, k=1, ph=0.0): return math.cos(i * math.pi / 2 * k + ph)

# ================================================================ СНЕГГ (mg_phantom 30x28)
def snape(i):
    W, H = SIZES['mg_phantom']
    robe = M('black', dither=False); fold = robe.var(-1); hi = robe.var(1)
    sc = Scene(W, H, {
        'r': robe, 'f': fold, 'R': hi, 'c': M('black', dither=False, hilite=False), 'C': M('black', bias=-1, dither=False),
        'K': T('hairblk', 1), 'h': T('hairblk', 2), 'H': T('hairblk', 3), 'G': T('hairblk', 4),
        'L': T('sallow', 3), 's': T('sallow', 2), 'S': T('sallow', 1), 'Z': T('sallow', 0),
        'w': M('wood', hilite=False), 'q': T('sallow', 2),
        'E': Mat([(10, 8, 12)] * 5, flat=True), 'n': T('sallow', 0), 'm': Mat([(96, 60, 56)] * 5, flat=True),
    })
    # плащ сзади: развевается влево, волнистый край
    cl = sc.layer(cast=False)
    wv = [0, 1, 2, 1][i]
    pts = [(15, 10), (11, 11), (7, 14 - wv), (3, 16 - wv), (0, 19 - wv), (2, 21 - wv), (0, 24 - wv // 2), (4, 25), (6, 27), (15, 27)]
    cl.poly(pts, 'c')
    for k in range(3):
        cl.line(9 - k * 3, 14 + k * 2 - wv, 11 - k, 27, 'C')
    # тело-мантия
    b = sc.layer()
    b.poly([(13, 11), (20, 11), (21, 15), (22, 21), (24, 27), (9, 27), (10, 21), (11, 15)], 'r')
    b.line(17, 13, 17, 27, 'f')
    b.line(12, 18, 11, 27, 'f'); b.line(21, 19, 22, 27, 'f')
    b.line(16, 13, 16, 26, 'R')
    for y in range(13, 24, 2): sc.px(17, y, (120, 124, 160))
    # рука с палочкой вперёд
    a = sc.layer()
    ay = [0, 0, -1, -1][i]
    a.path([(19, 13), (23, 14 + ay), (25, 14 + ay)], 'r', w=3, w1=2.6)
    a.set(26, 14 + ay, 'q'); a.set(26, 13 + ay, 'q'); a.set(27, 14 + ay, 'q')
    a.line(27, 13 + ay, 29, 11 + ay, 'w')
    # голова: сальные волосы-шторы до плеч, длинный крючковатый нос, жёлтая кожа
    hd = sc.layer(dy=[0, 0, 0, 1][i])
    hd.ascii(11, 0, """
    ...KhhhhK..
    ..KhHGHhhK.
    .KhHhhhhhhK
    .KhHLLsshhK
    .KhLLsssShK
    .KhEELsEEhK
    .KhLLLsSShK
    .KhLLLnSShK
    .Kh.LsSS.hK
    .KhKsmmSKhK
    .KhK.SS.hhK
    .KhK....KhK
    """)
    sc.px(16, 12, (236, 236, 230)); sc.px(17, 12, (196, 196, 204))
    # кончик палочки: заклинание
    tx, ty = 29, 11 + ay
    sc.glow(tx, ty, GLOW['stup'] if i % 2 == 0 else GLOW['stup2'], r=1, a=160)
    sp = [((28, 9), (27, 8)), ((29, 8), (27, 10)), ((28, 7), (26, 9)), ((29, 9), (28, 6))]
    for sx, sy in sp[i]: sc.part(sx, sy + ay, GLOW['stup2'], 220)
    return sc.render(rim=(120, 140, 200), rim_k=0.45)

# ================================================================ ДЕМЕНТОР (mg_shusher 23x20)
def dementor(i):
    W, H = SIZES['mg_shusher']
    cl = M('dement', dither=False); cf = cl.var(-1)
    sc = Scene(W, H, {'c': cl, 'f': cf, 't': Mat(RAMPS['dement'], bias=-1, dither=False, flat=True),
                      'b': T('bone', 3), 'B': T('bone', 2), 'n': T('bone', 1), 'v': Mat([(4, 4, 8)] * 5, flat=True)})
    bob = [0, -1, -1, 0][i]
    body = sc.layer(dy=bob)
    # остроконечный капюшон, наклонён вперёд
    body.poly([(9, 0), (13, 1), (15, 5), (15, 8), (7, 8), (7, 4)], 'c')
    # широкий балахон
    body.poly([(7, 6), (15, 6), (18, 11), (19, 14), (3, 14), (4, 11)], 'c')
    body.line(9, 9, 7, 14, 'f'); body.line(14, 9, 16, 14, 'f'); body.line(11, 9, 11, 14, 'f')
    # пустой капюшон
    body.ellipse(11.5, 5, 2, 2.5, 'v')
    # рваный подол — лоскуты разной длины колышутся
    lens = [4, 6, 3, 5, 6, 3, 5, 4]
    for k, x in enumerate(range(3, 19, 2)):
        L = lens[k]
        sw = int(round(1.3 * sin(i, 1, k * 1.1)))
        body.path([(x, 13), (x + 1, 13), (x + sw, 13 + L)], 't', w=1.6, w1=1)
    # костлявые руки тянутся вперёд-вверх, длинные пальцы
    r = [0, 1, 1, 0][i]
    arm = sc.layer(dy=bob, edge=True)
    arm.path([(15, 8), (18, 7), (19 + r, 6)], 'c', w=3, w1=2)
    arm.ascii(19 + r, 3, """
    b.b.
    b.bb
    BBnb
    .Bb.
    """)
    arm2 = sc.layer(dy=bob, edge=True)
    arm2.path([(7, 8), (4, 7), (3 - r, 6)], 'c', w=3, w1=2)
    arm2.ascii(0 - r, 3, """
    .b.b
    bb.b
    bnBB
    .bB.
    """)
    # холодный туман снизу
    for k in range(12):
        x = (k * 4 + i * 2) % 24 - 1; y = 16 + (k * 7) % 4
        sc.mist(x, y, (200, 224, 244), 60 + (k % 3) * 25)
        sc.mist(x + 1, y, (200, 224, 244), 40)
    sp = [(1, 10), (21, 10), (2, 0), (20, 0), (17, 2)]
    for k in range(3):
        x, y = sp[(i + k * 2) % 5]
        sc.part(x, y, GLOW['cold'], 230)
    return sc.render(rim=(150, 180, 230), rim_k=0.55)

# ================================================================ КОРНУЭЛЬСКИЙ ПИКСИ (mg_book 24x18)
RAMPS.update({
    'pixie': [(14, 26, 92), (28, 76, 196), (56, 140, 250), (120, 200, 255), (210, 242, 255)],
    'wingc': [(60, 120, 170), (150, 200, 230), (200, 236, 250), (230, 248, 255), (255, 255, 255)],
    'orange': [(96, 34, 16), (196, 86, 30), (246, 140, 46), (255, 190, 100), (255, 232, 180)],
    'bell': [(90, 60, 16), (190, 140, 40), (240, 200, 70), (255, 236, 150), (255, 255, 230)],
    'worm': [(90, 60, 50), (170, 128, 100), (214, 176, 140), (236, 210, 176), (250, 236, 210)],
    'slime': [(60, 110, 70), (120, 190, 110), (170, 230, 150), (210, 250, 190), (240, 255, 230)],
    'gstone': [(36, 38, 52), (78, 82, 100), (118, 122, 138), (160, 164, 176), (204, 206, 214)],
    'mfur': [(16, 50, 26), (34, 100, 46), (62, 146, 64), (108, 186, 90), (170, 220, 140)],
    'quill': [(20, 70, 30), (60, 150, 40), (140, 220, 60), (200, 250, 120), (240, 255, 200)],
    'parch': [(110, 84, 50), (196, 166, 116), (232, 212, 166), (248, 236, 200), (255, 250, 230)],
    'ghost': [(80, 120, 150), (140, 190, 214), (180, 222, 238), (214, 242, 250), (244, 255, 255)],
})

def pixie(i):
    W, H = SIZES['mg_book']
    sc = Scene(W, H, {
        'b': M('pixie'), 'B': M('pixie', bias=-1), 'w': Mat(RAMPS['wingc'], alpha=210, flat=True), 'v': Mat(RAMPS['wingc'], flat=True, bias=-1, alpha=230),
        'e': T('pixie', 0), 'E': Mat([(255, 250, 120)] * 5, flat=True), 't': Mat([(250, 250, 250)] * 5, flat=True), 'm': Mat([(70, 10, 40)] * 5, flat=True),
        'i': T('black', 1),
    })
    bob = [0, -1, -2, -1][i]
    # крылья стрекозы: машут
    wg = sc.layer(cast=False)
    up = [0, 1, 2, 1][i]
    if up == 0:
        L1 = [(10, 7), (5, 1), (1, 0), (2, 3), (9, 8)]; L2 = [(10, 9), (3, 8), (1, 10), (4, 11), (10, 10)]
    elif up == 1:
        L1 = [(10, 7), (3, 3), (0, 3), (1, 6), (9, 8)]; L2 = [(10, 9), (3, 10), (1, 12), (5, 12), (10, 10)]
    else:
        L1 = [(10, 7), (3, 6), (0, 7), (2, 9), (9, 8)]; L2 = [(10, 9), (4, 12), (2, 15), (6, 14), (10, 10)]
    for poly in (L1, L2):
        wg.poly([(x, y + bob) for x, y in poly], 'w')
        mx = [(x, y + bob) for x, y in poly]
        wg.line(mx[0][0], mx[0][1], (mx[1][0] + mx[2][0]) / 2, (mx[1][1] + mx[2][1]) / 2, 'v')
        wg.poly([(W - 1 - x, y) for x, y in mx], 'w')
        wg.line(W - 1 - mx[0][0], mx[0][1], W - 1 - (mx[1][0] + mx[2][0]) / 2, (mx[1][1] + mx[2][1]) / 2, 'v')
    # тело
    bd = sc.layer(dy=bob)
    bd.ellipse(12, 11, 2, 2, 'b')
    bd.path([(11, 13), (10, 15), (9, 16)], 'B'); bd.path([(13, 13), (15, 14), (16, 16)], 'B')
    # руки: одна машет, другая с бутылочкой чернил
    ar = [0, 1, 0, -1][i]
    bd.path([(10, 10), (8, 9 - ar), (7, 7 - ar)], 'b')
    bd.path([(14, 10), (16, 11), (17, 10)], 'b')
    hd = sc.layer(dy=bob)
    hd.ascii(6, 1, """
    b..........b
    bb..bbbb..bb
    .bbbbbbbbbb.
    ..bbbbbbbb..
    ..bEebbeEb..
    ..bbbbbbbb..
    ..bmttttmb..
    ...bmmmmb...
    ....bbbb....
    """)
    sc.px(17, 9 + bob, (40, 30, 60)); sc.px(18, 9 + bob, (90, 60, 140)); sc.px(18, 8 + bob, (60, 50, 90))
    sc.part(7, 5 - ar + bob, GLOW['white'], 255) if i % 2 == 0 else sc.part(6, 6 - ar + bob, GLOW['blue'], 255)
    return sc.render(rim=(160, 230, 255), rim_k=0.35)

# ================================================================ ПИВЗ (mg_inkling 17x23)
def peeves(i):
    W, H = SIZES['mg_inkling']
    sc = Scene(W, H, {
        'c': M('lilac'), 'C': M('lilac', bias=-1), 'k': M('skin'), 'h': M('orange'), 'H': M('orange', bias=-1),
        'y': T('bell', 3), 'Y': T('bell', 2), 'o': T('orange', 2), 'O': T('orange', 1),
        'e': Mat([(30, 16, 40)] * 5, flat=True), 'm': Mat([(90, 20, 40)] * 5, flat=True), 't': Mat([(250, 250, 240)] * 5, flat=True),
        'K': T('skin', 1), 'L': T('skin', 3), 'q': M('blue_balloon'),
    })
    bob = [0, -1, -1, 0][i]
    bd = sc.layer(dy=bob)
    # пузатое тело в лиловом сюртуке, ноги поджаты
    bd.ellipse(8, 15, 4.5, 4, 'c')
    bd.line(8, 13, 8, 18, 'C')
    # ножки болтаются, остроносые башмаки
    kk = [0, 1, 0, -1][i]
    lg = sc.layer(dy=bob)
    lg.path([(6, 18), (5, 20), (3 + kk, 21)], 'C', w=2, w1=1.5)
    lg.path([(10, 18), (11, 20), (13 - kk, 21)], 'C', w=2, w1=1.5)
    lg.set(2 + kk, 21, 'h'); lg.set(14 - kk, 21, 'h')
    # руки: правая поднимает водяную бомбу
    ra = [0, -1, -2, -1][i]
    bd.path([(12, 13), (14, 10 + ra), (14, 8 + ra)], 'c', w=2)
    bd.path([(4, 13), (2, 15), (1, 13)], 'c', w=2)
    # голова: шляпа с колокольчиками, широкая злая ухмылка
    hd = sc.layer(dy=bob)
    hd.ascii(2, 1, """
    .O.......O.
    .hO.....Oh.
    ..hhhhhhhh.
    ..hhhhhhhH.
    ..LkkkkkkK.
    ..kekkkekK.
    ..kkkkkkkK.
    .Kmttttttm.
    ..KmmmmmmK.
    ...KkkkkK..
    """)
    sc.px(3, 1 + bob, (255, 236, 150)); sc.px(11, 1 + bob, (255, 236, 150))
    # оранжевая бабочка
    sc.px(7, 11 + bob, (255, 140, 46)); sc.px(9, 11 + bob, (255, 140, 46)); sc.px(8, 11 + bob, (196, 86, 30))
    sc.px(6, 11 + bob, (196, 86, 30)); sc.px(10, 11 + bob, (196, 86, 30))
    # водяная бомба над рукой
    bl = sc.layer(dy=bob)
    wob = [0, 1, 0, 1][i]
    bl.ellipse(14, 5 + ra, 2 - wob * 0, 2, 'q')
    sc.px(13, 4 + ra + bob, (230, 250, 255))
    if i in (1, 2): sc.part(15, 9 + ra + bob, (120, 200, 255), 220)
    return sc.render(rim=(255, 200, 240), rim_k=0.3)

RAMPS['blue_balloon'] = [(20, 50, 110), (50, 120, 210), (90, 170, 250), (160, 220, 255), (230, 250, 255)]

# ================================================================ ФЛОББЕР-ЧЕРВЬ (mg_bookworm 20x14)
def flobber(i):
    W, H = SIZES['mg_bookworm']
    sc = Scene(W, H, {'w': M('worm', dither=False), 'r': M('worm', bias=-1), 'm': Mat([(90, 40, 50)] * 5, flat=True)})
    L = sc.layer()
    # лежит толстой трубкой, передний конец приподнят и покачивается
    up = [0, 1, 2, 1][i]
    pts = [(18, 11.5), (15, 11), (12, 11.5 - (i % 2) * 0.5), (9, 11), (6, 9.5), (4.5, 7 - up * 0.6), (4, 4.5 - up)]
    L.path(pts, 'w', w=4, w1=6)
    # кольца
    for x, y in pts[1:5]:
        for d in (-1, 0, 1): L.set(x, y + d, 'r')
    hx, hy = pts[-1]
    L.ellipse(hx, hy, 2.5, 2.2, 'w')
    sc.px(hx - 1, hy - 1, (120, 60, 60)); sc.px(hx, hy - 2, (90, 40, 50))
    for x, y in pts[1:5]: sc.px(x - 1, y - 2, (255, 250, 236))
    dr = [(6, 12), (11, 13), (15, 13), (8, 13)]
    for k in range(2):
        x, y = dr[(i + k) % 4]
        sc.part(x, y - (i % 2), (150, 220, 130), 240)
    return sc.render(rim=(255, 240, 220), rim_k=0.3)

# ================================================================ ГОРГУЛЬЯ (mg_gargoyle 19x22)
def gargoyle(i):
    W, H = SIZES['mg_gargoyle']
    sc = Scene(W, H, {'s': M('gstone'), 'S': M('gstone', bias=-1), 'w': M('gstone', bias=-1), 'p': M('stone'), 'P': M('stone', bias=-1),
                      'e': Mat([(255, 210, 60)] * 5, flat=True), 'm': T('gstone', 0), 't': T('bone', 3)})
    # постамент
    pd = sc.layer()
    pd.rect(3, 18, 15, 21, 'p'); pd.rect(2, 17, 16, 17, 'p'); pd.line(3, 20, 15, 20, 'P')
    # крылья полураскрыты, подрагивают
    wg = sc.layer(cast=False)
    fl = [0, 0, 1, 0][i]
    wg.poly([(6, 8), (1, 2 - fl), (0, 6 - fl), (1, 10), (3, 12), (6, 12)], 'w')
    wg.poly([(12, 8), (17, 2 - fl), (18, 6 - fl), (17, 10), (15, 12), (12, 12)], 'w')
    wg.line(1, 3 - fl, 4, 11, 's'); wg.line(17, 3 - fl, 14, 11, 's')
    # сидящее тело
    bd = sc.layer()
    bd.ellipse(9, 13, 4, 4, 's')
    bd.path([(5, 14), (5, 17)], 'S', w=2); bd.path([(13, 14), (13, 17)], 'S', w=2)
    bd.rect(7, 16, 11, 17, 's')
    hd = sc.layer()
    hd.ascii(5, 3, """
    S.......S
    Ss.....sS
    .sssssss.
    sssssssss
    sseSsSess
    .sssssss.
    .smtmtms.
    ..sssss..
    """)
    # глаза светятся, мерцают
    gc = GLOW['eyeyel'] if i != 2 else (255, 150, 40)
    sc.glow(7, 7, gc, r=1, a=90 if i != 2 else 40); sc.glow(11, 7, gc, r=1, a=90 if i != 2 else 40)
    if i == 3: sc.part(16, 19, (170, 170, 180), 200)
    if i == 0: sc.part(2, 16, (170, 170, 180), 180)
    return sc.render(rim=(220, 200, 150), rim_k=0.25)

# ================================================================ ЧУДОВИЩНАЯ КНИГА (mg_mimicbook 20x16)
def monbook(i):
    W, H = SIZES['mg_mimicbook']
    sc = Scene(W, H, {'f': M('mfur'), 'F': M('mfur', bias=-1), 'p': M('parch'), 't': T('teeth', 3), 'T': T('teeth', 1),
                      'r': M('tongue'), 'e': Mat([(250, 230, 60)] * 5, flat=True), 'E': Mat([(20, 10, 10)] * 5, flat=True),
                      'c': T('leather', 1)})
    op = [0, 2, 4, 1][i]
    L = sc.layer()
    # нижняя обложка
    L.poly([(2, 10), (17, 10), (18, 13), (1, 13)], 'f')
    # лапки
    for x in (3, 8, 13, 16):
        L.line(x, 13, x - 1 + (i % 2), 15, 'F')
    # страницы и пасть
    if op > 0:
        L.rect(3, 10 - op, 16, 10, 'r')
        L.rect(3, 9, 16, 10, 'p')
    # верхняя обложка (открывается)
    U = sc.layer()
    U.poly([(1, 9 - op), (18, 9 - op), (17, 4 - op), (3, 4 - op)], 'f')
    # шерсть-лохмы по краю
    for x in range(2, 18, 2):
        U.set(x, 3 - op, 'f'); U.set(x + 1, 2 - op if x % 4 == 0 else 3 - op, 'F')
    # глаз на обложке
    sc.px(9, 6 - op, (250, 230, 60)); sc.px(10, 6 - op, (250, 230, 60)); sc.px(10, 7 - op, (20, 10, 10)); sc.px(9, 7 - op, (200, 160, 40))
    # зубы
    for x in range(3, 17, 2):
        sc.px(x, 9 - op + 1, (250, 248, 240))
        if op > 0: sc.px(x + 1, 9, (236, 230, 214))
    if op >= 2:
        sc.part(5 + i, 3 - op, (240, 240, 230), 200)
    return sc.render(rim=(200, 255, 160), rim_k=0.25)

# ================================================================ ПРЫТКО ПИШУЩЕЕ ПЕРО (mg_quill 17x21)
def quill(i):
    W, H = SIZES['mg_quill']
    sc = Scene(W, H, {'q': M('quill'), 'Q': M('quill', bias=-1), 'p': M('parch'), 'P': M('parch', bias=-1),
                      'n': T('gold', 3), 'N': T('gold', 1), 'i': Mat([(30, 30, 60)] * 5, flat=True)})
    # свиток с загнутыми краями
    sv = sc.layer()
    sv.poly([(1, 14), (14, 13), (15, 19), (2, 20)], 'p')
    sv.ellipse(15, 16, 1, 3, 'P'); sv.ellipse(1, 17, 1, 3, 'P')
    # строчки появляются
    n = [2, 3, 4, 5][i]
    for row, y in enumerate((15, 17)):
        for x in range(3, 3 + (n if row == 1 else 10)):
            if x % 3 != 0: sc.px(x, y, (60, 60, 110))
    # перо, наклонено и пишет
    dx = [0, 1, 2, 3][i] - 1
    ang = [0, 1, 0, -1][i]
    q = sc.layer()
    tipx, tipy = 3 + n, 16
    q.path([(tipx, tipy), (tipx + 2 + ang, tipy - 6), (tipx + 4 + ang, tipy - 12), (tipx + 5 + ang, tipy - 15)], 'Q')
    # бородка пера
    for k in range(10):
        t = k / 9.0
        x = tipx + 1 + (4 + ang) * t; y = tipy - 4 - 11 * t
        wl = 2 if 0.2 < t < 0.85 else 1
        q.line(x - wl, y + 1, x, y, 'q'); q.line(x, y, x + wl, y - 1 + (k % 2), 'q')
    q.set(tipx, tipy, 'n'); q.set(tipx + 1, tipy - 1, 'N')
    sc.part(tipx - 1, tipy + 1, (60, 60, 120), 255)
    if i % 2: sc.part(tipx + 2, tipy - 2, (255, 255, 200), 255)
    return sc.render(rim=(255, 255, 180), rim_k=0.3)


# ================================================================ ПЛАКСА МИРТЛ (mg_ghost 20x24)
RAMPS.update({
    'myrtle': [(70, 110, 140), (130, 180, 208), (176, 220, 236), (212, 242, 250), (244, 255, 255)],
    'myrtle2': [(50, 84, 120), (100, 146, 180), (140, 188, 214), (180, 220, 238), (220, 244, 252)],
    'vine': [(14, 30, 18), (30, 60, 34), (52, 92, 46), (88, 132, 60), (140, 176, 90)],
    'tent': [(50, 10, 26), (110, 24, 44), (160, 40, 56), (206, 80, 80), (240, 150, 130)],
    'bubo': [(14, 14, 20), (34, 32, 42), (56, 52, 66), (86, 84, 100), (130, 130, 150)],
    'pus': [(110, 120, 20), (180, 190, 40), (226, 232, 90), (246, 250, 160), (255, 255, 220)],
    'toad': [(50, 34, 18), (102, 74, 40), (146, 110, 60), (186, 150, 90), (220, 196, 140)],
    'toadb': [(120, 90, 30), (200, 160, 60), (240, 210, 110), (252, 234, 170), (255, 250, 220)],
    'smoke': [(60, 58, 76), (110, 108, 132), (150, 148, 172), (186, 186, 206), (220, 220, 236)],
    'lamp': [(40, 30, 20), (90, 70, 40), (140, 110, 60), (190, 160, 100), (230, 210, 150)],
})

def myrtle(i):
    W, H = SIZES['mg_ghost']
    A = 225
    sc = Scene(W, H, {
        'g': Mat(RAMPS['myrtle'], alpha=A), 'G': Mat(RAMPS['myrtle'], alpha=A, bias=-1),
        'r': Mat(RAMPS['myrtle2'], alpha=A), 'R': Mat(RAMPS['myrtle2'], alpha=A, bias=-1),
        'h': Mat(RAMPS['myrtle2'], alpha=A, bias=-1, flat=True), 'H': Mat(RAMPS['myrtle2'], alpha=A, flat=True),
        'k': Mat(RAMPS['myrtle'], alpha=A, flat=True, bias=1), 'K': Mat(RAMPS['myrtle'], alpha=A, flat=True),
        'o': Mat([(40, 70, 100)] * 5, flat=True), 'w': Mat([(250, 255, 255)] * 5, flat=True), 'e': Mat([(30, 50, 80)] * 5, flat=True),
        'm': Mat([(70, 100, 140)] * 5, flat=True),
    })
    bob = [0, -1, -1, 0][i]
    # мантия школьницы, книзу — дымный хвост вместо ног
    bd = sc.layer(dy=bob)
    sw = [0, 1, 2, 1][i]
    bd.poly([(7, 11), (13, 11), (15, 15), (15, 18), (5, 18), (5, 15)], 'r')
    bd.path([(10, 17), (11 + sw // 2, 20), (9 + sw, 22), (6 + sw, 23)], 'r', w=5, w1=1)
    bd.line(10, 12, 10, 18, 'R')
    # руки у лица: вытирает слёзы
    bd.path([(7, 12), (5, 14), (7, 10)], 'g', w=2)
    bd.path([(13, 12), (15, 14), (13, 10)], 'g', w=2)
    # голова: тугие косички в стороны, круглые толстые очки, рот-скобка
    hd = sc.layer(dy=bob)
    hd.ascii(3, 1, """
    .......hhhhhh.....
    ......hHHHHhhh....
    .....hHhhhhhhhh...
    .hh..hkkkkkkKhh..hh
    hHhhhhooookoooohhhHh
    .hh..howw#ow#ohh.hh.
    .h...hooooKoooKh..h.
    .....hkkkkkkkKKh....
    ......kkmmmmkK......
    .......kKKKKK.......
    """.replace('#', 'e'))
    # слёзы бегут
    tx = [(7, 9), (13, 9)]
    for k, (x, y) in enumerate(tx):
        sc.part(x - 1 + 2 * k * 0 + (0 if k == 0 else 2), y + 1 + (i % 4) + bob, (140, 210, 250), 255)
        sc.part(x - 1 + (0 if k == 0 else 2), y + 1 + ((i + 2) % 4) + bob, (190, 236, 255), 200)
    return sc.render(rim=(255, 255, 255), rim_k=0.35)

# ================================================================ ДЬЯВОЛЬСКИЕ СИЛКИ (mg_vine 20x17)
def snare(i):
    W, H = SIZES['mg_vine']
    sc = Scene(W, H, {'v': M('vine'), 'V': M('vine', bias=-1), 'u': T('vine', 1)})
    ph = i * math.pi / 2
    base = sc.layer()
    base.ellipse(10, 15, 7, 1.6, 'u')
    tl = sc.layer()
    # три толстые лианы-щупальца, кончики закручены и хватают
    specs = [(5, 15, -3, 11, 0.0, -1), (10, 15, 0, 14, 1.6, 1), (15, 15, 3, 11, 3.2, 1)]
    for bx, by, lean, L, p, d in specs:
        pts = []
        for k in range(L + 1):
            t = k / float(L)
            x = bx + lean * t + 2.2 * math.sin(t * 3.0 + ph + p) * t
            y = by - k
            pts.append((x, y))
        ex, ey = pts[-1]
        dd = d if math.sin(ph + p) > -0.3 else -d
        pts += [(ex + dd * 1.5, ey - 0.5), (ex + dd * 2.5, ey + 1), (ex + dd * 1.5, ey + 2.2)]
        tl.path(pts, 'v', w=3.2, w1=1)
    # колючки-отростки
    for k, (x, y) in enumerate([(3, 9), (16, 8), (8, 6), (12, 10)]):
        sc.px(x + int(round(sin(i, 1, k))), y, (88, 132, 60))
    for k in range(2):
        sc.part((k * 9 + i * 3) % 19, (1 + k * 4 + i * 2) % 7, (190, 230, 150), 220)
    return sc.render(rim=(160, 220, 120), rim_k=0.35)

# ================================================================ ЯДОВИТАЯ ТЕНТАКУЛА (mg_pod 16x20)
def tentacula(i):
    W, H = SIZES['mg_pod']
    sc = Scene(W, H, {'t': M('tent'), 'T': M('tent', bias=-1), 'g': M('vine'), 'p': T('wood', 1), 'P': T('wood', 2),
                      's': T('green', 3), 'y': Mat([(220, 255, 90)] * 5, flat=True), 'k': T('teeth', 2), 'm': T('tongue', 0)})
    # горшок
    pt = sc.layer()
    pt.poly([(4, 16), (12, 16), (11, 19), (5, 19)], 'P'); pt.rect(3, 15, 13, 16, 'p')
    # стебель и шипастые щупальца
    st = sc.layer()
    ph = i * math.pi / 2
    st.path([(8, 15), (8, 11), (7, 8)], 'g', w=2)
    for side, p in ((-1, 0.0), (1, 1.6)):
        pts = []
        for k in range(8):
            t = k / 7.0
            x = 8 + side * (1 + k * 0.9) + side * 0.8 * math.sin(ph + p + t * 3)
            y = 12 - k * 0.8 + 1.5 * math.sin(t * 2.5 + ph + p)
            pts.append((x, y))
        st.path(pts, 't', w=2.5, w1=1)
        for k in (2, 4, 6):
            x, y = pts[k]
            st.set(x, y - 1, 'T')
    # бутон-пасть с зубами
    hd = sc.layer()
    op = [0, 1, 1, 0][i]
    hd.ascii(4, 0, """
    ..T..T...
    .tttttt..
    tttttttt.
    """)
    hd.ascii(4, 3 + op, """
    kmkmkmk..
    ttttttt..
    .ttttt...
    """)
    hd.set(5, 4, 'm') if op else None
    if op: hd.rect(5, 3, 10, 3, 'm')
    # капли яда
    d = [(3, 5), (12, 8), (5, 11)]
    for k in range(2):
        x, y = d[(i + k) % 3]
        sc.glow(x, y + (i % 2), (200, 255, 80), r=0, a=0)
    sc.part(9, 7 + op + (i % 2), (200, 255, 80), 255)
    return sc.render(rim=(255, 160, 140), rim_k=0.3)

# ================================================================ БУБОНТЮБЕР (mg_bramble 18x18)
def bubotuber(i):
    W, H = SIZES['mg_bramble']
    sc = Scene(W, H, {'b': M('bubo'), 'B': M('bubo', bias=-1), 'p': M('pus'), 'P': M('pus', bias=1, flat=True), 'd': T('wood', 1), 'D': T('wood', 0)})
    gr = sc.layer()
    gr.ellipse(9, 16, 7, 1.5, 'd')
    bd = sc.layer()
    # чёрный толстый ростон, слизнем торчит из земли, чуть покачивается
    sw = [0, 1, 0, -1][i]
    bd.poly([(4, 16), (5, 9), (7 + sw, 4), (10 + sw, 3), (12 + sw, 6), (13, 10), (14, 16)], 'b')
    bd.path([(4, 15), (2, 12), (2, 10)], 'b', w=3, w1=2)
    bd.path([(14, 14), (16, 11)], 'b', w=3, w1=2)
    # гнойные пузыри пульсируют
    bl = sc.layer()
    bubs = [(7, 8, 1.3), (10, 12, 1.3), (12, 6, 0.4), (4, 12, 0.4)]
    for k, (x, y, r) in enumerate(bubs):
        bl.ellipse(x + (sw if y < 8 else 0), y, r, r, 'p')
        if (i + k) % 4 == 0: sc.px(x + (sw if y < 8 else 0), y, (255, 255, 200))

    if i == 2: sc.part(11, 2, (226, 232, 90), 255); sc.part(12, 1, (246, 250, 160), 200)
    if i == 3: sc.part(13, 0, (226, 232, 90), 200)
    return sc.render(rim=(200, 220, 100), rim_k=0.35)

# ================================================================ ЖАБА ТРЕВОР (mg_toad 19x15)
def trevor(i):
    W, H = SIZES['mg_toad']
    sc = Scene(W, H, {'t': M('toad'), 'T': M('toad', bias=-1), 'y': M('toadb'), 'e': T('toadb', 3), 'E': Mat([(20, 14, 10)] * 5, flat=True),
                      'w': T('toad', 1)})
    bd = sc.layer()
    # приземистая пухлая жаба: голова вперёд, задние лапы
    bd.ellipse(9, 9, 8, 4.5, 't')
    bd.path([(2, 12), (1, 14), (4, 14)], 'T', w=2); bd.path([(16, 12), (18, 14), (15, 14)], 'T', w=2)
    bd.path([(6, 13), (5, 14), (7, 14)], 't'); bd.path([(12, 13), (13, 14), (11, 14)], 't')
    # бородавки
    for x, y in ((4, 7), (7, 6), (13, 6), (15, 9), (11, 5)):
        bd.set(x, y, 'T')
    # горловой мешок раздувается
    th = sc.layer()
    g = [0, 0, 1, 2][i]
    th.ellipse(9, 11 + g * 0.3, 3 + g, 1.5 + g * 0.5, 'y')
    # глупые глаза врозь, на макушке
    ey = sc.layer()
    ey.ascii(2, 3, """
    .ee.........ee.
    eeee.......eeee
    eeee.......eeee
    """)
    if i != 1:
        sc.px(3, 5, (20, 14, 10)); sc.px(15, 5, (20, 14, 10)); sc.px(3, 4, (255, 255, 240)); sc.px(15, 4, (255, 255, 240))
    else:
        for x in (2, 3, 4, 5, 13, 14, 15, 16): sc.px(x, 5, (120, 90, 40))
    # рот
    for x in range(6, 13): sc.px(x, 9, (70, 46, 24))
    if i == 3: sc.part(17, 3, (140, 210, 120), 220)
    return sc.render(rim=(240, 220, 150), rim_k=0.3)

# ================================================================ ХИНКИПАНК (mg_wisp 13x19)
def hinkypunk(i):
    W, H = SIZES['mg_wisp']
    sm = Mat(RAMPS['smoke'], alpha=235)
    sc = Scene(W, H, {'s': sm, 'S': Mat(RAMPS['smoke'], alpha=210, bias=-1), 'l': T('lamp', 2), 'L': T('lamp', 1),
                      'g': Mat([(120, 230, 255)] * 5, flat=True), 'e': Mat([(255, 250, 200)] * 5, flat=True)})
    bob = [0, -1, -1, 0][i]
    # одна тонкая нога, дымное тело
    bd = sc.layer(dy=bob)
    sw = [0, 1, 0, -1][i]
    bd.path([(5, 17), (5, 12), (5 + sw * 0.5, 9)], 'S', w=1)
    bd.set(4, 18, 'S'); bd.set(6, 18, 'S'); bd.set(5, 18, 'S')
    bd.ellipse(5 + sw * 0.5, 7, 2.5, 3, 's')
    bd.ellipse(5 + sw, 3, 2, 2, 's')
    bd.path([(5 + sw, 1), (4 + sw * 2, -1)], 'S')
    # рука с фонарём
    bd.path([(7, 7), (9, 8), (10, 9)], 's')
    lp = sc.layer(dy=bob)
    lp.ascii(8, 9, """
    .L..
    lllL
    LggL
    lllL
    .L..
    """)
    sc.glow(10, 11 + bob, [(90, 210, 255), (200, 245, 255), (60, 190, 255), (230, 252, 255)][i], r=2, a=150)
    sc.px(9, 11 + bob, (220, 250, 255))
    sc.px(4 + sw, 3 + bob, (255, 250, 200)); sc.px(6 + sw, 3 + bob, (255, 250, 200))
    # дымок
    for k in range(3):
        sc.part(2 + ((k * 3 + i) % 6), 16 - ((k * 4 + i * 2) % 10), (190, 190, 210), 120)
    return sc.render(rim=(170, 230, 255), rim_k=0.4)


# ================================================================ ОБОРОТЕНЬ (mg_wolf 16x22)
RAMPS.update({
    'wolf': [(30, 28, 44), (70, 70, 96), (110, 112, 140), (150, 154, 180), (196, 200, 220)],
    'steel': [(30, 32, 48), (78, 84, 108), (130, 138, 160), (184, 192, 210), (240, 244, 252)],
    'gryf': [(70, 12, 18), (140, 26, 32), (196, 44, 44), (232, 92, 70), (255, 160, 130)],
    'frame': [(84, 48, 14), (168, 110, 30), (222, 170, 60), (250, 216, 110), (255, 246, 200)],
    'canvas': [(40, 60, 70), (70, 100, 110), (100, 136, 140), (130, 166, 160), (170, 200, 190)],
    'wardrobe': [(40, 22, 14), (86, 50, 28), (124, 78, 44), (160, 110, 66), (196, 150, 100)],
})

def werewolf(i):
    W, H = SIZES['mg_wolf']
    sc = Scene(W, H, {'f': M('wolf'), 'F': M('wolf', bias=-1), 'm': T('tongue', 1), 't': T('teeth', 3),
                      'n': Mat([(20, 18, 28)] * 5, flat=True), 'y': Mat([(255, 220, 60)] * 5, flat=True), 'r': M('rags', dither=False)})
    br = [0, 0, 1, 1][i]
    # сутулый, в профиль вправо: морда вперёд, ноги с обратным коленом
    lg = sc.layer()
    lg.path([(6, 14), (4, 17), (6, 19), (4, 21)], 'F', w=3, w1=2)
    lg.path([(9, 14), (9, 17), (11, 19), (10, 21)], 'f', w=3, w1=2)
    bd = sc.layer(dy=br)
    bd.path([(5, 15), (5, 11), (7, 7), (10, 5)], 'f', w=6, w1=5)
    # лохмотья штанов
    rg = sc.layer()
    rg.poly([(3, 13), (10, 13), (11, 16), (8, 16), (7, 15), (5, 17), (3, 16)], 'r')
    # шерсть клочьями по хребту
    for x, y in ((3, 10), (4, 8), (5, 6), (7, 4), (2, 12)):
        bd.set(x, y, 'f')
    hd = sc.layer(dy=br)
    op = [0, 1, 1, 0][i]
    hd.ascii(8, 1, """
    .f.f....
    .fff....
    fffffff.
    ffnffffff
    fffffffffn
    .fffmmm..
    ..ff....
    """)
    if op: hd.ascii(12, 6, "ttm")
    sc.px(10, 4 + br, (255, 220, 60))
    # длинные руки с когтями
    ar = sc.layer(dy=br)
    sw = [0, 1, 1, 0][i]
    ar.path([(8, 8), (11, 11), (13, 13 + sw)], 'f', w=2.5, w1=2)
    for x, y in ((13, 15), (14, 14), (15, 14)): sc.px(x, y + sw + br, (236, 234, 226))
    # хвост
    tl = sc.layer(cast=False)
    tl.path([(3, 14), (1, 16 + sw), (0, 19)], 'F', w=2, w1=1)
    return sc.render(rim=(200, 210, 240), rim_k=0.4)

# ================================================================ ОЖИВШИЕ ДОСПЕХИ (mg_armor 17x21)
def armor(i):
    W, H = SIZES['mg_armor']
    sc = Scene(W, H, {'s': M('steel'), 'S': M('steel', bias=-1), 'r': M('gryf'), 'g': T('gold', 3), 'G': T('gold', 2),
                      'w': M('wood'), 'b': Mat([(14, 12, 20)] * 5, flat=True), 'a': M('silver')})
    br = [0, 0, 1, 1][i]
    hb = [0, 0, -1, 0][i]
    # алебарда
    al = sc.layer()
    al.line(14, 2 + hb, 14, 20, 'w')
    al.ascii(12, 0 + hb, """
    ..a..
    .aaa.
    aaSaa
    a.S.a
    ..S..
    """)
    lg = sc.layer()
    lg.rect(5, 15, 6, 20, 'S'); lg.rect(9, 15, 10, 20, 'S'); lg.rect(4, 20, 6, 20, 's'); lg.rect(9, 20, 11, 20, 's')
    bd = sc.layer(dy=br)
    bd.poly([(4, 8), (12, 8), (11, 15), (5, 15)], 's')
    bd.line(8, 9, 8, 14, 'S')
    bd.ellipse(4, 9, 1.5, 1.5, 's'); bd.ellipse(12, 9, 1.5, 1.5, 's')
    bd.path([(13, 10), (14, 12)], 's', w=2)
    hd = sc.layer(dy=br)
    hd.ascii(5, 1, """
    ..rr..
    .ssss.
    ssssss
    sbbbbs
    ssssss
    ssSSss
    .ssss.
    """)
    # щит с гербом Гриффиндора
    sh = sc.layer(dy=br)
    sh.ascii(0, 9, """
    rrrrrr
    rrgGrr
    rgggrr
    rrGgrr
    .rrrr.
    ..rr..
    """)
    gl = [(80, 180, 255), (120, 220, 255), (80, 180, 255), (40, 120, 220)][i]
    sc.px(6, 4 + br, gl); sc.px(9, 4 + br, gl)
    return sc.render(rim=(220, 230, 255), rim_k=0.35)

# ================================================================ СЭР КЭДОГАН (mg_portrait 18x18)
def cadogan(i):
    W, H = SIZES['mg_portrait']
    sc = Scene(W, H, {'f': M('frame', dither=False), 'F': M('frame', bias=-1, flat=True),
                      'a': M('silver'), 'A': M('silver', bias=-1), 'p': M('grey'), 'P': M('grey', bias=-1),
                      'r': T('gryf', 2), 's': T('silver', 4)})
    fr = sc.layer(cast=False)
    fr.rect(0, 0, 17, 1, 'f'); fr.rect(0, 16, 17, 17, 'f'); fr.rect(0, 0, 1, 17, 'f'); fr.rect(16, 0, 17, 17, 'f')
    # небо, холмы и трава — под рисунком
    for y in range(2, 16):
        for x in range(2, 16):
            if y < 9: c = mix((120, 170, 220), (200, 226, 236), (y - 2) / 7.0)
            elif y < 11: c = (98, 150, 80) if (x + y) % 3 else (120, 170, 90)
            else: c = (70, 120, 60) if (x * 3 + y) % 4 else (90, 140, 70)
            sc.mist(x, y, c, 255)
    for x, y in ((4, 4), (5, 4), (6, 3), (12, 5), (13, 5)): sc.mist(x, y, (250, 252, 255), 255)
    pic = sc.layer(cast=False)
    # серый пони, привставший
    pic.ascii(3, 9, """
    ......ppp.
    pppppppppP
    ppppppp...
    p.P...p.P.
    p.P...p.P.
    """)
    # толстый рыцарь верхом: шлем с пером, латы
    hop = [0, 1, 0, 0][i]
    pic.ascii(6, 3 - hop, """
    .r..
    aaa.
    aAa.
    aaaa
    aaaA
    aaA.
    """)
    # огромный меч — машет над головой
    sw = [(10, 6, 14, 1), (10, 6, 15, 3), (10, 6, 15, 7), (10, 6, 13, 2)][i]
    pic.line(sw[0], sw[1] - hop, sw[2], sw[3], 's')
    sc.px(9, 6 - hop, (220, 170, 60))
    if i == 2: sc.part(15, 6, (255, 255, 255), 255)
    for x, y in ((0, 0), (17, 0), (0, 17), (17, 17), (8, 0), (9, 17)): sc.px(x, y, (255, 246, 200))
    return sc.render(rim=None)

# ================================================================ ПОЖИРАТЕЛЬ СМЕРТИ (mg_duelist 17x21)
def deatheater(i):
    W, H = SIZES['mg_duelist']
    sc = Scene(W, H, {'r': M('black', dither=False), 'R': M('black', bias=-1, dither=False), 'm': M('silver'), 'M': T('silver', 1),
                      'e': Mat([(10, 8, 12)] * 5, flat=True), 'w': T('wood', 1), 'k': T('pale', 2), 's': T('silver', 3)})
    br = [0, 0, 1, 1][i]
    bd = sc.layer()
    sw = [0, 1, 0, -1][i]
    bd.poly([(5, 7), (10, 7), (12, 12), (14, 20), (1 + sw, 20), (3, 12)], 'r')
    bd.line(7, 9, 5, 20, 'R'); bd.line(10, 11, 11, 20, 'R')
    # капюшон
    hd = sc.layer(dy=br // 1 if i == 3 else 0)
    hd.ascii(3, 0, """
    ...rrr...
    ..rrrrrr.
    .rrsssr..
    .rssssssr
    .rseesesr
    .rsseeesr
    .rrsMsMr.
    ..rsMsMr.
    ..rr.rr..
    """)
    # рука с палочкой — выпад
    ar = sc.layer()
    lx = [0, 1, 2, 1][i]
    ar.path([(10, 9), (13, 11), (14 + lx * 0.5, 11)], 'r', w=2.5, w1=2)
    ar.set(15, 11, 'k')
    ar.line(15, 10, 16, 8 - (lx > 1), 'w')
    c = GLOW['avada'] if i in (1, 2) else GLOW['avada2']
    sc.glow(16, 7 - (lx > 1), c, r=1, a=160)
    if i == 2:
        sc.part(15, 5, GLOW['avada'], 255); sc.part(16, 4, GLOW['avada'], 180)
    # дым у подола
    for k in range(3):
        sc.mist((k * 5 + i * 2) % 16, 19 + (k % 2), (40, 50, 40), 110)
    return sc.render(rim=(140, 220, 150), rim_k=0.45)

# ================================================================ БОГГАРТ (mg_acolyte 20x20)
def boggart(i):
    W, H = SIZES['mg_acolyte']
    sc = Scene(W, H, {'w': M('wardrobe', dither=False), 'W': M('wardrobe', bias=-1, dither=False), 'd': T('wardrobe', 3), 'D': T('wardrobe', 1),
                      'v': Mat([(20, 14, 30)] * 5, flat=True), 'g': T('gold', 3), 's': Mat(RAMPS['dement'], flat=True, bias=-1, alpha=230)})
    lean = [0, 1, 0, -1][i]
    wr = sc.layer()
    wr.poly([(3, 2), (15, 2), (15, 18), (3, 18)], 'w')
    wr.rect(2, 1, 16, 2, 'w'); wr.rect(3, 18, 4, 19, 'W'); wr.rect(14, 18, 15, 19, 'W')
    wr.line(9, 3, 9, 17, 'W')
    wr.rect(4, 4, 8, 9, 'd'); wr.rect(4, 11, 8, 16, 'd')
    wr.line(8, 4, 8, 9, 'D'); wr.line(8, 11, 8, 16, 'D')
    # правая дверца приоткрыта — щель тьмы, оттуда тень и глаза
    op = [2, 3, 2, 4][i]
    wr.rect(10, 3, 9 + op, 17, 'v')
    dr = sc.layer()
    dr.poly([(10 + op, 3), (17 + min(op, 2), 2), (17 + min(op, 2), 18), (10 + op, 17)], 'w')
    dr.line(11 + op, 5, 16, 5, 'D')
    sc.px(7, 10, (250, 214, 104)); sc.px(11 + op, 10, (250, 214, 104))
    # тень-щупальце выползает из щели
    sh = sc.layer()
    pts = [(11, 12), (13 - lean, 15), (11 + lean, 17), (8, 19)]
    sh.path(pts, 's', w=2.5, w1=1)
    sh.path([(11, 7), (12 + lean, 5), (13, 3)], 's', w=1.5, w1=1)
    # глаза в темноте
    ey = [(255, 230, 80), (255, 80, 60), (255, 230, 80), (255, 255, 200)][i]
    sc.glow(10 + op // 2, 8, ey, r=0, a=0); sc.glow(11 + op // 2, 8, ey, r=0, a=0)
    return sc.shift(lean, 0) if False else sc.render(rim=(200, 160, 120), rim_k=0.25)


# ================================================================ БОССЫ
RAMPS.update({
    'troll': [(30, 40, 30), (70, 88, 66), (110, 128, 96), (150, 166, 124), (196, 206, 164)],
    'cloth': [(40, 24, 14), (86, 56, 32), (124, 86, 50), (160, 120, 74), (196, 160, 110)],
    'filch': [(40, 20, 16), (86, 44, 32), (124, 70, 46), (160, 104, 70), (196, 144, 104)],
    'grey': [(40, 40, 48), (96, 96, 106), (146, 146, 152), (188, 188, 192), (226, 226, 228)],
    'bark': [(30, 18, 12), (70, 44, 28), (104, 70, 44), (140, 100, 64), (180, 140, 96)],
    'leaf': [(20, 50, 20), (44, 96, 34), (80, 140, 50), (130, 186, 70), (190, 230, 120)],
    'mane': [(40, 38, 44), (90, 88, 96), (138, 136, 140), (180, 178, 180), (220, 220, 220)],
    'rags': [(36, 30, 26), (72, 60, 50), (104, 90, 74), (136, 122, 100), (170, 160, 136)],
    'dog': [(50, 26, 14), (108, 62, 32), (152, 96, 52), (192, 136, 80), (226, 180, 124)],
    'collar': [(70, 10, 16), (150, 26, 30), (206, 50, 46), (240, 100, 80), (255, 170, 150)],
    'spider': [(10, 8, 12), (28, 24, 30), (46, 42, 50), (72, 68, 78), (110, 106, 118)],
    'nagini': [(14, 34, 22), (34, 74, 44), (58, 112, 62), (100, 154, 86), (160, 200, 130)],
})

def troll(i):
    W, H = SIZES['mg_bookgolem']
    sc = Scene(W, H, {'t': M('troll'), 'T': M('troll', bias=-1), 'l': M('cloth'), 'L': M('cloth', bias=-1),
                      'c': M('wood'), 'C': M('wood', bias=-1), 'e': Mat([(250, 220, 60)] * 5, flat=True), 'E': T('troll', 0),
                      'n': T('troll', 1), 'k': T('troll', 3)})
    br = [0, 0, 1, 1][i]
    lift = [0, 1, 2, 1][i]
    # дубина за плечом (сзади)
    cl = sc.layer(cast=False)
    cl.path([(23, 16 - lift), (25, 9 - lift), (27, 3 - lift * 1.5), (28, 1 - lift)], 'c', w=3, w1=5)
    for x, y in ((26, 4), (28, 2), (25, 7)): cl.set(x, y - lift, 'C')
    # ноги-тумбы
    lg = sc.layer()
    lg.rect(8, 24, 13, 30, 'T'); lg.rect(18, 24, 23, 30, 'T')
    lg.rect(6, 30, 13, 31, 't'); lg.rect(18, 30, 25, 31, 't')
    # огромное брюхо и плечи
    bd = sc.layer(dy=br)
    bd.ellipse(15, 16, 10, 9, 't')
    bd.ellipse(10, 10, 6, 4, 't'); bd.ellipse(21, 10, 6, 4, 't')
    bd.line(15, 19, 15, 22, 'T')
    # набедренная повязка
    lc = sc.layer(dy=br)
    lc.poly([(6, 21), (25, 21), (24, 26), (19, 25), (16, 27), (12, 25), (7, 26)], 'l')
    lc.line(6, 21, 25, 21, 'L')
    # левая рука свисает до земли, кулак
    la = sc.layer(dy=br)
    la.path([(6, 11), (3, 17), (2, 23)], 't', w=4.5, w1=4)
    la.ellipse(2, 25, 2.5, 2.5, 't')
    # правая рука держит дубину
    ra = sc.layer(dy=br)
    ra.path([(25, 11), (27, 15), (24, 17 - lift)], 't', w=4.5, w1=4)
    ra.ellipse(23, 16 - lift, 2, 2, 't')
    # крошечная голова, низко посаженная
    hd = sc.layer(dy=br)
    hd.ascii(12, 4, """
    ..tttt..
    .tttttt.
    ttEttEtt
    tteTTett
    t.tnnt.t
    .TtnntT.
    ..tTTt..
    """)
    sc.px(14, 6 + br, (250, 220, 60)); sc.px(17, 6 + br, (250, 220, 60))
    # сопля
    sc.part(15, 11 + br + (i % 2), (170, 220, 120), 230)
    # бородавки / мускулы
    for x, y in ((9, 14), (20, 15), (13, 18)): sc.px(x, y + br, (150, 166, 124))
    return sc.render(rim=(220, 240, 190), rim_k=0.35)

def filch(i):
    W, H = SIZES['mg_archivist']
    sc = Scene(W, H, {'c': M('filch', dither=False), 'C': M('filch', bias=-1, dither=False), 'k': T('skin', 2), 'K': T('skin', 1), 'L': T('skin', 3),
                      'h': T('grey', 2), 'H': T('grey', 3), 'g': M('grey'), 'G': M('grey', bias=-1), 'l': M('gold'), 'm': T('black', 1),
                      'y': Mat([(255, 220, 60)] * 5, flat=True), 'e': Mat([(30, 20, 20)] * 5, flat=True), 'b': M('cloth')})
    br = [0, 0, 1, 1][i]
    # сутулый старик в буром сюртуке
    bd = sc.layer(dy=0)
    bd.poly([(7, 11), (14, 10), (17, 14), (18, 25), (16, 29), (5, 29), (6, 20), (5, 15)], 'c')
    bd.line(11, 13, 10, 29, 'C'); bd.line(15, 16, 16, 28, 'C')
    bd.rect(7, 29, 9, 31, 'm'); bd.rect(12, 29, 14, 31, 'm')
    # ключи на поясе
    for x, y in ((14, 20), (15, 21), (14, 22)): sc.px(x, y, (226, 170, 58))
    sc.px(16, 22, (250, 214, 104))
    # голова: лысеющий, седые патлы, обвисшие щёки, выдвинута вперёд
    hd = sc.layer(dy=br)
    hd.ascii(9, 2, """
    ..hHHh...
    .hLLkkh..
    hhLkkkKh.
    hLeLkeKkK
    h.LkkkkkK
    h.kkKkKkk
    hhkmmmmK.
    ..KkkkK..
    """)
    # рука с фонарём впереди
    ar = sc.layer(dy=br)
    ar.path([(15, 12), (19, 15), (21, 15)], 'c', w=3, w1=2.5)
    ar.set(22, 15, 'k')
    lp = sc.layer(dy=br)
    lp.ascii(21, 16, """
    .ll.
    llll
    l..l
    l..l
    llll
    """)
    f = [(255, 220, 90), (255, 240, 150), (255, 190, 70), (255, 240, 150)][i]
    sc.glow(22, 18 + br, f, r=2, a=110); sc.glow(23, 19 + br, f, r=0, a=0); sc.px(22, 19 + br, (255, 160, 60))
    # миссис Норрис: тощая серая кошка, хвост трубой, глаза-фонари
    ct = sc.layer()
    tl = [0, 1, 2, 1][i]
    ct.ascii(19, 24, """
    g.g.....
    ggg.....
    gggggg..
    .gggggg.
    .G.G.G.G
    """)
    ct.path([(26, 26), (27, 23), (26 - tl * 0.5, 21)], 'g')
    sc.px(19, 25, (255, 220, 60)); sc.px(21, 25, (255, 220, 60))
    return sc.render(rim=(230, 200, 140), rim_k=0.3)

def willow(i):
    W, H = SIZES['mg_strangler']
    sc = Scene(W, H, {'b': M('bark', dither=False), 'B': M('bark', bias=-1), 'v': M('bark'), 'V': M('bark', bias=1),
                      'l': M('leaf'), 'h': Mat([(14, 8, 6)] * 5, flat=True)})
    # корни
    rt = sc.layer()
    rt.path([(13, 24), (8, 26), (2, 27)], 'b', w=4, w1=1); rt.path([(18, 24), (23, 26), (29, 27)], 'b', w=4, w1=1)
    rt.path([(15, 25), (14, 27)], 'B', w=3)
    # могучий кривой ствол
    tr = sc.layer()
    tr.poly([(9, 27), (21, 27), (19, 22), (18, 17), (21, 12), (19, 9), (12, 9), (10, 13), (12, 18), (11, 23)], 'b')
    tr.path([(14, 11), (13, 17), (14, 26)], 'B'); tr.path([(18, 14), (17, 19), (19, 25)], 'B')
    tr.ellipse(15, 23, 1.5, 2, 'h')
    # крона-листва сзади
    lv = sc.layer(cast=False)
    # ветви-плети: правая бьёт (замах -> удар -> отдача), левая хлещет в другую фазу
    br_ = sc.layer()
    hit = [
        [(18, 10), (22, 5), (26, 2), (29, 1)],
        [(18, 10), (23, 6), (27, 7), (29, 10)],
        [(18, 10), (23, 9), (27, 15), (28, 22)],
        [(18, 10), (23, 7), (27, 8), (29, 13)],
    ][i]
    br_.path(hit, 'v', w=4, w1=1)
    lft = [
        [(12, 10), (7, 7), (3, 8), (1, 12)],
        [(12, 10), (7, 5), (2, 4), (0, 7)],
        [(12, 10), (7, 4), (3, 1), (1, 2)],
        [(12, 10), (7, 6), (2, 6), (0, 9)],
    ][i]
    br_.path(lft, 'v', w=4, w1=1)
    up = [[(15, 9), (14, 4), (16, 0)], [(15, 9), (16, 4), (19, 1)], [(15, 9), (13, 4), (12, 0)], [(15, 9), (15, 4), (17, 0)]][i]
    br_.path(up, 'v', w=3, w1=1)
    lo = [[(11, 15), (6, 14), (3, 17)], [(11, 15), (6, 13), (2, 15)], [(11, 15), (6, 16), (4, 20)], [(11, 15), (6, 14), (2, 16)]][i]
    br_.path(lo, 'v', w=2.5, w1=1)
    # листья пучками на ветвях
    for pts in (hit, lft, up):
        for (x, y) in pts[1:]:
            lv.ellipse(x, y - 1, 1.2, 1, 'l')
    # сбитые листья и свист удара
    lf = [(24, 19), (26, 15), (21, 21), (27, 24)]
    for k in range(2):
        x, y = lf[(i + k) % 4]
        sc.part(x, y, (130, 186, 70), 255)
    if i == 2:
        for k in range(4): sc.part(29, 12 + k * 2, (255, 255, 255), 200)
        sc.part(26, 24, (200, 180, 140), 230); sc.part(29, 23, (200, 180, 140), 230)
    return sc.render(rim=(200, 230, 140), rim_k=0.3)

def fenrir(i):
    W, H = SIZES['mg_packlord']
    sc = Scene(W, H, {'m': M('mane'), 'M': M('mane', bias=-1), 'k': T('skin', 2), 'K': T('skin', 1), 'r': M('rags', dither=False), 'R': M('rags', bias=-1),
                      'a': M('skin'), 'n': Mat([(20, 16, 18)] * 5, flat=True), 'b': Mat([(160, 20, 30)] * 5, flat=True), 't': T('teeth', 3),
                      'y': Mat([(255, 220, 60)] * 5, flat=True)})
    br = [0, 0, 1, 1][i]
    lg = sc.layer()
    lg.path([(10, 19), (8, 24), (9, 28), (6, 28)], 'R', w=3.5, w1=3)
    lg.path([(16, 19), (19, 24), (18, 28), (21, 28)], 'r', w=3.5, w1=3)
    bd = sc.layer(dy=br)
    bd.poly([(8, 10), (19, 10), (20, 15), (17, 20), (9, 20), (7, 15)], 'r')
    bd.line(11, 12, 10, 20, 'R'); bd.line(16, 14, 17, 19, 'R')
    # голая грудь в разрыве
    bd.poly([(12, 11), (16, 11), (14, 16)], 'a')
    for x, y in ((13, 12), (15, 13), (14, 14)): bd.set(x, y, 'M')
    # руки с когтями раскинуты
    sw = [0, 1, 2, 1][i]
    ar = sc.layer(dy=br)
    ar.path([(8, 11), (4, 15), (2, 19 - sw)], 'M', w=3.5, w1=2.5)
    ar.path([(19, 11), (23, 15), (25, 19 - sw)], 'm', w=3.5, w1=2.5)
    for x in (0, 1, 2, 3): sc.px(x, 21 - sw + br - (x % 2), (236, 234, 226))
    for x in (23, 24, 25, 26): sc.px(x, 21 - sw + br - (x % 2), (236, 234, 226))
    # голова: седая грива, звериная морда, кровь
    hd = sc.layer(dy=br)
    hd.ascii(5, 0, """
    m..m..m..m..m..
    mmmmmmmmmmmmmmm
    .mmmmmmmmmmmmm.
    mmmmKkkkkkKmmmm
    mmmKnnkkknnKmmm
    .mmkkkKkKkkkmm.
    mmmmkkKnKkkmmmm
    .mmmMnnnnnMmmm.
    mmmMtnbbbntMmmm
    .mmMtbbbbbtMmm.
    ..mMMmbbbmMMm..
    ...mMMmmmMMm...
    ....mm.m.mm....
    """)
    sc.px(9, 4 + br, (255, 220, 60)); sc.px(15, 4 + br, (255, 220, 60))
    sc.px(10, 4 + br, (140, 90, 20)); sc.px(14, 4 + br, (140, 90, 20))
    # капли крови
    sc.part(12, 12 + br + i, (180, 20, 30), 255)
    return sc.render(rim=(220, 210, 240), rim_k=0.35)

def fluffy(i):
    W, H = SIZES['mg_stoneguard']
    sc = Scene(W, H, {'d': M('dog', dither=False), 'D': M('dog', bias=-1, dither=False), 'r': M('collar'), 'n': Mat([(20, 12, 10)] * 5, flat=True),
                      't': T('teeth', 3), 'm': T('tongue', 1), 'M': T('tongue', 2), 'e': Mat([(250, 230, 120)] * 5, flat=True)})
    br = [0, 0, 1, 1][i]
    # хвост
    tl = sc.layer(cast=False)
    tw = [0, 1, 2, 1][i]
    tl.path([(36, 15), (39, 12 - tw), (40, 8 - tw)], 'd', w=3, w1=1.5)
    # лапы и туловище
    lg = sc.layer()
    for x in (6, 12, 27, 33):
        lg.rect(x, 20, x + 3, 24, 'D'); lg.rect(x - 1, 24, x + 3, 25, 'd')
    bd = sc.layer(dy=br)
    bd.ellipse(21, 15, 15, 7, 'd')
    bd.line(14, 21, 30, 21, 'D')
    # три шеи
    nk = sc.layer(dy=br)
    nk.path([(12, 14), (7, 12)], 'd', w=6); nk.path([(20, 12), (20, 7)], 'd', w=6); nk.path([(27, 13), (32, 11)], 'd', w=6)
    # левая голова: низко, рычит оскалом, смотрит влево
    a = [0, 1, 1, 0][i]
    hl = sc.layer(dy=br + a, edge=True)
    hl.ascii(0, 8, """
    ...d..d...
    ..dddddd..
    .ddnddddd.
    ddddddddd.
    nddddddd..
    dtttttdd..
    dmmmmmdd..
    ttttttd...
    .ddddd....
    """)
    hl.rect(5, 16, 10, 17, 'r')
    sc.px(3, 10 + br + a, (250, 230, 120))
    # средняя голова: задрана, лает (пасть открывается)
    op = [2, 3, 2, 0][i]
    b = [0, -1, -1, 0][i]
    hc = sc.layer(dy=br + b, edge=True)
    hc.ascii(15, 0, """
    .d.....d..
    .dd...dd..
    .dddddddd.
    ddnddddndd
    dddddddddd
    .dddnnddd.
    """)
    if op:
        hc.rect(16, 6, 23, 5 + op, 'm'); hc.ascii(16, 6, "tt..tt.."); hc.rect(16, 6 + op, 23, 7 + op, 'd')
    else:
        hc.rect(16, 6, 23, 7, 'd')
    hc.rect(16, 8 + op, 23, 9 + op, 'r')
    sc.px(17, 3 + br + b, (250, 230, 120)); sc.px(22, 3 + br + b, (250, 230, 120))
    # правая голова: сонная, язык набок, слюни, смотрит вправо
    c = [1, 0, 0, 1][i]
    hr = sc.layer(dy=br + c, edge=True)
    hr.ascii(28, 5, """
    ..d....d...
    ..dd..dd...
    .ddddddddd.
    .dDDddDDddd
    .dddddddddn
    ..dddddddd.
    ...dMmm....
    ....Mm.....
    """)
    hr.rect(28, 13, 34, 14, 'r')
    sc.part(33, 14 + br + c + (i % 2), (200, 230, 255), 230)
    sc.part(32, 15 + br + c + (i + 1) % 3, (200, 230, 255), 180)
    for x, y in ((6, 16), (9, 16), (17, 8 + op), (21, 8 + op), (29, 13), (32, 13)):
        sc.px(x, y + br + (a if x < 12 else b if x < 25 else c), (220, 224, 236))
    if i == 1:
        for k in range(3): sc.part(19 + k * 2, 0, (255, 255, 255), 200)
    return sc.render(rim=(255, 210, 150), rim_k=0.3)

def lockhart(i):
    W, H = SIZES['mg_keeper']
    sc = Scene(W, H, {'p': M('lilac', dither=False), 'P': M('lilac', bias=-1, dither=False), 'g': M('gold'), 'y': M('blond'), 'Y': T('blond', 1), 'U': T('blond', 3),
                      'k': T('skin', 2), 'K': T('skin', 1), 'L': T('skin', 3), 'e': Mat([(40, 80, 160)] * 5, flat=True), 't': Mat([(255, 255, 255)] * 5, flat=True),
                      'm': T('tongue', 0), 'b': M('redc'), 'c': T('parch', 3), 'C': T('blond', 2)})
    br = [0, 0, 1, 1][i]
    # мантия-плащ развевается
    cp = sc.layer(cast=False)
    wv = [0, 1, 2, 1][i]
    cp.poly([(13, 10), (8, 14), (4, 20 - wv), (1, 26), (14, 26)], 'P')
    cp.poly([(22, 10), (27, 15), (31, 21 - wv), (34, 26), (21, 26)], 'P')
    bd = sc.layer()
    bd.poly([(13, 10), (22, 10), (24, 18), (26, 26), (9, 26), (11, 18)], 'p')
    bd.line(17, 11, 17, 26, 'g'); bd.line(18, 11, 18, 26, 'P')
    bd.line(9, 26, 26, 26, 'g')
    # правая рука вверх — «приветствие публике»
    ar = sc.layer()
    wave = [0, 1, 0, -1][i]
    ar.path([(22, 12), (26, 9), (28 + wave, 5)], 'p', w=3, w1=2.5)
    ar.ellipse(28 + wave, 4, 1, 1, 'k')
    # левая рука держит книгу «Я — волшебник» со своим портретом
    ar2 = sc.layer()
    ar2.path([(13, 12), (9, 15), (8, 16)], 'p', w=3, w1=2.5)
    bk = sc.layer()
    bk.ascii(2, 13, """
    bbbbbbb
    bccccCb
    bcyyyCb
    bckLkCb
    bcpppCb
    bbbbbbb
    """)
    # голова: золотые кудри, сияющая улыбка
    hd = sc.layer(dy=br)
    hd.ascii(12, 0, """
    ...yUyyy...
    ..yUyyyyyy.
    .yUyUyyyyYy
    yyyLLkkkyYy
    yyLLkkkkKyY
    .yLeLkkeKy.
    .yLkkkkkKy.
    ..Lkttttk..
    ...kKkkK...
    """)
    if i == 2:
        sc.px(19, 5 + br, (150, 100, 80)); sc.px(20, 5 + br, (150, 100, 80))
    # блеск улыбки и звёздочки
    sx, sy = (21, 7 + br)
    c = (255, 255, 255)
    sc.glow(sx, sy, c, r=0, a=0)
    star = [(23, 6), (24, 5), (23, 4)][i % 3]
    if i in (0, 2):
        sc.part(sx + 2, sy, (255, 250, 200), 255); sc.part(sx + 3, sy, (255, 250, 200), 160)
        sc.part(sx + 2, sy - 1, (255, 250, 200), 160); sc.part(sx + 2, sy + 1, (255, 250, 200), 160)
    sp = [(31, 2), (33, 8), (5, 6), (8, 2), (34, 14), (2, 10)]
    for k in range(3):
        x, y = sp[(i * 2 + k) % 6]
        sc.part(x, y, (255, 230, 120), 255)
        if k == 0: sc.part(x + 1, y, (255, 240, 170), 140); sc.part(x - 1, y, (255, 240, 170), 140); sc.part(x, y - 1, (255, 240, 170), 140); sc.part(x, y + 1, (255, 240, 170), 140)
    return sc.render(rim=(255, 220, 255), rim_k=0.3)

def aragog(i):
    W, H = SIZES['mg_rootking']
    sc = Scene(W, H, {'s': M('spider'), 'S': M('spider', bias=-1), 'h': T('mane', 3), 'H': T('mane', 2),
                      'w': Mat([(236, 240, 236)] * 5, flat=True), 'p': M('bone'), 'P': T('bone', 1), 'l': M('spider', bias=1)})
    # 8 длинных суставчатых лап: колено высоко, лапы переступают (рисуются тёмными линиями без обводки)
    from pixkit import Layer
    lg = Layer(W, H)
    for side in (-1, 1):
        for k in range(4):
            ph = (k + (0 if side < 0 else 2) + i) % 4
            lift = [0, 1, 0, 0][ph]
            bx = 18 + side * 3; by = 6 + k * 1.5
            kx = 18 + side * (6 + k * 3.0); ky = [0, 1, 3, 6][k] - lift
            fx = kx + side * (2.5 + k * 0.6); fy = [17, 17, 16, 14][k] - lift * 2
            fx = max(0, min(W - 1, fx))
            lg.path([(bx, by), (kx, ky)], 'l', w=2.6, w1=2)
            lg.path([(kx, ky), ((kx + fx) / 2 + side, (ky + fy) / 2), (fx, fy)], 's', w=2, w1=1)
            lg.set(kx, ky - 1, 'h')
    for y in range(-PAD, H + PAD):
        for x in range(-PAD, W + PAD):
            c = lg.get(x, y)
            if c in ('l', 's'):
                up = lg.get(x, y - 1) in ('l', 's')
                sc.mist(x, y, (70, 66, 80) if not up else ((40, 36, 46) if c == 'l' else (24, 20, 28)), 255)
            elif c == 'h': sc.mist(x, y, (150, 146, 156), 255)
    bd = sc.layer()
    bd.ellipse(18, 5, 6, 4.5, 's')
    hd = sc.layer()
    hd.ellipse(18, 10.5, 4, 3.5, 's')
    for x, y in ((13, 2), (16, 1), (20, 1), (23, 3), (15, 5), (21, 5), (18, 3), (14, 8), (22, 8), (12, 5), (24, 6)):
        sc.px(x, y, (190, 188, 190) if (x + y) % 2 else (140, 138, 142))
    for x, y in ((16, 10), (17, 10), (19, 10), (20, 10), (16, 11), (17, 11), (19, 11), (20, 11), (14, 9), (22, 9), (15, 8), (21, 8)):
        sc.px(x, y, (236, 240, 236))
    sc.px(17, 11, (180, 190, 190)); sc.px(20, 11, (180, 190, 190))
    sc.glow(16, 10, (236, 240, 236), r=0, a=0); sc.glow(20, 10, (236, 240, 236), r=0, a=0)
    op = [0, 1, 0, 1][i]
    for x0, d in ((17, -1), (19, 1)):
        sc.px(x0 + d * op, 14, (210, 206, 196)); sc.px(x0 + d * op, 15, (160, 156, 150)); sc.px(x0 + d * (op + 1) - d, 16, (110, 108, 106))
    return sc.render(rim=(180, 180, 200), rim_k=0.45)

def voldemort(i):
    W, H = SIZES['mg_darkmaster']
    sc = Scene(W, H, {'r': M('black', dither=False), 'R': M('black', bias=-1, dither=False), 'c': M('black', dither=False, hilite=False),
                      'k': T('pale', 2), 'K': T('pale', 1), 'L': T('pale', 3), 'Z': T('pale', 0), 'n': M('nagini'), 'N': M('nagini', bias=-1),
                      'e': Mat([(255, 30, 30)] * 5, flat=True), 'w': T('bone', 3), 'h': T('pale', 4)})
    br = [0, 0, 1, 1][i]
    # плащ развевается
    cl = sc.layer(cast=False)
    wv = [0, 1, 2, 1][i]
    cl.poly([(10, 9), (6, 13), (2, 18 - wv), (0, 25), (12, 25)], 'c')
    cl.line(5, 16 - wv, 4, 25, 'R'); cl.line(8, 13, 8, 25, 'R')
    bd = sc.layer()
    bd.poly([(10, 9), (16, 9), (18, 15), (20, 25), (6, 25), (8, 15)], 'r')
    bd.line(13, 11, 12, 25, 'R'); bd.line(16, 14, 17, 25, 'R')
    # рука с тисовой палочкой — Авада Кедавра
    ar = sc.layer()
    ay = [0, -1, -1, 0][i]
    ar.path([(16, 11), (20, 12 + ay), (22, 12 + ay)], 'r', w=3, w1=2.4)
    ar.line(23, 12 + ay, 24, 12 + ay, 'L')
    ar.line(25, 11 + ay, 27, 9 + ay, 'w')
    # голова: белая лысая, щели-ноздри, красные глаза
    hd = sc.layer(dy=br // 1 if i == 3 else 0)
    hd.ascii(9, 0, """
    ..hLLkk..
    .hLLkkkkK
    .LLkkkkKK
    LeLkkekKK
    LLkkkkkKZ
    .LkZkZkK.
    .LkkkkKK.
    ..KZZZK..
    ...KKK...
    """)
    # Нагайна: кольца у ног, голова поднята
    sn = sc.layer()
    sh = [0, 1, 0, -1][i]
    sn.path([(3, 25), (9, 23), (15, 25), (21, 23), (25, 21), (26 + sh, 18), (28 + sh, 16)], 'n', w=2.4, w1=2)
    sn.path([(1, 25), (6, 25), (12, 25), (18, 25), (24, 24)], 'N', w=1.6)
    sn.ascii(28 + sh, 15, """
    nnn.
    nnnn
    """)
    sc.px(29 + sh, 15, (255, 220, 60))
    for k, (x, y) in enumerate([(8, 23), (14, 25), (20, 23), (25, 20)]): sc.px(x, y, (160, 200, 130))
    if i % 2: sc.px(32 + sh, 16, (200, 40, 50)); sc.px(33 + sh, 17, (200, 40, 50))
    # зелёный луч заклинания
    gx, gy = 28, 8 + ay
    sc.glow(gx, gy, GLOW['avada'], r=2 if i in (1, 2) else 1, a=150)
    for k, (x, y) in enumerate([(30, 6), (31, 5), (32, 3), (33, 2)]):
        if k <= [1, 3, 3, 0][i]: sc.part(x, y + ay, GLOW['avada'] if k % 2 else (200, 255, 200), 230)
    for k in range(2):
        sc.part((k * 7 + i * 3) % 30 + 2, 2 + (k * 5 + i) % 6, (120, 255, 140), 140)
    return sc.render(rim=(140, 255, 160), rim_k=0.4)


# ================================================================ ИКОНКИ ПРЕДМЕТОВ
ISIZES = {'mg_i_wand': (14, 15), 'mg_i_inkpot': (14, 14), 'mg_i_feather': (15, 15), 'mg_i_vial': (10, 14), 'mg_i_robe': (16, 13),
          'mg_i_hourglass': (13, 14), 'mg_i_grimoire': (15, 14), 'mg_i_staff': (14, 15), 'mg_i_bookmark': (14, 14), 'mg_i_glasses': (14, 15),
          'mg_i_shears': (15, 14), 'mg_i_plugs': (17, 13), 'mg_i_banister': (17, 14), 'mg_i_hallmap': (14, 13), 'mg_i_stone': (14, 12), 'mg_i_felix': (15, 12)}
RAMPS.update({
    'glass': [(40, 70, 90), (110, 160, 180), (170, 214, 226), (214, 240, 246), (255, 255, 255)],
    'potred': [(90, 10, 20), (170, 30, 30), (230, 70, 40), (255, 140, 70), (255, 220, 160)],
    'felix': [(120, 70, 10), (210, 150, 20), (250, 210, 60), (255, 240, 140), (255, 255, 230)],
    'choc': [(40, 20, 12), (80, 44, 24), (118, 70, 40), (156, 104, 64), (196, 150, 100)],
    'card': [(80, 40, 90), (150, 80, 160), (200, 130, 210), (230, 180, 240), (255, 230, 255)],
    'dung': [(40, 30, 14), (80, 62, 30), (116, 92, 46), (150, 126, 70), (186, 166, 110)],
    'muff': [(120, 40, 70), (200, 80, 120), (240, 130, 160), (255, 180, 200), (255, 230, 240)],
    'invis': [(70, 80, 110), (130, 150, 180), (180, 196, 220), (214, 226, 242), (246, 250, 255)],
    'eld': [(50, 44, 40), (110, 100, 90), (160, 150, 136), (200, 192, 176), (236, 230, 216)],
    'mapp': [(100, 70, 40), (180, 148, 100), (222, 196, 146), (244, 228, 186), (255, 250, 230)],
    'rstone': [(16, 14, 22), (40, 36, 52), (66, 62, 82), (100, 98, 120), (150, 150, 176)],
})

def icon_scene(name, mats_):
    W, H = ISIZES[name]
    return Scene(W, H, mats_)

def ic_wand():
    sc = icon_scene('mg_i_wand', {'w': M('wood'), 'W': M('wood', bias=-1), 'h': M('leather')})
    L = sc.layer()
    L.path([(1, 14), (5, 10)], 'h', w=2.6)
    L.path([(5, 10), (11, 4)], 'w', w=2, w1=1.4)
    L.set(6, 9, 'W'); L.set(4, 11, 'W')
    sc.glow(12, 3, (255, 252, 214), r=1, a=170)
    sc.part(13, 0, (255, 240, 160)); sc.part(10, 1, (255, 240, 160), 200); sc.part(13, 5, (255, 240, 160), 160)
    return sc.render()

def ic_inkpot():
    sc = icon_scene('mg_i_inkpot', {'p': M('rags'), 'P': M('rags', bias=-1), 'c': M('cloth'), 'd': Mat([(14, 10, 20)] * 5, flat=True)})
    L = sc.layer()
    L.ellipse(7, 9, 5, 4, 'p'); L.rect(5, 3, 9, 5, 'p'); L.line(4, 3, 10, 3, 'c')
    L.rect(6, 1, 8, 2, 'c')
    # порошок мгновенной тьмы: чёрный клуб над мешочком
    for x, y, a in ((7, 0, 240), (6, 0, 200), (8, 0, 200), (5, 1, 230), (9, 1, 230), (4, 0, 160), (10, 0, 160), (3, 1, 130), (11, 1, 130), (12, 0, 100), (2, 0, 100)):
        sc.part(x, y, (24, 18, 34), a)
    sc.part(6, 1, (24, 18, 34), 200); sc.part(8, 1, (24, 18, 34), 200)
    for x, y in ((5, 9), (8, 10), (9, 8)): sc.px(x, y, (30, 24, 34))
    sc.px(6, 8, (200, 190, 150)); sc.px(7, 8, (200, 190, 150))
    return sc.render()

def ic_feather():
    sc = icon_scene('mg_i_feather', {'w': Mat([(80, 90, 120), (190, 200, 222), (236, 240, 248), (252, 252, 255), (255, 255, 255)]), 'W': M('bone', bias=-1), 's': T('bone', 1)})
    L = sc.layer()
    for k in range(11):
        t = k / 10.0
        x = 3 + 9 * t; y = 12 - 10 * t
        wl = 2.5 if 0.15 < t < 0.85 else 1
        L.line(x - wl, y - 0.5 + wl * 0.6, x, y, 'w'); L.line(x, y, x + wl * 0.5, y + wl, 'w')
    L.line(1, 14, 12, 1, 's')
    for x, y in ((6, 9), (9, 6), (4, 10)): sc.px(x, y, (60, 60, 70))
    return sc.render()

def ic_vial():
    sc = icon_scene('mg_i_vial', {'g': Mat(RAMPS['glass'], alpha=255), 'p': M('potred'), 'c': M('cloth')})
    L = sc.layer()
    L.rect(4, 1, 5, 4, 'g'); L.rect(3, 0, 6, 1, 'c')
    L.ellipse(4.5, 9, 4, 4, 'g')
    L.ellipse(4.5, 10, 3, 2.5, 'p')
    sc.px(3, 7, (255, 255, 255)); sc.px(2, 8, (230, 250, 255))
    # пар из ушей — у зелья дымок
    sc.part(7, 0, (230, 230, 240), 160)
    return sc.render()

def ic_robe():
    sc = icon_scene('mg_i_robe', {'c': Mat(RAMPS['invis'], alpha=230), 'C': Mat(RAMPS['invis'], alpha=230, bias=-1)})
    L = sc.layer()
    L.poly([(4, 1), (11, 1), (15, 11), (12, 12), (8, 10), (4, 12), (0, 11)], 'c')
    L.line(7, 3, 5, 11, 'C'); L.line(9, 3, 11, 11, 'C')
    for x, y in ((3, 6), (12, 5), (8, 2)): sc.part(x, y, (255, 255, 255), 230)
    return sc.render()

def ic_hourglass():
    sc = icon_scene('mg_i_hourglass', {'g': M('gold'), 'G': M('gold', bias=-1), 's': Mat(RAMPS['glass'], flat=True, bias=1), 'y': T('felix', 3)})
    L = sc.layer()
    L.ellipse(6, 7, 6, 6, 'g'); L.ellipse(6, 7, 4, 4, 's')
    L.line(6, 3, 6, 11, 'G'); L.ellipse(6, 7, 2, 4, 's')
    L.rect(5, 5, 7, 5, 'y'); L.rect(6, 7, 6, 7, 'y'); L.rect(5, 9, 7, 10, 'y')
    sc.px(6, 0, (255, 246, 196))
    return sc.render()

def ic_grimoire():
    sc = icon_scene('mg_i_grimoire', {'b': M('leather'), 'B': M('leather', bias=-1), 'p': T('parch', 3), 'P': T('parch', 2)})
    L = sc.layer()
    L.poly([(1, 2), (12, 1), (14, 11), (3, 13)], 'b')
    L.line(1, 2, 3, 13, 'B')
    L.line(4, 13, 14, 11, 'p'); L.line(13, 1, 14, 10, 'P')
    # «Собственность Принца-полукровки» — тиснёная надпись и закорючки
    for x, y in ((5, 5), (7, 5), (9, 4), (6, 8), (8, 8), (10, 7)): sc.px(x, y, (214, 170, 80))
    sc.glow(11, 10, (170, 255, 170), r=0, a=0)
    return sc.render()

def ic_staff():
    sc = icon_scene('mg_i_staff', {'w': M('eld'), 'W': M('eld', bias=-1)})
    L = sc.layer()
    L.path([(1, 14), (4, 11), (7, 8), (12, 3)], 'w', w=2.4, w1=1.3)
    # узлы-бусины бузины
    for x, y in ((3, 12), (5, 10), (7, 8), (9, 6)): L.set(x + 1, y - 1, 'w'); L.set(x, y, 'W')
    sc.glow(13, 2, (200, 230, 255), r=1, a=170)
    sc.part(12, 0, (230, 240, 255), 220); sc.part(10, 1, (230, 240, 255), 150)
    return sc.render()

def ic_bookmark():
    sc = icon_scene('mg_i_bookmark', {'c': M('card'), 'C': M('card', bias=-1), 'k': T('skin', 2), 'y': T('blond', 3)})
    L = sc.layer()
    L.poly([(2, 1), (12, 2), (11, 13), (1, 12)], 'c')
    L.ellipse(6.5, 5, 2.5, 2.5, 'k'); L.rect(4, 3, 9, 3, 'y'); L.rect(4, 4, 4, 5, 'y')
    # росчерк автографа
    for x, y in ((3, 10), (4, 9), (5, 10), (6, 9), (7, 10), (8, 9), (9, 10)): sc.px(x, y, (60, 30, 80))
    sc.part(12, 0, (255, 240, 160)); sc.part(13, 1, (255, 240, 160), 150)
    return sc.render()

def ic_frog():
    sc = icon_scene('mg_i_glasses', {'c': M('choc'), 'C': M('choc', bias=-1), 'b': M('card'), 'B': M('card', bias=-1), 'y': T('gold', 3)})
    L = sc.layer()
    # пятиугольная коробка
    L.poly([(0, 10), (7, 8), (13, 10), (12, 14), (1, 14)], 'b')
    L.line(0, 10, 13, 10, 'y')
    # шоколадная лягушка в прыжке: лапы врозь
    F = sc.layer(edge=True)
    F.ellipse(7, 4, 3.5, 2.5, 'c')
    F.ellipse(5, 1.5, 1.2, 1.2, 'c'); F.ellipse(9, 1.5, 1.2, 1.2, 'c')
    F.path([(4, 5), (2, 7), (1, 6)], 'C'); F.path([(10, 5), (12, 7), (12, 6)], 'C')
    sc.px(5, 1, (255, 240, 200)); sc.px(9, 1, (255, 240, 200))
    sc.px(6, 5, (70, 40, 24)); sc.px(7, 5, (70, 40, 24)); sc.px(8, 5, (70, 40, 24))
    sc.px(4, 12, (255, 230, 255)); sc.px(9, 12, (255, 230, 255))
    return sc.render()

def ic_dung():
    sc = icon_scene('mg_i_shears', {'d': M('dung'), 'D': M('dung', bias=-1), 'b': M('cloth'), 'B': M('cloth', bias=-1)})
    L = sc.layer()
    # мешок с навозом
    L.poly([(3, 4), (11, 4), (13, 12), (1, 12)], 'b')
    L.rect(5, 2, 9, 4, 'B'); L.line(4, 4, 10, 4, 'D')
    D = sc.layer()
    D.ellipse(7, 2, 2.5, 1.5, 'd'); D.ellipse(7, 0.5, 1.5, 0.6, 'd')
    for x, y in ((4, 8), (9, 9)): sc.px(x, y, (196, 160, 110))
    for k, (x, y) in enumerate(((12, 1), (13, 0), (2, 1))): sc.part(x, y, (150, 200, 100), 200)
    return sc.render()

def ic_plugs():
    sc = icon_scene('mg_i_plugs', {'m': M('muff'), 'M': M('muff', bias=-1), 's': M('silver')})
    L = sc.layer()
    L.path([(3, 8), (3, 4), (6, 1), (10, 1), (13, 4), (13, 8)], 's', w=2)
    E = sc.layer()
    E.ellipse(3, 9, 3, 3, 'm'); E.ellipse(13, 9, 3, 3, 'm')
    return sc.render()

def ic_hat():
    sc = icon_scene('mg_i_banister', {'h': M('lilac'), 'H': M('lilac', bias=-1), 'r': M('orange'), 'g': M('gold')})
    L = sc.layer()
    L.poly([(8, 0), (12, 8), (15, 11), (1, 11), (4, 8)], 'h')
    L.ellipse(8, 11, 7.5, 1.5, 'h')
    L.line(4, 9, 12, 9, 'r')
    # щитовые чары — голубое мерцание вокруг
    S_ = [(0, 6), (16, 6), (2, 2), (14, 2), (8, 13)]
    for x, y in S_: sc.part(x, y, (150, 220, 255), 220)
    sc.px(8, 5, (255, 220, 120)); sc.px(7, 6, (255, 220, 120)); sc.px(9, 6, (255, 220, 120))
    return sc.render()

def ic_map():
    sc = icon_scene('mg_i_hallmap', {'p': M('mapp', dither=False), 'P': M('mapp', bias=-1), 'q': T('mapp', 1)})
    L = sc.layer()
    L.poly([(1, 1), (5, 2), (9, 1), (13, 2), (12, 12), (8, 11), (4, 12), (0, 11)], 'p')
    L.line(5, 2, 4, 12, 'q'); L.line(9, 1, 8, 11, 'q')
    # следы ног
    for x, y in ((2, 9), (3, 7), (6, 6), (7, 4), (10, 5), (11, 3)): sc.px(x, y, (80, 50, 40))
    sc.px(10, 8, (180, 40, 40))
    return sc.render()

def ic_stone():
    sc = icon_scene('mg_i_stone', {'s': M('rstone'), 'S': M('rstone', bias=-1)})
    L = sc.layer()
    L.poly([(3, 1), (10, 1), (13, 5), (10, 11), (3, 11), (0, 5)], 's')
    # знак Даров смерти: треугольник, круг, черта — светится
    c = (210, 220, 255)
    for x, y in ((6, 2), (5, 4), (4, 6), (3, 8), (8, 4), (9, 6), (10, 8), (4, 8), (5, 8), (6, 8), (7, 8), (8, 8), (9, 8),
                 (6, 3), (6, 4), (6, 5), (6, 6), (6, 7), (5, 6), (7, 6), (5, 7), (7, 7), (6, 5)):
        sc.px(x, y, c)
    sc.px(7, 2, c)
    sc.glow(6, 6, (230, 236, 255), r=0, a=0)
    sc.part(12, 0, (220, 230, 255), 220); sc.part(1, 1, (220, 230, 255), 160)
    return sc.render()

def ic_felix():
    sc = icon_scene('mg_i_felix', {'g': Mat(RAMPS['glass']), 'f': M('felix'), 'c': M('cloth')})
    L = sc.layer()
    L.rect(2, 4, 3, 6, 'g'); L.rect(0, 4, 1, 6, 'c')
    L.ellipse(9, 6, 5, 4.5, 'g')
    L.ellipse(9, 6.5, 4, 3.5, 'f')
    sc.px(7, 4, (255, 255, 255)); sc.px(8, 3, (255, 255, 230))
    for x, y in ((13, 1), (5, 1)): sc.part(x, y, (255, 230, 100), 255)
    sc.part(14, 0, (255, 240, 170), 140); sc.part(12, 0, (255, 240, 170), 120)
    return sc.render()

# ================================================================ НОВЫЕ МОНСТРЫ (по 3 на башню)
SIZES.update({
 'mg_diary': (18, 16), 'mg_baron': (18, 24), 'mg_basilisk': (26, 19),
 'mg_spider': (32, 19), 'mg_skrewt': (22, 15), 'mg_niffler': (17, 14),
 'mg_umbridge': (17, 22), 'mg_bludger': (16, 16), 'mg_bellatrix': (19, 24),
})
RAMPS.update({
    'diary': [(14, 10, 18), (30, 24, 34), (50, 40, 54), (80, 66, 84), (124, 108, 130)],
    'baron': [(60, 66, 84), (130, 140, 158), (178, 186, 200), (214, 220, 230), (244, 248, 252)],
    'sblood': [(70, 76, 92), (150, 156, 172), (200, 206, 218), (232, 236, 244), (255, 255, 255)],
    'basil': [(14, 40, 22), (30, 84, 40), (54, 124, 52), (98, 168, 74), (170, 214, 130)],
    'basilb': [(70, 70, 30), (140, 140, 70), (190, 188, 110), (220, 218, 150), (246, 244, 200)],
    'acro': [(10, 8, 14), (26, 22, 30), (44, 40, 50), (74, 70, 82), (118, 114, 126)],
    'skrewt': [(96, 70, 70), (176, 140, 132), (214, 186, 172), (236, 214, 200), (252, 240, 230)],
    'shell': [(54, 44, 40), (110, 92, 80), (150, 128, 108), (186, 166, 142), (220, 206, 184)],
    'niff': [(8, 8, 12), (22, 22, 28), (38, 38, 46), (64, 64, 76), (104, 104, 120)],
    'pink': [(110, 40, 72), (206, 96, 140), (240, 146, 180), (255, 190, 212), (255, 228, 238)],
    'iron': [(10, 10, 14), (34, 34, 40), (58, 58, 66), (96, 96, 108), (150, 150, 164)],
    'bellas': [(20, 14, 24), (40, 30, 46), (62, 48, 70), (92, 74, 102), (136, 118, 146)],
})

# ДНЕВНИК ТОМА РЕДДЛА (mg_diary 18x16): чёрная тетрадь парит раскрытой, на странице проступают и тают чернила, над ней — бледная тень Реддла
def diary(i):
    W, H = SIZES['mg_diary']
    sc = Scene(W, H, {'c': M('diary', dither=False), 'C': M('diary', bias=-1), 'p': M('parch', dither=False), 'P': M('parch', bias=-1, flat=True),
                      'g': T('gold', 3), 'h': Mat(RAMPS['ghost'], alpha=120, flat=True, bias=-1)})
    bob = [0, -1, -1, 0][i]
    # призрачный силуэт Реддла: проступает и гаснет
    gh = sc.layer(cast=False)
    if i in (1, 2):
        gh.ellipse(9, 3 + bob, 2, 2, 'h'); gh.poly([(6, 6 + bob), (12, 6 + bob), (13, 9 + bob), (5, 9 + bob)], 'h')
    cv = sc.layer(dy=bob)
    # обложка снизу (корешок посередине) и раскрытые страницы
    cv.poly([(1, 9), (8, 10), (10, 10), (17, 9), (17, 13), (10, 14), (8, 14), (1, 13)], 'c')
    pg = sc.layer(dy=bob)
    lift = [0, 1, 0, 0][i]
    pg.poly([(1, 7 - lift), (8, 8), (8, 12), (1, 11)], 'p')
    pg.poly([(10, 8), (17, 7 - lift), (17, 11), (10, 12)], 'p')
    pg.line(9, 9, 9, 12, 'C')
    # строки чернил: проявляются по одной и тают
    ink = (30, 30, 70)
    rows = [[], [(3, 9)], [(3, 9), (3, 10)], [(11, 9)]][i]
    for x, y in rows:
        for k in range(4):
            if (k + y) % 5: sc.px(x + k, y + bob - (lift if x < 9 else 0) + (1 if k > 1 and x < 9 else 0) * 0, ink)
    if i == 3:
        for k in range(4): sc.px(11 + k, 10 + bob, (60, 60, 110))
    # золотые буквы на корешке, клякса капает
    sc.px(9, 13 + bob, (226, 170, 58))
    drip = [None, (5, 14), (5, 15), None][i]
    if drip: sc.part(drip[0], drip[1] + bob, (30, 30, 70), 230)
    if i == 2: sc.part(14, 5, (200, 230, 255), 160)
    return sc.render(rim=(170, 160, 210), rim_k=0.35)

# КРОВАВЫЙ БАРОН (mg_baron 18x24): серебристый призрак, пустые глаза, мантия в серебряной крови, кандалы и цепи
def baron(i):
    W, H = SIZES['mg_baron']
    gm = Mat(RAMPS['baron'], alpha=215)
    sc = Scene(W, H, {'g': gm, 'G': Mat(RAMPS['baron'], alpha=215, bias=-1), 'b': Mat(RAMPS['sblood'], alpha=235, bias=1, flat=True),
                      'h': Mat(RAMPS['baron'], alpha=225, bias=-2, flat=True), 'k': M('iron'), 'K': T('iron', 3)})
    bob = [0, -1, -1, 0][i]
    sw = [0, 1, 0, -1][i]
    bd = sc.layer(dy=bob)
    # мантия, книзу рвётся в дымку
    bd.poly([(6, 8), (12, 8), (14, 14), (15, 21), (12, 20), (10, 22), (8, 20), (5, 22), (3, 20), (4, 14)], 'g')
    bd.shift_rows(lambda y: sw if y > 17 else 0)
    bd.line(9, 10, 8, 20, 'G'); bd.line(12, 12, 13, 20, 'G')
    # пятна серебряной крови на груди
    for x, y in ((7, 11), (8, 12), (7, 13), (10, 15), (11, 14)): bd.set(x, y, 'b')
    hd = sc.layer(dy=bob)
    hd.ascii(6, 1, """
    .hhhh.
    hgggggh
    gggggg.
    gggggg.
    gggggg.
    .gGGg..
    .gggg..
    ..gg...
    """)
    # пустые глаза-провалы, впалые щёки, острая бородка
    for x in (7, 10):
        sc.px(x, 4 + bob, (24, 28, 44)); sc.px(x, 5 + bob, (70, 76, 96))
    sc.px(8, 7 + bob, (90, 96, 116)); sc.px(9, 7 + bob, (90, 96, 116))
    sc.px(7, 6 + bob, (150, 158, 176)); sc.px(10, 6 + bob, (150, 158, 176))
    # руки в кандалах, цепь болтается
    ar = sc.layer(dy=bob)
    ar.path([(5, 10), (3, 13), (3, 15)], 'g', w=2); ar.path([(13, 10), (15, 13), (15, 15)], 'g', w=2)
    ar.rect(2, 15, 4, 15, 'k'); ar.rect(14, 15, 16, 15, 'k')
    ch = sc.layer(dy=bob, cast=False)
    sag = [3, 4, 3, 2][i]
    for k in range(9):
        t = k / 8.0
        x = 3 + 12 * t; y = 16 + sag * (1 - (2 * t - 1) ** 2)
        ch.set(x, y, 'k' if k % 2 else 'K')
    ch.path([(15, 16), (16 + sw, 19), (16 + sw, 21)], 'k')
    sc.px(16 + sw, 21 + bob, (150, 150, 164))
    for k in range(2):
        sc.mist(4 + ((k * 7 + i * 3) % 11), 22 + k, (200, 210, 230), 90)
    return sc.render(rim=(230, 240, 255), rim_k=0.4)

# ВАСИЛИСК (mg_basilisk 26x19): огромный изумрудный змей, кольца, голова поднята, жёлтые глаза-плошки, гребень, раздвоенный язык
def basilisk(i):
    W, H = SIZES['mg_basilisk']
    sc = Scene(W, H, {'s': M('basil'), 'S': M('basil', bias=-1), 'b': M('basilb'), 'r': T('redc', 2), 'R': T('redc', 1),
                      't': T('teeth', 3), 'm': T('tongue', 1)})
    sway = [0, 1, 1, 0][i]
    rise = [0, 0, -1, -1][i]
    # кольца
    cl = sc.layer()
    cl.ellipse(8, 15, 7, 3, 'S'); cl.ellipse(10, 13, 7, 3, 's')
    cl.path([(3, 15), (1, 13), (2, 10)], 'S', w=2, w1=1)
    # шея поднимается
    nk = sc.layer()
    nk.path([(13, 13), (16, 10), (17 + sway, 7 + rise), (18 + sway, 5 + rise)], 's', w=4, w1=3.5)
    nk.path([(15, 12), (17, 9), (18 + sway, 7 + rise)], 'b', w=1.5)
    hd = sc.layer(dx=sway, dy=rise)
    hd.ascii(15, 1, """
    ...rR......
    ..rRr......
    .sssssss...
    sssssssss..
    sssssssssss
    .sssssssss.
    ..sssmm....
    """)
    # жёлтые глаза
    for (x, y) in ((19, 4), (20, 4)): sc.glow(x + sway, y + rise, GLOW['eyeyel'], r=0, a=0)
    sc.px(19 + sway, 4 + rise, (255, 230, 80)); sc.px(20 + sway, 4 + rise, (255, 250, 170))
    sc.px(19 + sway, 5 + rise, (200, 160, 30))
    # пасть и язык
    op = i in (1, 2)
    if op:
        sc.px(24 + sway, 6 + rise, (240, 236, 220)); sc.px(22 + sway, 6 + rise, (240, 236, 220))
        sc.px(25 + sway, 6 + rise, (200, 70, 80))
    if i == 2:
        sc.part(25 + sway, 7 + rise, (200, 70, 80)); sc.part(25, 8 + rise, (230, 120, 120), 200)
    # чешуя — точки на кольцах
    for x, y in ((6, 13), (10, 12), (13, 14), (4, 15), (8, 16)): sc.px(x, y, (98, 168, 74))
    return sc.render(rim=(190, 240, 140), rim_k=0.35)

# АКРОМАНТУЛ (mg_spider 24x16): чёрный мохнатый паук, восемь глаз, клешни-жвала щёлкают
def acromantula(i):
    W, H = SIZES['mg_spider']
    sc = Scene(W, H, {'s': M('acro'), 'S': M('acro', bias=-1), 'l': M('acro', bias=-1, dither=False), 'p': T('bone', 2), 'P': T('bone', 1)})
    br = [0, 1, 0, 1][i]
    cx = 16
    # ноги: колени высоко, лапы расставлены веером — между ними просвет, каждая читается
    LEGS = [((2, 10), (5, 9), (4, 17)), ((2, 9), (8, 4), (10, 17)), ((2, 8), (11, 2), (15, 13)), ((2, 6), (9, 0), (15, 6))]
    lg = sc.layer(cast=False)
    for k, (b0, k0, f0) in enumerate(LEGS):
        for side in (-1, 1):
            lift = br if (k + (side > 0)) % 2 else 1 - br
            kx, ky = cx + side * k0[0], k0[1] + 1 - lift
            lg.path([(cx + side * b0[0], b0[1]), (kx, ky)], 'l', w=1.6)
            lg.path([(kx, ky), (cx + side * f0[0], f0[1] - (lift if k == 3 else 0))], 'S', w=1)
    bd = sc.layer(dy=br)
    bd.ellipse(cx, 5, 4.5, 4, 's')
    for x, y in ((cx - 4, 3), (cx - 2, 1), (cx + 2, 1), (cx + 4, 3)): bd.set(x, y, 'S')
    hd = sc.layer(dy=br)
    hd.ellipse(cx, 10, 3, 2, 's')
    # седой узор на брюшке
    for x, y in ((cx - 1, 4), (cx + 1, 4), (cx, 6), (cx, 3)): sc.px(x, y + br, (118, 114, 126))
    # жвала щёлкают
    op = [0, 1, 2, 1][i]
    jw = sc.layer(dy=br)
    jw.path([(cx - 1, 12), (cx - 2 - op * 0.5, 14), (cx - 1, 15)], 'p'); jw.path([(cx + 1, 12), (cx + 2 + op * 0.5, 14), (cx + 1, 15)], 'p')
    for x in (cx - 2, cx - 1, cx + 1, cx + 2): sc.px(x, 9 + br, (236, 236, 236))
    for x in (cx - 1, cx + 1, cx - 3, cx + 3): sc.px(x, 10 + br, (170, 170, 180))
    if op == 2: sc.part(cx, 13 + br, (140, 220, 90), 220)
    return sc.render(rim=(150, 150, 170), rim_k=0.45)

# СОПЛОХВОСТЫЙ СКРУТ (mg_skrewt 22x15): бледный безголовый панцирный, много лапок, хвост стреляет искрами
def skrewt(i):
    W, H = SIZES['mg_skrewt']
    sc = Scene(W, H, {'k': M('skrewt'), 'K': M('skrewt', bias=-1), 'a': M('shell'), 'A': M('shell', bias=-1), 'l': T('skrewt', 1)})
    br = [0, 1, 0, 1][i]
    lg = sc.layer(cast=False)
    for k in range(5):
        x = 7 + k * 2.6; lift = (k + i) % 2
        lg.path([(x, 10), (x - 1, 12 + 0), (x - 1 + lift, 14)], 'l')
    bd = sc.layer(dy=br)
    bd.ellipse(13, 9, 7, 3, 'k')
    # панцирь сегментами
    sh = sc.layer(dy=br)
    sh.poly([(7, 8), (9, 5), (18, 5), (20, 8)], 'a')
    for x in (10, 13, 16): sh.line(x, 5, x, 8, 'A')
    # передний конец: присоски-жвалы
    bd.path([(19, 10), (21, 9)], 'k', w=2); bd.set(21, 11, 'K')
    # хвост загнут, на конце — взрыв
    tl = sc.layer(dy=br)
    tl.path([(7, 9), (4, 8), (2, 6), (2, 4)], 'k', w=2.5, w1=2)
    blast = [0, 1, 3, 2][i]
    if blast:
        c1, c2 = GLOW['fire'], GLOW['fire2']
        sc.glow(2, 2 + br, c1 if blast > 1 else c2, r=blast - 1 if blast > 1 else 0, a=170)
        for k in range(blast * 2):
            sc.part(1 + (k * 3 + i) % 4, (2 + br) - 1 - (k % 3), c2 if k % 2 else c1, 230)
    else:
        sc.part(2, 2 + br, (255, 200, 80), 200)
    return sc.render(rim=(255, 220, 180), rim_k=0.3)

# НЮХЛЕР (mg_niffler 17x14): чёрный пушистый зверёк, длинный утиный нос, в лапах золотые монеты, из сумки сыплются ещё
def niffler(i):
    W, H = SIZES['mg_niffler']
    sc = Scene(W, H, {'n': M('niff'), 'N': M('niff', bias=-1), 'o': T('tongue', 3), 'g': M('gold'), 'G': T('gold', 3)})
    hop = [0, -1, 0, 0][i]
    bd = sc.layer(dy=hop)
    bd.ellipse(7, 8, 5, 4, 'n')
    bd.path([(4, 12), (3, 13)], 'N'); bd.path([(9, 12), (10, 13)], 'N')
    # хвостик и пух
    bd.set(1, 7, 'n'); bd.set(2, 5, 'n'); bd.set(5, 4, 'n')
    hd = sc.layer(dy=hop)
    hd.ellipse(11, 6, 3, 2.5, 'n')
    sn = [0, 1, 0, 1][i]
    hd.path([(13, 6), (15, 6 + sn * 0.5), (16, 7)], 'o', w=2, w1=1.5)
    sc.px(11, 5 + hop, (240, 240, 250)); sc.px(12, 5 + hop, (20, 20, 24))
    # лапы с монетой
    ar = sc.layer(dy=hop)
    ar.path([(10, 9), (12, 10)], 'N', w=1.5)
    cy = [10, 10, 9, 10][i]
    ar.ellipse(13, cy, 1, 1, 'g')
    # монеты из сумки на брюхе — вылетают по одной
    for k, (x, y) in enumerate(((6, 11), (5, 12), (7, 13))):
        sc.px(x, y + hop, (250, 214, 104) if k != i % 3 else (255, 246, 196))
    glint = [(13, 9), (6, 11), (14, 9), (5, 12)][i]
    sc.part(glint[0], glint[1] + hop - 1, (255, 255, 230), 220)
    if i == 1: sc.part(9, 2, (250, 214, 104), 255)
    if i == 2: sc.part(9, 1, (226, 170, 58), 230)
    return sc.render(rim=(140, 140, 170), rim_k=0.5)

# ДОЛОРЕС АМБРИДЖ (mg_umbridge 17x22): приземистая, жабье широкое лицо, розовая кофта, чёрный бантик в кудрях, палочка-коротышка; «кхе-кхе»
def umbridge(i):
    W, H = SIZES['mg_umbridge']
    sc = Scene(W, H, {'p': M('pink'), 'P': M('pink', bias=-1), 'k': M('skin'), 'K': T('skin', 1), 'y': M('wood'),
                      'b': T('black', 1), 'B': T('black', 2), 'w': T('wood', 1), 'm': Mat([(140, 60, 70)] * 5, flat=True)})
    br = [0, 0, 1, 1][i]
    bd = sc.layer()
    bd.poly([(4, 10), (12, 10), (14, 15), (15, 21), (2, 21), (3, 15)], 'p')
    bd.line(8, 12, 8, 21, 'P')
    for y in (13, 16, 19): bd.set(8, y, 'b')
    hd = sc.layer(dy=br)
    hd.ascii(3, 1, """
    ...yyyyy...
    ..yyyyyyy..
    .yykkkkkyy.
    .ykkkkkkky.
    .kkkkkkkkk.
    .kkkkkkkkk.
    ..kkmmmkk..
    ...kkkkk...
    """)
    # бантик
    bw = sc.layer(dy=br)
    bw.ascii(10, 0, """
    b.b
    bBb
    b.b
    """)
    sc.px(6, 5 + br, (30, 20, 20)); sc.px(10, 5 + br, (30, 20, 20))
    sc.px(6, 4 + br, (110, 70, 60)); sc.px(10, 4 + br, (110, 70, 60))
    # рука: то к губам (кхе-кхе), то с палочкой вперёд
    ar = sc.layer()
    if i in (1, 2):
        ar.path([(4, 12), (3, 10), (5, 8 + br)], 'p', w=2.2); ar.set(6, 8 + br, 'k')
    else:
        ar.path([(12, 12), (14, 13), (15, 13)], 'p', w=2.2); ar.set(16, 13, 'k'); ar.line(16, 12, 16, 10, 'w')
        sc.glow(16, 9, (255, 150, 200), r=1 if i == 3 else 0, a=140)
    if i == 2:
        sc.part(2, 6 + br, (255, 200, 220), 200); sc.part(1, 5 + br, (255, 220, 230), 140)
    return sc.render(rim=(255, 200, 230), rim_k=0.35)

# БЕШЕНЫЙ БЛАДЖЕР (mg_bludger 16x16): чугунный мяч, заколдованный Добби, носится со свистом, следы скорости
def bludger(i):
    W, H = SIZES['mg_bludger']
    sc = Scene(W, H, {'i': M('iron'), 'I': M('iron', bias=-1)})
    pos = [(9, 7), (10, 6), (9, 8), (8, 7)][i]
    bl = sc.layer()
    bl.disc(pos[0], pos[1], 4, 'i')
    # шов вращается
    seams = [((6, 7), (12, 7)), ((7, 4), (11, 10)), ((9, 3), (9, 11)), ((11, 4), (7, 10))][i]
    a, b = seams
    bl.line(a[0] + pos[0] - 9, a[1] + pos[1] - 7, b[0] + pos[0] - 9, b[1] + pos[1] - 7, 'I')
    # полосы скорости сзади
    for k in range(3):
        y = pos[1] - 2 + k * 2
        ln = 3 + (k + i) % 3
        for x in range(pos[0] - 5 - ln, pos[0] - 5):
            sc.part(x, y, (200, 200, 220), 60 + 40 * (x - (pos[0] - 5 - ln)))
    if i == 3:
        sc.part(13, 12, (220, 220, 230), 180); sc.part(14, 13, (220, 220, 230), 120)
    sc.px(pos[0] - 2, pos[1] - 2, (170, 170, 190))
    return sc.render(rim=(170, 170, 200), rim_k=0.45)

# БЕЛЛАТРИСА ЛЕСТРЕЙНДЖ (mg_bellatrix 19x24): копна чёрных кудрей, тяжёлые веки, корсет и рваное платье, кривая палочка, безумный смех
def bellatrix(i):
    W, H = SIZES['mg_bellatrix']
    sc = Scene(W, H, {'d': M('bellas', dither=False), 'D': M('bellas', bias=-1, dither=False), 'h': M('hairblk'), 'H': M('hairblk', bias=-1),
                      'k': T('pale', 2), 'K': T('pale', 1), 'w': T('wood', 0), 'm': Mat([(120, 30, 40)] * 5, flat=True)})
    sw = [0, 1, 0, -1][i]
    # копна волос позади
    hr = sc.layer(cast=False)
    hr.ellipse(9, 5, 6, 5, 'H')
    hr.shift_rows(lambda y: (sw if y < 4 else (-sw if y > 8 else 0)))
    for x, y in ((2, 9), (3, 11), (15, 10), (16, 12), (1, 6), (17, 6)): hr.set(x + (sw if y < 9 else 0), y, 'H')
    bd = sc.layer()
    bd.poly([(6, 10), (12, 10), (13, 15), (16, 23), (13, 22), (10, 23), (7, 22), (2, 23), (5, 15)], 'd')
    bd.line(9, 11, 9, 16, 'D'); bd.line(6, 17, 4, 23, 'D'); bd.line(12, 17, 14, 23, 'D')
    hd = sc.layer()
    hd.ascii(6, 2, """
    .hhhhhh.
    hhkkkkhh
    hkkkkkkh
    hkkkkkkh
    hkkkkkh.
    .kkmmk..
    ..kkk...
    """)
    sc.px(8, 5, (20, 12, 20)); sc.px(11, 5, (20, 12, 20))
    sc.px(8, 4, (70, 60, 80)); sc.px(11, 4, (70, 60, 80))
    if i in (1, 2): sc.px(9, 7, (240, 236, 226)); sc.px(10, 7, (240, 236, 226))
    # кудри поверх лба
    cu = sc.layer()
    for x, y in ((5, 2), (7, 1), (10, 1), (12, 2), (13, 4), (4, 4)): cu.set(x + (sw if i % 2 else 0), y, 'h')
    # рука с палочкой — выпад
    ar = sc.layer()
    lx = [0, 1, 2, 1][i]
    ar.path([(12, 11), (14, 13), (15, 14 - lx * 0.5)], 'd', w=2.2, w1=1.8)
    ar.set(16, 14 - lx * 0.5, 'k')
    wy = 14 - lx * 0.5
    ar.line(17, wy - 1, 18, wy - 3, 'w')
    if i == 2:
        sc.glow(18, wy - 4, GLOW['stup'], r=1, a=150); sc.part(17, wy - 6, GLOW['stup2'], 200)
    elif i == 1:
        sc.px(18, wy - 4, GLOW['stup2'])
    return sc.render(rim=(200, 170, 230), rim_k=0.4)

ICONS = {'mg_i_wand': ic_wand, 'mg_i_inkpot': ic_inkpot, 'mg_i_feather': ic_feather, 'mg_i_vial': ic_vial, 'mg_i_robe': ic_robe,
         'mg_i_hourglass': ic_hourglass, 'mg_i_grimoire': ic_grimoire, 'mg_i_staff': ic_staff, 'mg_i_bookmark': ic_bookmark,
         'mg_i_glasses': ic_frog, 'mg_i_shears': ic_dung, 'mg_i_plugs': ic_plugs, 'mg_i_banister': ic_hat, 'mg_i_hallmap': ic_map,
         'mg_i_stone': ic_stone, 'mg_i_felix': ic_felix}

def anim(fn, n=4):
    ims = [fn(i) for i in range(n)]
    return fit(ims, ims[0].width - 2 * PAD, ims[0].height - 2 * PAD)

BUILD = {
    'mg_keeper': lambda: anim(lockhart), 'mg_rootking': lambda: anim(aragog), 'mg_darkmaster': lambda: anim(voldemort),
    'mg_bookgolem': lambda: anim(troll), 'mg_archivist': lambda: anim(filch), 'mg_strangler': lambda: anim(willow),
    'mg_packlord': lambda: anim(fenrir), 'mg_stoneguard': lambda: anim(fluffy),
    'mg_wolf': lambda: anim(werewolf), 'mg_armor': lambda: anim(armor), 'mg_portrait': lambda: anim(cadogan),
    'mg_duelist': lambda: anim(deatheater), 'mg_acolyte': lambda: anim(boggart),
    'mg_ghost': lambda: anim(myrtle), 'mg_vine': lambda: anim(snare), 'mg_pod': lambda: anim(tentacula),
    'mg_bramble': lambda: anim(bubotuber), 'mg_toad': lambda: anim(trevor), 'mg_wisp': lambda: anim(hinkypunk),
    'mg_book': lambda: anim(pixie), 'mg_inkling': lambda: anim(peeves), 'mg_bookworm': lambda: anim(flobber),
    'mg_gargoyle': lambda: anim(gargoyle), 'mg_mimicbook': lambda: anim(monbook), 'mg_quill': lambda: anim(quill),
    'mg_phantom': lambda: anim(snape),
    'mg_shusher': lambda: anim(dementor),
    'mg_diary': lambda: anim(diary), 'mg_baron': lambda: anim(baron), 'mg_basilisk': lambda: anim(basilisk),
    'mg_spider': lambda: anim(acromantula), 'mg_skrewt': lambda: anim(skrewt), 'mg_niffler': lambda: anim(niffler),
    'mg_umbridge': lambda: anim(umbridge), 'mg_bludger': lambda: anim(bludger), 'mg_bellatrix': lambda: anim(bellatrix),
}

for _n, _f in ICONS.items():
    BUILD[_n] = (lambda f: (lambda: anim(lambda i: f(), 1)))(_f)
