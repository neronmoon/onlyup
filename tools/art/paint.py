# Пиксельный «художник» для сезонных атласов: фигуры с объёмом вместо ASCII.
# Фигуры (эллипс, многоугольник, мазок-капсула с сужением) получают карту высот -> нормаль -> свет сверху-слева,
# тон берётся из палитры материала (5 тонов со сдвигом оттенка), плюс блик, отбрасываемая тень на то, что позади,
# контровой свет, цветной селективный контур, свечение с ореолом и частицы.
# (свой набор для void; pixkit.py — другой, его не трогать)
# Использование: c = Pix(w, h); c.ellipse(...); c.stroke(...); im = c.render()
import math, colorsys
from PIL import Image

def _mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))

def _hue_to(h, target, t):
    d = ((target - h + 0.5) % 1.0) - 0.5
    return (h + d * t) % 1.0

def ramp(base, n=5, lo=0.32, hi=1.45, shift=0.10, sat=1.0):
    """5 тонов от тени к свету: тени уходят в синеву/пурпур, света — в тёплое."""
    r, g, b = [v / 255.0 for v in base]
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    out = []
    mid = (n - 1) / 2.0
    for i in range(n):
        t = (i - mid) / mid  # -1..1
        if t < 0:
            hh = _hue_to(h, 0.72, -t * shift * 1.4)
            ss = min(1.0, s * (1 + 0.25 * -t) * sat)
            vv = v * (1 + (lo - 1) * -t)
        else:
            hh = _hue_to(h, 0.13, t * shift)
            ss = max(0.0, s * (1 - 0.35 * t) * sat)
            vv = min(1.0, v * (1 + (hi - 1) * t))
        rr, gg, bb = colorsys.hsv_to_rgb(hh, ss, vv)
        out.append((int(rr * 255), int(gg * 255), int(bb * 255)))
    return out

class Mat:
    def __init__(self, base=None, tones=None, spec=None, glow=False, dither=0.0, outline=None, **kw):
        self.tones = list(tones) if tones else ramp(base, **kw)
        self.spec = spec
        self.glow = glow
        self.dither = dither
        o = self.tones[0]
        self.outline = outline or tuple(int(v * 0.45) for v in o)
        self.outline_lit = tuple(int(v * 0.8) for v in self.tones[0])

PAD = 4
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
L = (-0.55, -0.72, 0.75)
_ln = math.sqrt(sum(v * v for v in L)); L = tuple(v / _ln for v in L)
HV = (L[0], L[1], L[2] + 1); _hn = math.sqrt(sum(v * v for v in HV)); HV = tuple(v / _hn for v in HV)

def _seg_d(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy
    t = 0.0 if l2 == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
    qx, qy = ax + dx * t, ay + dy * t
    return math.hypot(px - qx, py - qy), t

def _inpoly(x, y, pts):
    ins = False; n = len(pts); j = n - 1
    for i in range(n):
        xi, yi = pts[i]; xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            ins = not ins
        j = i
    return ins

class Pix:
    def __init__(self, w, h, ao=0.18, rim=None, rim_side=1, rim_k=0.45):
        self.rim_k = rim_k
        self.cast = 0.16
        self.w, self.h = w, h
        self.mat = {}   # (x,y) -> Mat
        self.v = {}     # (x,y) -> свет 0..1 или ('t', тон) или ('c', цвет)
        self.spec = set()
        self.ao = ao
        self.rim = rim  # цвет контрового света или None
        self.rim_side = rim_side
        self.post = []  # частицы и ореолы после контура
        self.pad = PAD  # запас холста: рисунок, вылезший за w×h, не срезается (атлас потом обрежет по рисунку)

    # ------------------------------------------------ ядро
    def _fill(self, hf, mat, bright=0.0, flat=False, shadow=True, k=1.0, tone=None, keep=None):
        """hf: {(x,y): высота}. keep: множество, где фигура не рисуется (маска «за»)."""
        if keep is not None:
            hf = {p: h for p, h in hf.items() if p not in keep}
        P = self.pad
        hf = {p: h for p, h in hf.items() if -P <= p[0] < self.w + P and -P <= p[1] < self.h + P}
        if shadow:
            for (x, y) in list(self.mat.keys()):
                if (x, y) in hf: continue
                if (x - 1, y - 1) in hf or (x, y - 1) in hf:
                    vv = self.v[(x, y)]
                    if isinstance(vv, float): self.v[(x, y)] = vv - self.cast
        for (x, y), h in hf.items():
            self.mat[(x, y)] = mat
            self.spec.discard((x, y))
            if tone is not None:
                self.v[(x, y)] = ('t', tone); continue
            if flat:
                self.v[(x, y)] = 0.55 + bright; continue
            hx = (hf.get((x + 1, y), 0) - hf.get((x - 1, y), 0)) * 0.5 * k
            hy = (hf.get((x, y + 1), 0) - hf.get((x, y - 1), 0)) * 0.5 * k
            nx, ny, nz = -hx, -hy, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz); nx /= nl; ny /= nl; nz /= nl
            lam = max(0.0, nx * L[0] + ny * L[1] + nz * L[2])
            self.v[(x, y)] = 0.08 + 0.8 * lam + bright
            if mat.spec:
                sp = nx * HV[0] + ny * HV[1] + nz * HV[2]
                if sp > 0.985 - (0.02 if mat.spec == 'wide' else 0): self.spec.add((x, y))
        return set(hf.keys())

    # ------------------------------------------------ фигуры
    def ellipse(self, cx, cy, rx, ry, mat, round=1.0, **o):
        hf = {}
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                dx = (x + 0.5 - cx) / rx; dy = (y + 0.5 - cy) / ry
                r2 = dx * dx + dy * dy
                if r2 <= 1.0:
                    hf[(x, y)] = min(rx, ry) * math.sqrt(1 - r2) * round + 0.01
        return self._fill(hf, mat, **o)

    def poly(self, pts, mat, bevel=2.0, **o):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        cells = set()
        for y in range(int(min(ys)) - 1, int(max(ys)) + 2):
            for x in range(int(min(xs)) - 1, int(max(xs)) + 2):
                if _inpoly(x + 0.5, y + 0.5, pts): cells.add((x, y))
        return self._fill(self._bevel(cells, bevel), mat, **o)

    def _bevel(self, cells, bevel):
        # расстояние до края (чамфер), профиль — скругление радиуса bevel
        d = {p: 99.0 for p in cells}
        for p in cells:
            x, y = p
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in cells: d[p] = 1.0; break
        changed = True
        while changed:
            changed = False
            for p in cells:
                x, y = p
                for dx, dy, w in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.41), (-1, -1, 1.41), (1, -1, 1.41), (-1, 1, 1.41)):
                    q = (x + dx, y + dy)
                    if q in d and d[q] + w < d[p] - 1e-6: d[p] = d[q] + w; changed = True
        hf = {}
        b = max(0.5, bevel)
        for p, dd in d.items():
            t = min(dd, b) / b
            hf[p] = b * math.sqrt(max(0.0, 1 - (1 - t) ** 2)) + 0.01
        return hf

    def rect(self, x0, y0, x1, y1, mat, bevel=1.0, **o):
        return self.poly([(x0, y0), (x1 + 1, y0), (x1 + 1, y1 + 1), (x0, y1 + 1)], mat, bevel=bevel, **o)

    def stroke(self, pts, w, mat, **o):
        """Мазок-капсула по ломаной; w — толщина или список толщин в точках (сужение)."""
        ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; m = max(ws)
        hf = {}
        for y in range(int(min(ys) - m) - 1, int(max(ys) + m) + 2):
            for x in range(int(min(xs) - m) - 1, int(max(xs) + m) + 2):
                best = None
                for i in range(len(pts) - 1):
                    d, t = _seg_d(x + 0.5, y + 0.5, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])
                    r = (ws[i] + (ws[i + 1] - ws[i]) * t) / 2.0
                    if d <= r + 0.05:
                        hh = r * math.sqrt(max(0.0, 1 - (d / max(r, 0.3)) ** 2)) + 0.01
                        if best is None or hh > best: best = hh
                if best is not None: hf[(x, y)] = best
        if 'k' not in o: o['k'] = min(1.0, max(ws) / 4.5)
        return self._fill(hf, mat, **o)

    def ascii(self, x0, y0, rows, mp, bevel=1.5, **o):
        """Силуэт символами: каждый символ — своя фигура (свой объём); mp: символ -> Mat или (Mat, {опции})."""
        if isinstance(rows, str): rows = rows.strip('\n').split('\n')
        groups = {}
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in mp: groups.setdefault(ch, set()).add((x0 + i, y0 + j))
        out = set()
        for ch, cells in groups.items():
            v = mp[ch]; opts = dict(o)
            if isinstance(v, tuple): v, extra = v; opts.update(extra)
            bv = opts.pop('bevel', bevel)
            if 'tone' in opts:
                for p in cells: self.px(p[0], p[1], v, opts['tone'])
                out |= cells; continue
            out |= self._fill(self._bevel(cells, bv), v, **opts)
        return out

    def px(self, x, y, mat, tone=2):
        P = self.pad
        if -P <= x < self.w + P and -P <= y < self.h + P:
            self.mat[(x, y)] = mat; self.v[(x, y)] = ('t', tone); self.spec.discard((x, y))

    def line(self, pts, mat, tone=1):
        """1-px линия заданным тоном (гравировка, швы, шрамы, руны)."""
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for k in range(n + 1):
                t = k / max(1, n)
                self.px(int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t)), mat, tone)

    def erase(self, cells):
        for p in list(cells):
            self.mat.pop(p, None); self.v.pop(p, None); self.spec.discard(p)

    def region(self, cells, mat=None, dv=0.0, tone=None):
        """Подкрасить уже нарисованное: сменить материал/сдвинуть свет."""
        for p in cells:
            if p not in self.mat: continue
            if mat: self.mat[p] = mat
            if tone is not None: self.v[p] = ('t', tone)
            elif isinstance(self.v[p], float): self.v[p] += dv

    # ------------------------------------------------ эффекты после контура
    def glow(self, x, y, col, r=1.6, a=0.55):
        self.post.append(('glow', x, y, col, r, a))
    def spark(self, x, y, col, a=1.0):
        self.post.append(('px', x, y, col, a))

    # ------------------------------------------------ сборка
    def render(self, outline=True):
        W, H = self.w, self.h; o = self.pad
        im = Image.new('RGBA', (W + 2 * o, H + 2 * o), (0, 0, 0, 0)); _px = im.load()
        class _Sh:
            def __getitem__(s, k): return _px[k[0] + o, k[1] + o]
            def __setitem__(s, k, v): _px[k[0] + o, k[1] + o] = v
        px = _Sh()
        tone_of = {}
        for (x, y), m in self.mat.items():
            vv = self.v[(x, y)]
            if isinstance(vv, tuple):
                t = vv[1]
                if t >= 5: px[x, y] = (m.spec if isinstance(m.spec, tuple) else _mix(m.tones[4], (255, 255, 240), 0.6)) + (255,); tone_of[(x, y)] = 5; continue
            else:
                v = vv - self.ao * (y / H)
                if m.dither: v += (BAYER[y % 4][x % 4] / 16.0 - 0.47) * m.dither
                if m.glow: v = max(v, 0.6)
                t = max(0, min(4, int(v * 5)))
                if (x, y) in self.spec:
                    px[x, y] = (m.spec if isinstance(m.spec, tuple) else _mix(m.tones[4], (255, 255, 240), 0.6)) + (255,); tone_of[(x, y)] = 5; continue
            tone_of[(x, y)] = t
            px[x, y] = m.tones[t] + (255,)
        solid = set(self.mat.keys())
        # контровой свет по правому/нижнему краю силуэта
        if self.rim:
            for (x, y) in solid:
                m = self.mat[(x, y)]
                if m.glow: continue
                side = (x + self.rim_side, y) not in solid and (x + self.rim_side, y - 1) not in solid
                if side and (x, y - 1) in solid and (x, y + 1) in solid and tone_of[(x, y)] <= 2:
                    px[x, y] = _mix(m.tones[2], self.rim, self.rim_k) + (255,)
        # цветной селективный контур
        if outline:
            for y in range(-o, H + o):
                for x in range(-o, W + o):
                    if (x, y) in solid: continue
                    nb = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                    ns = [q for q in nb if q in solid]
                    if not ns: continue
                    # соседи-материалы: берём самый тёмный контур
                    lit = all(q[0] > x or q[1] > y for q in ns) and all(tone_of[q] >= 3 for q in ns)
                    cols = [(self.mat[q].outline_lit if lit else self.mat[q].outline) for q in ns]
                    c = min(cols, key=lambda c: sum(c))
                    px[x, y] = c + (255,)
        # свечение
        for p in self.post:
            if p[0] == 'glow':
                _, gx, gy, col, r, a = p
                for y in range(int(gy - r) - 1, int(gy + r) + 2):
                    for x in range(int(gx - r) - 1, int(gx + r) + 2):
                        if not (-o <= x < W + o and -o <= y < H + o): continue
                        d = math.hypot(x - gx, y - gy)
                        if d > r or d < 0.5: continue
                        k = a * (1 - d / (r + 0.5))
                        cr, cg, cb, ca = px[x, y]
                        if ca == 0:
                            px[x, y] = col + (int(255 * k),)
                        else:
                            na = ca / 255.0
                            px[x, y] = _mix((cr, cg, cb), col, k * 0.8) + (ca,)
            else:
                _, gx, gy, col, a = p
                gx, gy = int(round(gx)), int(round(gy))
                if -o <= gx < W + o and -o <= gy < H + o:
                    cr, cg, cb, ca = px[gx, gy]
                    if a >= 1 or ca == 0: px[gx, gy] = col + (int(255 * a),)
                    else: px[gx, gy] = _mix((cr, cg, cb), col, a) + (255,)
        return im
