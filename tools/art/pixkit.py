# Пиксельный «шейдер» для сезонного арта: рисуешь маски материалов, объём, контур и свет считаются сами.
#   sc = Scene(W, H, mats)          mats: символ -> Mat(ramp, ...)   ramp = ramp((r,g,b)) — 5 тонов: линия, тень, основа, свет, блик
#   L = sc.layer(); L.ascii(x, y, rows); L.ellipse(...); L.line(...); L.poly(...)   — маска материалов слоя
#   sc.px(x, y, col) — деталь без затенения (глаза, зубы); sc.glow(x, y, col) — светящийся пиксель с ореолом поверх контура
#   sc.render() -> PIL.Image  (свет сверху-слева, падающая тень слоёв, цветной контур с селективной обводкой, контровой свет)
import math, colorsys
from PIL import Image

def _hsv(c):
    return colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)

def _rgb(h, s, v):
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0, min(1, s)), max(0, min(1, v)))
    return (int(round(r * 255)), int(round(g * 255)), int(round(b * 255)))

def _toward(h, target, amt):
    d = ((target - h + 0.5) % 1.0) - 0.5
    step = max(-abs(amt), min(abs(amt), d))
    return h + step

def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))

def ramp(base, hue=0.035, cool=0.66, warm=0.15, sat=1.0, contrast=1.0):
    """5 тонов от линии до блика: тени уходят в синий/лиловый, свет — в жёлтый."""
    h, s, v = _hsv(base)
    s *= sat
    k = contrast
    line = _rgb(_toward(h, cool, hue * 2.2), s * 0.9 + 0.22, v * (1 - 0.68 * k))
    sh = _rgb(_toward(h, cool, hue), s * 1.02 + 0.08, v * (1 - 0.30 * k))
    lt = _rgb(_toward(h, warm, hue), s * 0.86, v * (1 + 0.20 * k) + 0.05)
    hi = _rgb(_toward(h, warm, hue * 1.8), s * 0.45, v * (1 + 0.36 * k) + 0.14)
    return [line, sh, tuple(base[:3]), lt, hi]

class Mat:
    """ramp: 5 цветов; bias: сдвиг тона (-1 темнее); group: общая форма для затенения;
    dither: дизеринг на границе тени; flat: без объёма (тон = 2 + bias); alpha: прозрачность; rim: контровой свет вкл."""
    def __init__(self, ramp, bias=0, group=None, dither=True, flat=False, alpha=255, rim=True, hilite=True, outline=None):
        self.ramp = ramp; self.bias = bias; self.group = group; self.dither = dither; self.flat = flat
        self.alpha = alpha; self.rim = rim; self.hilite = hilite; self.outline = outline
    def var(self, bias):
        m = Mat(self.ramp, bias, self.group, self.dither, self.flat, self.alpha, self.rim, self.hilite, self.outline)
        m._base = getattr(self, '_base', self)
        return m

def mats(**kw):
    return kw

class Layer:
    def __init__(self, W, H, dx=0, dy=0, cast=True, edge=False):
        self.W, self.H = W, H
        self.edge = edge
        self.g = [[None] * W for _ in range(H)]
        self.dx, self.dy, self.cast = dx, dy, cast
    def set(self, x, y, ch):
        x = int(round(x)); y = int(round(y))
        if 0 <= x < self.W and 0 <= y < self.H:
            self.g[y][x] = ch
    def get(self, x, y):
        if 0 <= x < self.W and 0 <= y < self.H: return self.g[y][x]
        return None
    def ascii(self, x, y, rows, flipx=False):
        if isinstance(rows, str):
            rows = [r for r in rows.strip('\n').split('\n')]
            rows = [r.strip() for r in rows]
        for j, r in enumerate(rows):
            if flipx: r = r[::-1]
            for i, ch in enumerate(r):
                if ch in '. ': continue
                if ch == '_': self.set(x + i, y + j, None) if False else None; continue
                if ch == '~': self.g_erase(x + i, y + j); continue
                self.set(x + i, y + j, ch)
        return self
    def g_erase(self, x, y):
        if 0 <= x < self.W and 0 <= y < self.H: self.g[y][x] = None
    def rect(self, x0, y0, x1, y1, ch):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, ch)
        return self
    def ellipse(self, cx, cy, rx, ry, ch, only=None):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if rx <= 0 or ry <= 0: continue
                if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                    if only is None or self.get(x, y) in only: self.set(x, y, ch)
        return self
    def disc(self, cx, cy, r, ch):
        return self.ellipse(cx, cy, r, r, ch)
    def line(self, x0, y0, x1, y1, ch, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for k in range(n + 1):
            t = k / float(n)
            x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
            if w <= 1: self.set(x, y, ch)
            else: self.ellipse(x, y, (w - 1) / 2.0, (w - 1) / 2.0, ch)
        return self
    def path(self, pts, ch, w=1, w1=None):
        """Ломаная с толщиной w -> w1 (сужение к концу)."""
        if w1 is None: w1 = w
        tot = sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)) or 1
        acc = 0
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            seg = math.hypot(x1 - x0, y1 - y0)
            n = int(seg * 3) + 1
            for k in range(n + 1):
                t = k / float(n)
                ww = w + (w1 - w) * ((acc + seg * t) / tot)
                x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
                if ww <= 1.2: self.set(x, y, ch)
                else:
                    r = (ww - 1) / 2.0
                    for yy in range(int(math.floor(y - r)), int(math.ceil(y + r)) + 1):
                        for xx in range(int(math.floor(x - r)), int(math.ceil(x + r)) + 1):
                            if (xx - x) ** 2 + (yy - y) ** 2 <= (r + 0.35) ** 2: self.set(xx, yy, ch)
            acc += seg
        return self
    def poly(self, pts, ch):
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            yc = y + 0.5; xs = []
            for i in range(len(pts)):
                (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % len(pts)]
                if (y0 <= yc < y1) or (y1 <= yc < y0):
                    xs.append(x0 + (yc - y0) * (x1 - x0) / float(y1 - y0))
            xs.sort()
            for k in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[k] - 0.5)), int(math.floor(xs[k + 1] - 0.5)) + 1):
                    self.set(x, y, ch)
        return self
    def recolor(self, a, b, box=None):
        for y in range(self.H):
            for x in range(self.W):
                if box and not (box[0] <= x <= box[2] and box[1] <= y <= box[3]): continue
                if self.g[y][x] == a: self.g[y][x] = b
        return self
    def shift_rows(self, fn):
        """Сдвиг строк по x: fn(y) -> dx (колыхание ткани, плетей)."""
        ng = [[None] * self.W for _ in range(self.H)]
        for y in range(self.H):
            d = int(round(fn(y)))
            for x in range(self.W):
                c = self.g[y][x]
                if c is not None and 0 <= x + d < self.W: ng[y][x + d] = c
        self.g = ng
        return self
    def shift_cols(self, fn):
        ng = [[None] * self.W for _ in range(self.H)]
        for x in range(self.W):
            d = int(round(fn(x)))
            for y in range(self.H):
                c = self.g[y][x]
                if c is not None and 0 <= y + d < self.H: ng[y + d][x] = c
        self.g = ng
        return self
    def erase(self, fn):
        for y in range(self.H):
            for x in range(self.W):
                if self.g[y][x] is not None and fn(x, y): self.g[y][x] = None
        return self

def _cast(mt):
    return getattr(mt, '_base', mt)

class Scene:
    def __init__(self, W, H, materials, light=(-0.55, -1.0)):
        self.W, self.H = W, H
        self.M = materials
        self.layers = []
        self.details = []   # (x, y, rgba) — часть силуэта, без затенения
        self.glows = []     # (x, y, rgb, r, a)
        self.parts = []     # (x, y, rgba) — частицы поверх всего, без контура
        self.under = []     # (x, y, rgba) — под спрайтом (тень, туман), без контура
        self.light = light
    def layer(self, dx=0, dy=0, cast=True, edge=False):
        """edge=True: по краю слоя на том, что позади, — тёмная линия (отделить голову от тела того же цвета)."""
        L = Layer(self.W, self.H, dx, dy, cast, edge); self.layers.append(L); return L
    def px(self, x, y, col, a=255):
        self.details.append((int(round(x)), int(round(y)), tuple(col[:3]) + ((col[3] if len(col) > 3 else a),)))
    def glow(self, x, y, col, r=1, a=110):
        self.glows.append((int(round(x)), int(round(y)), tuple(col[:3]), r, a))
    def part(self, x, y, col, a=255):
        self.parts.append((int(round(x)), int(round(y)), tuple(col[:3]) + ((col[3] if len(col) > 3 else a),)))
    def mist(self, x, y, col, a=90):
        self.under.append((int(round(x)), int(round(y)), tuple(col[:3]) + (a,)))

    # ------------------------------------------------------------ рендер
    def render(self, outline=True, rim=None, rim_side='right', selout=True, shadow_side=True, rim_k=0.6):
        W, H = self.W, self.H
        col = [[None] * W for _ in range(H)]     # rgba
        mat = [[None] * W for _ in range(H)]     # Mat
        tone = [[None] * W for _ in range(H)]
        lid = [[-1] * W for _ in range(H)]
        lx, ly = self.light
        for li, L in enumerate(self.layers):
            g = [[None] * W for _ in range(H)]
            for y in range(H):
                for x in range(W):
                    c = L.g[y][x]
                    if c is None: continue
                    X, Y = x + L.dx, y + L.dy
                    if 0 <= X < W and 0 <= Y < H: g[Y][X] = c
            def M(c):
                return self.M[c]
            def grp(c):
                m = self.M[c]; return m.group or _cast(m)
            # расстояния до края в сторону света и от него
            T = [[None] * W for _ in range(H)]
            for y in range(H):
                for x in range(W):
                    c = g[y][x]
                    if c is None: continue
                    m = M(c)
                    if m.flat:
                        T[y][x] = (2 + m.bias, m); continue
                    gr = grp(c)
                    def run(dx, dy, cap=9):
                        n = 0; xx, yy = x, y
                        while n < cap:
                            xx += dx; yy += dy
                            if not (0 <= xx < W and 0 <= yy < H): break
                            cc = g[yy][xx]
                            if cc is None or (grp(cc) is not gr and not self.M[cc].flat): break
                            n += 1
                        return n + 1
                    a = 0.55 * run(0, -1) + 0.25 * run(-1, -1) + 0.20 * run(-1, 0)
                    b = 0.55 * run(0, 1) + 0.25 * run(1, 1) + 0.20 * run(1, 0)
                    t = a / (a + b)
                    th = a + b
                    if th <= 2.6:
                        tn = 3 if run(0, -1) <= 1 else 2
                    elif t < 0.22 or run(0, -1) == 1:
                        tn = 3
                    elif t < 0.66:
                        tn = 2
                    elif t < 0.74 and m.dither and th >= 7:
                        tn = 2 if (x + y) % 2 == 0 else 1
                    else:
                        tn = 1
                    # блик: верхне-левый «пик» формы
                    if m.hilite and th >= 5 and run(0, -1) == 1 and run(-1, 0) <= 2 and run(1, 0) >= 3 and run(0, 1) >= 3:
                        tn = 4
                    T[y][x] = (tn + m.bias, m)
            for y in range(H):
                for x in range(W):
                    if T[y][x] is None: continue
                    tn, m = T[y][x]
                    tn = max(0, min(4, tn))
                    if L.cast:
                        # падающая тень на то, что позади
                        for ddx, ddy in ((1, 1), (0, 1), (1, 0)):
                            X, Y = x + ddx, y + ddy
                            if 0 <= X < W and 0 <= Y < H and g[Y][X] is None and mat[Y][X] is not None and lid[Y][X] != li:
                                pt = tone[Y][X]
                                if pt is not None and pt > 0:
                                    nt = max(0, pt - 1)
                                    tone[Y][X] = nt; col[Y][X] = mat[Y][X].ramp[nt] + (mat[Y][X].alpha,)
                    if L.edge:
                        for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            X, Y = x + ddx, y + ddy
                            if 0 <= X < W and 0 <= Y < H and g[Y][X] is None and isinstance(mat[Y][X], Mat) and lid[Y][X] != li:
                                tone[Y][X] = 0; col[Y][X] = mat[Y][X].ramp[0] + (mat[Y][X].alpha,)
                    mat[y][x] = m; tone[y][x] = tn; lid[y][x] = li
                    col[y][x] = m.ramp[tn] + (m.alpha,)
        # детали без затенения
        for x, y, c in self.details:
            if 0 <= x < W and 0 <= y < H:
                col[y][x] = c; mat[y][x] = mat[y][x] or None; tone[y][x] = -1
                if mat[y][x] is None: mat[y][x] = 'd'
        occ = [[col[y][x] is not None for x in range(W)] for y in range(H)]
        def inside(x, y):
            return 0 <= x < W and 0 <= y < H and occ[y][x]
        out = [[c for c in row] for row in col]
        # контровой свет: правый/нижний край силуэта
        if rim:
            for y in range(H):
                for x in range(W):
                    m = mat[y][x]
                    if not occ[y][x] or not isinstance(m, Mat) or not m.rim: continue
                    side = (not inside(x + 1, y)) if rim_side == 'right' else (not inside(x - 1, y))
                    if side and inside(x, y - 1) and inside(x, y + 1) and tone[y][x] is not None and tone[y][x] <= 2:
                        out[y][x] = mix(col[y][x], rim, rim_k) + (col[y][x][3],)
        # контур
        if outline:
            for y in range(H):
                for x in range(W):
                    if occ[y][x]: continue
                    nb = []
                    for ddx, ddy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                        if inside(x + ddx, y + ddy): nb.append((ddx, ddy, x + ddx, y + ddy))
                    if not nb: continue
                    # цвет: самый тёмный тон соседнего материала
                    best = None
                    for ddx, ddy, X, Y in nb:
                        m = mat[Y][X]
                        if isinstance(m, Mat):
                            c = m.outline or m.ramp[0]
                        else:
                            c = tuple(max(0, int(v * 0.35)) for v in col[Y][X][:3])
                        if best is None or sum(c) < sum(best): best = c
                    # селективный: снизу (сосед сверху) — свет падает сверху, линия светлее только сверху-слева
                    lit_side = all(d[1] == 1 or d[0] == 1 for d in nb)  # контур выше/левее формы
                    if selout and lit_side and len(nb) == 1:
                        X, Y = nb[0][2], nb[0][3]
                        m = mat[Y][X]
                        if isinstance(m, Mat) and m.alpha == 255:
                            best = mix(best, m.ramp[1], 0.45)
                    a = 255
                    m0 = mat[nb[0][3]][nb[0][2]]
                    if isinstance(m0, Mat) and m0.alpha < 255: a = min(255, m0.alpha + 30)
                    out[y][x] = best + (a,)
        im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        p = im.load()
        for x, y, c in self.under:
            if 0 <= x < W and 0 <= y < H: p[x, y] = c
        for y in range(H):
            for x in range(W):
                if out[y][x] is not None:
                    c = out[y][x]
                    if c[3] < 255 and p[x, y][3] > 0:
                        p[x, y] = _over(p[x, y], c)
                    else:
                        p[x, y] = c
        for x, y, c, r, a in self.glows:
            for yy in range(y - r - 1, y + r + 2):
                for xx in range(x - r - 1, x + r + 2):
                    if not (0 <= xx < W and 0 <= yy < H): continue
                    d = math.hypot(xx - x, yy - y)
                    if d == 0 or d > r + 0.75: continue
                    k = a * (1.0 - (d - 0.5) / (r + 1.0))
                    if k <= 0: continue
                    p[xx, yy] = _over(p[xx, yy], c + (int(k),))
        for x, y, c, r, a in self.glows:
            if 0 <= x < W and 0 <= y < H: p[x, y] = c + (255,)
        for x, y, c in self.parts:
            if 0 <= x < W and 0 <= y < H: p[x, y] = _over(p[x, y], c) if c[3] < 255 else c
        return im

def _over(dst, src):
    sa = src[3] / 255.0; da = dst[3] / 255.0
    oa = sa + da * (1 - sa)
    if oa <= 0: return (0, 0, 0, 0)
    return tuple(int(round((src[i] * sa + dst[i] * da * (1 - sa)) / oa)) for i in range(3)) + (int(round(oa * 255)),)

def bright(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])
