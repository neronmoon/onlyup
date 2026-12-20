# Арт сезона «Есть только война» (void, канон Warhammer 40 000): монстры, боссы, иконки, карты, следы, святилище, карточка сезона.
# Монстры, боссы, иконки и карты рисуются фигурами через paint.py (объём, свет сверху-слева, цветной контур, контровой свет,
# свечение, частицы; 4 живых кадра). Следы, святилище и карточка сезона — ASCII-спрайты ниже.
# Запуск: uv run --with pillow python tools/art/void.py  -> assets/seasons/void/atlas.png|txt
# Комнату (room.png) рисует отдельный скрипт.
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from common import sprite, outline, breathe, Atlas, out_dir, OUTLINE

P = {
    'o': OUTLINE,
    # кость
    'W': (236, 224, 190), 'w': (222, 206, 170), 'v': (176, 158, 120), 'V': (120, 104, 76),
    # золото
    'Y': (240, 204, 96), 'y': (214, 170, 60), 'j': (150, 108, 32),
    # кровь / багрянец
    'R': (190, 50, 40), 'r': (150, 30, 30), 'q': (96, 18, 22),
    # сталь
    'S': (110, 116, 130), 's': (70, 74, 86), 'd': (42, 44, 54), 'D': (150, 156, 170),
    # пламя свечи
    'F': (255, 240, 170), 'f': (255, 214, 110), 'e': (230, 140, 50),
    # пустота
    'Z': (230, 190, 255), 'P': (180, 110, 220), 'p': (124, 58, 160), 'u': (70, 30, 100),
    # кислота
    'A': (190, 240, 100), 'a': (150, 210, 60), 'z': (80, 130, 30),
    # хитин
    'H': (210, 130, 180), 'h': (180, 90, 140), 'x': (110, 50, 90),
    # ржавчина
    'T': (200, 120, 60), 't': (150, 80, 40), 'n': (96, 52, 30),
    # кожа громил
    'G': (120, 170, 70), 'g': (90, 140, 60), 'm': (56, 90, 40),
    # бледная кожа
    'c': (226, 206, 186), 'C': (176, 150, 140),
    # латунь
    'b': (214, 160, 80), 'B': (150, 100, 40),
    # красная линза
    'l': (255, 70, 50), 'L': (255, 190, 150),
    # экран
    'E': (120, 230, 110), 'i': (40, 110, 50),
    # личинка
    'U': (232, 222, 150), 'Q': (200, 186, 116), 'N': (146, 130, 76),
    # дерево / мешковина
    'M': (140, 100, 64), 'k': (92, 62, 40),
    # белый блик
    'I': (255, 255, 250),
    # синий Ультрамаринов
    'K': (90, 130, 220), 'O': (46, 76, 160), 'X': (26, 40, 96),
    # синий огонь варпа / молнии
    '1': (200, 235, 255), '2': (110, 170, 255), '3': (50, 90, 200),
    # розовый ужас
    '4': (255, 180, 235), '5': (230, 120, 200), '6': (160, 66, 140),
    # генокрад: сине-лиловый панцирь
    '7': (140, 110, 210), '8': (96, 64, 160), '9': (56, 36, 100),
    # хаки кадианцев
    '#': (160, 160, 104), '%': (116, 118, 70), '&': (74, 76, 44),
    # Нургл: гнилая зелень
    '+': (170, 172, 84), '=': (120, 128, 56), '-': (76, 82, 36),
    # кожа кровопускателя
    '*': (220, 80, 60),
    # мухи / глубокая чернота брони
    '@': (20, 20, 26),
}

def grid(txt):
    rows = [r for r in txt.strip('\n').split('\n')]
    w = max(len(r) for r in rows)
    return [list(r.ljust(w, '.')) for r in rows]

def rows_of(g):
    return [''.join(r) for r in g]

def rc(mp, box=None):
    """перекраска символов (в рамке x0,y0,x1,y1 включительно)"""
    def f(g):
        g = [list(r) for r in g]
        for y, r in enumerate(g):
            for x, ch in enumerate(r):
                if box and not (box[0] <= x <= box[2] and box[1] <= y <= box[3]): continue
                if ch in mp: r[x] = mp[ch]
        return g
    return f

def mv(box, dx, dy):
    """сдвиг части рисунка (x0,y0,x1,y1 включительно)"""
    def f(g):
        g = [list(r) for r in g]
        H, W = len(g), len(g[0])
        cells = [(x, y, g[y][x]) for y in range(box[1], min(H, box[3] + 1)) for x in range(box[0], min(W, box[2] + 1)) if g[y][x] != '.']
        for x, y, _ in cells: g[y][x] = '.'
        for x, y, c in cells:
            if 0 <= x + dx < W and 0 <= y + dy < H: g[y + dy][x + dx] = c
        return g
    return f

def put(x, y, txt):
    """нарисовать поверх кусок (символы '.' не трогают)"""
    def f(g):
        g = [list(r) for r in g]
        for j, row in enumerate(txt.split('/')):
            for i, ch in enumerate(row):
                if ch != '.' and 0 <= y + j < len(g) and 0 <= x + i < len(g[0]): g[y + j][x + i] = ch
        return g
    return f

def BR(top):  # «вдох» на картинке: верх до top опущен на 1 px
    return ('br', top)

def BOB(dy):  # всё на dy px вверх (холст выше на 2 px)
    return ('bob', dy)

def render(g, imgops=()):
    im = sprite(rows_of(g), P)
    for op in imgops:
        if op[0] == 'br':
            im = breathe(im, op[1])
        elif op[0] == 'bob':
            c = Image.new('RGBA', (im.width, im.height + 2), (0, 0, 0, 0))
            c.alpha_composite(im, (0, 2 - op[1]))
            im = c
    return outline(im)

def anim(txt, frames):
    """frames: список из 4 списков операций (грид-функции и ('br'|'bob', n))"""
    g0 = grid(txt)
    out = []
    for ops in frames:
        g = g0
        for op in ops:
            if callable(op): g = op(g)
        out.append(render(g, [op for op in ops if not callable(op)]))
    return out

def still(txt):
    return render(grid(txt))

class PadAtlas(Atlas):
    """Атлас с запасом 1 px сверху: верх рисунка не упирается в край кадра (иначе на карте он выглядит срезанным)."""
    def add(self, name, ims):
        n = len(self.items)
        Atlas.add(self, name, ims)
        for i in range(n, len(self.items)):
            nm, im = self.items[i]
            c = Image.new('RGBA', (im.width, im.height + 1), (0, 0, 0, 0))
            c.alpha_composite(im, (0, 1))
            self.items[i] = (nm, c)

A = PadAtlas()
S = {}

def flies(frames, pts):
    """мухи по 1 px поверх готовых кадров (без обводки): pts[i] — список (x, y) для кадра i"""
    out = []
    for im, ps in zip(frames, pts):
        im = im.copy()
        for x, y in ps:
            if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((x, y), (20, 20, 26, 255))
        out.append(im)
    return out

def std(top):
    return [[], [], [BR(top)], [BR(top)]]

# ============================================================ МОНСТРЫ

# ============================================================ БОССЫ (≈28–34 px)

# ============================================================ ИКОНКИ ПРЕДМЕТОВ (14×14 + обводка = 16×16)

# Разрыв варпа: лиловая трещина с искрами и глазами в глубине
A.add('vd_t_rift', still("""
......Z.......
.P.....uP.....
......uPu..Z..
.....uPFu.....
....uPuuPu....
...uuPuFuuP...
...uPZuuPu....
..uPuFuPu.....
..uPPuu...P...
.uuPu.........
.Z.u..........
"""))

# Металлолом: гайки, шестерня Механикус, обломок орочьей брони
A.add('vd_t_scrap', still("""
.....s.s......
....sSDSs.....
...sSsWsSs....
...sDWoWDs.tT.
...sSsWsSstTTt
....sSDSs.tlTt
.bb..s.s..tTtn
bYBb.ss....nn.
.bb.sSSs.sDs..
...ssssss.ss..
"""))

# Биокислота: ярко-зелёная лужа с пузырями и растворённым шлемом
A.add('vd_t_acid', still("""
..............
.....A....A...
....aAa.......
..aaAAAaaaaaz.
.aAaaKKKOaazzz
aAaaKOllOXaazz
aaaaaOOOXaaazz
.zaaIaaaaaIzz.
..zzzaaaazzz..
....zzzzzz....
"""))

# ============================================================ СВЯТИЛИЩЕ И КАРТОЧКА СЕЗОНА
# Алтарь Бога-Императора: двуглавая аквила, 6 свечей, череп в лавровом венке, пергаменты с печатями
S['vd_shrine'] = """
...........Y.....Y...........
..........YjY...YjY..........
.Y.YY......YYyYyYY......YY.Y.
.YYYyYY...yyYYYYYyy...YYyYYY.
..YYYyyYyyYYYyYyYYYyyYyyYYY..
....YYYyyYYyyYYYyyYYyyYYY....
......YYYyyyYYYYYyyyYYY......
...........yyYYYyy...........
...........y.yYy.y...........
f..f..f.....jjjjj.....f..f..f
F..F..F.....aWWWa.....F..F..F
W..W..W....aWoWoWa....W..W..W
W..W..W....aWWWWWa....W..W..W
W..W..W.....aWoWa.....W..W..W
bYbbYbbYb...a.W.a...bYbbYbbYb
SSSSSSSSSSSSSSSSSSSSSSSSSSSSs
SDDDDDDDDDDDDDDDDDDDDDDDDDDss
SDSSwwwSSSSSSSSSSSSSSSwwwSSss
SDSSwvwSSSSdddddSSSSSSwvwSSss
SDSSwRwSSSSdYYYdSSSSSSwRwSSss
SDSSWrWSSSSdddddSSSSSSWrWSSss
SDSSSSSSSSSSSSSSSSSSSSSSSSSss
sssssssssssssssssssssssssssss
"""
A.add('vd_shrine', anim(S['vd_shrine'], [
    [], [rc({'F': 'f', 'f': 'F'}, (0, 9, 8, 10))],
    [rc({'F': 'f', 'f': 'F'}, (20, 9, 28, 10))], [rc({'F': 'I'})]]))

# Карточка сезона: шлем космодесантника Mk VII с красными линзами на фоне стрельчатого окна, золотая аквила, свеча
A.add('vd_card', still("""
..........Y...Y.........
.....YYY.YjY.YjY.YYY....
......YYYyYYyYYyYYY.....
........YyyYYYyyY.......
..........yyYyy.........
.......jjjjjjjjjj.......
.....jjuuuuuuuuuujj.....
....juuuppppppppuuuj....
...juuppddddddddppuuj...
...juppdsSSSSSSsdppuj...
...jupdsSDDSSSSSSdpuj...
...jupdSDSSSSSSSSdpuj...
...jupdSSSSSSSSSSdpuj...
...jupddddddddddddpuj...
...jupdllLddddllLdpuj...
...jupddlldsdldlddpuj...
...jupdSSSdsSdSSSdpuj...
...juppdSsdSdSdsSdpuj...
.F.juppdssdSdSdssdpuj...
fFejupppddsdsdsddppuj...
.WjjuuppppdddddpppuujjF.
.WjjjjjjjjjjjjjjjjjjjfFe
bWbjYyyyyyyyyyyyyyyyjjW.
bbbbjjjjjjjjjjjjjjjjjbWb
"""))


# ============================================================ НОВЫЙ АРТ (pixkit: объём, свет, контур, свечение)
from paint import Pix, Mat, ramp
import math

def T(*cs): return [tuple(c) for c in cs]
M = dict(
    ceramite=Mat(tones=T((18, 18, 28), (34, 36, 52), (56, 60, 82), (92, 100, 128), (146, 156, 188)), spec=(210, 220, 245)),
    gold=Mat(tones=T((84, 44, 18), (146, 92, 28), (204, 148, 46), (240, 200, 92), (255, 238, 170)), spec=(255, 255, 225)),
    brass=Mat(tones=T((70, 40, 20), (122, 80, 34), (176, 124, 56), (214, 170, 88), (244, 222, 150)), spec=(255, 248, 210)),
    red=Mat(tones=T((52, 8, 22), (100, 18, 26), (150, 30, 30), (198, 58, 40), (236, 116, 76)), dither=0.12),
    crimson=Mat(tones=T((40, 6, 24), (78, 12, 30), (122, 22, 34), (166, 40, 42), (204, 80, 62)), dither=0.14),
    bone=Mat(tones=T((76, 58, 56), (132, 112, 94), (188, 170, 136), (226, 212, 174), (250, 244, 218)), spec=(255, 255, 240)),
    pflesh=Mat(tones=T((60, 14, 58), (118, 30, 98), (172, 58, 138), (212, 104, 174), (240, 168, 212)), spec='wide'),
    skin=Mat(tones=T((70, 38, 44), (130, 82, 76), (186, 136, 116), (222, 184, 156), (246, 222, 196))),
    pale=Mat(tones=T((64, 52, 62), (120, 106, 110), (176, 162, 158), (214, 204, 194), (240, 234, 224))),
    steel=Mat(tones=T((26, 28, 38), (52, 56, 70), (88, 94, 110), (136, 144, 162), (196, 204, 220)), spec=(240, 248, 255)),
    iron=Mat(tones=T((22, 20, 24), (42, 38, 42), (66, 60, 62), (98, 90, 88), (140, 132, 124)), spec=(200, 196, 186)),
    hair=Mat(tones=T((10, 10, 14), (22, 20, 28), (38, 36, 48), (60, 60, 76), (96, 98, 120)), spec=(150, 160, 190)),
    leather=Mat(tones=T((34, 18, 16), (62, 34, 24), (96, 58, 36), (132, 86, 52), (170, 122, 80))),
    rust=Mat(tones=T((40, 20, 18), (84, 40, 24), (134, 66, 34), (176, 104, 52), (210, 150, 90)), dither=0.15),
    orkskin=Mat(tones=T((22, 38, 22), (44, 72, 32), (76, 112, 44), (114, 150, 60), (166, 196, 96)), spec='wide'),
    grotskin=Mat(tones=T((32, 50, 24), (64, 96, 36), (104, 144, 56), (148, 184, 76), (196, 222, 120))),
    nurgle=Mat(tones=T((30, 34, 18), (62, 70, 30), (104, 112, 44), (148, 152, 70), (196, 196, 120)), spec='wide', dither=0.15),
    rot=Mat(tones=T((40, 24, 20), (82, 50, 34), (126, 86, 50), (168, 130, 72), (206, 180, 110)), dither=0.15),
    demon=Mat(tones=T((50, 6, 16), (110, 16, 22), (170, 34, 32), (214, 70, 48), (246, 132, 92)), spec='wide'),
    pink=Mat(tones=T((84, 22, 70), (150, 50, 120), (214, 96, 176), (244, 150, 214), (255, 206, 240)), spec='wide'),
    genecarapace=Mat(tones=T((20, 20, 56), (36, 46, 110), (60, 82, 170), (96, 130, 214), (160, 190, 240)), spec=(230, 240, 255)),
    geneflesh=Mat(tones=T((50, 18, 70), (96, 40, 128), (146, 78, 176), (186, 124, 210), (226, 180, 238)), dither=0.1),
    robe=Mat(tones=T((44, 6, 14), (94, 14, 20), (148, 26, 26), (196, 52, 38), (232, 104, 70)), dither=0.12),
    cloth=Mat(tones=T((60, 54, 50), (110, 102, 92), (164, 154, 136), (208, 198, 176), (236, 230, 212)), dither=0.12),
    khaki=Mat(tones=T((34, 36, 22), (64, 66, 38), (100, 102, 60), (140, 140, 86), (186, 184, 124)), dither=0.1),
    blue=Mat(tones=T((12, 18, 52), (24, 42, 104), (40, 72, 160), (70, 112, 210), (140, 180, 250)), spec=(220, 240, 255)),
    bearers=Mat(tones=T((34, 20, 26), (66, 36, 40), (104, 56, 54), (146, 80, 70), (188, 120, 104)), spec=(230, 200, 190)),
    gunmetal=Mat(tones=T((20, 22, 28), (40, 44, 54), (64, 70, 84), (98, 106, 124), (150, 160, 180)), spec=(220, 228, 240)),
    wood=Mat(tones=T((30, 16, 12), (58, 34, 22), (92, 58, 34), (128, 86, 50), (166, 120, 74))),
    parchment=Mat(tones=T((90, 64, 44), (150, 120, 84), (204, 178, 130), (232, 214, 170), (250, 240, 210))),
    wax=Mat(tones=T((90, 10, 16), (140, 20, 24), (190, 36, 34), (226, 70, 56), (250, 130, 110)), spec=(255, 200, 180)),
    wbred=Mat(tones=T((36, 8, 16), (74, 18, 26), (118, 32, 36), (164, 56, 52), (204, 104, 88)), spec=(240, 190, 170)),
    acid=Mat(tones=T((40, 90, 20), (90, 160, 30), (150, 214, 50), (196, 244, 96), (236, 255, 180)), glow=True),
    # свечение
    g_red=Mat(tones=T((200, 30, 20), (255, 70, 40), (255, 130, 80), (255, 200, 140), (255, 250, 230)), glow=True),
    g_green=Mat(tones=T((40, 160, 60), (80, 220, 90), (150, 255, 140), (210, 255, 200), (250, 255, 240)), glow=True),
    g_purple=Mat(tones=T((120, 40, 200), (170, 80, 240), (210, 140, 255), (236, 196, 255), (252, 240, 255)), glow=True),
    g_blue=Mat(tones=T((40, 90, 220), (80, 150, 255), (140, 200, 255), (200, 236, 255), (245, 252, 255)), glow=True),
    g_fire=Mat(tones=T((210, 70, 20), (250, 130, 30), (255, 190, 60), (255, 230, 140), (255, 252, 220)), glow=True),
    g_yellow=Mat(tones=T((200, 150, 30), (240, 200, 60), (255, 230, 110), (255, 245, 180), (255, 255, 240)), glow=True),
)
GL = dict(red=(255, 70, 40), green=(110, 255, 120), purple=(190, 110, 255), blue=(120, 190, 255), fire=(255, 170, 60), yellow=(255, 230, 120), pink=(255, 120, 220))
HD = {}
def hd(name, w, h, nframes=4):
    def deco(fn):
        HD[name] = (fn, w, h, nframes)
        return fn
    return deco
def BRE(f): return (0, 0, 1, 1)[f]
def WAVE(f, a=1.0): return math.sin(f * math.pi / 2) * a


@hd('vd_fallen_master', 31, 25)
def abaddon(f):
    b = BRE(f); c = Pix(31, 25, rim=(170, 90, 255)); m = M
    # ноги терминатора
    c.poly([(11, 15), (15, 15), (14, 20), (13, 23.5), (7, 23.5), (8.5, 21), (10, 19)], m['ceramite'], bevel=1.5)
    c.poly([(16, 15), (20, 15), (21, 19), (22.5, 21), (24, 23.5), (18, 23.5), (17, 20)], m['ceramite'], bevel=1.5)
    c.ellipse(10.5, 19.2, 1.8, 1.5, m['gold']); c.ellipse(20.5, 19.2, 1.8, 1.5, m['gold'])
    c.rect(7, 23, 13, 23, m['gold'], bevel=0.6); c.rect(18, 23, 24, 23, m['gold'], bevel=0.6)
    # плащ-трофей за спиной (багровый), колышется
    cw = WAVE(f, 1)
    c.poly([(9, 6 + b), (22, 6 + b), (24 + cw, 18), (22, 20), (19, 18.5), (15.5, 20.5), (12, 18.5), (9, 20), (7 - cw, 18)], m['crimson'], bevel=2, bright=-0.05)
    # торс
    c.poly([(10, 4 + b), (20, 4 + b), (21, 9 + b), (20, 15), (17, 17), (13, 17), (10, 15), (9, 9 + b)], m['ceramite'], bevel=2)
    c.poly([(12, 15), (19, 15), (18, 18), (13, 18)], m['ceramite'], bevel=1)
    c.rect(12, 15, 18, 15, m['gold'], bevel=0.6)
    # восьмиконечная звезда на груди
    cx, cy = 15, 11 + b
    c.line([(cx - 2, cy), (cx + 2, cy)], m['gold'], 3); c.line([(cx, cy - 2), (cx, cy + 2)], m['gold'], 3)
    c.px(cx - 1, cy - 1, m['gold'], 2); c.px(cx + 1, cy + 1, m['gold'], 2); c.px(cx + 1, cy - 1, m['gold'], 2); c.px(cx - 1, cy + 1, m['gold'], 2)
    c.px(cx, cy, m['g_red'], 3)
    # Драх'ниен: клинок вверх-влево, багровая кромка
    c.stroke([(4.5, 14 + b), (1.6, 1.0)], [2.6, 1.2], m['steel'], k=0.4, bright=-0.1)
    c.line([(5, 12 + b), (2, 1)], m['g_red'], 2 + (f % 2))
    c.stroke([(2, 15.6 + b), (7, 13 + b)], 1.4, m['gold'])
    c.px(4, 13 + b, m['g_red'], 4)
    # левая рука, кулак на рукояти
    c.stroke([(8, 10 + b), (5.5, 14 + b)], 3.4, m['ceramite'])
    c.ellipse(4.6, 14.6 + b, 1.9, 1.7, m['ceramite'])
    # наплечники
    c.poly([(4, 4 + b), (11, 3 + b), (12, 9 + b), (11, 12 + b), (5, 12 + b), (3.5, 9 + b)], m['gold'], bevel=1.5)
    c.poly([(4.6, 4 + b), (11, 3.4 + b), (11.6, 8.5 + b), (10.6, 11 + b), (5.4, 11 + b), (4.2, 8.5 + b)], m['ceramite'], bevel=2.2)
    c.poly([(19, 3 + b), (26, 4 + b), (27.5, 9 + b), (26, 12 + b), (20, 12 + b), (19, 9 + b)], m['gold'], bevel=1.5)
    c.poly([(19.4, 3.4 + b), (25.6, 4 + b), (26.8, 8.5 + b), (25.6, 11 + b), (20.4, 11 + b), (19.6, 8.5 + b)], m['ceramite'], bevel=2.2)
    # Око Хоруса на наплечнике
    c.ellipse(23.2, 7.4 + b, 1.9, 1.2, m['gold'], round=0.5); c.px(23, 7 + b, m['g_red'], 3)
    c.stroke([(6, 3.6 + b), (5, 0.5 + b)], [1.8, 0.5], m['bone'])
    c.stroke([(9, 3.2 + b), (9, 0.3 + b)], [1.8, 0.5], m['bone'])
    # Коготь Хоруса
    c.stroke([(23, 10 + b), (25, 15 + b)], 3.6, m['ceramite'])
    c.rect(25, 12 + b, 29, 13 + b, m['gunmetal'], bevel=0.6)
    c.px(29, 12 + b, m['g_fire'], 2 + (f % 2))
    c.ellipse(25.2, 16.8 + b, 2.6, 2.2, m['gold'])
    for tx, ty, tw in ((27.5, 23.6, 1.6), (25, 23.8, 1.6), (29.6, 21.5, 1.4)):
        c.stroke([(25.4, 18 + b), (tx, ty)], [tw, 0.6], m['steel'], k=0.7)
    # голова: бледное лицо, тёмные глаза, топ-узел
    c.ellipse(15.5, 5.8 + b, 2.6, 2.7, m['skin'])
    c.line([(14, 5 + b), (17, 5 + b)], m['skin'], 1)
    c.px(14, 5 + b, m['g_red'], 2); c.px(17, 5 + b, m['g_red'], 2)
    c.line([(14, 7 + b), (16, 7 + b)], m['skin'], 1)
    c.line([(13, 8 + b), (18, 8 + b)], m['ceramite'], 3)
    sw = WAVE(f, 1)
    c.stroke([(15.5, 2.6 + b), (17, 1.0 + b), (20, 1 + b), (22.5, 2 + b + sw)], [1.8, 1.6, 1.2, 0.6], m['hair'])
    c.ellipse(15.6, 2.8 + b, 1, 0.8, m['gold'])
    for i, (sx, sy) in enumerate(((1, 18), (29, 10), (0.5, 22), (28, 2))):
        c.spark(sx, sy - (f + i) % 4 * 2, GL['purple'], 0.9 if (f + i) % 2 else 0.5)
    c.glow(2.5, 4 + (f % 4) * 2.5, GL['red'], 1.7, 0.55)
    return c.render()


@hd('vd_cultist', 18, 19)
def cultist(f):
    b = BRE(f); c = Pix(18, 19, rim=(190, 110, 255)); m = M
    fl = (0, 1, 0, -1)[f]
    # ржавый тесак над головой (правая рука)
    c.stroke([(12, 9 + b), (14, 4 + b)], 2.4, m['robe'])
    c.poly([(13, 4 + b), (16.5, 0.5 + b), (17, 2 + b), (14.5, 5.5 + b)], m['rust'], bevel=1)
    c.line([(14, 4 + b), (16, 1 + b)], m['steel'], 3)
    c.stroke([(12.5, 5.5 + b), (14.5, 3.5 + b)], 1.2, m['wood'])
    # балахон с рваным подолом
    hem = [(2, 17), (3, 15 + fl * 0), (4, 17), (5, 16), (7, 18), (8, 16), (10, 17), (11, 16), (13, 18), (14, 16)]
    c.poly([(5, 6 + b), (11, 6 + b), (14, 11), (15, 16)] + hem[::-1] + [(1.5, 16), (3, 11)], m['robe'], bevel=3)
    # капюшон
    c.ellipse(8, 5 + b, 4, 4.2, m['robe'])
    c.poly([(6, 1 + b), (9, 0.5 + b), (11, 3 + b), (8, 2 + b)], m['robe'], bevel=1)
    c.ellipse(7.6, 6.2 + b, 2.6, 2.3, m['ceramite'], flat=True, bright=-0.5)
    e = 4 if f != 2 else 3
    c.px(6, 6 + b, m['g_red'], e); c.px(8, 6 + b, m['g_red'], e)
    # восьмиконечная звезда Хаоса на груди
    sx, sy = 8, 11 + b
    for dx, dy in ((0, -2), (0, 2), (-2, 0), (2, 0), (-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)):
        c.px(sx + dx, sy + dy, m['gold'], 3 if (dx + dy) % 2 == 0 else 2)
    c.px(sx, sy, m['g_purple'], 3)
    # верёвка-пояс, левая рука с ножом-серпом
    c.line([(3, 13), (13, 13)], m['leather'], 2)
    c.stroke([(4, 9 + b), (2.5, 13)], 2.2, m['robe'])
    c.ellipse(2.5, 13.4, 1.2, 1.1, m['pale'])
    c.stroke([(2, 14), (1, 16.5)], [1.2, 0.6], m['steel'])
    c.glow(7, 6 + b, GL['red'], 1.8, 0.45)
    c.glow(8, 11 + b, GL['purple'], 1.5, 0.4)
    # пепел/искры варпа
    for i, (px_, py) in enumerate(((1, 6), (16, 10), (15, 15))):
        c.spark(px_, py - (f + i * 2) % 4, GL['purple'], 0.7)
    return c.render()


@hd('vd_swarmling', 18, 17)
def termagant(f):
    b = BRE(f); c = Pix(18, 17, rim=(140, 255, 140)); m = M
    tw = (0, 1, 1, 0)[f]
    fl = m['pflesh']
    # хвост
    c.ascii(11, 5 + tw, """
....t
...tt
.ttt.
tt...
""", {'t': fl})
    # дальняя нога
    c.ascii(9, 9, """
.qq...
..qqq.
...qq.
..qq..
.qq...
qqq...
""", {'q': (fl, {'bright': -0.28})})
    # тело
    c.ascii(5, 4 + b, """
....BBpCC.
..pBBBpCCD
ppppBBpCCD
pppppppppp
.pppppppp.
..ppp.....
""", {'p': fl, 'B': m['bone'], 'C': m['bone'], 'D': m['bone']})
    # ближняя нога
    c.ascii(5, 9, """
.ll...
.lll..
..ll..
.ll...
.ll...
lll...
""", {'l': fl})
    c.ascii(5, 9, """
.kk
.kk
""", {'k': m['bone']})
    # голова
    c.ascii(1, 0 + b, """
..HHHH....
.HHHHHHHH.
HHoHHHHHHHH
jjjHHHH....
WjWjj......
.jjj.......
""", {'H': m['bone'], 'j': fl, 'W': (m['bone'], {'tone': 4}), 'o': (m['g_purple'], {'tone': 4})})
    # плоть-дырокол
    c.ascii(1, 8 + b, """
.gBgBgg.
ggggggggg
.gBgBgg.
""", {'g': m['geneflesh'], 'B': m['bone']})
    c.px(1, 9 + b, m['g_green'], 3 + f % 2)
    c.glow(1, 9 + b, GL['green'], 1.6, 0.6 if f % 2 else 0.35)
    return c.render()


@hd('vd_void_imp', 19, 20)
def bloodletter(f):
    b = BRE(f); c = Pix(19, 20, rim=(255, 150, 60)); m = M
    # адский клинок: вертикально справа, жёлтые руны
    c.stroke([(15, 12 + b), (16.4, 1.2)], [2.8, 1.4], m['iron'], k=0.5)
    for i, y in enumerate((3, 5, 7, 9)):
        c.px(16 if y < 6 else 15, y + (b if y > 6 else 0), m['g_yellow'], 3 + ((i + f) % 2))
    c.stroke([(13.2, 12.6 + b), (17.6, 11.6 + b)], 1.4, m['brass'])
    # ноги: козлиные, колено назад
    c.stroke([(8, 13), (6.5, 15.5), (8, 17.5), (6.5, 18.6)], [2.6, 2, 1.5, 1.2], m['demon'], bright=-0.15)
    c.stroke([(11, 13), (12.6, 15.5), (11.4, 17.5), (12.8, 18.6)], [2.8, 2, 1.5, 1.2], m['demon'])
    c.px(6, 18, m['iron'], 1); c.px(12, 18, m['iron'], 1); c.px(13, 18, m['iron'], 2)
    # торс, наклон вперёд
    c.poly([(6, 7 + b), (12, 6.5 + b), (13, 10 + b), (12, 13.6), (7.5, 13.6), (6.5, 11)], m['demon'], bevel=2.2)
    c.line([(8, 10 + b), (11, 10 + b)], m['demon'], 1)
    c.line([(9, 12), (11, 12)], m['demon'], 1)
    c.rect(7, 13, 12, 13, m['brass'], bevel=0.6)
    # дальняя рука-коготь вперёд
    c.stroke([(7, 8 + b), (4, 10.5 + b), (2.4, 12.5 + b)], [2.2, 1.8, 1.4], m['demon'])
    for tx, ty in ((1, 14.3), (2.6, 14.6), (0.8, 12.4)):
        c.stroke([(2.6, 12.6 + b), (tx, ty + b)], [1, 0.5], m['bone'], tone=3)
    # рука с мечом
    c.stroke([(12, 8 + b), (14, 11 + b)], 2.4, m['demon'])
    c.ellipse(14.6, 12 + b, 1.3, 1.2, m['demon'])
    # голова: вытянутая морда влево, рога назад
    c.stroke([(9.6, 3.4 + b), (12.6, 1.2 + b), (14.6, 0.8 + b)], [1.8, 1.2, 0.6], m['bone'])
    c.stroke([(8.4, 3.2 + b), (10, 0.6 + b), (12, 0.2 + b)], [1.6, 1.0, 0.5], m['bone'], bright=-0.15)
    c.ellipse(8.4, 4.8 + b, 2.6, 2.2, m['demon'])
    c.poly([(2, 5 + b), (7, 4 + b), (8, 7.4 + b), (3, 7.2 + b)], m['demon'], bevel=1.2)
    c.line([(3, 6 + b), (7, 6 + b)], m['crimson'], 0)
    c.px(3, 6 + b, m['bone'], 4); c.px(5, 6 + b, m['bone'], 4); c.px(4, 7 + b, m['bone'], 3); c.px(6, 7 + b, m['bone'], 3)
    c.px(7, 4 + b, m['g_yellow'], 4)
    c.glow(7, 4 + b, GL['yellow'], 1.4, 0.45)
    # капля крови с морды
    dy = (0, 1, 2, 3)[f]
    c.spark(3, 8 + b + dy, (200, 20, 30), 1.0 if f < 3 else 0.6)
    return c.render()


@hd('vd_bilegrub', 16, 17)
def nurgling(f):
    b = BRE(f); c = Pix(16, 17, rim=(200, 255, 120)); m = M
    # ножки
    c.stroke([(5.5, 13), (4.6, 15.6)], [2.4, 2], m['nurgle'], bright=-0.1)
    c.stroke([(10.4, 13), (11.4, 15.6)], [2.4, 2], m['nurgle'])
    # пузо
    c.ellipse(8, 10.2, 5.4 - b * 0.3, 4.6, m['nurgle'])
    c.ellipse(9, 11.4, 2.6, 2.0, m['rot'])
    c.ellipse(9.3, 11.6, 1.2, 0.9, m['pflesh'], bright=-0.2)
    c.px(5, 9, m['nurgle'], 4); c.px(11, 12, m['nurgle'], 4)
    # голова
    c.ellipse(7.6, 5.4 + b, 4.2, 3.4, m['nurgle'])
    c.stroke([(8.4, 2.6 + b), (9.2, 0.6 + b)], [1.8, 0.6], m['bone'])
    # ухмылка до ушей
    c.line([(4, 6 + b), (11, 6 + b)], m['crimson'], 0)
    c.line([(5, 7 + b), (10, 7 + b)], m['crimson'], 1)
    for x in (5, 7, 9): c.px(x, 6 + b, m['bone'], 4)
    for x in (6, 8): c.px(x, 7 + b, m['bone'], 3)
    c.px(5, 4 + b, m['g_yellow'], 4); c.px(9, 4 + b, m['g_yellow'], 3)
    # лапки
    c.stroke([(3.4, 8.6 + b), (1.4, 10.6)], [1.8, 1.4], m['nurgle'])
    c.stroke([(12.4, 8.4 + b), (14.4, 10.4)], [1.8, 1.4], m['nurgle'])
    # капля слизи
    c.spark(4, 8 + b + (0, 1, 2, 0)[f], (190, 220, 90), 0.9)
    # мухи
    for i, (fx, fy) in enumerate(((14, 1), (1, 3), (13, 5))):
        dx = (0, 1, 0, -1)[(f + i) % 4]; dy = (0, -1, 0, 1)[(f + i * 2) % 4]
        c.spark(fx + dx, fy + dy, (20, 18, 24), 1.0)
    return c.render()


@hd('vd_skull_drone', 19, 18)
def pink_horror(f):
    b = (0, 1, 0, 1)[f]; c = Pix(19, 18, rim=(130, 200, 255)); m = M
    la = (0, 1, 2, 1)[f]; ra = (2, 1, 0, 1)[f]
    # ножки в пляске
    c.stroke([(7.5, 13), (5.6, 16.4)], [2.6, 1.8], m['pink'], bright=-0.15)
    c.stroke([(11.5, 13), (13.4, 15.4 - b)], [2.6, 1.8], m['pink'])
    # тело без шеи
    c.ellipse(9.5, 9 + b, 5.4, 5.6, m['pink'])
    c.stroke([(8, 3.6 + b), (7, 1.6 + b)], [1.6, 0.6], m['pink'])
    c.stroke([(11.2, 3.6 + b), (12.4, 1.8 + b)], [1.6, 0.6], m['pink'])
    # глаза и рот на груди
    c.px(8, 6 + b, m['g_yellow'], 4); c.px(11, 6 + b, m['g_yellow'], 4)
    c.poly([(5.6, 9 + b), (13.4, 9 + b), (12, 12.4 + b), (7, 12.4 + b)], m['crimson'], flat=True, bright=-0.3)
    for x in (6, 8, 10, 12): c.px(x, 9 + b, m['bone'], 4)
    for x in (8, 10): c.px(x, 12 + b, m['bone'], 3)
    c.px(9, 11 + b, m['pflesh'], 3)
    # руки вверх с синим огнём
    c.stroke([(5, 8 + b), (2.4, 6 + la * 0.5), (2.2, 3.5 - la * 0.4)], [2, 1.6, 1.4], m['pink'])
    c.stroke([(14, 8 + b), (16.6, 6 + ra * 0.5), (16.8, 3.5 - ra * 0.4)], [2, 1.6, 1.4], m['pink'])
    for hx, a in ((2.2, la), (16.8, ra)):
        y = 2.2 - a * 0.4
        c.px(int(hx), int(y), m['g_blue'], 4)
        c.px(int(hx), int(y) - 1, m['g_blue'], 2 + (f % 2))
        c.px(int(hx) + (1 if f % 2 else -1), int(y) - 1, m['g_blue'], 1)
        c.glow(hx, y - 0.5, GL['blue'], 2.0, 0.6)
    c.spark(1 + f % 2, 0, (160, 220, 255), 0.6); c.spark(17 - f % 2, 0, (160, 220, 255), 0.6)
    return c.render()


@hd('vd_cog_guard', 19, 18)
def skitarius(f):
    b = BRE(f); c = Pix(19, 18, rim=(110, 255, 140)); m = M
    fl = (0, 1, 0, -1)[f]
    # механические ноги
    c.stroke([(9, 13), (8, 16.6)], [2, 1.6], m['steel'], bright=-0.15)
    c.stroke([(12, 13), (13, 16.6)], [2, 1.6], m['steel'])
    c.rect(7, 16, 9, 16, m['gunmetal'], bevel=0.6); c.rect(12, 16, 14, 16, m['gunmetal'], bevel=0.6)
    # ранец с кабелем
    c.poly([(13, 5 + b), (17, 5.4 + b), (17.6, 10 + b), (14, 10.4 + b)], m['gunmetal'], bevel=1)
    c.px(16, 6 + b, m['g_green'], 3 - f % 2)
    c.stroke([(17, 9 + b), (17.6, 12), (16, 14)], 1, m['brass'])
    # плащ ржаво-красный
    c.poly([(8, 4 + b), (13, 4 + b), (15, 9), (16 + fl * 0.5, 14.6), (13, 13.6), (11, 14.6), (9, 13.6), (6, 14.6), (7, 9)], m['rust'], bevel=2.4)
    c.line([(10, 6 + b), (10, 13)], m['rust'], 1)
    # капюшон и маска-противогаз
    c.ellipse(10.4, 4.4 + b, 3.4, 3.4, m['rust'])
    c.ellipse(9.8, 5 + b, 2.3, 2.2, m['gunmetal'])
    c.px(9, 4 + b, m['g_green'], 4); c.px(11, 4 + b, m['g_green'], 3 + f % 2)
    c.stroke([(9.6, 6.6 + b), (8.4, 8.4 + b)], 1.2, m['brass'])
    c.glow(9, 4 + b, GL['green'], 1.4, 0.5); c.glow(11, 4 + b, GL['green'], 1.2, 0.4)
    # радиевый карабин, целится влево
    c.stroke([(13, 9.2 + b), (1.2, 8.8 + b)], [2.2, 1.4], m['gunmetal'], k=0.4)
    c.rect(6, 8 + b, 9, 10 + b, m['brass'], bevel=0.8)
    c.stroke([(12, 10 + b), (14.6, 11.4 + b)], 1.6, m['wood'])
    c.px(3, 8 + b, m['g_green'], 3)
    # руки
    c.ellipse(11.6, 9.6 + b, 1.4, 1.3, m['steel'])
    c.ellipse(6.4, 10.4 + b, 1.2, 1.1, m['steel'])
    # радиевая искра у дула
    c.spark(0, 9 + b - (f % 2), (150, 255, 120), 0.8)
    c.glow(1, 9 + b, GL['green'], 1.3, 0.35 + 0.2 * (f % 2))
    return c.render()


@hd('vd_jammer', 22, 17)
def electropriest(f):
    b = BRE(f); c = Pix(22, 17, rim=(140, 200, 255)); m = M
    fl = (0, 1, 0, -1)[f]
    # мантия
    c.poly([(9, 4 + b), (13, 4 + b), (14.5, 9), (15.6 + fl * 0.4, 15.6), (12.5, 14.6), (11, 15.6), (9.5, 14.6), (6.4, 15.6), (7.5, 9)], m['robe'], bevel=2.2)
    c.rect(8, 9, 14, 9, m['leather'], bevel=0.5)
    # кибер-руки в стороны
    c.stroke([(9, 6.4 + b), (5.4, 8.6), (2.6, 6.6)], [2, 1.6, 1.4], m['steel'])
    c.stroke([(13, 6.4 + b), (16.6, 8.6), (19.4, 6.6)], [2, 1.6, 1.4], m['steel'])
    c.ellipse(2.4, 6.4, 1.3, 1.3, m['brass']); c.ellipse(19.6, 6.4, 1.3, 1.3, m['brass'])
    # капюшон с решёткой
    c.ellipse(11, 4.2 + b, 3, 3.2, m['robe'])
    c.ellipse(11, 4.8 + b, 1.9, 1.9, m['gunmetal'], flat=True, bright=-0.3)
    c.line([(10, 4 + b), (12, 4 + b)], m['steel'], 3); c.line([(10, 6 + b), (12, 6 + b)], m['steel'], 2)
    c.px(11, 5 + b, m['g_blue'], 4)
    # молнии вокруг кистей
    zz = [[(2, 5), (1, 3), (2, 2), (1, 0)], [(3, 5), (4, 3), (3, 1)], [(1, 7), (0, 9), (1, 10)], [(3, 7), (4, 9), (3, 11)]]
    for k, side in enumerate((0, 1)):
        for j, path in enumerate(zz):
            if (j + f + k) % 2: continue
            pts = [((21 - x) if side else x, y) for x, y in path]
            for (x, y) in pts: c.spark(x, y, (190, 230, 255), 1.0)
            c.glow(pts[-1][0], pts[-1][1], GL['blue'], 1.4, 0.45)
    c.glow(2.4, 6.4, GL['blue'], 2.4, 0.5); c.glow(19.6, 6.4, GL['blue'], 2.4, 0.5)
    return c.render()


@hd('vd_scrapper', 21, 20)
def orkboy(f):
    b = BRE(f); c = Pix(21, 20, rim=(255, 170, 70)); m = M
    # чоппа над головой
    up = (0, 0, 1, 1)[f]
    c.stroke([(15, 9 + b), (16.6, 3.6 + up)], 1.6, m['wood'])
    c.poly([(14.6, 4.4 + up), (19.6, 0.6 + up), (20.2, 3.4 + up), (17, 6.6 + up)], m['rust'], bevel=1)
    c.line([(15, 5 + up), (19, 1 + up)], m['steel'], 4)
    c.px(18, 4 + up, m['rust'], 0); c.px(17, 5 + up, m['rust'], 0)
    # ноги: мешковатые штаны, сапоги
    c.stroke([(8.4, 14), (7.4, 17.4)], 3.2, m['khaki'], bright=-0.1)
    c.stroke([(13, 14), (14, 17.4)], 3.2, m['khaki'])
    c.rect(5, 17, 9, 18, m['iron'], bevel=0.8); c.rect(12, 17, 16, 18, m['iron'], bevel=0.8)
    # торс: широкий, сутулый
    c.poly([(5, 6 + b), (15, 5 + b), (17, 9 + b), (15, 14.6), (7, 14.6), (5, 11)], m['orkskin'], bevel=2.6)
    c.poly([(7, 9 + b), (14, 8.4 + b), (14.6, 13), (7.4, 13.6)], m['rust'], bevel=1.2)
    c.line([(8, 11 + b), (13, 10 + b)], m['iron'], 2)
    c.px(9, 10 + b, m['steel'], 4); c.px(12, 9 + b, m['steel'], 4)
    # наплечник-железка
    c.poly([(12.4, 4.4 + b), (17, 4 + b), (18, 7.4 + b), (14, 7.4 + b)], m['iron'], bevel=1)
    c.px(14, 5 + b, m['rust'], 3); c.px(16, 5 + b, m['rust'], 3)
    # рука с чоппой
    c.stroke([(15.4, 7 + b), (15.4, 9.6 + b)], 3, m['orkskin'])
    # рука со шутой вперёд
    c.stroke([(6, 8 + b), (3.4, 11 + b)], [3, 2.4], m['orkskin'])
    c.rect(0, 10 + b, 3, 11 + b, m['gunmetal'], bevel=0.6)
    c.rect(2, 12 + b, 3, 12 + b, m['gunmetal'], bevel=0.4)
    c.ellipse(3.6, 11.2 + b, 1.4, 1.3, m['orkskin'])
    # голова: низко, вперёд, челюсть с клыками
    c.ellipse(7.4, 4.8 + b, 3.4, 3, m['orkskin'])
    c.poly([(3.2, 5.6 + b), (9.4, 5.6 + b), (9, 8.6 + b), (4, 8.6 + b)], m['orkskin'], bevel=1.4)
    c.line([(4, 7 + b), (8, 7 + b)], m['crimson'], 0)
    c.px(4, 6 + b, m['bone'], 4); c.px(7, 6 + b, m['bone'], 4)
    c.px(5, 3 + b, m['g_red'], 4); c.px(8, 3 + b, m['g_red'], 3)
    c.line([(4, 2 + b), (6, 3 + b)], m['orkskin'], 0)
    c.glow(5, 3 + b, GL['red'], 1.3, 0.4)
    if f == 1: c.spark(0, 10 + b, (255, 220, 120), 1.0)
    return c.render()


@hd('vd_ripper', 20, 19)
def genestealer(f):
    b = BRE(f); c = Pix(20, 19, rim=(170, 140, 255)); m = M
    cw = m['genecarapace']; fl = m['geneflesh']
    tw = WAVE(f, 1)
    # хвост
    c.stroke([(14, 11), (17, 12), (18.6, 14.6 + tw * 0.6)], [2.2, 1.6, 0.8], fl)
    # дальняя нога
    c.stroke([(14, 12), (16.4, 14.6), (15, 17.6)], [2.2, 1.8, 1.4], fl, bright=-0.25)
    c.stroke([(15, 17.6), (16.8, 17.6)], 1, cw, bright=-0.2)
    # спина-панцирь (горб)
    c.stroke([(14.6, 11.4), (12.6, 6.4 + b), (9, 5.6 + b)], [4.4, 5, 4.4], fl)
    for (x, y, r) in ((13.6, 8.4, 2.2), (12, 5.6, 2.2), (9.6, 5, 2)):
        c.ellipse(x, y + b * (0.5 if x < 13 else 0), r, r * 0.8, cw)
    # дальняя верхняя рука-коготь (вперёд-вверх)
    c.stroke([(10, 7.4 + b), (6.6, 4.6 + b), (4.4, 2.4 + b)], [2, 1.6, 1.4], fl, bright=-0.2)
    for tx, ty in ((2.2, 0.4), (3.6, 0.2), (1.6, 2.2)):
        c.stroke([(4.4, 2.4 + b), (tx, ty + b)], [1, 0.5], cw, tone=2)
    # ближняя нога
    c.stroke([(12, 12.6), (13, 15.4), (11, 17.6)], [2.6, 2, 1.5], fl)
    c.stroke([(11, 17.6), (9, 17.6)], 1.2, cw)
    # нижние руки-клешни
    c.stroke([(10.4, 10.4 + b), (8.4, 12.4 + b), (6.6, 12 + b)], [1.6, 1.3, 1], fl)
    c.px(6, 11 + b, cw, 3); c.px(6, 13 + b, cw, 2)
    # голова: вытянутый череп, пасть, язык
    c.ellipse(7.2, 6.8 + b, 2.6, 2.2, fl)
    c.ellipse(8.4, 5.4 + b, 2.6, 2.0, fl)
    c.poly([(2.6, 7 + b), (7, 6.4 + b), (7.6, 9.4 + b), (3.6, 9.4 + b)], fl, bevel=1)
    c.line([(3, 8 + b), (7, 8 + b)], m['crimson'], 0)
    c.px(3, 8 + b, m['bone'], 4); c.px(5, 8 + b, m['bone'], 4); c.px(4, 9 + b, m['bone'], 3)
    tl = (0, 1, 2, 1)[f]
    c.line([(3, 9 + b), (2, 10 + b + tl * 0.5), (1, 11 + b + tl * 0.5)], m['pflesh'], 3)
    c.px(6, 6 + b, m['g_yellow'], 4)
    c.glow(6, 6 + b, GL['yellow'], 1.3, 0.45)
    # ближняя верхняя рука-коготь
    c.stroke([(10.6, 8.6 + b), (7.4, 9 + b), (4.4, 6.6 + b)], [2.4, 1.8, 1.4], fl)
    c.stroke([(11, 8.6 + b), (8.4, 8.8 + b)], 1.6, cw)
    for tx, ty in ((1.6, 4.6), (2.4, 3.4), (1.2, 6.4)):
        c.stroke([(4.4, 6.6 + b), (tx, ty + b)], [1.1, 0.5], m['bone'], tone=3)
    return c.render()


@hd('vd_husk', 17, 19)
def servitor(f):
    b = BRE(f); c = Pix(17, 19, rim=(120, 255, 140)); m = M
    # гусеничная тележка
    c.rect(2, 13, 15, 17, m['gunmetal'], bevel=1.6)
    for i, x in enumerate((4, 7, 10, 13)):
        c.ellipse(x + 0.5, 15.5, 1.3, 1.3, m['iron'])
        c.px(x, 15 + (f + i) % 2, m['steel'], 4)
    for x in range(2, 16, 2): c.px(x + f % 2, 17, m['iron'], 3)
    c.rect(5, 12, 12, 13, m['brass'], bevel=0.6)
    # торс: бледный, с рёбрами-трубками
    c.poly([(5.4, 5 + b), (11.6, 5 + b), (12, 12), (5, 12)], m['pale'], bevel=2.2)
    c.line([(6, 8 + b), (11, 8 + b)], m['steel'], 2); c.line([(6, 10), (11, 10)], m['steel'], 2)
    c.ellipse(8.6, 9.2, 1, 1, m['g_green'])
    # рука-дрель влево
    c.stroke([(5.6, 6.4 + b), (3.6, 9 + b)], 2.2, m['pale'])
    c.rect(2, 8 + b, 4, 10 + b, m['steel'], bevel=0.8)
    c.poly([(2.2, 7.6 + b), (2.2, 10.6 + b), (-0.4, 9.1 + b)], m['steel'], bevel=0.6)
    c.px(1, 8 + b + f % 2, m['steel'], 4)
    # рука-клешня справа
    c.stroke([(11.6, 6.4 + b), (14, 9 + b)], 2, m['steel'])
    c.stroke([(14, 9 + b), (15.4, 11 + b)], [1.2, 0.6], m['brass'])
    c.stroke([(14, 9 + b), (13, 11.4 + b)], [1.2, 0.6], m['brass'])
    # лысая голова, кабели из черепа, пустые глаза
    c.stroke([(10, 3 + b), (13, 2 + b), (14.6, 4.6 + b), (13, 6.4 + b)], 1.2, m['iron'])
    c.ellipse(8.4, 3.8 + b, 2.4, 2.6, m['pale'])
    c.px(7, 4 + b, m['pale'], 0); c.px(9, 4 + b, m['g_green'], 3 + f % 2)
    c.line([(7, 6 + b), (9, 6 + b)], m['steel'], 2)
    c.glow(9, 4 + b, GL['green'], 1.2, 0.45)
    if f in (1, 3): c.spark(0, 8 + b + (f == 3), (255, 220, 120), 1.0)
    return c.render()


@hd('vd_martyr', 17, 18)
def flagellant(f):
    b = BRE(f); c = Pix(17, 18, rim=(255, 120, 100)); m = M
    fl = (0, 1, 0, -1)[f]
    # плеть: траектория меняется по кадрам
    whips = [[(12.6, 7), (14.6, 3.2), (16, 0.6)], [(12.6, 7), (15.4, 4.6), (16.4, 8)], [(12.6, 7), (15, 9.6), (16, 13)], [(12.6, 7), (15.6, 5.4), (16.4, 2.4)]]
    w = whips[f]
    c.stroke(w, [1.2, 1.1, 1], m['leather'], tone=2)
    c.px(int(w[-1][0]), int(w[-1][1]), m['steel'], 4)
    # ноги в ремнях
    c.stroke([(7, 14), (6.4, 16.6)], 1.8, m['pale'], bright=-0.15)
    c.stroke([(10, 14), (10.6, 16.6)], 1.8, m['pale'])
    # рваная белая ряса, пятна крови
    c.poly([(5.6, 6 + b), (11.4, 6 + b), (12.4, 10), (13 + fl * 0.4, 14), (11, 13.4), (10, 14.6), (8, 13.4), (6.6, 14.6), (4, 14), (4.8, 10)], m['cloth'], bevel=2)
    c.px(9, 9 + b, m['wax'], 1); c.px(10, 10, m['wax'], 2); c.px(6, 12, m['wax'], 1)
    c.line([(5, 9 + b), (11, 7 + b)], m['leather'], 1); c.line([(5, 11), (12, 9)], m['leather'], 1)
    # рука с плетью
    c.stroke([(11, 7 + b), (12.6, 7)], 1.8, m['pale'])
    # другая рука: бьёт себя
    c.stroke([(6, 7.4 + b), (3, 9.6 + b), (1.4, 8 + b)], 1.6, m['pale'])
    c.px(1, 7 + b, m['wood'], 2); c.px(1, 6 + b, m['wood'], 3)
    # колпак с прорезями
    c.poly([(6, 6.6 + b), (8.6, -0.4 + b), (11.4, 6.6 + b)], m['cloth'], bevel=1.6)
    c.px(8, 4 + b, m['ceramite'], 0); c.px(10, 4 + b, m['ceramite'], 0)
    c.px(8, 4 + b, m['g_red'], 1 if f % 2 else 0)
    # капли крови
    c.spark(5, 12 + (f % 3), (200, 20, 30), 1.0)
    c.spark(12, 10 + ((f + 1) % 4), (180, 16, 26), 0.9)
    return c.render()


@hd('vd_possessed', 18, 17)
def possessed(f):
    b = BRE(f); c = Pix(18, 17, rim=(190, 110, 255)); m = M
    arm = m['ceramite']; tw = WAVE(f, 1)
    # ноги
    c.stroke([(7.4, 12), (6.4, 15.4)], 2.8, arm, bright=-0.1)
    c.stroke([(11, 12), (12, 15.4)], 2.8, arm)
    c.rect(5, 15, 8, 15, m['gold'], bevel=0.5); c.rect(11, 15, 14, 15, m['gold'], bevel=0.5)
    # щупальце из правого плеча
    c.stroke([(13.4, 6 + b), (16, 7.4 + tw), (16.6, 10.4 + tw), (15, 12.6 - tw * 0.5)], [2.6, 2.2, 1.6, 1], m['pflesh'])
    c.px(16, 9 + int(tw), m['bone'], 4)
    # торс
    c.poly([(5.6, 5 + b), (12.6, 5 + b), (13, 9 + b), (12, 12.6), (6.6, 12.6), (5.4, 9 + b)], arm, bevel=2)
    c.rect(6, 11, 12, 11, m['gold'], bevel=0.5)
    c.px(9, 8 + b, m['g_purple'], 3); c.px(8, 8 + b, m['gold'], 3); c.px(10, 8 + b, m['gold'], 3)
    # левый наплечник с рогами
    c.ellipse(4.6, 6 + b, 3.4, 2.8, arm)
    c.stroke([(3, 4 + b), (1.6, 1.4 + b), (2.4, 0.2 + b)], [1.6, 1, 0.5], m['bone'])
    c.stroke([(5.6, 3.6 + b), (6, 1 + b)], [1.4, 0.5], m['bone'])
    c.rect(2, 8 + b, 7, 8 + b, m['gold'], bevel=0.5)
    # рука-коготь
    c.stroke([(4.6, 8.6 + b), (3.6, 11.6 + b)], 2.4, arm)
    for tx, ty in ((1.4, 14), (2.8, 14.6), (4.4, 14.4)):
        c.stroke([(3.6, 11.8 + b), (tx, ty)], [1, 0.5], m['bone'], tone=3)
    # шлем, из которого лезет пасть
    c.ellipse(9.4, 3.8 + b, 2.6, 2.6, arm)
    c.stroke([(8, 2 + b), (6.8, 0 + b)], [1.2, 0.5], m['bone'])
    c.stroke([(11, 2 + b), (12.6, 0.2 + b)], [1.2, 0.5], m['bone'])
    c.poly([(7.4, 4.6 + b), (11.6, 4.6 + b), (11, 7.2 + b), (8, 7.2 + b)], m['crimson'], flat=True, bright=-0.1)
    c.px(8, 5 + b, m['bone'], 4); c.px(10, 5 + b, m['bone'], 4); c.px(9, 6 + b, m['bone'], 3); c.px(11, 6 + b, m['bone'], 3)
    c.px(8, 3 + b, m['g_purple'], 4); c.px(10, 3 + b, m['g_purple'], 4)
    c.glow(9, 3 + b, GL['purple'], 2.0, 0.5)
    for i, (sx, sy) in enumerate(((1, 9), (16, 1), (0, 14))):
        c.spark(sx, sy - (f + i) % 4, GL['purple'], 0.8)
    return c.render()


@hd('vd_acolyte', 17, 18)
def techpriest(f):
    b = BRE(f); c = Pix(17, 18, rim=(110, 255, 140)); m = M
    fl = (0, 1, 0, -1)[f]
    # серворука из-за спины
    a = (0, 1, 2, 1)[f]
    c.stroke([(10, 6 + b), (12.6, 2 + b), (15, 3.6 + a * 0.5)], [1.8, 1.6, 1.4], m['steel'])
    c.ellipse(12.6, 2 + b, 1.2, 1.2, m['brass'])
    c.stroke([(15, 3.6 + a * 0.5), (16, 6.4 + a * 0.5)], [1.2, 0.6], m['brass'])
    c.stroke([(15, 3.6 + a * 0.5), (14, 6.6 + a * 0.5)], [1.2, 0.6], m['brass'])
    # мантия
    c.poly([(5.6, 4 + b), (11, 4 + b), (12.6, 9), (13.6 + fl * 0.4, 16.6), (10.6, 15.6), (8.6, 16.6), (6.4, 15.6), (3.4, 16.6), (4.4, 9)], m['robe'], bevel=2.2)
    c.line([(8, 7 + b), (8, 15)], m['robe'], 1)
    # шестерня Механикус на груди (пол-черепа)
    c.ellipse(8.6, 10.6, 2.1, 2.1, m['steel'])
    for dx, dy in ((0, -2), (2, 0), (0, 2), (-2, 0)): c.px(8 + dx, 10 + dy, m['steel'], 3)
    c.px(8, 10, m['bone'], 4); c.px(9, 10, m['iron'], 1)
    # капюшон, лицо-линзы
    c.ellipse(8.4, 4 + b, 3.2, 3.4, m['robe'])
    c.ellipse(7.8, 4.8 + b, 2.1, 2.1, m['gunmetal'], flat=True, bright=-0.3)
    c.px(7, 4 + b, m['g_green'], 4); c.px(9, 5 + b, m['g_green'], 3 + f % 2); c.px(7, 6 + b, m['g_green'], 2)
    c.glow(7.5, 5 + b, GL['green'], 1.8, 0.45)
    c.stroke([(7, 6.6 + b), (6, 9 + b)], 1, m['brass'])
    # топор Омниссии в руке
    c.stroke([(3, 16.4), (3, 3.4)], 1.2, m['wood'])
    c.ellipse(3, 3.4, 2.2, 2.2, m['steel'])
    c.px(3, 3, m['bone'], 4); c.px(2, 2, m['steel'], 4)
    for dx, dy in ((0, -3), (-3, 0), (3, 0)): c.px(3 + dx, 3 + dy, m['steel'], 2)
    c.ellipse(4.6, 9.8 + b, 1.3, 1.2, m['steel'])
    # дым кадила
    c.spark(14 - f % 2, 12 - f, (200, 200, 190), 0.5)
    return c.render()


@hd('vd_scrap_golem', 19, 15)
def kastelan(f):
    b = BRE(f); c = Pix(19, 15, rim=(140, 220, 255)); m = M
    cream = m['bone']; red = m['robe']
    # ноги-колонны
    c.rect(6, 10, 8, 13, m['gunmetal'], bevel=1); c.rect(11, 10, 13, 13, m['gunmetal'], bevel=1)
    c.rect(5, 13, 9, 13, red, bevel=0.5); c.rect(10, 13, 14, 13, red, bevel=0.5)
    # корпус
    c.poly([(5, 5 + b), (14, 5 + b), (14.6, 9 + b), (12.6, 11), (6.4, 11), (4.4, 9 + b)], red, bevel=2)
    c.line([(6, 9 + b), (13, 9 + b)], m['brass'], 3)
    c.px(9, 7 + b, m['bone'], 4); c.px(10, 7 + b, m['iron'], 1)
    # купол-голова с визором
    c.ellipse(9.5, 4.2 + b, 3.6, 3.6, cream)
    c.rect(7, 4 + b, 11, 4 + b, m['iron'], tone=0)
    c.line([(7, 4 + b), (11, 4 + b)], m['g_red'], 2 + f % 2)
    c.glow(9, 4 + b, GL['red'], 1.6, 0.4)
    # плечи и кулаки
    for sx, fx in ((4, 2.6), (15, 16.4)):
        c.ellipse(sx, 6 + b, 2.4, 2.2, cream)
        c.stroke([(sx, 7 + b), (fx, 10 + b)], 2.2, m['gunmetal'])
        c.ellipse(fx, 11 + b, 2.2, 2, red)
    # энергощит
    for y in range(3, 14):
        c.spark(0, y, (140, 220, 255), 0.5 if (y + f) % 3 else 0.9)
    c.glow(0.5, 8.5, GL['blue'], 2.4, 0.35)
    return c.render()


@hd('vd_grot', 18, 15)
def grot(f):
    b = BRE(f); c = Pix(18, 15, rim=(255, 200, 90)); m = M
    # мешок с зубами за спиной
    c.ellipse(13.6, 8 + b * 0.5, 3.4, 3.6, m['leather'])
    c.stroke([(12, 4.6 + b), (13.6, 4.2 + b)], 1, m['rot'])
    c.px(14, 5 + b, m['bone'], 4); c.px(15, 6 + b, m['bone'], 3); c.px(12, 5 + b, m['bone'], 3)
    # ножки
    c.stroke([(7, 11), (6, 13.6)], 1.8, m['grotskin'], bright=-0.1)
    c.stroke([(9.4, 11), (10.4, 13.6)], 1.8, m['grotskin'])
    # тельце в лохмотьях
    c.ellipse(8.4, 9.2 + b * 0.5, 2.8, 2.6, m['khaki'])
    # рука с ножиком
    c.stroke([(6.6, 9 + b), (4, 10 + b)], 1.4, m['grotskin'])
    c.stroke([(3.4, 10 + b), (1.4, 8 + b)], [1.2, 0.5], m['steel'])
    # голова, огромные уши
    ew = (0, 1, 0, 0)[f]
    c.poly([(5.6, 4.4 + b), (0.4, 1.6 + b - ew), (5, 6.4 + b)], m['grotskin'], bevel=1)
    c.poly([(10.4, 4.4 + b), (16.4, 1.4 + b + ew), (11.6, 6.4 + b)], m['grotskin'], bevel=1)
    c.ellipse(8, 5 + b, 3, 2.8, m['grotskin'])
    c.poly([(5.2, 5 + b), (7.4, 5.2 + b), (5.6, 6.8 + b)], m['grotskin'], bevel=0.8)
    c.line([(6, 7 + b), (9, 6 + b)], m['crimson'], 0)
    c.px(7, 6 + b, m['bone'], 4); c.px(9, 6 + b, m['bone'], 4)
    c.px(7, 4 + b, m['g_red'], 4); c.px(9, 4 + b, m['g_red'], 3)
    c.line([(6, 3 + b), (7, 3 + b)], m['grotskin'], 0)
    return c.render()


@hd('vd_brood_carrier', 22, 16)
def tervigon(f):
    b = BRE(f); c = Pix(22, 16, rim=(140, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    # дальние лапы
    c.stroke([(7, 10), (5, 12.6), (6, 14.6)], [2.4, 2, 1.4], fl, bright=-0.25)
    c.stroke([(15, 10), (17.4, 12.6), (16.4, 14.6)], [2.4, 2, 1.4], fl, bright=-0.25)
    # раздутое брюхо-мешок
    pul = (0, 0.4, 0.8, 0.4)[f]
    c.ellipse(11.4, 9.6, 6 + pul, 3.8 + pul * 0.5, m['pflesh'], bright=0.1)
    c.ellipse(11.4, 10, 4.6 + pul, 2.6, m['skin'], bright=0.15)
    for i, (x, y) in enumerate(((9, 10), (12, 9), (14, 11))):
        c.px(x + (f + i) % 2, y, m['geneflesh'], 1); c.px(x + 1 + (f + i) % 2, y, m['geneflesh'], 0)
    # панцирь на спине
    c.stroke([(4, 6.4 + b), (9, 3.4 + b), (15, 3.6 + b), (19, 6.6 + b)], [3.4, 4.2, 4.2, 3], cr)
    for x in (8, 12, 16): c.line([(x, 2 + b), (x, 6 + b)], cr, 1)
    c.stroke([(10, 2 + b), (10.6, 0.4 + b)], [1.4, 0.5], cr); c.stroke([(14, 2 + b), (14.6, 0.4 + b)], [1.4, 0.5], cr)
    # голова слева
    c.ellipse(3.6, 7.4 + b, 2.6, 2.2, cr)
    c.poly([(0.6, 8 + b), (4, 8 + b), (3.4, 10 + b), (1, 9.6 + b)], fl, bevel=0.8)
    c.px(1, 8 + b, cr, 4); c.px(2, 7 + b, m['g_purple'], 4)
    # ближние лапы-колонны
    c.stroke([(8, 11), (7.4, 13.4), (8.4, 14.6)], [2.8, 2.4, 1.6], fl)
    c.stroke([(14, 11), (14.6, 13.4), (13.6, 14.6)], [2.8, 2.4, 1.6], fl)
    c.px(8, 14, cr, 4); c.px(13, 14, cr, 4)
    c.glow(2, 7 + b, GL['purple'], 1.3, 0.4)
    return c.render()


@hd('vd_spore_mine', 16, 17)
def sporemine(f):
    b = (0, 1, 1, 0)[f]; c = Pix(16, 17, rim=(200, 255, 140)); m = M
    sw = WAVE(f, 1)
    # щупальца снизу
    for x0, d in ((5.4, -1), (8, 0), (10.6, 1)):
        c.stroke([(x0, 10 + b), (x0 + d * 0.6 + sw * 0.5, 13 + b), (x0 + d - sw * 0.6, 15.6)], [1.4, 1.1, 0.7], m['pflesh'], bright=-0.1)
    # шипы
    for ang in range(0, 360, 45):
        a = math.radians(ang)
        c.stroke([(8 + math.cos(a) * 4, 7 + b + math.sin(a) * 4), (8 + math.cos(a) * 7.2, 7.2 + b + math.sin(a) * 6.6)], [2, 1.1], m['bone'])
    # шар
    c.ellipse(8, 7 + b, 4.8, 4.8, m['nurgle'])
    c.ellipse(8, 7.4 + b, 3, 3, m['pflesh'], bright=-0.05)
    # детонатор
    c.ellipse(8, 7.6 + b, 1.4, 1.4, m['g_green'])
    c.glow(8, 7.6 + b, GL['green'], 2.6 + (f % 2) * 0.6, 0.55)
    c.spark(2 + f, 14 - f, (190, 240, 120), 0.6); c.spark(13 - f, 2 + f, (190, 240, 120), 0.6)
    return c.render()


@hd('vd_chitin_wall', 21, 18)
def tyrantguard(f):
    b = BRE(f); c = Pix(21, 18, rim=(140, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    # задние лапы
    c.stroke([(14, 11), (16.4, 14), (15.4, 16.6)], [3, 2.4, 1.8], fl, bright=-0.25)
    c.stroke([(17, 9), (19.2, 12), (18.6, 16.6)], [2.6, 2, 1.6], fl, bright=-0.3)
    # туловище
    c.ellipse(13.6, 9 + b * 0.5, 5, 4, fl)
    for x in (12, 15, 18): c.ellipse(x, 6.4 + b * 0.5, 2.2, 1.6, cr)
    # коса, прижатая сбоку
    c.stroke([(13, 10 + b), (16, 12.6 + b), (19.4, 13.4 + b)], [2, 1.6, 0.6], cr)
    # передняя лапа
    c.stroke([(9, 11), (8.4, 14), (9.6, 16.6)], [3.2, 2.6, 2], fl)
    c.px(9, 16, cr, 4); c.px(10, 16, cr, 3)
    # огромный панцирь-щит спереди, без глаз
    c.poly([(1.6, 3 + b), (6, 0.6 + b), (10.4, 2 + b), (11, 7 + b), (9.4, 13.4), (5.6, 14.6), (1.4, 12)], cr, bevel=2.6)
    for (x0, y0, x1, y1) in ((3, 4, 9, 3), (2, 8, 10, 7), (3, 11, 9, 11)):
        c.line([(x0, y0 + b), (x1, y1 + b)], cr, 0)
    c.px(6, 2 + b, cr, 5)
    c.poly([(0.6, 9 + b), (4, 8.4 + b), (3.4, 11.6 + b), (0.6, 11.6 + b)], fl, bevel=0.8)
    c.px(1, 10 + b, cr, 4); c.px(3, 10 + b, cr, 4)
    return c.render()


@hd('vd_confessor', 29, 26)
def erebus(f):
    b = BRE(f); c = Pix(29, 26, rim=(190, 110, 255)); m = M
    arm = m['wbred']; tr = m['gold']
    cw = WAVE(f, 1)
    # плащ
    c.poly([(8, 6 + b), (20, 6 + b), (23 + cw, 22), (20, 24.4), (16, 23), (12, 24.4), (8, 23), (5 - cw, 22)], m['ceramite'], bevel=2, bright=-0.08)
    # ноги
    c.poly([(10, 16), (14, 16), (13.4, 21), (13, 24.4), (7.6, 24.4), (9, 21)], arm, bevel=1.6)
    c.poly([(15, 16), (19, 16), (19.6, 21), (21, 24.4), (15.6, 24.4), (15.4, 21)], arm, bevel=1.6)
    c.ellipse(11.4, 19.6, 1.6, 1.4, tr); c.ellipse(17.4, 19.6, 1.6, 1.4, tr)
    # торс, исписанный текстом
    c.poly([(9, 7 + b), (20, 7 + b), (20.6, 12 + b), (19, 17), (10, 17), (8.4, 12 + b)], arm, bevel=2.4)
    for y in (10, 12, 14):
        for x in range(11, 19, 2):
            if (x + y + f // 2) % 3: c.px(x, y + (b if y < 12 else 0), m['parchment'], 1)
    c.rect(10, 15, 19, 15, tr, bevel=0.5)
    c.px(14, 15, m['g_purple'], 3)
    # левая рука: книга-«Книга Лоргара»
    c.stroke([(9, 9 + b), (6, 13 + b)], 3.2, arm)
    c.rect(2, 12 + b, 6, 16 + b, m['leather'], bevel=1)
    c.line([(3, 13 + b), (5, 13 + b)], m['parchment'], 3); c.line([(3, 15 + b), (5, 15 + b)], tr, 3)
    # наплечники
    for cx in (7.4, 21.6):
        c.ellipse(cx, 8.4 + b, 4.4, 3.6, tr)
        c.ellipse(cx, 7.9 + b, 4.0, 3.2, arm)
    c.line([(5, 7 + b), (9, 7 + b)], m['parchment'], 1); c.line([(20, 7 + b), (24, 7 + b)], m['parchment'], 1)
    # правая рука: крозиус над головой
    c.stroke([(22, 10 + b), (24, 6 + b)], 3, arm)
    c.stroke([(25, 15 + b), (24.4, 0.8)], 1.4, m['iron'])
    c.ellipse(24.4, 3, 2.6, 2.6, tr)
    for dx, dy in ((0, -3), (0, 3), (-3, 0), (3, 0), (-2, -2), (2, 2), (-2, 2), (2, -2)):
        c.px(24 + dx, 3 + dy, tr, 3)
    c.px(24, 3, m['g_purple'], 4)
    c.ellipse(24.2, 6.6 + b, 1.6, 1.4, arm)
    c.glow(24.4, 3, GL['purple'], 3.2, 0.45 + 0.15 * (f % 2))
    # лысая татуированная голова
    c.ellipse(14.6, 5 + b, 2.6, 3, m['skin'])
    c.line([(13, 3 + b), (16, 3 + b)], m['skin'], 1)
    c.px(13, 2 + b, m['ceramite'], 2); c.px(15, 2 + b, m['ceramite'], 2); c.px(14, 4 + b, m['ceramite'], 2)
    c.px(13, 5 + b, m['g_red'], 3); c.px(16, 5 + b, m['g_red'], 3)
    c.line([(13, 7 + b), (16, 7 + b)], m['skin'], 1)
    c.rect(12, 7 + b, 17, 8 + b, tr, bevel=0.6)
    for i, (sx, sy) in enumerate(((1, 6), (27, 12), (2, 20), (27, 20))):
        c.spark(sx, sy - (f + i) % 4 * 2, GL['purple'], 0.8)
    return c.render()


@hd('vd_hold_horror', 35, 24)
def great_unclean_one(f):
    b = BRE(f); c = Pix(35, 24, rim=(200, 255, 120)); m = M
    # ножищи
    c.ellipse(11, 21.4, 3.6, 2.2, m['nurgle'], bright=-0.1)
    c.ellipse(23, 21.4, 3.6, 2.2, m['nurgle'])
    # туша
    c.ellipse(17, 13, 12.4 - b * 0.4, 9, m['nurgle'])
    for (x, y, r) in ((10, 9, 1.4), (25, 15, 1.6), (13, 18, 1.2), (24, 8, 1.0)):
        c.ellipse(x, y, r, r, m['rot'])
        c.px(int(x), int(y), m['acid'], 2)
    # раскрытое брюхо с нурглингами
    c.ellipse(17.6, 14.6, 5.4, 4.6, m['crimson'], flat=True, bright=-0.25)
    c.ellipse(17.6, 14.6, 4.2, 3.6, m['pflesh'], bright=-0.4)
    for i, (x, y) in enumerate(((15.4, 14), (19.6, 13.4), (17.6, 17))):
        yy = y + (1 if (f + i) % 2 else 0)
        c.ellipse(x, yy, 1.6, 1.4, m['grotskin'])
        c.px(int(x) - 1, int(yy), m['g_yellow'], 3); c.px(int(x) + 1, int(yy), m['g_yellow'], 3)
    c.line([(13, 11), (22, 11)], m['bone'], 3)
    c.line([(13, 18), (22, 18)], m['bone'], 2)
    # руки: колокол и тесак
    c.stroke([(6.4, 10 + b), (3, 14 + b)], [4, 3], m['nurgle'])
    c.stroke([(3, 14 + b), (3, 16.6 + b)], 1, m['iron'])
    c.poly([(1, 21 + b * 0), (2, 16.6 + b), (4, 16.6 + b), (5.6, 21)], m['brass'], bevel=1.4)
    c.ellipse(3.4, 21, 2.6, 0.8, m['rust'])
    c.stroke([(28, 10 + b), (31, 13 + b)], [4, 3], m['nurgle'])
    c.poly([(30, 13 + b), (34, 4 + b), (34, 9 + b), (32, 15 + b)], m['rust'], bevel=1)
    c.line([(31, 12 + b), (34, 5 + b)], m['iron'], 3)
    # голова: маленькая, обвисшая, один рог
    c.ellipse(17, 4.6 + b, 4.6, 3.6, m['nurgle'])
    c.stroke([(19, 2 + b), (21.6, -0.2 + b), (22.6, 0.4 + b)], [2, 1.2, 0.6], m['bone'])
    c.line([(14, 6 + b), (20, 6 + b)], m['crimson'], 0)
    for x in (15, 17, 19): c.px(x, 6 + b, m['bone'], 4)
    c.px(15, 4 + b, m['g_yellow'], 3); c.px(19, 4 + b, m['g_yellow'], 3)
    c.spark(14, 7 + b + (f % 3), (170, 210, 80), 0.9)
    # мухи
    for i, (fx, fy) in enumerate(((2, 2), (31, 1), (8, 4), (27, 4), (33, 17), (1, 10))):
        dx = (0, 1, 0, -1)[(f + i) % 4]; dy = (0, -1, 0, 1)[(f + i * 3) % 4]
        c.spark(fx + dx, fy + dy, (20, 18, 24), 1.0)
    return c.render()


@hd('vd_walker', 34, 24)
def warhound(f):
    b = BRE(f); c = Pix(34, 24, rim=(255, 150, 70)); m = M
    au = m['brass']; ir = m['iron']
    # ноги-птичьи
    c.stroke([(15, 13), (19, 17), (16, 23)], [3.6, 3, 2.6], ir, bright=-0.15)
    c.stroke([(19, 13), (24, 16.6), (22, 23)], [3.8, 3.2, 2.6], ir)
    c.ellipse(19, 17, 1.8, 1.8, au); c.ellipse(24, 16.6, 1.8, 1.8, au)
    c.rect(13, 22, 19, 23, ir, bevel=0.8); c.rect(19, 22, 25, 23, ir, bevel=0.8)
    # корпус
    c.poly([(9, 6 + b), (22, 4 + b), (26, 8 + b), (24, 13 + b), (12, 14 + b), (8, 11 + b)], au, bevel=2.4)
    c.poly([(11, 10 + b), (23, 9 + b), (23, 12 + b), (12, 13 + b)], m['rust'], bevel=1)
    c.line([(12, 7 + b), (21, 6 + b)], au, 4)
    # голова-кабина: хищная морда влево
    c.poly([(1, 9 + b), (6, 5 + b), (11, 6 + b), (11, 11 + b), (6, 12 + b), (2, 11 + b)], au, bevel=1.6)
    c.line([(2, 10 + b), (6, 10 + b)], ir, 0)
    for x in (3, 5): c.px(x, 10 + b, m['bone'], 4)
    c.line([(5, 7 + b), (8, 7 + b)], m['g_red'], 3 + f % 2)
    c.glow(6.5, 7 + b, GL['red'], 1.8, 0.5)
    # шипы Хаоса и свечи на плечах
    for x, h in ((14, 3), (18, 4), (22, 3)):
        c.stroke([(x, 5 + b), (x + 1, 5 - h + b)], [1.6, 0.5], m['bone'])
    for x in (16, 20):
        c.rect(x, 2 + b, x, 4 + b, m['parchment'], bevel=0.3)
        c.px(x, 1 + b, m['g_fire'], 3 + (x + f) % 2)
    # оружие: вулкан-болтер снизу-спереди, плазма сзади
    c.stroke([(12, 12 + b), (10, 16 + b)], 3, ir)
    c.rect(1, 15 + b, 11, 18 + b, m['gunmetal'], bevel=1)
    for y in (15, 17): c.line([(0, y + b), (3, y + b)], m['steel'], 3)
    if f % 2: c.spark(0, 16 + b, (255, 220, 120), 1.0)
    c.stroke([(25, 9 + b), (28, 12 + b)], 3, ir)
    c.rect(26, 12 + b, 32, 16 + b, m['gunmetal'], bevel=1)
    c.rect(28, 13 + b, 31, 15 + b, m['g_blue'], bevel=0.5)
    c.glow(30, 14 + b, GL['blue'], 2.4, 0.4 + 0.2 * (f % 2))
    c.px(33, 14 + b, m['g_blue'], 2)
    return c.render()


@hd('vd_warboss', 31, 28)
def ghazghkull(f):
    b = BRE(f); c = Pix(31, 28, rim=(255, 170, 70)); m = M
    ir = m['iron']; sk = m['orkskin']
    cw = WAVE(f, 1)
    # плащ с красной полосой
    c.poly([(7, 7 + b), (23, 7 + b), (26 + cw, 24), (4 - cw, 24)], m['leather'], bevel=2, bright=-0.1)
    c.line([(5, 23), (25, 23)], m['red'], 2)
    # ноги мега-брони
    c.rect(8, 19, 13, 25, ir, bevel=1.6); c.rect(17, 19, 22, 25, ir, bevel=1.6)
    c.rect(6, 25, 14, 26, m['gunmetal'], bevel=0.8); c.rect(16, 25, 24, 26, m['gunmetal'], bevel=0.8)
    # корпус мега-брони
    c.poly([(6, 7 + b), (24, 7 + b), (25, 14 + b), (23, 20), (7, 20), (5, 14 + b)], ir, bevel=2.6)
    for i in range(5):
        x = 8 + i * 3
        c.poly([(x, 16), (x + 1.6, 16), (x + 0.6, 19), (x - 1, 19)], m['g_yellow'] if i % 2 else ir, bevel=0.4, tone=None if i % 2 == 0 else 2)
    # орочий глиф красной краской
    c.line([(13, 10 + b), (15, 12 + b), (17, 10 + b)], m['red'], 3)
    c.line([(15, 12 + b), (15, 14 + b)], m['red'], 2); c.px(13, 13 + b, m['red'], 2); c.px(17, 13 + b, m['red'], 2)
    # черепа на поясе
    for x in (9, 15, 21): c.ellipse(x, 20.4, 1.3, 1.1, m['bone'])
    # силовая клешня справа
    c.stroke([(24, 10 + b), (26, 15 + b)], 4, ir)
    c.ellipse(26.4, 17 + b, 3, 2.6, m['rust'])
    for tx, ty in ((29.6, 23.6), (26.4, 24), (23.6, 23)):
        c.stroke([(26.4, 18 + b), (tx, ty)], [2, 0.8], m['steel'])
    c.px(26, 17 + b, m['g_blue'], 3 + f % 2)
    c.glow(26.4, 21, GL['blue'], 2.6, 0.35)
    # пушка слева
    c.stroke([(6, 10 + b), (4, 14 + b)], 4, ir)
    c.rect(0, 13 + b, 6, 16 + b, m['gunmetal'], bevel=1)
    c.line([(0, 14 + b), (1, 14 + b)], m['steel'], 4)
    if f in (1, 3): c.spark(0, 15 + b, (255, 220, 120), 1.0)
    # наплечники
    c.ellipse(5, 7.6 + b, 4, 3.4, ir); c.ellipse(25, 7.6 + b, 4, 3.4, ir)
    for x in (3, 6, 24, 27): c.px(x, 6 + b, m['steel'], 4)
    c.stroke([(2, 5 + b), (0.6, 1.6 + b)], [1.8, 0.6], m['steel'])
    c.stroke([(28, 5 + b), (29.6, 1.6 + b)], [1.8, 0.6], m['steel'])
    # голова: железный шлем с рогами, челюсть с клыками
    c.ellipse(15, 7.4 + b, 5, 3.4, sk)
    c.poly([(10, 2 + b), (20, 2 + b), (20.4, 6 + b), (9.6, 6 + b)], ir, bevel=1.6)
    c.stroke([(10.6, 2.6 + b), (8, 0.6 + b), (6.6, 1 + b)], [2, 1.2, 0.6], m['bone'])
    c.stroke([(19.4, 2.6 + b), (22, 0.6 + b), (23.4, 1 + b)], [2, 1.2, 0.6], m['bone'])
    c.line([(12, 5 + b), (18, 5 + b)], ir, 0)
    c.px(13, 5 + b, m['g_red'], 4); c.px(17, 5 + b, m['g_red'], 4)
    c.line([(11, 9 + b), (19, 9 + b)], m['crimson'], 0)
    c.px(11, 8 + b, m['bone'], 4); c.px(19, 8 + b, m['bone'], 4); c.px(11, 7 + b, m['bone'], 3); c.px(19, 7 + b, m['bone'], 3)
    for x in (13, 15, 17): c.px(x, 9 + b, m['bone'], 3)
    c.glow(15, 5 + b, GL['red'], 2.6, 0.35)
    return c.render()


@hd('vd_acid_titan', 29, 21)
def hivetyrant(f):
    b = BRE(f); c = Pix(29, 21, rim=(140, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    wf = (0, 1, 2, 1)[f]
    # крылья
    for sgn, x0 in ((-1, 12), (1, 17)):
        tip = (x0 + sgn * 12.4, 1 + wf * 0.6)
        mid = (x0 + sgn * 7, 2 + wf * 0.3)
        c.poly([(x0, 6 + b), mid, tip, (x0 + sgn * 10, 7 + wf * 0.4), (x0 + sgn * 7, 9), (x0 + sgn * 3, 9 + b)], m['geneflesh'], bevel=1.2, bright=-0.1)
        c.stroke([(x0, 6 + b), mid, tip], [1.4, 1.2, 0.6], cr)
        c.stroke([mid, (x0 + sgn * 7, 9)], 0.9, cr, bright=-0.1)
    # ноги
    c.stroke([(12, 14), (10.4, 17), (11.4, 19.6)], [3, 2.6, 2], fl, bright=-0.1)
    c.stroke([(17, 14), (18.6, 17), (17.6, 19.6)], [3, 2.6, 2], fl)
    # торс
    c.ellipse(14.5, 11 + b * 0.5, 4.4, 4.6, fl)
    for y in (8, 10.6, 13): c.ellipse(14.5, y + b * 0.5, 3.4, 1.1, cr)
    # живые пушки (нижние руки)
    c.stroke([(11, 13 + b), (6, 15 + b)], [3, 2.6], fl)
    c.ellipse(7, 15 + b, 1.6, 1.6, cr); c.px(5, 15 + b, m['g_green'], 3 + f % 2)
    c.glow(5, 15 + b, GL['green'], 1.6, 0.5)
    c.stroke([(18, 13 + b), (23, 15 + b)], [3, 2.6], fl)
    c.ellipse(22, 15 + b, 1.6, 1.6, cr); c.px(24, 15 + b, m['g_green'], 3 + (f + 1) % 2)
    c.glow(24, 15 + b, GL['green'], 1.6, 0.5)
    # косы (верхние руки)
    c.stroke([(11, 9 + b), (7, 9 + b)], 2.2, fl)
    c.stroke([(7, 9 + b), (4.4, 5.4 + b), (3, 1.6 + b)], [2.2, 1.6, 0.6], cr)
    c.stroke([(18, 9 + b), (22, 9 + b)], 2.2, fl)
    c.stroke([(22, 9 + b), (24.6, 5.4 + b), (26, 1.6 + b)], [2.2, 1.6, 0.6], cr)
    # голова с гребнем-короной
    c.ellipse(14.5, 5.4 + b, 2.6, 2.4, cr)
    for dx, h in ((-2.4, 3), (0, 4.4), (2.4, 3)):
        c.stroke([(14.5 + dx * 0.6, 4 + b), (14.5 + dx, 4 - h + b)], [1.4, 0.5], cr)
    c.poly([(12.4, 6.4 + b), (16.6, 6.4 + b), (15.6, 8.4 + b), (13.4, 8.4 + b)], fl, bevel=0.6)
    c.px(13, 5 + b, m['g_purple'], 4); c.px(16, 5 + b, m['g_purple'], 4)
    c.glow(14.5, 5 + b, GL['purple'], 2.2, 0.35)
    # кислота капает с челюстей
    c.spark(14, 9 + b + f, (170, 250, 80), 1.0)
    c.spark(15, 10 + (f + 2) % 4 * 2, (170, 250, 80), 0.7)
    return c.render()


@hd('vd_reaper', 32, 21)
def old_one_eye(f):
    b = BRE(f); c = Pix(32, 21, rim=(140, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    # задние ноги
    c.stroke([(20, 13), (23, 16.4), (21.4, 19.6)], [4.4, 3.6, 2.8], fl, bright=-0.25)
    c.stroke([(25, 12), (28.6, 15), (28, 19.6)], [4, 3.2, 2.6], fl, bright=-0.1)
    # горбатая туша с пластинами
    c.ellipse(19, 10 + b * 0.5, 9.4, 6.4, fl)
    for (x, y, rx) in ((14, 5.4, 3.4), (19.6, 4.4, 3.6), (25, 5.6, 3.2), (28.6, 8.6, 2.2)):
        c.ellipse(x, y + b * 0.5, rx, 2.4, cr)
    # шрамы
    c.line([(17, 9 + b), (21, 12)], m['crimson'], 1); c.line([(23, 10), (25, 13)], m['crimson'], 1)
    c.px(19, 11, m['pflesh'], 4)
    # дальние косы
    c.stroke([(12, 8 + b), (8, 4 + b), (4.6, 1.4 + b)], [2.6, 2, 0.8], cr, bright=-0.2)
    # передняя нога
    c.stroke([(14, 13), (12, 16.4), (13.4, 19.6)], [4.4, 3.6, 3], fl)
    c.px(12, 19, cr, 4); c.px(14, 19, cr, 3)
    # голова: один глаз, шрам, обломанный рог
    c.ellipse(8.6, 10.4 + b, 4, 3.4, cr)
    c.poly([(2, 10 + b), (8, 10 + b), (7.4, 14 + b), (3, 13.4 + b)], fl, bevel=1)
    c.line([(3, 12 + b), (7, 12 + b)], m['crimson'], 0)
    for x in (3, 5, 7): c.px(x, 11 + b, cr, 4)
    for x in (4, 6): c.px(x, 13 + b, cr, 3)
    c.stroke([(8, 7.6 + b), (6.4, 5.4 + b)], [2, 1.4], cr)
    c.line([(9, 9 + b), (11, 11 + b)], m['crimson'], 1)
    c.px(7, 9 + b, m['g_red'], 3 + f % 2)
    c.glow(7, 9 + b, GL['red'], 1.8, 0.5)
    # передние косы
    c.stroke([(13, 10 + b), (9, 13 + b)], 3, fl)
    c.stroke([(9, 13 + b), (4, 15 + b), (0.6, 19.6)], [2.6, 2, 0.8], cr)
    c.stroke([(15, 9 + b), (12, 5 + b), (10.6, 0.6 + b)], [2.6, 2, 0.8], cr)
    return c.render()


@hd('vd_forge_lord', 31, 26)
def cawl(f):
    b = BRE(f); c = Pix(31, 26, rim=(110, 255, 140)); m = M
    st = m['steel']; br = m['brass']
    # шесть механодендритов веером
    ends = [(2, 3), (1, 11), (4, 18), (29, 3), (30, 11), (27, 18)]
    for i, (ex, ey) in enumerate(ends):
        sx = 11 if ex < 15 else 19
        wob = (0, 1, 0, -1)[(f + i) % 4] * 0.6
        mid = ((sx + ex) / 2, min(ey, 6) + 1 + wob)
        c.stroke([(sx, 8 + b), mid, (ex, ey + wob)], [2, 1.6, 1.4], st, bright=-0.05 * i)
        tool = i % 3
        if tool == 0:
            c.stroke([(ex, ey + wob), (ex + (1 if ex < 15 else -1), ey - 2 + wob)], [1.2, 0.5], br)
            c.stroke([(ex, ey + wob), (ex + (2 if ex < 15 else -2), ey + wob)], [1.2, 0.5], br)
        elif tool == 1:
            c.ellipse(ex, ey + wob, 1.4, 1.4, m['g_green']); c.glow(ex, ey + wob, GL['green'], 1.8, 0.45)
        else:
            c.ellipse(ex, ey + wob, 1.6, 1.6, br)
            c.px(int(ex), int(ey + wob) + 2, br, 2)
            c.spark(ex, ey + wob + 3 + f % 2, (200, 200, 190), 0.5)
    # мантия
    fl = (0, 1, 0, -1)[f]
    c.poly([(11, 5 + b), (19, 5 + b), (22, 12), (24 + fl * 0.5, 24.6), (19, 23.6), (15, 24.6), (11, 23.6), (6 - fl * 0.5, 24.6), (8, 12)], m['robe'], bevel=3)
    c.line([(15, 9 + b), (15, 23)], m['robe'], 1)
    c.rect(9, 15, 21, 16, m['leather'], bevel=0.6)
    c.ellipse(15, 15.5, 1.6, 1.6, br)
    # шестерня-череп на груди
    c.ellipse(15, 11 + b, 2.6, 2.6, st)
    for dx, dy in ((0, -3), (3, 0), (0, 3), (-3, 0), (2, 2), (-2, -2), (2, -2), (-2, 2)): c.px(15 + dx, 11 + b + dy, st, 3)
    c.px(14, 11 + b, m['bone'], 4); c.px(16, 11 + b, m['iron'], 1)
    # руки: посох-топор
    c.stroke([(23, 24), (24, 6)], 1.4, m['iron'])
    c.ellipse(24, 5, 2.4, 2.4, br); c.px(24, 5, m['g_green'], 4)
    c.ellipse(22.4, 13 + b, 1.6, 1.6, st)
    # капюшон, лицо-оптики
    c.ellipse(15, 5.4 + b, 4, 4, m['robe'])
    c.ellipse(15, 6 + b, 2.8, 2.6, m['gunmetal'], flat=True, bright=-0.3)
    for x, y in ((14, 5), (16, 5), (15, 7)): c.px(x, y + b, m['g_green'], 3 + (x + f) % 2)
    c.glow(15, 6 + b, GL['green'], 2.4, 0.45)
    c.stroke([(13, 8 + b), (12, 11 + b)], 1, br); c.stroke([(17, 8 + b), (18, 11 + b)], 1, br)
    return c.render()


@hd('vd_swarm_mind', 35, 22)
def norn_queen(f):
    b = BRE(f); c = Pix(35, 22, rim=(190, 110, 255)); m = M
    fl = m['pflesh']; cr = m['bone']
    pul = (0, 0.5, 1, 0.5)[f]
    # ножки-подпорки
    for x in (12, 18, 24, 29):
        c.stroke([(x, 15), (x - 1, 20.6)], [2.6, 1.8], fl, bright=-0.2)
    # раздутое брюхо
    c.ellipse(23, 12, 10.6 + pul * 0.6, 7.4 + pul * 0.5, m['skin'], bright=0.05)
    for i, x in enumerate((17, 21, 25, 29)):
        c.line([(x, 6), (x + 1, 18)], fl, 1)
    for i, (x, y) in enumerate(((19, 10), (24, 14), (28, 9), (22, 7))):
        r = 1.2 + ((f + i) % 2) * 0.4
        c.ellipse(x, y, r, r, fl, bright=0.1)
    # пластины панциря на брюхе
    c.stroke([(14, 7 + b), (20, 4.6), (27, 4.6), (32, 7)], [2.6, 3, 3, 2], cr)
    # верхнее туловище и руки-косы
    c.ellipse(10, 10 + b, 4, 5, fl)
    for y in (7, 10, 13): c.ellipse(10, y + b, 3, 1, cr)
    c.stroke([(8, 8 + b), (4, 6 + b), (1.4, 10 + b)], [2.2, 1.8, 0.6], cr)
    c.stroke([(9, 12 + b), (4, 14 + b), (1, 17 + b)], [2, 1.6, 0.6], cr, bright=-0.1)
    # трубки-щупальца
    tw = WAVE(f, 1)
    c.stroke([(12, 14 + b), (9, 17), (6 + tw, 20.6)], [1.6, 1.2, 0.8], fl)
    c.stroke([(14, 15), (14 + tw, 20.6)], [1.4, 0.8], fl)
    # маленькая коронованная голова
    c.ellipse(9, 4.4 + b, 2.4, 2.2, cr)
    for dx, h in ((-2, 2.4), (0, 3.4), (2, 2.4)):
        c.stroke([(9 + dx * 0.5, 3 + b), (9 + dx, 3 - h + b)], [1.2, 0.5], cr)
    c.px(8, 5 + b, m['g_purple'], 4); c.px(10, 5 + b, m['g_purple'], 4)
    c.glow(9, 5 + b, GL['purple'], 2, 0.45)
    # искры синапса
    for i, (sx, sy) in enumerate(((16, 1), (33, 4), (3, 1), (31, 19))):
        if (f + i) % 2 == 0:
            c.spark(sx, sy, (230, 190, 255), 1.0); c.spark(sx + 1, sy + 1, (190, 110, 255), 0.8)
            c.glow(sx, sy, GL['purple'], 1.6, 0.45)
    return c.render()


def icon(name, w, h):
    def deco(fn):
        HD[name] = (lambda f, fn=fn: fn(), w, h, 1)
        return fn
    return deco

@icon('vd_i_ribbon', 13, 16)
def i_ribbon():
    c = Pix(13, 16); m = M
    # пергаментные ленты
    c.poly([(2, 6), (6, 7), (3.6, 15), (2.4, 13.4), (0.4, 15)], m['parchment'], bevel=1)
    c.poly([(7, 7), (11, 6), (12.6, 15), (11, 13.6), (9.6, 15)], m['parchment'], bevel=1)
    for y in (9, 11): c.line([(2, y), (4, y)], m['ceramite'], 2); c.line([(9, y), (11, y)], m['ceramite'], 2)
    # восковая печать
    c.ellipse(6.5, 5, 4.4, 4.2, m['wax'])
    c.ellipse(6.5, 5, 2.8, 2.6, m['wax'], bright=-0.2)
    # аквила на печати
    c.line([(3, 4), (5, 3), (6, 4), (7, 4), (8, 3), (10, 4)], m['gold'], 3)
    c.px(6, 5, m['gold'], 3); c.px(6, 6, m['gold'], 2)
    return c.render()

@icon('vd_i_censer', 15, 16)
def i_censer():
    c = Pix(15, 16); m = M
    c.line([(7, 1), (7, 5)], m['iron'], 3)
    c.ellipse(7, 1.2, 1.2, 1, m['brass'])
    c.ellipse(7, 10, 5.4, 4.6, m['brass'])
    c.rect(2, 9, 12, 9, m['brass'], bevel=0.5, bright=-0.2)
    for x in (4, 7, 10): c.px(x, 11, m['g_fire'], 3)
    c.poly([(4, 6.4), (10, 6.4), (8.4, 4.6), (5.6, 4.6)], m['brass'], bevel=0.8)
    c.rect(5, 14, 9, 14, m['brass'], bevel=0.5)
    # дым-череп
    c.ellipse(12.4, 3.4, 2.2, 2.2, m['cloth'], bright=0.1)
    c.px(12, 3, m['ceramite'], 1); c.px(14, 3, m['ceramite'], 1)
    c.glow(7, 11, GL['fire'], 1.8, 0.35)
    return c.render()

@icon('vd_i_sawblade', 16, 16)
def i_chainsword():
    c = Pix(16, 16); m = M
    # клинок по диагонали
    c.stroke([(5, 11), (14, 2)], 4.2, m['gunmetal'], k=0.4)
    c.stroke([(5.6, 10.4), (13.6, 2.4)], 1.4, m['steel'], k=0.3, bright=0.15)
    for i in range(6):
        t = i / 5.0
        x = 6.6 + 7.6 * t; y = 11.6 - 7.6 * t
        c.px(int(x + 0.5), int(y + 0.5), m['steel'], 4)
    # рукоять красная, гарда латунь
    c.stroke([(2, 14), (6, 10)], 3.6, m['gold'])
    c.stroke([(0.8, 15.2), (4, 12)], 2.2, m['red'])
    c.px(6, 8, m['g_red'], 3)
    return c.render()

@icon('vd_i_arm', 15, 15)
def i_servoarm():
    c = Pix(15, 15); m = M
    c.stroke([(2, 13), (5, 7), (10, 4)], [3, 2.6, 2.4], m['steel'])
    c.ellipse(5, 7, 2.6, 2.6, m['brass'])
    for dx, dy in ((0, -3), (3, 0), (0, 3), (-3, 0)): c.px(5 + dx, 7 + dy, m['brass'], 3)
    c.px(5, 7, m['iron'], 0)
    c.stroke([(10, 4), (13.6, 1.4)], [1.8, 0.7], m['brass'])
    c.stroke([(10, 4), (13.6, 6.4)], [1.8, 0.7], m['brass'])
    c.stroke([(1, 14), (4, 12)], 3, m['gunmetal'])
    return c.render()

@icon('vd_i_scroll', 14, 16)
def i_book():
    c = Pix(14, 16, rim=(190, 140, 255)); m = M
    c.rect(1, 1, 12, 14, m['blue'], bevel=1.6)
    c.rect(1, 1, 2, 14, m['gold'], bevel=0.6)
    c.rect(10, 12, 12, 14, m['parchment'], bevel=0.4)
    # глаз Тзинча
    c.ellipse(7.4, 7.4, 3.6, 2.4, m['gold'], round=0.6)
    c.ellipse(7.4, 7.4, 2.4, 1.6, m['bone'])
    c.ellipse(7.4, 7.4, 1.2, 1.4, m['g_blue'])
    c.px(7, 7, m['ceramite'], 0)
    c.glow(7.4, 7.4, GL['purple'], 3.6, 0.35)
    return c.render()

@icon('vd_i_pauldron', 16, 15)
def i_pauldron():
    c = Pix(16, 15); m = M
    c.ellipse(8, 8.2, 7.4, 6.6, m['gold'])
    c.ellipse(8, 7.6, 6.4, 5.8, m['blue'])
    # знак Ультрамаринов: перевёрнутая омега
    c.line([(5, 10), (5, 7), (6, 5), (8, 4), (10, 5), (11, 7), (11, 10)], m['cloth'], 4)
    c.px(4, 10, m['cloth'], 4); c.px(12, 10, m['cloth'], 4)
    return c.render()

@icon('vd_i_halo', 15, 16)
def i_halo():
    c = Pix(15, 16, rim=(255, 230, 140)); m = M
    for k in range(12):
        a = math.radians(k * 30)
        c.stroke([(7.5 + math.cos(a) * 5, 7.5 + math.sin(a) * 5), (7.5 + math.cos(a) * 7.2, 7.5 + math.sin(a) * 7.2)], [1.6, 0.6], m['iron'])
    c.ellipse(7.5, 7.5, 5.6, 5.6, m['gold'])
    c.ellipse(7.5, 7.5, 3.6, 3.6, m['iron'], flat=True, bright=-0.3)
    c.ellipse(7.5, 7.2, 2.4, 2.4, m['bone'])
    c.px(6, 7, m['ceramite'], 0); c.px(8, 7, m['ceramite'], 0)
    c.line([(6, 9), (8, 9)], m['bone'], 2)
    c.glow(7.5, 7.5, GL['yellow'], 7, 0.15)
    return c.render()

@icon('vd_i_banner', 13, 16)
def i_banner():
    c = Pix(13, 16); m = M
    c.stroke([(1.6, 15), (1.6, 0.6)], 1.4, m['wood'])
    c.line([(0, 1), (12, 1)], m['gold'], 3)
    c.poly([(2, 1.6), (12, 1.6), (12, 13), (10, 11), (8.6, 14), (7, 11.4), (5, 14), (3.4, 12), (2, 13)], m['khaki'], bevel=1.4)
    # белый кадианский знак и череп
    c.ellipse(7, 7, 2.2, 2.2, m['cloth'], flat=True, bright=0.3)
    c.px(6, 6, m['ceramite'], 1); c.px(8, 6, m['ceramite'], 1)
    c.line([(4, 3), (10, 3)], m['cloth'], 3)
    return c.render()

@icon('vd_i_psalm', 16, 16)
def i_rosarius():
    c = Pix(16, 16); m = M
    for k in range(9):
        a = math.radians(190 + k * 20)
        c.ellipse(8 + math.cos(a) * 6.2, 7.4 + math.sin(a) * 6.2, 1.2, 1.2, m['bone'] if k % 2 else m['wax'])
    c.stroke([(8, 7), (8, 15)], 1.4, m['gold'])
    c.ellipse(8, 7, 4.4, 3.4, m['gold'])
    c.line([(4, 6), (6, 5), (8, 6), (10, 5), (12, 6)], m['gold'], 4)
    c.ellipse(8, 8, 1.6, 1.6, m['wax'], round=1.4)
    c.px(7, 7, m['wax'], 5)
    c.ellipse(8, 14, 1.4, 1.2, m['bone'])
    return c.render()

@icon('vd_i_candle', 13, 15)
def i_aspergillum():
    c = Pix(13, 15, rim=(160, 220, 255)); m = M
    c.stroke([(1.2, 14), (7, 7)], 2, m['wood'])
    c.ellipse(9, 5, 3.4, 3.4, m['brass'])
    for dx, dy in ((0, -3), (3, 0), (-2, -2), (2, -2)): c.px(9 + dx, 5 + dy, m['brass'], 4)
    c.px(8, 4, m['brass'], 5)
    for (x, y) in ((11, 10), (9, 12), (12, 13)):
        c.px(x, y, m['g_blue'], 3); c.glow(x, y, GL['blue'], 1.2, 0.35)
    return c.render()

@icon('vd_i_cogitator', 15, 15)
def i_cogitator():
    c = Pix(15, 15, rim=(110, 255, 140)); m = M
    c.rect(1, 3, 13, 13, m['brass'], bevel=1.6)
    c.rect(3, 5, 10, 10, m['iron'], bevel=0.6, flat=True, bright=-0.4)
    for y in (6, 8): c.line([(4, y), (8 - (y == 8) * 2, y)], m['g_green'], 3)
    c.px(9, 9, m['g_green'], 4)
    c.glow(6.5, 7.5, GL['green'], 3.4, 0.3)
    c.ellipse(4, 2, 1.6, 1.6, m['steel']); c.ellipse(10, 2, 1.6, 1.6, m['steel'])
    c.ellipse(12, 11, 2, 2, m['bone'])
    c.px(11, 11, m['ceramite'], 0)
    return c.render()

@icon('vd_i_magnet', 13, 16)
def i_grabba():
    c = Pix(13, 16); m = M
    c.stroke([(2, 15), (6.6, 6)], 2, m['wood'])
    c.stroke([(6.6, 6), (4, 3), (3.4, 0.6)], [2, 1.6, 1], m['rust'])
    c.stroke([(6.6, 6), (10, 3), (11.4, 0.8)], [2, 1.6, 1], m['rust'])
    c.px(4, 1, m['steel'], 4); c.px(11, 1, m['steel'], 4)
    # зубы на верёвке
    c.line([(5, 9), (8, 12), (11, 11)], m['leather'], 2)
    for (x, y) in ((7, 12), (9, 13), (11, 12)): c.px(x, y, m['bone'], 4)
    return c.render()

@icon('vd_i_flamer', 15, 15)
def i_flamer():
    c = Pix(15, 15); m = M
    c.stroke([(3, 9), (11, 4)], 3, m['gunmetal'], k=0.6)
    c.ellipse(5, 11.4, 2.6, 2.6, m['brass'])
    c.rect(1, 9, 3, 11, m['wood'], bevel=0.6)
    c.stroke([(8.4, 7), (9.4, 9.6)], 1.4, m['iron'])
    # пламя
    c.ellipse(12.6, 2.6, 2.2, 2.2, m['g_fire'])
    c.px(13, 2, m['g_yellow'], 4)
    c.glow(12.6, 2.6, GL['fire'], 3.2, 0.5)
    return c.render()

@icon('vd_i_acidguard', 14, 16)
def i_flak():
    c = Pix(14, 16); m = M
    c.poly([(1, 3), (4, 1), (5, 3), (9, 3), (10, 1), (13, 3), (13, 15), (1, 15)], m['khaki'], bevel=1.8)
    c.rect(4, 5, 9, 11, m['steel'], bevel=1.2)
    # кадианский знак
    c.ellipse(6.6, 8, 1.6, 1.6, m['cloth'], flat=True, bright=0.3)
    c.px(6, 7, m['steel'], 1)
    c.line([(1, 13), (13, 13)], m['leather'], 1)
    return c.render()


@hd('vd_c_candle', 11, 16)
def c_holywater(f):
    c = Pix(11, 16, rim=(170, 220, 255)); m = M
    # ореол
    for i, x in enumerate((1, 3, 5, 7, 9)):
        c.spark(x, 1 if i % 2 else 0, (255, 230, 120), 1.0 if (i + f) % 2 else 0.5)
    c.rect(4, 2, 6, 3, m['gold'], bevel=0.6)
    c.rect(4, 4, 6, 5, m['blue'], bevel=0.4, bright=0.2)
    c.ellipse(5, 10, 4.4, 4.8, m['blue'], bright=0.15)
    c.ellipse(5, 11, 3.4, 3.4, m['g_blue'])
    c.line([(2, 9), (4, 8), (5, 9), (6, 8), (8, 9)], m['gold'], 4)
    c.px(5, 10, m['gold'], 3)
    c.px(3, 7 + (f % 2), m['blue'], 5)
    c.glow(5, 11, GL['blue'], 3.6, 0.3 + 0.1 * (f % 2))
    return c.render()

@hd('vd_c_drone', 12, 17)
def c_servoskull(f):
    bob = (0, 1, 2, 1)[f]; c = Pix(12, 17); m = M
    y0 = bob
    c.ellipse(6, 5 + y0, 4.6, 4.2, m['bone'])
    c.poly([(3, 7 + y0), (9, 7 + y0), (8.4, 10.4 + y0), (3.6, 10.4 + y0)], m['bone'], bevel=1)
    c.px(3, 5 + y0, m['ceramite'], 0); c.px(4, 5 + y0, m['ceramite'], 0); c.px(4, 6 + y0, m['ceramite'], 1)
    c.ellipse(7.6, 5.4 + y0, 1.8, 1.8, m['gunmetal'])
    c.px(7, 5 + y0, m['g_red'], 3 + (f == 2))
    c.glow(7.4, 5.4 + y0, GL['red'], 2, 0.5)
    for x in (4, 6, 8): c.px(x, 10 + y0, m['bone'], 4)
    c.rect(4, 11 + y0, 8, 12 + y0, m['brass'], bevel=0.6)
    c.stroke([(4, 12 + y0), (2, 14 + y0)], 0.9, m['wax'], tone=2)
    c.stroke([(8, 12 + y0), (10, 14 + y0)], 0.9, m['brass'], tone=2)
    c.spark(6, 14 + y0, (140, 220, 255), 0.9); c.spark(6, 15 + y0, (140, 220, 255), 0.4)
    return c.render()

@hd('vd_c_egg', 14, 16)
def c_spore(f):
    c = Pix(14, 16, rim=(140, 255, 140)); m = M
    dx = (0, 0, -0.5, 0.5)[f]
    c.ellipse(7, 14, 6, 1.6, m['acid'], tone=None)
    c.ellipse(7 + dx, 8, 5, 6.4, m['pflesh'])
    for y in (5, 8, 11): c.ellipse(7 + dx, y, 4.2, 1.0, m['bone'], bright=-0.05)
    c.ellipse(7 + dx, 8, 2.2, 3, m['geneflesh'], flat=True, bright=-0.35 + (0.15 if f >= 2 else 0))
    c.px(int(6 + dx), 7, m['g_purple'], 3 if f >= 2 else 1)
    c.spark(2 + f % 2, 14, (190, 240, 100), 0.9); c.spark(11, 15, (190, 240, 100), 0.6)
    return c.render()


# ============================================================ НОВЫЕ МОНСТРЫ (по 3 на башню)
M['slaanesh'] = Mat(tones=T((60, 30, 74), (120, 76, 140), (184, 136, 196), (222, 188, 228), (246, 226, 248)), spec='wide')
M['claw'] = Mat(tones=T((54, 14, 60), (104, 34, 110), (156, 64, 156), (204, 112, 196), (240, 176, 232)), spec=(255, 230, 255))
M['turq'] = Mat(tones=T((8, 40, 56), (16, 78, 100), (30, 124, 146), (70, 172, 186), (150, 220, 226)), spec=(220, 255, 255))
M['brain'] = Mat(tones=T((70, 30, 60), (132, 70, 110), (190, 120, 160), (228, 172, 198), (250, 220, 236)), spec='wide')


@hd('vd_daemonette', 20, 20)
def daemonette(f):
    # Демонетка Слаанеш: лиловая кожа, клешни вместо кистей, хвост чёрных волос, копыта
    b = BRE(f); c = Pix(20, 20, rim=(255, 150, 230)); m = M
    op = (0, 1, 2, 1)[f]  # клешни щёлкают
    hw = WAVE(f, 1.2)
    # хвост волос за спиной
    c.stroke([(11.4, 2.4 + b), (13.6, 3.6 + b), (15 + hw * 0.5, 7.6), (14.6 + hw, 12)], [2.0, 1.8, 1.4, 0.6], m['hair'])
    # ноги с копытами (выгнутые назад)
    c.stroke([(8.4, 12), (7, 15), (8.4, 17.6)], [2.2, 1.8, 1.4], m['slaanesh'], bright=-0.2)
    c.stroke([(11.4, 12), (13, 15), (12, 17.6)], [2.4, 2, 1.4], m['slaanesh'])
    c.rect(7, 18, 9, 18, m['iron'], bevel=0.4); c.rect(11, 18, 13, 18, m['iron'], bevel=0.4)
    # торс, тонкая талия, набедренник
    c.poly([(7.6, 6 + b), (12.4, 6 + b), (11.4, 10 + b), (12.4, 13), (7.6, 13), (8.6, 10 + b)], m['slaanesh'], bevel=1.8)
    c.poly([(7.4, 11.6), (12.6, 11.6), (12, 13.6), (8, 13.6)], m['claw'], bevel=0.8)
    # руки-клешни: две створки, раскрываются
    for side in (-1, 1):
        sx = 10 + side * 2.6; hx = 10 + side * 6.4
        c.stroke([(sx, 7 + b), (10 + side * 4.6, 9.4 + b), (hx, 7.4 + b)], [1.6, 1.4, 1.4], m['slaanesh'], bright=-0.1 if side < 0 else 0)
        c.stroke([(hx, 7.4 + b), (hx + side * 1.6, 5 + b - op * 0.4), (hx + side * 0.6, 2.6 + b - op * 0.4)], [2.0, 1.4, 0.5], m['claw'])
        c.stroke([(hx, 7.4 + b), (hx - side * 0.8, 5.2 + b + op * 0.2), (hx - side * 0.2, 3.8 + b + op * 0.3)], [1.6, 1.0, 0.5], m['claw'], bright=-0.15)
    # голова: узкое лицо, рожки, копна волос сверху-сзади
    c.ellipse(10.4, 3 + b, 2.4, 1.6, m['hair'])
    c.ellipse(9.8, 4.4 + b, 1.9, 2.0, m['slaanesh'])
    c.stroke([(8.6, 2.6 + b), (7.2, 1.0 + b), (6.4, 1.6 + b)], [1.0, 0.8, 0.5], m['bone'])
    c.stroke([(11.6, 2.6 + b), (13, 1.0 + b), (13.8, 1.6 + b)], [1.0, 0.8, 0.5], m['bone'])
    c.px(9, 4 + b, m['g_yellow'], 4); c.px(11, 4 + b, m['g_yellow'], 4)
    c.px(10, 6 + b, m['claw'], 1)
    c.glow(10, 4 + b, GL['pink'], 1.6, 0.3)
    # мускусное облачко
    for i, (sx, sy) in enumerate(((1, 12), (18, 13), (2, 16))):
        c.spark(sx, sy - (f + i) % 3, (255, 170, 240), 0.55)
    return c.render()


@hd('vd_plaguebearer', 18, 20)
def plaguebearer(f):
    # Чумоносец Нургла: один глаз, один рог, вздутое пузо с прорехой, ржавый чумной меч, мухи
    b = BRE(f); c = Pix(18, 20, rim=(200, 230, 110)); m = M
    sw = (0, 0, 1, 1)[f]
    # чумной меч в правой руке, остриём вниз-вперёд
    c.stroke([(13, 9 + b), (16.4, 16 + sw)], [1.8, 0.8], m['rust'], k=0.5)
    c.stroke([(12.4, 8.6 + b), (13.8, 8 + b)], 1.2, m['iron'])
    # ноги
    c.stroke([(7, 13), (6, 17.6)], [2.4, 2], m['nurgle'], bright=-0.15)
    c.stroke([(10.6, 13), (11.6, 17.6)], [2.4, 2], m['nurgle'])
    # тело-груша
    c.ellipse(8.8, 10.4 + b * 0.5, 5, 4.6, m['nurgle'])
    c.ellipse(8.4, 6.4 + b, 3.6, 3.2, m['nurgle'])
    # прореха на брюхе
    c.poly([(6, 10.6 + b * 0.5), (10.4, 10 + b * 0.5), (10, 12.4), (6.6, 12.6)], m['rot'], flat=True, bright=-0.35)
    c.px(7, 11, m['wbred'], 2); c.px(9, 11 + b, m['bone'], 3)
    # левая рука считает: палец вверх
    c.stroke([(4.6, 8 + b), (2.6, 10 + b), (2.4, 7.6 + b)], [1.8, 1.4, 0.8], m['nurgle'])
    # рог и единственный глаз
    c.stroke([(8.6, 3.6 + b), (9.4, 1.4 + b), (10.6, 0.4 + b)], [1.6, 1.0, 0.4], m['bone'])
    c.ellipse(8.2, 6 + b, 1.3, 1.1, m['bone'], bright=0.1)
    c.px(8, 6 + b, m['g_yellow'] if f != 3 else m['nurgle'], 4 if f != 3 else 2)
    c.line([(6, 8 + b), (10, 8 + b)], m['crimson'], 0)
    c.px(7, 8 + b, m['bone'], 3); c.px(9, 8 + b, m['bone'], 3)
    # язвы
    c.px(11, 9 + b, m['wbred'], 3); c.px(5, 12, m['wbred'], 2)
    c.glow(8, 6 + b, GL['yellow'], 1.2, 0.3)
    # мухи
    for i, (fx, fy) in enumerate(((2, 2), (14, 3), (15, 7), (1, 13))):
        k = (f + i) % 4
        c.spark(fx + (k % 2), fy + (1 if k > 1 else 0), (20, 20, 26), 1.0)
    return c.render()


@hd('vd_sorcerer', 19, 21)
def sorcerer(f):
    # Колдун Тысячи Сынов: синяя силовая броня с золотом, шлем с высоким гребнем, посох с синим пламенем варпа
    b = BRE(f); c = Pix(19, 21, rim=(130, 220, 255)); m = M
    cw = WAVE(f, 1)
    # плащ за спиной
    c.poly([(5, 6 + b), (13, 6 + b), (14.6 + cw * 0.5, 18), (11, 17.4), (8, 18.4), (4 - cw * 0.5, 17.4)], m['crimson'], bevel=1.6, bright=-0.1)
    # посох слева (до верха — пламя)
    c.stroke([(3, 18.6), (3, 4 + b)], 1.2, m['gold'], k=0.4)
    c.ellipse(3, 3.6 + b, 1.4, 1.3, m['gold'])
    # ноги
    c.stroke([(8, 13), (7.4, 17.4)], 2.8, m['blue'], bright=-0.15)
    c.stroke([(11, 13), (11.6, 17.4)], 2.8, m['blue'])
    c.rect(6, 18, 9, 18, m['gold'], bevel=0.5); c.rect(10, 18, 13, 18, m['gold'], bevel=0.5)
    # торс и пояс
    c.poly([(6, 7 + b), (13, 7 + b), (13.4, 12), (12, 14), (7, 14), (5.6, 12)], m['blue'], bevel=2)
    c.rect(6, 12, 13, 12, m['gold'], bevel=0.5)
    c.px(9, 9 + b, m['gold'], 4); c.px(10, 9 + b, m['gold'], 3); c.px(9, 10 + b, m['gold'], 2)
    # наплечники с золотой каймой
    c.ellipse(5.4, 7.6 + b, 2.4, 2, m['gold']); c.ellipse(5.6, 7.4 + b, 1.8, 1.4, m['blue'])
    c.ellipse(13.6, 7.6 + b, 2.4, 2, m['gold']); c.ellipse(13.4, 7.4 + b, 1.8, 1.4, m['blue'])
    # рука на посохе
    c.stroke([(5, 9 + b), (3.6, 10.6 + b)], 2, m['blue'])
    c.ellipse(3.2, 10.6 + b, 1.2, 1.1, m['gold'])
    # шлем с гребнем
    c.ellipse(9.5, 5.2 + b, 2.4, 2.4, m['blue'])
    c.poly([(8.4, 3.6 + b), (10.6, 3.6 + b), (10, 0.6 + b), (9, 0.6 + b)], m['gold'], bevel=0.8)
    c.line([(8, 5 + b), (11, 5 + b)], m['gold'], 2)
    c.px(8, 5 + b, m['g_blue'], 4); c.px(10, 5 + b, m['g_blue'], 4)
    c.glow(9.5, 5 + b, GL['blue'], 1.4, 0.35)
    # пламя варпа на посохе — меняется каждый кадр
    fl = (0, 1, 2, 1)[f]
    c.px(3, 2 + b, m['g_blue'], 4); c.px(3, 1 + b - (fl > 1), m['g_blue'], 3)
    c.px(2 + (f % 2), 1 + b, m['g_blue'], 2); c.px(4 - (f % 2), 2 + b - fl % 2, m['g_blue'], 1)
    c.glow(3, 2 + b, GL['blue'], 2.4 + fl * 0.3, 0.6)
    for i, (sx, sy) in enumerate(((1, 6), (5, 0), (16, 10))):
        c.spark(sx, sy + (f + i) % 3, (170, 220, 255), 0.7)
    return c.render()


@hd('vd_burna', 21, 20)
def burnaboy(f):
    # Бурна-бой: орк с огнемётом-«бурной», бак на спине, очки-консервы, язык пламени
    b = BRE(f); c = Pix(21, 20, rim=(255, 170, 70)); m = M
    # бак за спиной
    c.ellipse(15.6, 8 + b, 2.4, 3.6, m['rust'])
    c.line([(15, 5 + b), (15, 11 + b)], m['rust'], 4)
    c.stroke([(15.6, 11.6 + b), (13, 13.4), (9, 12.4 + b)], 1, m['iron'])
    # ноги
    c.stroke([(9.4, 14), (8.6, 17.4)], 3.2, m['khaki'], bright=-0.1)
    c.stroke([(13.4, 14), (14.4, 17.4)], 3.2, m['khaki'])
    c.rect(6, 17, 10, 18, m['iron'], bevel=0.8); c.rect(12.6, 17, 16.6, 18, m['iron'], bevel=0.8)
    # торс
    c.poly([(7, 6 + b), (15, 5.4 + b), (16, 9 + b), (15, 14.6), (8, 14.6), (6.4, 11)], m['orkskin'], bevel=2.4)
    c.poly([(8, 9 + b), (14, 8.6 + b), (14.4, 13), (8.4, 13.4)], m['leather'], bevel=1.2)
    c.line([(8, 11 + b), (14, 11 + b)], m['iron'], 2)
    # бурна в руках, сопло влево
    c.stroke([(12, 10.6 + b), (3.6, 10 + b)], [2.6, 1.8], m['gunmetal'], k=0.4)
    c.rect(7, 9 + b, 9, 11 + b, m['brass'], bevel=0.6)
    c.ellipse(11.6, 10.8 + b, 1.5, 1.4, m['orkskin'])
    c.ellipse(7, 11.4 + b, 1.3, 1.2, m['orkskin'])
    # голова с очками
    c.ellipse(8.6, 4.4 + b, 3.2, 2.8, m['orkskin'])
    c.poly([(4.6, 5.6 + b), (10.4, 5.6 + b), (10, 8.4 + b), (5, 8.4 + b)], m['orkskin'], bevel=1.4)
    c.line([(5.6, 7 + b), (9, 7 + b)], m['crimson'], 0)
    c.px(5, 6 + b, m['bone'], 4); c.px(8, 6 + b, m['bone'], 4)
    c.line([(6, 3 + b), (10, 3 + b)], m['leather'], 1)
    c.ellipse(6.6, 3.4 + b, 1.1, 1.0, m['brass']); c.ellipse(9.2, 3.4 + b, 1.1, 1.0, m['brass'])
    c.px(6, 3 + b, m['g_fire'], 3); c.px(9, 3 + b, m['g_fire'], 3)
    # язык пламени из сопла: каждый кадр разный
    L = (3, 4, 2, 4)[f]
    for i in range(L):
        x = 3 - i; y = 10 + b - (i % 2) * (1 if f % 2 else 0)
        c.px(x, y, m['g_fire'], 4 - min(3, i))
        if i: c.px(x, y - 1, m['g_fire'], max(0, 2 - i))
    c.glow(2, 10 + b, GL['fire'], 2.2 + L * 0.2, 0.6)
    c.spark(1 - f % 2, 8 + b - f % 3, (255, 220, 120), 0.8)
    return c.render()


@hd('vd_flashgit', 21, 20)
def flashgit(f):
    # Флэш Гит: орк-щёголь, чёрно-жёлтая броня с бляхами, золотые зубы, огромный «сназзган», мешок зубов
    b = BRE(f); c = Pix(21, 20, rim=(255, 220, 110)); m = M
    # мешок зубов на поясе
    c.ellipse(15.4, 13.4, 1.8, 2, m['leather'])
    c.px(15, 12, m['bone'], 4); c.px(16, 13, m['bone'], 3)
    # ноги
    c.stroke([(9.4, 14), (8.6, 17.4)], 3.2, m['hair'], bright=0.1)
    c.stroke([(13, 14), (14, 17.4)], 3.2, m['hair'], bright=0.2)
    c.rect(6, 17, 10, 18, m['gold'], bevel=0.8); c.rect(12, 17, 16, 18, m['gold'], bevel=0.8)
    # торс: чёрный, жёлтые клетки
    c.poly([(6.6, 6 + b), (15, 5.4 + b), (16.4, 9 + b), (15, 14.6), (8, 14.6), (6.4, 11)], m['hair'], bevel=2.4, bright=0.15)
    for (x, y) in ((9, 9), (11, 11), (13, 9), (9, 13), (13, 13), (11, 7)):
        c.px(x, y + (b if y < 12 else 0), m['g_yellow'], 2)
    # сназзган: длинный, с прицелом и черепом-брелоком
    c.stroke([(13, 9.6 + b), (1, 8.6 + b)], [2.8, 2.0], m['gunmetal'], k=0.4)
    c.rect(4, 7 + b, 8, 7 + b, m['gold'], bevel=0.4)
    c.rect(9, 10 + b, 11, 12 + b, m['wood'], bevel=0.6)
    c.px(5, 10 + b, m['bone'], 4)
    c.ellipse(12.4, 10.4 + b, 1.5, 1.4, m['orkskin'])
    c.ellipse(7.4, 10.6 + b, 1.3, 1.2, m['orkskin'])
    # голова: кожаная фуражка-«кэп», золотые зубы
    c.ellipse(9.4, 4.6 + b, 3.2, 2.8, m['orkskin'])
    c.poly([(5.4, 5.8 + b), (11.2, 5.8 + b), (10.8, 8.4 + b), (5.8, 8.4 + b)], m['orkskin'], bevel=1.4)
    c.poly([(6.4, 1.4 + b), (12.6, 1.4 + b), (13.4, 3.2 + b), (5.6, 3.2 + b)], m['hair'], bevel=0.8, bright=0.2)
    c.px(9, 2 + b, m['gold'], 4)
    c.line([(6, 7 + b), (10, 7 + b)], m['crimson'], 0)
    c.px(6, 6 + b, m['gold'], 4); c.px(8, 7 + b, m['gold'], 4); c.px(10, 6 + b, m['gold'], 4)
    c.px(7, 4 + b, m['g_red'], 4); c.px(10, 4 + b, m['g_red'], 3)
    # блеск: бегает по стволу и зубам
    sx = (2, 5, 8, 7)[f]
    c.spark(sx, 8 + b, (255, 255, 230), 1.0)
    if f in (1, 3): c.spark(8, 6 + b, (255, 255, 200), 1.0); c.glow(8, 6 + b, GL['yellow'], 1.4, 0.5)
    c.glow(sx, 8 + b, GL['yellow'], 1.2, 0.4)
    return c.render()


@hd('vd_infiltrator', 18, 21)
def infiltrator(f):
    # Сикарианский инфильтратор: тонкие ноги-ходули, гребень-антенны, станнер и электрохлыст, нейростатическая аура
    b = BRE(f); c = Pix(18, 21, rim=(140, 200, 255)); m = M
    # длинные ноги коленями назад
    c.stroke([(8, 12), (9.6, 15), (7.4, 18.6)], [2, 1.4, 1.2], m['steel'], bright=-0.2)
    c.stroke([(11, 12), (12.6, 15), (10.6, 18.6)], [2, 1.4, 1.2], m['steel'])
    c.rect(6, 19, 8, 19, m['gunmetal'], bevel=0.4); c.rect(10, 19, 12, 19, m['gunmetal'], bevel=0.4)
    # корпус: ржаво-красный нагрудник, костяная юбка
    c.poly([(7, 5.6 + b), (12, 5.6 + b), (12.6, 10 + b), (11.6, 12.6), (7.4, 12.6), (6.4, 10 + b)], m['rust'], bevel=1.8)
    c.poly([(7, 10.6), (12, 10.6), (12.6, 13.6), (6.4, 13.6)], m['bone'], bevel=0.8)
    c.line([(8, 7 + b), (11, 7 + b)], m['gold'], 3)
    # станнер (флешетный бластер) вперёд-влево
    c.stroke([(7, 8 + b), (4, 9 + b)], 1.6, m['rust'])
    c.stroke([(4.6, 8.6 + b), (0.6, 8.6 + b)], [1.8, 1.2], m['gunmetal'], k=0.4)
    # электрохлыст справа — шокер с искрой
    c.stroke([(12, 8 + b), (14.6, 10 + b)], 1.6, m['rust'])
    c.stroke([(14.6, 10 + b), (16.6, 14.6)], [1.0, 0.8], m['steel'])
    k = f % 2
    c.px(16 + k, 15 - k, m['g_blue'], 4); c.glow(16.4, 14.6, GL['blue'], 1.8, 0.55)
    # голова-шлем с гребнем и антеннами
    c.ellipse(9.4, 4 + b, 2.4, 2.2, m['rust'])
    c.ellipse(9, 4.6 + b, 1.6, 1.4, m['gunmetal'], flat=True, bright=-0.2)
    c.px(8, 4 + b, m['g_green'], 4); c.px(10, 4 + b, m['g_green'], 3)
    c.stroke([(10, 2 + b), (11.6, 0.4 + b)], [0.9, 0.5], m['steel'])
    c.stroke([(11, 2.4 + b), (13.6, 1 + b)], [0.9, 0.5], m['steel'])
    c.px(11, 0 + b, m['g_red'], 4 if f % 2 == 0 else 2); c.px(13, 1 + b, m['g_red'], 2 if f % 2 == 0 else 4)
    c.glow(8.6, 4 + b, GL['green'], 1.3, 0.4)
    # нейростатические волны
    for i, (sx, sy) in enumerate(((1, 3), (16, 4), (2, 14), (15, 18))):
        if (f + i) % 2 == 0: c.spark(sx, sy, (170, 220, 255), 0.8)
        else: c.spark(sx + 1, sy - 1, (120, 190, 255), 0.5)
    return c.render()


@hd('vd_hormagaunt', 20, 17)
def hormagaunt(f):
    # Хормагаунт: поджарый тиранид на пружинистых ногах, пара серповидных когтей занесена вперёд
    b = BRE(f); c = Pix(20, 17, rim=(140, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    up = (0, 1, 2, 1)[f]
    tw = WAVE(f, 1)
    # хвост
    c.stroke([(13, 8 + b), (16, 8.6 + b), (19, 7 + tw)], [2.4, 1.6, 0.6], fl)
    # дальняя нога (бедро назад, голень вперёд)
    c.stroke([(12, 9.6), (14.6, 12), (13, 15.6)], [2.4, 1.8, 1.2], fl, bright=-0.28)
    c.stroke([(13, 15.6), (11.4, 15.6)], 1, cr, bright=-0.2)
    # тело: горизонтальное, панцирь по спине
    c.stroke([(6, 8 + b), (13, 8.4 + b)], [4.4, 4], fl)
    for x in (7.4, 10, 12.6): c.ellipse(x, 6.6 + b, 1.7, 1.2, cr)
    # дальний коготь
    c.stroke([(7, 7 + b), (6.4, 3.6 + b - up * 0.4), (3.4, 1.6 + b - up * 0.4)], [1.4, 1.1, 0.5], cr, bright=-0.25)
    # ближняя нога
    c.stroke([(9, 10), (11.4, 12.6), (9.4, 15.6)], [2.8, 2, 1.3], fl)
    c.stroke([(9.4, 15.6), (7.6, 15.6)], 1.1, cr)
    # голова
    c.ellipse(4.4, 7 + b, 2.6, 1.9, cr)
    c.poly([(0.8, 7.4 + b), (4.4, 7.2 + b), (4.2, 9.4 + b), (1.6, 9.2 + b)], fl, bevel=0.8)
    c.px(1, 8 + b, cr, 4); c.px(3, 9 + b, cr, 4)
    c.px(4, 6 + b, m['g_purple'], 4)
    c.glow(4, 6 + b, GL['purple'], 1.2, 0.4)
    # ближний коготь-серп: от плеча вверх, остриём вниз-вперёд
    c.stroke([(8, 8 + b), (8.4, 4.6 + b - up * 0.5), (5.6, 2 + b - up * 0.5), (2.4, 3.4 + b - up * 0.3)], [1.8, 1.6, 1.2, 0.5], cr)
    c.px(6, 2 + b - (up > 1), cr, 5)
    return c.render()


@hd('vd_zoanthrope', 18, 20)
def zoanthrope(f):
    # Зоантроп: огромная голова-мозг, иссохшее тельце, парит в зелёном поле варпа
    b = (0, 1, 2, 1)[f]; c = Pix(18, 20, rim=(150, 255, 160)); m = M
    fl = m['pflesh']; cr = m['bone']
    # хвост-тельце свисает
    c.stroke([(9, 12 + b), (8.4 + WAVE(f, 1), 15 + b), (9.6, 17.6 + b * 0.5)], [2.6, 1.8, 0.8], fl, bright=-0.1)
    # иссохшие ручки
    c.stroke([(7.4, 12 + b), (5, 14 + b), (4.6, 15.6 + b)], [1.0, 0.8, 0.6], fl, bright=-0.2)
    c.stroke([(10.6, 12 + b), (13, 14 + b), (13.6, 15.6 + b)], [1.0, 0.8, 0.6], fl)
    # костяной воротник
    c.ellipse(9, 11 + b, 3.6, 1.6, cr)
    # голова-мозг
    c.ellipse(9, 6 + b, 5.6, 4.8, m['brain'])
    for (x0, y0, x1, y1) in ((5, 5, 8, 3), (9, 2, 9, 6), (11, 3, 13, 6), (6, 7, 9, 8)):
        c.line([(x0, y0 + b), (x1, y1 + b)], m['brain'], 1)
    # морда снизу
    c.poly([(6.6, 8.6 + b), (11.4, 8.6 + b), (10.4, 11 + b), (7.6, 11 + b)], cr, bevel=0.8)
    c.px(7, 9 + b, m['g_green'], 4); c.px(10, 9 + b, m['g_green'], 4)
    # поле варпа
    pr = 0.35 + 0.15 * (f % 2)
    c.glow(9, 6 + b, GL['green'], 7.4, 0.12 + 0.06 * (f % 2))
    c.glow(8.5, 9 + b, GL['green'], 1.6, 0.5)
    for i, ang in enumerate(range(0, 360, 60)):
        a = math.radians(ang + f * 22)
        c.spark(9 + math.cos(a) * 7.6, 7 + b + math.sin(a) * 6.4, (170, 255, 170), pr + (0.3 if i % 2 else 0))
    return c.render()


@hd('vd_biovore', 21, 17)
def biovore(f):
    # Биовор: приземистый тиранид на четырёх лапах, на спине — спорострел и светящийся споровый мешок
    b = BRE(f); c = Pix(21, 17, rim=(200, 255, 140)); m = M
    fl = m['pflesh']; cr = m['bone']
    pul = (0, 0.4, 0.8, 0.4)[f]
    # дальние лапы
    c.stroke([(7, 10), (5.4, 13), (6.4, 15.6)], [2.2, 1.8, 1.2], fl, bright=-0.28)
    c.stroke([(14, 10), (16, 13), (15, 15.6)], [2.2, 1.8, 1.2], fl, bright=-0.28)
    # тело
    c.ellipse(11, 9.4 + b * 0.5, 6, 3.6, fl)
    # спорострел: толстая труба вверх-влево
    c.stroke([(12, 7 + b), (8.4, 3.4 + b), (6.4, 1.4 + b)], [3.6, 3, 2.6], cr)
    c.ellipse(6.2, 1.4 + b, 1.4, 1.2, m['geneflesh'], flat=True, bright=-0.3)
    # споровый мешок на спине
    c.ellipse(14.4, 6 + b, 3 + pul, 2.6 + pul * 0.6, m['nurgle'])
    c.ellipse(14.4, 6.2 + b, 1.6 + pul * 0.6, 1.4, m['g_green'])
    c.glow(14.4, 6 + b, GL['green'], 3 + pul, 0.45)
    # пластины
    for x in (9, 12, 16): c.ellipse(x, 8.4 + b * 0.5, 1.6, 1.1, cr)
    # голова спереди-слева, низко
    c.ellipse(4, 10 + b, 2.6, 2, cr)
    c.poly([(0.8, 10.4 + b), (4, 10.4 + b), (3.6, 12.4 + b), (1.4, 12.2 + b)], fl, bevel=0.8)
    c.px(1, 11 + b, cr, 4); c.px(3, 9 + b, m['g_purple'], 4)
    c.glow(3, 9 + b, GL['purple'], 1.2, 0.4)
    # ближние лапы
    c.stroke([(8, 11), (7.6, 14), (8.6, 15.6)], [2.8, 2.2, 1.4], fl)
    c.stroke([(14, 11), (14.4, 14), (13.4, 15.6)], [2.8, 2.2, 1.4], fl)
    c.px(8, 15, cr, 4); c.px(13, 15, cr, 4)
    # вылетевшая спора — не в каждом кадре
    if f >= 2:
        c.px(5, 0 - (f - 2), m['g_green'], 4); c.glow(5, -(f - 2), GL['green'], 1.4, 0.5)
    return c.render()

for name, (fn, w, h, n) in HD.items():
    fr = [fn(i) for i in range(n)]
    A.add(name, fr if n > 1 else fr[0])

d = out_dir('void')
n, W, H = A.save(os.path.join(d, 'atlas.png'), os.path.join(d, 'atlas.txt'))
print('atlas', n, W, H)
