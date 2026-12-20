# Арт сезона «Школа магии» (id = magic): монстры, боссы, иконки, карты, следы, святилище.
# Карты, следы, святилище и башни — ASCII-сеткой здесь; монстры, боссы и иконки — tools/art/magic_sprites.py.
# Запуск: uv run --with pillow python tools/art/magic.py  -> assets/seasons/magic/atlas.png|txt
# Просмотр: uv run --with pillow python tools/art/preview.py magic /tmp
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from common import sprite, outline, Atlas, out_dir, OUTLINE
from PIL import Image

P = {
    'o': OUTLINE,
    # пергамент
    'h': (240, 226, 182), 'H': (206, 182, 130), 'j': (156, 126, 86),
    # бордо
    'r': (180, 58, 78), 'R': (124, 36, 54), 'q': (74, 22, 40),
    # бронза / золото
    'y': (252, 224, 116), 'Y': (214, 160, 62), 'z': (146, 98, 40),
    # индиго / фиолет
    'V': (206, 168, 244), 'v': (150, 92, 196), 'i': (92, 56, 138), 'I': (56, 40, 98), 'n': (28, 26, 54),
    # призрачный голубой
    'c': (200, 238, 248), 'C': (150, 214, 230), 'd': (92, 150, 180), 'D': (56, 96, 132),
    # камень / сталь
    's': (180, 186, 208), 'S': (118, 124, 150), 't': (78, 82, 108), 'T': (50, 52, 72),
    # зелень
    'g': (138, 214, 112), 'G': (62, 152, 96), 'e': (34, 96, 62), 'E': (20, 56, 40),
    # кора / дерево
    'b': (156, 106, 64), 'B': (112, 72, 38), 'k': (72, 44, 24),
    # огонь
    'f': (255, 246, 176), 'F': (246, 188, 72), 'm': (218, 108, 42),
    # красный
    'x': (224, 62, 54), 'X': (142, 30, 38),
    # белый / серый
    'w': (252, 252, 246), 'W': (196, 202, 222), 'l': (128, 126, 140),
    # жёлтый
    'u': (255, 234, 84), 'U': (200, 164, 40),
    # волк
    'a': (152, 162, 194), 'A': (104, 112, 148), 'p': (64, 70, 104),
    # тень
    'K': (40, 30, 70), 'L': (70, 58, 112),
    # лепестки
    'M': (232, 104, 164), 'N': (156, 44, 108),
    # призрак (полупрозрачный)
    '1': (210, 242, 250, 225), '2': (150, 214, 230, 205), '3': (92, 150, 180, 195),
    # серый дух
    'Q': (160, 156, 182), 'Z': (112, 106, 136), 'O': (76, 70, 98),
}

# ---------------------------------------------------------------- сетки и анимация
def G(rows):
    if isinstance(rows, str):
        rows = [r for r in rows.strip('\n').split('\n')]
    rows = [r.strip() for r in rows]
    W = max(len(r) for r in rows)
    return [list(r.ljust(W, '.')) for r in rows]

def cp(g): return [list(r) for r in g]

def img(g, pal=None, out=True):
    p = P if pal is None else dict(P, **pal)
    im = sprite([''.join(r) for r in g], p)
    return outline(im) if out else im

def move(g, x0, x1, y0, y1, dx, dy):
    g = cp(g)
    cells = [(x, y, g[y][x]) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)
             if 0 <= y < len(g) and 0 <= x < len(g[y]) and g[y][x] != '.']
    for x, y, _ in cells: g[y][x] = '.'
    for x, y, c in cells:
        X, Y = x + dx, y + dy
        if 0 <= Y < len(g) and 0 <= X < len(g[0]): g[Y][X] = c
    return g

def sway(g, y0, y1, dx):
    g = cp(g)
    for y in range(y0, y1 + 1):
        r = g[y]
        g[y] = (['.'] * dx + r[:len(r) - dx]) if dx > 0 else (r[-dx:] + ['.'] * (-dx))
    return g

def recol(g, a, b, x0=0, x1=999, y0=0, y1=999):
    g = cp(g)
    for y in range(max(0, y0), min(len(g), y1 + 1)):
        for x in range(max(0, x0), min(len(g[y]), x1 + 1)):
            if g[y][x] == a: g[y][x] = b
    return g

def put(g, x, y, s):
    g = cp(g)
    for i, ch in enumerate(s):
        if ch != '_': g[y][x + i] = ch
    return g

def breath(g, mid=None):
    """Вдох: верх (до mid) на 1 px ниже, сверху пустой ряд."""
    g = cp(g); W = len(g[0]); m = len(g) // 2 if mid is None else mid
    del g[m]; g.insert(0, ['.'] * W)
    return g

def pad(g, top=1):
    W = len(g[0]); return [['.'] * W for _ in range(top)] + cp(g)

def frames(*gs, pal=None):
    return [img(g, pal) for g in gs]

AT = Atlas()
def add(name, ims):
    # AT.add режет по bbox — возвращаем 1 px пустоты сверху и по бокам, чтобы карта не срезала край рисунка
    n0 = len(AT.items)
    AT.add(name, ims)
    for k in range(n0, len(AT.items)):
        nm, im = AT.items[k]
        big = Image.new('RGBA', (im.width + 2, im.height + 1), (0, 0, 0, 0))
        big.paste(im, (1, 1))
        AT.items[k] = (nm, big)


# ---------------------------------------------------------------- канон: доп. цвета
P.update({
    'J': (240, 200, 164), 'P': (204, 150, 112), '4': (146, 96, 70),          # кожа
    '?': (214, 202, 160), '/': (162, 150, 108),                              # желтоватая кожа (Снегг)
    '0': (78, 76, 92), '9': (48, 46, 58), '8': (24, 22, 30),                 # чёрная ткань
    '6': (124, 204, 255), '7': (48, 132, 242), '!': (26, 62, 168),          # электрик (пикси)
    '$': (255, 152, 40), '^': (200, 90, 24),                                 # оранжевый
    '*': (255, 178, 208), ':': (214, 112, 164),                              # розовый
    ';': (196, 255, 92), ',': (104, 200, 40),                                # ядовито-зелёный
    '[': (158, 170, 140), ']': (112, 124, 100), '{': (72, 82, 64),           # тролль
    '5': (236, 240, 230), '<': (196, 204, 196),                              # бледная кожа (Волан-де-Морт)
    '>': (120, 250, 140),                                                    # зелёная вспышка
    '-': (190, 190, 200, 150), '=': (150, 156, 176, 120),                    # дымка / иней (полупрозрачно)
})
# ---------------------------------------------------------------- сетки для карт и святилища
def canvas(w, h): return [['.'] * w for _ in range(h)]
def fill(g, x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= y < len(g) and 0 <= x < len(g[0]): g[y][x] = ch
    return g
def stamp(g, x, y, rows):
    if isinstance(rows, str): rows = [r.strip() for r in rows.strip('\n').split('\n')]
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != '.' and 0 <= y + j < len(g) and 0 <= x + i < len(g[0]): g[y + j][x + i] = ch
    return g

# ================================================================ МОНСТРЫ
# Монстры, боссы и иконки предметов — tools/art/magic_sprites.py (объём, свет, контур, анимация: tools/art/pixkit.py)

# ================================================================ КАРТЫ, СЛЕДЫ (канон)
# Кричащая книга из Запретной секции: чёрная книга в цепях, раскрытый рот, дуги крика
add('mg_c_tome', [img(G(r), {'l': (150, 150, 164)}) for r in ("""
w............w
.w..........w.
..999999999...
.9000000000l..
.90l0l0l0l0l..
.9lxxxxxxxxl..
.9xwnwnwnwnxl.
.9xxxxxxxxxx9.
.9xnwnwnwnwx9.
.9lxxxxxxxxl9.
.900l0l0l0l09.
.9000000000l..
..999999999...
.w..........w.
w............w
""", """
..............
w............w
.w.999999999w.
.9000000000l..
.90l0l0l0l0l..
.9lxxxxxxxxl..
.9xwnwnwnwnxl.
.9xxxxxxxxxx9.
.9xxxxxxxxxx9.
.9xnwnwnwnwx9.
.9lxxxxxxxxl9.
.900l0l0l0l09.
.9000000000l..
w.999999999..w
..............
""")])
# Мандрагора: корень-младенец, листья на макушке, разинутый рот, горшок
add('mg_c_root', img(G("""
.....g.g......
..w..gGgG..w..
.w....GG....w.
.w..PPPPPP..w.
w..PJJJJJJP..w
w..PJnJJnJP..w
w..PJJqqJJP..w
.w.PJqxxqJP.w.
.w..PJqqJP..w.
..mmmmmmmmmm..
..mMmmmmmmmF..
...mmmmmmmm...
...mmmmmmmm...
....FmmmmF....
"""), {'m': (186, 98, 52), 'M': (226, 140, 84), 'F': (140, 66, 34)}))
# Движущаяся лестница: каменный пролёт с перилами, стрелка поворота
add('mg_c_lever', img(G("""
.....uuuu.....
...uu....uu...
..u........u..
.uuu.......u..
..u...........
..........bb..
........bBsb..
......bBssSb..
....bBssSStb..
..bBssSSt.b...
bBssSSt...b...
ssSSt.....b...
SSt.......b...
t.............
""")))
add('mg_t_ink', img(G("""
..!.........!.
.....88.......
...88!!88..8..
..8!!77!!8....
.8!!777!!!8...
.8!!!!!!!!!8..
..8!!!!!!!8...
.!.8!!!!!8..!.
....88!88.....
...!..8.......
""")))
# Прыгающая луковица: бурая луковица с ростком, дуги прыжка
add('mg_t_seed', img(G("""
..w....g......
.w....gGg.....
.w.....G......
w.....bbb.....
w....bhbbB....
.w..bhbbbbB...
.w..bbbbbbB...
.....BbbbB....
......kBk.....
.....k.k.k....
..............
...nnnnnnnn...
""")))
add('mg_t_seed_old', img(G("""
....gg..g...
...gGG.gGg..
.....GgG....
......Gg.gg.
......GGgG..
......G.....
....BbbbB...
...BbhbbbB..
...BbbbbbB..
....kBBBk...
..u......u..
.uUu....uUu.
..u......u..
""")))
# Фонарь хинкипанка: разбитый фонарик с голубым огоньком
add('mg_t_cinder', img(G("""
......tt......
.....t..t.....
....tttttt....
..c.t6ww6t....
....lwcw6l.c..
....t6w66t....
....tttttt....
.c...l..lt....
.....6........
..ttll.l..t...
"""), {'w': (230, 250, 255)}))
# Тёмная метка: зелёный череп со змеёй изо рта на тёмном камне
add('mg_t_rune', img(G("""
...ttttttttt..
..tTT>>>>>TTt.
.tT>>>>>>>>>Tt
.tT>8>>>8>>>Tt
.tT>88>>88>>Tt
.tT>>>>>>>>>Tt
.tTT>>8>8>>TTt
.tTTT>>;>>TTTt
.tTTTTT;TTTTTt
.tTT;;;;TTTTTt
.tT;TTTTTT;TTt
.tTT;;;;;;;TTt
..tTTTTTTT;t..
...tttttt;tt..
"""), {'>': (120, 240, 130)}))
# Значок Страха: белое облачко-призрак с глазами
add('mg_s_haunt', img(G("""
....wwwww.....
...wwwwwww....
..wwwwwwwww...
..wwnwwwnww...
..wwnwwwnww...
..wwwwwwwww...
..wwwwnwwww...
..wwwwwwwww...
..wwwwwwwww...
..wwwWwwwWw...
..ww.ww.ww.w..
..w...w...w...
""")))

# ================================================================ СВЯТИЛИЩЕ, КАРТОЧКА СЕЗОНА
# Совятня: каменная башенка, жёрдочки, белая сова, письма
HEDW = {'w': (252, 252, 246), 'W': (206, 212, 226), 'n': (40, 40, 44)}
OWLW = """
.W......W.
.wW....Ww.
.wwwwwwww.
wwwwwwwwww
wuuwwwuuww
wunwwwunww
wwwwYYwwww
wwnwwYwwnw
wwwwnwwwwW
wnwwwwnwwW
wwwwwnwwWW
.WwwwwwwW.
..YY..YY..
"""
def owlery(owl_rows, letter=0):
    g = canvas(32, 34)
    stamp(g, 0, 0, """
...............RR...............
.............RRrrRR.............
...........RRrrrrrrRR...........
.........RRrrrrrrrrrrRR.........
.......RRrrrrrrrrrrrrrrRR.......
.....RRrrrrrrrrrrrrrrrrrrRR.....
...RRRRRRRRRRRRRRRRRRRRRRRRRR...
...tttttttttttttttttttttttttt...
""")
    fill(g, 3, 8, 28, 33, 't'); fill(g, 4, 8, 27, 32, 'S')
    for y in range(9, 33, 3):
        for x in range(4, 28):
            if (x + (y // 3) * 3) % 6 == 0: g[y][x] = 't'
        fill(g, 4, y + 2, 27, y + 2, 's') if False else None
    for y in range(11, 33, 3): fill(g, 4, y, 27, y, 't')
    fill(g, 8, 9, 23, 24, 'n')
    fill(g, 7, 24, 24, 24, 'b'); fill(g, 7, 25, 24, 25, 'B')
    stamp(g, 11, 11, owl_rows)
    # письма на полу
    stamp(g, 6 + letter, 27, ["wwwww", "wWxWw", "wwwww"])
    stamp(g, 20 - letter, 28, ["wwww", "wxWw", "wwww"])
    # маленькие бурые совы на жёрдочке
    stamp(g, 5, 7, [".bb.", "bwwb", "bbbb", ".YY."])
    stamp(g, 24, 7, [".bb.", "bwwb", "bbbb", ".YY."])
    return g
o0 = [r.strip() for r in OWLW.strip().split('\n')]
o_blink = list(o0); o_blink[5] = 'wnnwwwnnww'
o_turn = list(o0); o_turn[4] = 'wwuuwwwuuw'; o_turn[5] = 'wwunwwwunw'
ow = [owlery(o0), owlery(o0), owlery(o_turn, 1), owlery(o_blink, 1)]
add('mg_owlery', [img(g, HEDW) for g in ow])

# Карточка сезона: Букля в полёте с письмом из Хогвартса (красная сургучная печать)
owl_half = G("""
WW............
wwW...........
.wwW.....W....
.wnwW....wW...
..wwnW...wwwww
..wwwnW.wwwwww
...wwwwwwuuuww
....wwnwwunwww
.....wwwwwwwww
......wwnwwwYY
........wwwwwY
.........wwwnw
..........Wwww
...........www
""")
of = [r + list(reversed(r)) for r in owl_half]
card = canvas(32, 32)
stamp(card, 20, 0, """
...yyyy...
.yyyyyyY..
yyyyyyYYY.
yyyyzyyYYY
yyyyyyyzYY
yyzyyyyYYY
.yyyyyYYY.
..yYYYYY..
""")
for (x, y) in ((2, 3), (6, 24), (28, 20), (13, 1), (29, 28), (1, 15)):
    card[y][x] = 'y'
stamp(card, 2, 7, [''.join(r) for r in of])
stamp(card, 10, 22, """
hhhhhhhhhhhh
hjhhhhhhhhjH
hhjhhhhhhjhH
hhhjhxxhjhhH
hhhhxXXxhhhH
hhhhhxxhhhhH
HHHHHHHHHHHH
""")
add('mg_owl', img(card, HEDW))

# Картинки башен
lib = G("""
..........f.........
.........fFf........
..........m.........
..........h.........
.kkkkkkkkkHkkkkkkkk.
kbbbbbbbbbbbbbbbbbbk
kbRiGRhiGbRRiGhRibBk
kbRiGRhiGbRRiGhRibBk
kbRiGRhiGbRRiGhRibBk
kkkkkkkkkkkkkkkkkkkk
kbiGhRRiGbGRhiRiGbBk
kbiGhRRiGbGRhiRiGbBk
kbiGhRRiGbGRhiRiGbBk
kkkkkkkkkkkkkkkkkkkk
kbGRhiiRbbhRiGRhRbBk
kbGRhiiRb.hRiGRhRbBk
kbGRhiiRb..RiGRhRbBk
kkkkkkkkkkkkkkkkkkkk
kbbbbbbbbbbbbbbbbbBk
.kkkkkkkkkkkkkkkkkk.
""")
add('mg_tw_library', img(lib))
gh = G("""
.......cccc...........
......cCCCCc..........
......cCCCCc..........
.......cccc...........
.........lll..........
.......lldldll........
.....lldddldddll......
....ldddddlddddddl....
...ldddgddldddgdddl...
...lddgGgdldgGGgddl...
..llllllllllllllllll..
..ldddGddldddGddddl...
..lddgGgdlddgGgdddl...
..ldGgGGgldgGeGgddl...
..lGGeGGGlGGeGGGgdl...
..llllllllllllllllll..
..kBBBBBBBBBBBBBBBBk..
""")
add('mg_tw_greenhouse', img(gh, {'d': (120, 170, 200), 'l': (150, 170, 160)}))
halls = G("""
.......v.......
......vVv......
.....vVVvi.....
....vVVvvii....
...vVVvvviiI...
..IIIIIIIIIII..
...sSSSSSSSt...
...sSFSSSFSt...
...sSFSSSFSt...
...sSSSSSSSt...
...ssSSSSSSt...
...sSSSFSSSt...
..ssSSSFSSStt..
..sSSSSSSSSSt..
..sSFSSSSSFSt..
..sSFSSSSSFSt..
.ssSSSSSSSSStt.
.sSSSSkkkSSSSt.
.sSSSSkkkSSSSt.
.ttttttttttttt.
""")
add('mg_tw_halls', img(halls))


# ---------------------------------------------------------------- монстры, боссы, иконки (tools/art/magic_sprites.py)
# кадры фиксированного размера (SIZES/ISIZES), без обрезки — масштаб на карте не меняется
import magic_sprites
for _name, _fn in magic_sprites.BUILD.items():
    _ims = _fn()
    if len(_ims) == 1: AT.items.append((_name, _ims[0]))
    else:
        for _k, _im in enumerate(_ims): AT.items.append(('%s_anim_f%d' % (_name, _k), _im))

if __name__ == '__main__':
    d = out_dir('magic')
    n, W, H = AT.save(os.path.join(d, 'atlas.png'), os.path.join(d, 'atlas.txt'))
    print('atlas', n, W, H)
