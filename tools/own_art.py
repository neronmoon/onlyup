# Свой пиксель-арт в стиле 0x72 (тёмная обводка, палитра пака, 16 px): новогодние монстры и карты.
# Запуск: python3 tools/own_art.py assets/own  — пишет <имя>_<кадр>.png; кадры 2–3 — «вдох» (верх на 1 px ниже).
# Ёлка (ak_tree_0.png) нарисована отдельно и лежит готовым файлом.

import sys, json
from PIL import Image
P={'o':(34,34,34),'k':(62,60,74),'K':(44,42,54),'w':(253,247,237),'s':(200,212,232),'S':(138,155,190),
'O':(238,140,50),'r':(218,78,56),'R':(150,36,60),'g':(151,218,63),'m':(90,165,70),'G':(48,110,62),
'b':(86,152,204),'B':(60,80,170),'c':(170,226,244),'C':(96,156,214),'D':(54,92,170),'y':(255,214,72),'Y':(196,140,40),
'n':(196,124,70),'N':(132,78,46),'t':(240,200,160),'T':(200,150,110),'p':(236,130,200),'P':(170,60,140),'q':(255,196,232),
'x':(122,78,44),'X':(212,170,86),'u':(120,60,150),'U':(80,40,110),'l':(106,190,84),'L':(36,82,52),'h':(232,216,170)}
S={}
S['ny_snowball']="""
................
................
......wwww......
.....wwwwss.....
.....wowoss.....
.....wwOOOs.....
......wwss......
.....rrrrRR.....
....wwwwrRss....
x..wwwwwwwsss..x
.x.wwwwkwwsss.x.
..xwwwwwwwsssx..
...wwwwkwwsss...
...swwwwwwssS...
....sSssssSS....
................
"""
S['ny_snowkid']="""
................
.....kkkkk......
.....kkkkK......
.....RRRRR...X..
....kkkkkkK.XXX.
.....wwwws..XXX.
.....owwos..XXX.
.....wOOOs...x..
......wss....x..
....rrrrrRR..x..
...wwwwrRwss.x..
..wwwwwwwwwssx..
.xwwwwkwwwwsxx..
x.wwwwwwwwwss...
..wwwwkwwwwss...
..swwwwwwwssS...
...SsssssssS....
................
"""
S['ny_elf']="""
.........ww.....
........rr......
.......rrrr.....
......rrrrR.....
.....rrrrRR.....
....wwwwwwww....
...ttttttttt....
..tttottottt....
...ttttttttT....
....ttTTttT...c.
....GGGGGGG..ccC
...tGGyyGGGtxcCC
....GGGGGGG..x..
....LLLLLLL..x..
....LL...LL..x..
....kk...kk.....
................
"""
S['ny_present']="""
................
......y..y......
.....yYy.yYy....
......yYyYy.....
.rrrrrrryyrrrrr.
.RRRRRRRYYRRRRR.
.owowowowowowow.
.oooooooooooooo.
.wowowowowowowo.
.rrrrrrryyrrrrr.
.rryorrryyrroyr.
.rrrrrrryyrrrrR.
.yyyyyyyyyyyyyY.
.rrrrrrryyrrrrR.
.RRRRRRRYYRRRRR.
................
"""
S['ny_popsicle']="""
................
.......c........
......cCD.......
......CCD.......
.....cCCDD......
....cCCCCDD.....
...CCCCCCCCDD...
.....tttttt.....
.....tottot..c..
.....wwwwww.cCc.
....DwwwwwwD.c..
...CCCwwwwCCtx..
...CcCCwwCCC.x..
...CcCCCCCCC.x..
...CcCCCCCCD.x..
....DDDDDDD..x..
................
"""
S['ny_ginger']="""
................
......nnnn......
.....nnnnnN.....
.....nonnoN.....
.....nnnnnN.....
.....nwwwwN.....
......nnnN......
..nnnnnnnnnnNN..
.nwnnnnrnnnnnwN.
.nnnnnnnnnnnnNN.
......nnwnN.....
.....nnnrnnN....
.....nnnnnnN....
....nnn..nnN....
....nwn..nwN....
....nnN..nnN....
................
"""
S['ny_slime']="""
................
.........rr.....
.......rrrRw....
......rrrRR.ww..
.....rrrrRR.....
....wwwwwwwww...
...lllllllllll..
..llwlllllllllL.
..llollllolllLL.
..lllllllllllLL.
..llllooollllLL.
..llllllllllLLL.
...lLLLLLLLLLL..
................
"""
S['ny_krampling']="""
................
.h..........h...
.hh........hh...
..hhkkkkkkhh....
...kkkkkkkkK....
...kyrkkkyrK....
...kkkkkkkkK....
....kTTTTTK.....
....kTooTTK.....
.....KrrK.......
...kkkrrkkkK....
..kkkkrkkkkkK...
..h.kkkkkkK.h...
....KkkkkkK.....
....kk...kK.....
....hh...hh.....
................
"""
S['ak_gift']="""
................
......y..y......
.....yYy.yYy....
......yYyYy.....
..rrrrryyrrrrr..
..RRRRRYYRRRRR..
..rrrrryyrrrrr..
..rrrrryyrrrrR..
..yyyyyyyyyyyY..
..rrrrryyrrrrR..
..rrrrryyrrrrR..
..RRRRRYYRRRRR..
................
"""
def grid(txt):
  rows=[r for r in txt.strip('\n').split('\n')]
  W=max(len(r) for r in rows); rows=[r.ljust(W,'.') for r in rows]
  return rows
def render(rows, dy=0, squash=False):
  H=len(rows); W=len(rows[0])
  g=[[None]*W for _ in range(H)]
  src=rows
  if squash:  # 1px down shift of upper half: idle bob
    mid=H//2
    src=['.'*W]+rows[:mid]+rows[mid+1:]
  for y,r in enumerate(src):
    for x,ch in enumerate(r):
      if ch!='.': g[y][x]=ch
  m=[[g[y][x] is not None for x in range(W)] for y in range(H)]
  for y in range(H):
    for x in range(W):
      if not m[y][x]:
        for dx,dy2 in ((1,0),(-1,0),(0,1),(0,-1)):
          X,Y=x+dx,y+dy2
          if 0<=X<W and 0<=Y<H and m[Y][X] and g[Y][X]!='o': g[y][x]='o'; break
  im=Image.new('RGBA',(W,H),(0,0,0,0))
  for y in range(H):
    for x in range(W):
      if g[y][x]: im.putpixel((x,y),P[g[y][x]]+(255,))
  return im

# --- анимация как у 0x72: сжатие/вытягивание тела + вторичное движение (шапки, руки, челюсть, моргание) ---
def G(rows): return [list(r) for r in rows]
def T(g): return [''.join(r) for r in g]
def sway(g, y0, y1, dx):
  for y in range(y0, y1 + 1):
    r = g[y]
    g[y] = (['.'] * dx + r[:len(r) - dx]) if dx > 0 else (r[-dx:] + ['.'] * (-dx))
  return g
def move(g, x0, x1, y0, y1, dx, dy):
  cells = [(x, y, g[y][x]) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if g[y][x] != '.']
  for x, y, _ in cells: g[y][x] = '.'
  for x, y, c in cells:
    X, Y = x + dx, y + dy
    if 0 <= X < len(g[0]) and 0 <= Y < len(g): g[Y][X] = c
  return g
def recol(g, y0, y1, a, b, x0=0, x1=99):
  for y in range(y0, y1 + 1):
    for x in range(max(0, x0), min(len(g[y]), x1 + 1)):
      if g[y][x] == a: g[y][x] = b
  return g
def blink(g, y, c): return g  # моргание убрано: 1 кадр из 4 без глаз выглядел как пропавшие глаза
def squash(g, mid, n=1):
  W = len(g[0])
  for _ in range(n): del g[mid]; g.insert(0, ['.'] * W)
  return g
def stretch(g, mid, n=1):
  W = len(g[0])
  for _ in range(n):
    g.insert(mid, list(g[mid]))
    if all(c == '.' for c in g[0]): del g[0]
  return g
A = {}
def hop(g, n=1):
  for _ in range(n): g.append(['.'] * len(g[0]))
  return g
def mimic_open(g):  # пасть шире: лишний тёмный ряд
  g.insert(7, list(g[7])); del g[0]; return g
def mimic_shut(g):
  del g[7]; g.insert(0, ['.'] * len(g[0])); return g
def widen(g, col):
  for r in g: r.insert(col, r[col])
  return g
def F(*ops):
  def f(g):
    for op in ops: g = op(g)
    return g
  return f
# Анимация покоя по скиллам pixel-motion (quiet-acting, timing, secondary):
# мало рисунков, но держатся они НЕРАВНОЕ время; сначала тело (вдох/присед), руки догоняют через шаг,
# шапки/банты/языки отстают ещё на рисунок и чуть перехлёстывают; один жест на цикл, длинный покой в начале и в конце.
# Игра крутит кадры ровно (7 к/с, 143 мс), поэтому длина удержания = сколько раз рисунок повторён.
def seq(draws, holds):
  out = []
  for i, h in holds: out += [draws[i]] * h
  return out
ARM_L = lambda dy: (lambda g: move(g, 0, 2, 8, 10, 0, dy))
ARM_R = lambda dy: (lambda g: move(g, 13, 15, 8, 10, 0, dy))
UP = lambda n=1: (lambda g: hop(g, n))
SQ = lambda row, n=1: (lambda g: [squash(g, row) for _ in range(n)][-1])
# больше движения: подготовка -> прыжок/крупная поза -> приземление с приседом (вес) -> догоняющие части; два жеста за цикл
A['ny_snowball'] = seq([
  F(),
  F(ARM_L(1), ARM_R(1), SQ(13, 2)),                           # 1 присел, руки вниз
  F(ARM_L(-2), ARM_R(-2), lambda g: stretch(g, 13), UP(2)),   # 2 прыжок, руки вверх
  F(ARM_L(-1), ARM_R(-1), UP(1)),                             # 3 вершина: руки отстают
  F(ARM_L(1), ARM_R(1), SQ(13, 2)),                           # 4 приземлился: присед
  F(ARM_L(-1), ARM_R(1)),                                     # 5 качнулся одной рукой
  F(ARM_L(1), ARM_R(-1)),                                     # 6 другой
], [(0,2),(1,1),(2,1),(3,1),(4,1),(0,1),(5,2),(6,2),(0,1)])
BROOM = lambda dx, dy: (lambda g: move(g, 11, 15, 3, 13, dx, dy))
HAT_K = lambda dx: (lambda g: sway(g, 1, 4, dx))
A['ny_snowkid'] = seq([
  F(),
  F(BROOM(0, 1), SQ(13, 2)),
  F(BROOM(0, -3), lambda g: stretch(g, 13), UP(1)),           # метла вверх, подскок
  F(BROOM(0, 2), HAT_K(-1), SQ(13, 1)),                       # метла бьёт об пол, цилиндр отстал
  F(BROOM(0, 1), HAT_K(1)),                                   # перехлёст
  F(BROOM(1, 0), HAT_K(1)),                                   # метлу качнуло
  F(BROOM(-1, 0), HAT_K(-1)),
], [(0,2),(1,1),(2,2),(3,1),(4,1),(0,1),(5,2),(6,2),(0,1)])
AXE = lambda dy: (lambda g: move(g, 12, 15, 9, 14, 0, dy))
HAT_E = lambda dx: (lambda g: sway(g, 0, 3, dx))
A['ny_elf'] = seq([
  F(),
  F(AXE(-1), SQ(10, 1)),
  F(AXE(-4), SQ(10, 2), HAT_E(-1)),                           # замах, держим
  F(AXE(2), lambda g: stretch(g, 12), UP(1)),                 # удар в прыжке
  F(AXE(2), HAT_E(1), SQ(10, 1)),                             # приземлился, колпак догнал
  F(HAT_E(-1)),                                               # перехлёст
], [(0,2),(1,1),(2,2),(3,1),(4,2),(5,1),(0,1),(1,1),(0,1)])
BOW = lambda dx: (lambda g: sway(g, 1, 3, dx))
A['ny_present'] = seq([
  F(),
  F(mimic_shut, SQ(11, 1)),
  F(mimic_open, mimic_open, UP(2)),                           # прыжок с открытой пастью
  F(mimic_open, mimic_open, BOW(1), UP(1)),
  F(mimic_shut, BOW(-1), SQ(11, 1)),                          # захлопнулся при приземлении
  F(mimic_open, BOW(1)),                                      # клацнул ещё раз
], [(0,2),(1,1),(2,1),(3,1),(4,2),(0,1),(5,1),(1,1),(0,1)])
STAFF = lambda dy: (lambda g: move(g, 11, 15, 7, 15, 0, dy))
GLOW = lambda g: recol(recol(g, 0, 16, 'c', 'w', 11, 15), 0, 16, 'C', 'c', 11, 15)
HAT_P = lambda dx: (lambda g: sway(g, 1, 4, dx))
A['ny_popsicle'] = seq([
  F(),
  F(STAFF(1), SQ(12, 1)),
  F(STAFF(-3), GLOW, lambda g: stretch(g, 12), UP(1)),        # посох вверх, вспышка
  F(STAFF(-2), GLOW, HAT_P(-1), UP(1)),                       # колпак отстал
  F(STAFF(1), HAT_P(1), SQ(12, 1)),                           # опустился
  F(HAT_P(-1)),
  F(STAFF(-1), GLOW),                                         # искра ещё раз
], [(0,2),(1,1),(2,1),(3,2),(4,1),(5,1),(0,1),(6,1),(0,2)])
GA = lambda side, dy: (lambda g: move(g, 0, 3, 7, 9, 0, dy) if side == 'l' else move(g, 12, 15, 7, 9, 0, dy))
A['ny_ginger'] = seq([
  F(),
  F(GA('l', 1), GA('r', 1), SQ(11, 2)),
  F(GA('l', -2), GA('r', -2), lambda g: stretch(g, 11), UP(2)), # прыжок, руки вверх
  F(GA('l', -1), GA('r', -1), UP(1)),
  F(GA('l', 1), GA('r', 1), SQ(11, 1)),                       # приземление
  F(GA('l', -2)),                                             # машет левой
  F(GA('r', -2)),                                             # правой
], [(0,2),(1,1),(2,1),(3,1),(4,1),(5,2),(6,2),(0,1)])
HAT_S = lambda dx: (lambda g: sway(g, 1, 4, dx))
A['ny_slime'] = seq([
  F(),
  F(lambda g: widen(squash(g, 11), 7)),
  F(lambda g: widen(widen(squash(squash(g, 11), 10), 7), 7)),
  F(HAT_S(-1), lambda g: stretch(stretch(g, 9), 9), UP(2)),   # прыжок, колпак отстал
  F(HAT_S(1), lambda g: stretch(g, 9), UP(1)),
  F(HAT_S(1), lambda g: widen(widen(squash(squash(g, 11), 10), 7), 7)),  # шлёп
  F(HAT_S(-1), lambda g: widen(squash(g, 11), 7)),
], [(0,2),(1,1),(2,1),(3,1),(4,1),(5,1),(6,1),(0,2)])
CLAW = lambda dy: (lambda g: move(g, 1, 3, 10, 12, 0, dy) and move(g, 10, 12, 10, 12, 0, dy))
TONGUE = lambda dx: (lambda g: move(g, 5, 8, 9, 11, dx, 0))
EYES = lambda g: recol(g, 5, 5, 'y', 'r')
A['ny_krampling'] = seq([
  F(),
  F(CLAW(1), SQ(12, 2)),
  F(CLAW(-3), EYES, lambda g: stretch(g, 12), UP(2)),         # прыжок, когти вверх
  F(CLAW(-2), EYES, TONGUE(1), UP(1)),
  F(CLAW(1), TONGUE(-1), SQ(12, 1)),                          # приземление
  F(TONGUE(1)),
  F(CLAW(-1), TONGUE(-1)),
], [(0,2),(1,1),(2,1),(3,1),(4,1),(5,1),(6,1),(0,2)])

# ===== Скелетная анимация: каждый монстр собран из частей (голова, шапка, руки, оружие...), у частей есть
# нарисованные варианты (шапка прямо / наклонена, рука вверх / вниз) — никаких сдвигов строк, отсюда нет «рваных» шапок.
# У каждого монстра свой характер движения; удержания кадров неравные (pixel-motion: timing, secondary).
def part(txt): return [r for r in txt.strip('\n').split('\n')]
def compose(W, H, parts):
  c = [['.'] * W for _ in range(H)]
  for g, x, y in parts:
    for j, r in enumerate(g):
      for i, ch in enumerate(r):
        if ch != '.' and 0 <= x + i < W and 0 <= y + j < H: c[y + j][x + i] = ch
  return [''.join(r) for r in c]
def holds(frames, hs):
  out = []
  for i, h in hs: out += [frames[i]] * h
  return out
RIG = {}

# --- Снеговичок: «неваляшка» — тело качается, голова отстаёт и перекатывается, ветки болтаются, потом подскок ---
SB_HEAD = part("""
.wwww.
wwwwss
wowoss
wwOOOs
.wwss.
""")
SB_BODY = part("""
...rrrrRR...
..wwwwrRsss.
.wwwwwwwwsss
.wwwwkwwwsss
.wwwwwwwwsss
.wwwwkwwwsss
..swwwwwwsS.
...sSsssSS..
""")
SB_L = {'up': part("x..\n.x.\n..x\n...\n..."), 'mid': part("...\n...\nxxx\n...\n..."), 'down': part("...\n...\n..x\n.x.\nx..")}
SB_R = {'up': part("..x\n.x.\nx..\n...\n..."), 'mid': part("...\n...\nxxx\n...\n..."), 'down': part("...\n...\nx..\n.x.\n..x")}
def sb(bx=0, by=0, hx=0, hy=0, l='mid', r='mid'):
  X, Y = 4 + bx, 9 + by
  return compose(20, 18, [(SB_BODY, X, Y), (SB_HEAD, X + 3 + hx, Y - 5 + hy), (SB_L[l], X - 3, Y), (SB_R[r], X + 12, Y)])
f = [sb(),                                   # 0 покой
     sb(bx=-1, l='down', r='up'),            # 1 качнулся влево, голова ещё на месте
     sb(bx=-1, hx=-1, l='down', r='up'),     # 2 голова догнала
     sb(bx=1, hx=-1, l='up', r='down'),      # 3 тело уже вправо, голова отстаёт
     sb(bx=1, hx=1, l='up', r='down'),       # 4 голова перекатилась
     sb(hy=1, l='down', r='down'),           # 5 голова вжалась: подготовка
     sb(by=-2, hy=1, l='up', r='up'),        # 6 подскок, голова вжата (отстаёт)
     sb(by=-3, hy=0, l='mid', r='mid'),      # 7 вершина, голова догнала
     sb(hy=1, l='mid', r='mid')]             # 8 приземлился, голова осела
RIG['ny_snowball'] = holds(f, [(0,2),(1,1),(2,2),(3,1),(4,2),(0,1),(5,1),(6,1),(7,1),(8,1),(0,1)])

# --- Снеговик с метлой: метёт пол — метла шуршит влево-вправо, тело наклоняется за ней, цилиндр клонится в обратную сторону ---
SK_HEAD = part("""
.wwwws
wowwos
wwOOOs
.wwss.
""")
SK_HAT = {'up': part(".kkk.\n.kkK.\n.RRR.\nkkkkK"), 'l': part("kkk..\nkkK..\n.RRR.\nkkkkK"), 'r': part("..kkk\n..kkK\n.RRR.\nkkkkK")}
SK_BODY = part("""
..rrrrrRR...
.wwwwrRwss..
wwwwwwwwwss.
wwwwkwwwwss.
wwwwwwwwwss.
wwwwkwwwwss.
swwwwwwwssS.
.SsssssssS..
""")
SK_BROOM = {
 'up':   part(".X.\nXXX\nXXX\nXXX\n.x.\n.x.\n.x.\n.x.\n.x."),
 'swL':  part("x...\n.x..\n.x..\n..x.\n..x.\n..x.\nXXXX\nXXXX\n.XX."),
 'swR':  part("x.....\n.x....\n..x...\n...x..\n....x.\n....x.\n...XXX\n..XXXX\n..XXX."),
}
SK_ARM = part("x.\n.x")
def sk(bx=0, by=0, hat='up', hx=0, broom='swL', brx=0, bry=0):
  X, Y = 3 + bx, 9 + by
  parts = [(SK_BODY, X, Y), (SK_HEAD, X + 3, Y - 4), (SK_HAT[hat], X + 3 + hx, Y - 8)]
  bp = {'up': (X + 11, Y - 5), 'swL': (X + 11, Y - 1), 'swR': (X + 11, Y - 1)}[broom]
  parts += [(SK_BROOM[broom], bp[0] + brx, bp[1] + bry), (SK_ARM, X + 10, Y + 3)]
  return compose(22, 19, parts)
f = [sk(broom='swL'),                        # 0
     sk(bx=1, broom='swR', hat='l'),         # 1 метла вправо, цилиндр отстаёт влево
     sk(bx=1, broom='swR', hat='up'),        # 2
     sk(bx=0, broom='swL', hat='r'),         # 3 обратно, цилиндр клонится вправо
     sk(bx=-1, broom='swL', hat='up'),       # 4
     sk(by=1, broom='up', bry=1, hat='up'),  # 5 присел, метлу вверх
     sk(by=-1, broom='up', bry=-2, hat='l'), # 6 метла вверх, привстал
     sk(by=1, broom='swL', bry=1, hat='r'),  # 7 удар метлой об пол
     sk(broom='swL', hat='up')]              # 8
RIG['ny_snowkid'] = holds(f, [(0,2),(1,1),(2,1),(3,1),(4,1),(1,1),(2,1),(3,1),(0,1),(5,2),(6,1),(7,2),(8,1)])

# --- Эльф-берсерк: топчется в боевой стойке, замах над головой, рубит с выпадом, колпак хлещет ---
EL_HEAD = part("""
wwwwwwww.
tttttttt.
tottottt.
tttttttT.
.ttTTttT.
""")
EL_HAT = {'up': part("....ww\n...rr.\n..rrrr\n.rrrrR\nrrrrRR"),
          'back': part("ww....\n.rr...\n.rrrr.\nrrrrR.\nrrrrRR"),
          'down': part("......\n......\n.rrrr.\nrrrrRr\nrrrrRRw")}
EL_BODY = part(".GGGGGGG.\ntGGyyGGGt\n.GGGGGGG.\n.LLLLLLL.")
EL_LEGS = {'st': part(".LL...LL.\n.kk...kk."), 'wide': part("LL.....LL\nkk.....kk"), 'tuck': part("..LL.LL..\n..kk.kk..")}
EL_AXE = {'hold': part(".c.\nccC\ncCC\n.x.\n.x.\n.x."),
          'over': part("..c.\n.ccC\nccCC\n.xx.\nx...\n...."),
          'chop': part("......\n......\nxxxxc.\n...ccC\n...cCC\n......")}
def el(bx=0, by=0, hat='up', legs='st', axe='hold', hy=0):
  X, Y = 3 + bx, 9 + by
  ap = {'hold': (X + 9, Y - 1), 'over': (X + 7, Y - 8), 'chop': (X + 8, Y)}[axe]
  ly = Y + 4 + (1 if legs == 'tuck' else 0)
  hand = {'hold': (X + 9, Y + 3), 'over': (X + 7, Y - 3), 'chop': (X + 8, Y + 2)}[axe]
  parts = [(EL_LEGS[legs], X, ly - (1 if legs == 'tuck' else 0)), (EL_BODY, X, Y), (EL_HEAD, X, Y - 5 + hy), (EL_HAT[hat], X + 1, Y - 10 + hy), (EL_AXE[axe], ap[0], ap[1]), (part('t'), hand[0], hand[1])]
  return compose(22, 17, parts)
f = [el(),                                          # 0 стойка
     el(bx=-1, by=1, legs='wide', hat='up'),        # 1 переступил, присел
     el(bx=0, by=0, hat='back'),                    # 2 колпак отстал
     el(bx=1, by=1, legs='wide', hat='up'),         # 3
     el(by=1, legs='wide', axe='over', hat='down'), # 4 замах над головой, держим
     el(bx=2, by=-1, legs='tuck', axe='over', hat='back'),  # 5 прыжок вперёд
     el(bx=3, by=1, legs='wide', axe='chop', hat='back'),   # 6 удар с выпадом
     el(bx=3, by=1, legs='wide', axe='chop', hat='down'),   # 7 колпак хлестнул вниз
     el(bx=1, legs='st', hat='up')]                 # 8 вернулся
RIG['ny_elf'] = holds(f, [(0,1),(1,1),(2,1),(3,1),(2,1),(4,2),(5,1),(6,1),(7,2),(8,1)])

# --- Подарок-мимик: дребезжит, крышка подпрыгивает, потом распахивается — зубы и язык, и захлопывается ---
PR_BOW = {'a': part(".y..y.\nyYy.yYy\n.yYyYy."), 'b': part("y....y\nyYy.yYy\n.yYyYy.")}
PR_LID = part("rrrrrrryyrrrrr\nRRRRRRRYYRRRRR")
PR_TOP_TEETH = part("owowowowowowow")
PR_MOUTH = {'shut': part("oooooooooooooo"),
            'open': part("oooooooooooooo\noooooooooooooo\noooooooooooooo"),
            'tongue': part("oooooooooooooo\noooooppoooooooo\nooooopppoooooo"),
            'tongue2': part("oooooooooooooo\nooooooooppoooo\noooooooppppooo")}
PR_BOT_TEETH = part("wowowowowowowo")
PR_BOX = part("rrrrrrryyrrrrr\nrryorrryyrroyr\nrrrrrrryyrrrrR\nyyyyyyyyyyyyyY\nrrrrrrryyrrrrR\nRRRRRRRYYRRRRR")
def pr(bx=0, by=0, lid=0, mouth='shut', bow='a', lx=0):
  X, Y = 2 + bx, 12 + by
  m = PR_MOUTH[mouth]
  parts = [(PR_BOX, X, Y), (PR_BOT_TEETH, X, Y - 1)]
  top = Y - 1 - len(m)
  parts += [(m, X, top), (PR_TOP_TEETH, X + lx, top - 1 - lid), (PR_LID, X + lx, top - 3 - lid), (PR_BOW[bow], X + 4 + lx, top - 6 - lid)]
  return compose(18, 20, parts)
f = [pr(),                                    # 0
     pr(bx=-1, lid=1, bow='b'),               # 1 дребезг
     pr(bx=1, bow='a'),                       # 2
     pr(bx=-1, lid=1, bow='b'),               # 3
     pr(),                                    # 4
     pr(by=1),                                # 5 сжался
     pr(by=-2, lid=3, mouth='open', bow='b', lx=-1),   # 6 распахнулся в прыжке
     pr(lid=3, mouth='tongue', bow='a', lx=-1),        # 7 язык
     pr(lid=3, mouth='tongue2', bow='b', lx=-1),       # 8 язык в другую сторону
     pr(by=1, mouth='shut', bow='b')]                  # 9 ХЛОП
RIG['ny_present'] = holds(f, [(0,2),(1,1),(2,1),(3,1),(4,2),(5,1),(6,1),(7,1),(8,1),(7,1),(9,1),(0,1)])

# --- Ледяной чародей: парит, край мантии развевается, вокруг кристалла кружат искры, колпак опаздывает за подъёмом ---
WZ_HAT = {'up': part("...c....\n..cCD...\n..CCD...\n.cCCDD..\ncCCCCDD.\nCCCCCCCDD"),
          'lag': part(".....c..\n....cCD.\n..cCCD..\n.cCCDD..\ncCCCCDD.\nCCCCCCCDD"),
          'flop': part("c.......\n.cCD....\n..CCD...\n.cCCDD..\ncCCCCDD.\nCCCCCCCDD")}
WZ_FACE = part(".tttttt.\n.tottot.\n.wwwwww.\nDwwwwwwD")
WZ_ROBE = part("CCCwwwwCCt\nCcCCwwCCC.\nCcCCCCCCC.\nCcCCCCCCD.")
WZ_HEM = {'a': part(".DDDDDDD.."), 'b': part("DDDDDDD..."), 'c': part("..DDDDDDD.")}
WZ_STAFF = part(".c.\ncCc\n.c.\n.x.\n.x.\n.x.\n.x.\n.x.")
WZ_SPARK = {0: [(0, 0)], 1: [(-1, -1), (3, 1)], 2: [(3, -2), (-1, 2)], 3: [(1, -3)]}
def wz(fy=0, hat='up', hem='a', sp=0, glow=False):
  X, Y = 3, 10 + fy
  parts = [(WZ_ROBE, X, Y), (WZ_HEM[hem], X + 1, Y + 4), (WZ_FACE, X + 1, Y - 4), (WZ_HAT[hat], X, Y - 10), (WZ_STAFF, X + 10, Y - 3)]
  if glow: parts.append((part("w"), X + 11, Y - 2))
  for dx, dy in WZ_SPARK[sp]:
    if sp: parts.append((part("w"), X + 11 + dx, Y - 3 + dy))
  return compose(20, 22, parts)
f = [wz(fy=0, hem='a'),                      # 0 низ
     wz(fy=-1, hat='lag', hem='b', sp=1),     # 1 поднимается, колпак опаздывает
     wz(fy=-2, hat='lag', hem='c', sp=2),     # 2
     wz(fy=-3, hat='up', hem='b', sp=3, glow=True),  # 3 вершина, кристалл вспыхнул
     wz(fy=-3, hat='up', hem='a', sp=1, glow=True),  # 4
     wz(fy=-2, hat='flop', hem='c', sp=2),    # 5 опускается, колпак подлетает
     wz(fy=-1, hat='flop', hem='b', sp=3),    # 6
     wz(fy=0, hat='up', hem='a', sp=0)]       # 7
RIG['ny_popsicle'] = holds(f, [(0,2),(1,1),(2,1),(3,2),(4,1),(5,1),(6,1),(7,1)])

# --- Пряничный человечек: пляшет вприсядку — бег на месте, руки навстречу ногам, потом «та-да» с руками вверх ---
GB_HEAD = part(".nnnn.\nnnnnnN\nnonnoN\nnnnnnN\nnwwwwN\n.nnnN.")
GB_BODY = part("nnnnnnN\nnnnrnnN\nnnnwnnN\nnnnrnnN")
GB_ARM_L = {'up': part("nN..\n.nN.\n..nn"), 'mid': part("....\nnnnn\n...."), 'down': part("....\n..nn\nnN..")}
GB_ARM_R = {'up': part("..nN\n.nN.\nnn.."), 'mid': part("....\nnnnN\n...."), 'down': part("....\nnn..\n..nN")}
GB_LEGS = {'pass': part(".nn.nn.\n.nN.nN.\n.ww.ww."), 'L': part("nn...nn\nwN...nN\n.....ww"), 'R': part("nn...nn\nnN...wN\nww....."),
           'jump': part("nn...nN\nww...ww\n.......")}
def gb(by=0, legs='pass', al='mid', ar='mid', hy=0):
  X, Y = 5, 11 + by
  return compose(17, 19, [(GB_LEGS[legs], X, Y + 4), (GB_BODY, X, Y), (GB_HEAD, X, Y - 6 + hy), (GB_ARM_L[al], X - 4, Y - 1), (GB_ARM_R[ar], X + 7, Y - 1)])
f = [gb(),                                     # 0
     gb(by=-1, legs='L', al='up', ar='down'),  # 1 шаг левой, правая рука вверх
     gb(legs='pass', hy=1),                    # 2 голова качнулась
     gb(by=-1, legs='R', al='down', ar='up'),  # 3 шаг правой
     gb(legs='pass', hy=1),                    # 4
     gb(by=1, legs='pass', al='down', ar='down', hy=1),  # 5 присел
     gb(by=-3, legs='jump', al='up', ar='up', hy=-1),    # 6 прыжок «та-да»
     gb(by=-3, legs='jump', al='up', ar='up'),           # 7
     gb(by=1, legs='pass', al='mid', ar='mid', hy=1)]    # 8 приземлился
RIG['ny_ginger'] = holds(f, [(0,1),(1,1),(2,1),(3,1),(4,1),(1,1),(2,1),(3,1),(4,1),(5,1),(6,1),(7,1),(8,1)])

# --- Слизень в колпаке: желе дрожит, сжимается, прыгает — колпак слетает с макушки и шлёпается обратно ---
SL_BODY = {'n': part("..wwwwwwwww..\n.lllllllllll.\nllwlllllllllL\nllollllolllLL\nlllllllllllLL\nllllooollllLL\nlllllllllllLL\n.lLLLLLLLLLL."),
           'w': part("..wwwwwwwwwww..\n.lllllllllllll.\nllwlllolllllollL\nllllllllllllllL\nlllllooolllllLL\n.lLLLLLLLLLLLL."),
           't': part("..wwwwwww..\n.lllllllll.\nllwllllllL.\nlllolllolL.\nlllllllllL.\nlllllolllL.\nlllllllllL.\nlllllllllL.\n.lLLLLLLL..")}
SL_HAT = {'up': part("....rr.\n..rrrRw\n.rrrRR.\nrrrrRR."), 'flat': part(".......\n...rrRw\n.rrrrRR\nrrrrRRR"), 'tip': part(".....rw\n..rrrR.\n.rrrRR.\nrrrrRR.")}
def sl(body='n', by=0, hat='up', hgap=0, hx=0):
  b = SL_BODY[body]
  W = len(b[0]); X = (19 - W) // 2
  Y = 18 - len(b) + by
  return compose(19, 20, [(b, X, Y), (SL_HAT[hat], X + W // 2 - 3 + hx, Y - 4 - hgap)])
f = [sl('n'),                       # 0
     sl('w', hat='flat'),           # 1 растёкся
     sl('n', hat='tip'),            # 2 дрожь
     sl('w', hat='flat'),           # 3 растёкся сильнее: подготовка
     sl('t', by=-3, hat='flat'),    # 4 выстрелил вверх, колпак прижат
     sl('t', by=-4, hat='tip', hgap=2, hx=1),  # 5 вершина: колпак слетел
     sl('n', by=-1, hat='up', hgap=1),          # 6 падает, колпак догоняет
     sl('w', hat='flat'),           # 7 шлёп
     sl('n', hat='tip')]            # 8 дрожь
RIG['ny_slime'] = holds(f, [(0,2),(1,1),(2,1),(0,1),(3,1),(4,1),(5,2),(6,1),(7,1),(8,1),(0,1)])

# --- Чертёнок Крампуса: крадётся, хвост хлещет, голова отстаёт, затем «БУ!» — когти вверх, язык, глаза вспыхивают ---
KR_HEAD = {'n': part("h........h\nhh......hh\n.hhkkkkhh.\n..kkkkkkK.\n..kyrkyrK.\n..kkkkkkK.\n...kTTTK..\n...kTooK.."),
           'boo': part("h........h\nhh......hh\n.hhkkkkhh.\n..kkkkkkK.\n..krrkrrK.\n..kkkkkkK.\n...koooK..\n...koroK..\n....rr....")}
KR_BODY = part("..kkrkkK..\n.kkkkkkkK.\n..kkkkkK..\n..KkkkkK..")
KR_CLAW_L = {'dn': part("..\n.h\nh."), 'up': part("h.\nhk\n.k")}
KR_CLAW_R = {'dn': part("..\nh.\n.h"), 'up': part(".h\nkh\nk.")}
KR_LEGS = {'a': part("..kk.kK..\n..hh.hh.."), 'b': part(".kk...kK.\n.hh...hh."), 'c': part("...kkkK..\n...hh.hh.")}
KR_TAIL = {'l': part("k...\n.k..\n..kk"), 'm': part("..k.\n..k.\n..kk"), 'r': part("...k\n..k.\n.kk."), 'up': part("kk..\n..k.\n..kk")}
def kr(bx=0, by=0, hx=0, hy=0, head='n', cl='dn', legs='a', tail='m'):
  X, Y = 4 + bx, 11 + by
  return compose(20, 18, [(KR_TAIL[tail], X + 9, Y + 1), (KR_LEGS[legs], X, Y + 4), (KR_BODY, X, Y), (KR_HEAD[head], X + hx, Y - 8 + hy),
                           (KR_CLAW_L[cl], X - 1, Y), (KR_CLAW_R[cl], X + 9, Y)])
f = [kr(),                                         # 0
     kr(bx=-1, legs='b', tail='r'),                # 1 крадётся влево, хвост вправо
     kr(bx=-1, hx=-1, legs='a', tail='m'),         # 2 голова догнала
     kr(bx=1, hx=-1, legs='c', tail='l'),          # 3 вправо, голова отстаёт
     kr(bx=1, hx=0, legs='a', tail='m'),           # 4
     kr(by=1, hy=1, legs='b', tail='l'),           # 5 пригнулся
     kr(by=-1, hy=-2, head='boo', cl='up', legs='b', tail='up'),   # 6 БУ!
     kr(by=-1, hy=-1, head='boo', cl='up', legs='b', tail='r'),    # 7 держит
     kr(hy=0, legs='a', tail='l')]                 # 8
RIG['ny_krampling'] = holds(f, [(0,1),(1,1),(2,1),(3,1),(4,1),(1,1),(2,1),(5,1),(6,1),(7,2),(8,1)])


# ===== Покой как у монстров пака 0x72 (разобран торговец dwarf_f, чёрт, орк-шаман): 4 ровных кадра,
# верх тела оседает на 1–2 px как единое целое (ноги стоят, тело их перекрывает, низ раздаётся вширь — объём сохраняется),
# на 4-м кадре пружинит обратно, а кончик шапки/волос перегибается в другую сторону. Амплитуды 1–2 px, без прыжков.
def sqz(rows, n):
  if n <= 0: return list(rows)
  r = list(rows); mid = len(r) // 2
  for _ in range(n): del r[mid]
  out = []
  for j, row in enumerate(r):
    if j >= mid - 1:
      s = row.rstrip('.'); l = len(row) - len(row.lstrip('.'))
      if s.strip('.'):
        a, b = row[l], s[-1]
        row = ('.' * len(row) + row[l:len(s)])  # placeholder
        row = list('.' * (len(rows[0]) + 2))
        core = s[l:]
        st = max(0, l - n + 1)
        seg = a * n + core + b * n
        row[st:st + len(seg)] = list(seg)
        row = ''.join(row)[:len(rows[0]) + 2]
      else: row = row + '..'
    else: row = '.' + row + '.'
    out.append(row)
  return out
RIG4 = {}
# Снеговичок: оседает, ветки опаздывают и на пружине взлетают
def sb4(s, l, r):
  b = sqz(SB_BODY, s); X = 4 - (1 if s else 0); Y = 9 + s
  W = len(b[0])
  return compose(22, 18, [(b, X, Y), (SB_HEAD, 7, 4 + s), (SB_L[l], 1, 9 + s), (SB_R[r], 16 + 0, 9 + s)])
RIG4['ny_snowball'] = [sb4(0, 'mid', 'mid'), sb4(1, 'mid', 'mid'), sb4(1, 'down', 'down'), sb4(0, 'up', 'up')]
# Снеговик с метлой: оседает, цилиндр перегибается, метла подпрыгивает в руке
SK_HAT['bl'] = part("kk...\n.kkK.\n.RRR.\nkkkkK"); SK_HAT['br'] = part("...kk\n.kkK.\n.RRR.\nkkkkK")
def sk4(s, hat, bry):
  b = sqz(SK_BODY, s); X = 3 - (1 if s else 0); Y = 9 + s
  return compose(22, 19, [(b, X, Y), (SK_HEAD, 6, 5 + s), (SK_HAT[hat], 6, 1 + s), (SK_BROOM['up'], 14, 4 + s + bry), (SK_ARM, 13, 12 + s)])
RIG4['ny_snowkid'] = [sk4(0, 'up', 0), sk4(1, 'up', 0), sk4(1, 'bl', 1), sk4(0, 'br', -1)]
# Эльф: ноги стоят, верх оседает, колпак хлещет, топор вскидывается на пружине
EL_HAT['tipL'] = part("ww....\n.rr...\n..rrr.\n.rrrrR\nrrrrRR")
def el4(s, hat, ay):
  X, Y = 3, 9
  return compose(22, 17, [(EL_LEGS['st'], X, Y + 4), (EL_BODY, X, Y + s), (EL_HEAD, X, Y - 5 + s), (EL_HAT[hat], X + 1, Y - 10 + s),
                          (EL_AXE['hold'], X + 9, Y - 1 + s + ay), (part('t'), X + 9, Y + 3 + s)])
RIG4['ny_elf'] = [el4(0, 'up', 0), el4(1, 'up', 0), el4(2, 'down', 1), el4(0, 'tipL', -1)]
# Мимик: коробка оседает и раздаётся, крышка приоткрывается на пружине — видны зубы
def pr4(s, lid, mouth, bow):
  box = sqz(PR_BOX, s); X = 2 - (1 if s else 0); Y = 12 + s
  m = PR_MOUTH[mouth]; top = Y - 1 - len(m)
  return compose(20, 20, [(box, X, Y), (PR_BOT_TEETH, 2, Y - 1), (m, 2, top), (PR_TOP_TEETH, 2, top - 1 - lid), (PR_LID, 2, top - 3 - lid), (PR_BOW[bow], 6, top - 6 - lid)])
RIG4['ny_present'] = [pr4(0, 0, 'shut', 'a'), pr4(0, 0, 'shut', 'b'), pr4(0, 1, 'shut', 'b'), pr4(0, 2, 'tongue', 'a')]
# Чародей: мантия оседает на подоле, колпак перегибается, искры кружат вокруг кристалла
def wz4(s, hat, sp, glow):
  X, Y = 3, 10
  parts = [(sqz(WZ_ROBE, 0), X, Y + s), (WZ_HEM['a' if s < 2 else 'b'], X + 1, Y + 4), (WZ_FACE, X + 1, Y - 4 + s), (WZ_HAT[hat], X, Y - 10 + s), (WZ_STAFF, X + 10, Y - 3 + s)]
  if glow: parts.append((part("w"), X + 11, Y - 2 + s))
  for dx, dy in WZ_SPARK[sp]:
    if sp: parts.append((part("w"), X + 11 + dx, Y - 3 + dy))
  return compose(20, 22, parts)
RIG4['ny_popsicle'] = [wz4(0, 'up', 1, False), wz4(1, 'up', 2, False), wz4(2, 'lag', 3, True), wz4(0, 'flop', 1, True)]
# Пряник: ноги стоят, верх оседает, руки опаздывают и взмахивают на пружине
def gb4(s, al, ar, legs='pass'):
  X, Y = 5, 11
  return compose(17, 19, [(GB_LEGS[legs], X, Y + 4), (GB_BODY, X, Y + s), (GB_HEAD, X, Y - 6 + s), (GB_ARM_L[al], X - 4, Y - 1 + s), (GB_ARM_R[ar], X + 7, Y - 1 + s)])
RIG4['ny_ginger'] = [gb4(0, 'mid', 'mid'), gb4(1, 'mid', 'mid'), gb4(2, 'down', 'down'), gb4(0, 'up', 'up')]
# Слизень: растекается, на пружине вытягивается, колпак перегибается и подскакивает
def sl4(body, hat, hgap=0):
  b = SL_BODY[body]; W = len(b[0]); X = (19 - W) // 2; Y = 18 - len(b)
  return compose(19, 20, [(b, X, Y), (SL_HAT[hat], X + W // 2 - 3, Y - 4 - hgap)])
SL_BODY['s'] = sqz(SL_BODY['n'], 1)
RIG4['ny_slime'] = [sl4('n', 'up'), sl4('s', 'up'), sl4('w', 'flat'), sl4('t', 'tip', 1)]
# Чертёнок: ноги стоят, верх оседает, хвост хлещет по кругу, когти вскидываются, глаза вспыхивают
def kr4(s, tail, cl, head='n'):
  X, Y = 4, 11
  return compose(20, 18, [(KR_TAIL[tail], X + 9, Y + 1 + s), (KR_LEGS['a'], X, Y + 4), (KR_BODY, X, Y + s), (KR_HEAD[head], X, Y - 8 + s),
                           (KR_CLAW_L[cl], X - 1, Y + s), (KR_CLAW_R[cl], X + 9, Y + s)])
KR_HEAD['flash'] = [r.replace('yr', 'rr') for r in KR_HEAD['n']]
RIG4['ny_krampling'] = [kr4(0, 'm', 'dn'), kr4(1, 'r', 'dn'), kr4(2, 'l', 'dn', 'flash'), kr4(0, 'up', 'up')]
RIG.update(RIG4)

def crop_frames(frames):
  ims = [render(fr) for fr in frames]
  boxes = [im.getbbox() for im in ims]
  x0 = min(b[0] for b in boxes); y0 = min(b[1] for b in boxes); x1 = max(b[2] for b in boxes); y1 = max(b[3] for b in boxes)
  return [im.crop((x0, y0, x1, y1)) for im in ims]

out={}
for k,v in S.items():
  r=grid(v)
  if k in RIG:
    out[k] = crop_frames(RIG[k]); continue
  if k in A:
    fr = []
    for f in A[k]:
      g = f(G(r)); fr.append(render(T(g)))
    # общий размер кадров: низ по ногам
    W = max(i.width for i in fr); H = max(i.height for i in fr)
    out[k] = []
    for i in fr:
      c = Image.new('RGBA', (W, H), (0, 0, 0, 0)); c.paste(i, (0, H - i.height)); out[k].append(c)
  else:
    out[k] = [render(r)]
# tree from earlier
for k,fr in out.items():
  for i,im in enumerate(fr): im.save(sys.argv[1]+'/%s_%d.png'%(k,i))
print(json.dumps({k:[fr[0].width,fr[0].height,len(fr)] for k,fr in out.items()}))
