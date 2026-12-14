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

out={}
for k,v in S.items():
  r=grid(v)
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
