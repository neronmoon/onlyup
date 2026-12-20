# Общие помощники для арта сезонных паков (tools/art/<id>.py).
# Запуск пака: uv run --with pillow python tools/art/<id>.py  -> assets/seasons/<id>/atlas.png|txt и room.png|txt
import os, sys
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUTLINE = (34, 34, 34)

# ---------------------------------------------------------------- ASCII-спрайты
def sprite(rows, pal):
    """rows: строка с переводами строк или список строк; '.' и ' ' — прозрачно; символы — ключи pal -> (r,g,b) или (r,g,b,a)."""
    if isinstance(rows, str):
        rows = [r for r in rows.strip('\n').split('\n')]
    w = max(len(r) for r in rows)
    im = Image.new('RGBA', (w, len(rows)), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in '. ':
                continue
            c = pal[ch]
            px[x, y] = tuple(c) + ((255,) if len(c) == 3 else ())
    return im

def outline(im, col=OUTLINE):
    """Обводка вокруг непрозрачных пикселей (снаружи, 4 соседа). Холст расширяется на 1 px."""
    w, h = im.size
    out = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
    out.paste(im, (1, 1))
    src = out.copy(); sp = src.load(); op = out.load()
    for y in range(h + 2):
        for x in range(w + 2):
            if sp[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w + 2 and 0 <= yy < h + 2 and sp[xx, yy][3] > 0:
                    op[x, y] = col + (255,)
                    break
    return out

def breathe(im, top_rows=None, dy=1):
    """Кадр «вдоха»: верхняя часть (до top_rows от верха, по умолчанию половина) сдвинута вниз на dy."""
    w, h = im.size
    t = top_rows if top_rows is not None else h // 2
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    out.paste(im.crop((0, t, w, h)), (0, t))
    out.alpha_composite(im.crop((0, 0, w, t)), (0, dy))
    return out

def idle4(im, top_rows=None):
    """Стандартные 4 кадра покоя: 0, 0, вдох, вдох."""
    b = breathe(im, top_rows)
    return [im, im, b, b]

def flip(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)

def tint_ramp(im, pal):
    """Перекраска по яркости в градиент pal (список 3–5 цветов от тёмного к светлому)."""
    im = im.copy(); px = im.load()
    def grad(t):
        n = len(pal) - 1; t = max(0.0, min(1.0, t)); i = min(n - 1, int(t * n)); f = t * n - i
        a, b = pal[i], pal[i + 1]
        return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            L = (0.3 * r + 0.55 * g + 0.15 * b) / 255.0
            L = min(1.0, L * 1.35 + 0.05)
            px[x, y] = grad(L) + (a,)
    return im

# ---------------------------------------------------------------- 0x72 (CC0)
_T72 = None
def frames72(base):
    """Кадры спрайта из 0x72 DungeonTileset II (assets/0x72): base = 'ogre', 'big_demon', 'chort'…"""
    global _T72
    if _T72 is None:
        tset = Image.open(os.path.join(ROOT, 'assets/0x72/tileset.png')).convert('RGBA')
        rects = {}
        for line in open(os.path.join(ROOT, 'assets/0x72/tile_list.txt')):
            p = line.split()
            if len(p) >= 5: rects[p[0]] = tuple(int(v) for v in p[1:5])
        _T72 = (tset, rects)
    tset, rects = _T72
    out = []
    for pat in ('%s_idle_anim_f%d', '%s_anim_f%d'):
        i = 0
        while (pat % (base, i)) in rects:
            x, y, w, h = rects[pat % (base, i)]; out.append(tset.crop((x, y, x + w, y + h))); i += 1
        if out: return out
    if base in rects:
        x, y, w, h = rects[base]; return [tset.crop((x, y, x + w, y + h))]
    raise KeyError(base)

# ---------------------------------------------------------------- атласы
class Atlas:
    """Атлас спрайтов карт: add(name, img) или add(name, [кадры]) -> name_anim_fN."""
    def __init__(self):
        self.items = []
    def add(self, name, ims):
        if isinstance(ims, Image.Image):
            ims = [ims]
        # общий bbox кадров, чтобы анимация не прыгала
        box = None
        for im in ims:
            b = im.getbbox()
            if not b: continue
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
        if box: ims = [im.crop(box) for im in ims]
        if len(ims) == 1:
            self.items.append((name, ims[0]))
        else:
            for i, im in enumerate(ims):
                self.items.append(('%s_anim_f%d' % (name, i), im))
    def save(self, png, txt, W=512):
        items = sorted(self.items, key=lambda t: -t[1].height)
        x = y = rowh = 0; pos = []
        for name, im in items:
            if x + im.width > W: x = 0; y += rowh + 1; rowh = 0
            pos.append((name, x, y, im)); x += im.width + 1; rowh = max(rowh, im.height)
        H = max(1, y + rowh)
        at = Image.new('RGBA', (W, H))
        with open(txt, 'w') as f:
            for name, px_, py, im in sorted(pos, key=lambda t: t[0]):
                at.paste(im, (px_, py))
                f.write('%s %d %d %d %d\n' % (name, px_, py, im.width, im.height))
        at.save(png)
        return len(pos), W, H

class RoomAtlas:
    """Атлас вещей Комнаты: add(id, img_l, img_r=None) -> id_l, id_r (r по умолчанию — зеркало l)."""
    def __init__(self):
        self.items = []
    def add(self, id_, l, r=None):
        """Напольная вещь: l — вид для поворота 0 (холст Iso.image()), r — для поворота 1 (по умолчанию зеркало l).
        Игра ставит спрайт низом (нижний угол ромба основания) по центру между левым и правым углами ромба,
        поэтому по горизонтали обрезаем симметрично, а сверху и снизу — по рисунку."""
        if r is None: r = flip(l)
        for suf, im in (('_l', l), ('_r', r)):
            b = im.getbbox()
            if b:
                m = min(b[0], im.width - b[2])
                bottom = im.info.get('iso_bottom', b[3])
                if suf == '_r' and 'iso_bottom' not in im.info and 'iso_bottom' in l.info: bottom = l.info['iso_bottom']
                im = im.crop((m, b[1], im.width - m, max(bottom, b[1] + 1)))
            self.items.append((id_ + suf, im))
    def add_wall(self, id_, right_wall_view):
        """Настенная вещь: нарисуйте вид для ЛЕВОЙ стены комнаты (правый край выше левого, наклон 1:2, см. wall_item);
        игра берёт _r для левой стены и _l (зеркало) для правой."""
        im = right_wall_view
        b = im.getbbox()
        if b: im = im.crop(b)
        self.items.append((id_ + '_r', im))
        self.items.append((id_ + '_l', flip(im)))
    def save(self, png, txt, W=1024):
        items = sorted(self.items, key=lambda t: -t[1].height)
        x = y = rowh = 0; pos = []
        for name, im in items:
            if x + im.width > W: x = 0; y += rowh + 1; rowh = 0
            pos.append((name, x, y, im)); x += im.width + 1; rowh = max(rowh, im.height)
        at = Image.new('RGBA', (W, max(1, y + rowh)))
        with open(txt, 'w') as f:
            for name, px_, py, im in sorted(pos, key=lambda t: t[0]):
                at.paste(im, (px_, py))
                f.write('%s %d %d %d %d 0 0\n' % (name, px_, py, im.width, im.height))
        at.save(png)
        return len(pos)

def out_dir(season):
    d = os.path.join(ROOT, 'assets/seasons', season)
    os.makedirs(d, exist_ok=True)
    return d

# ---------------------------------------------------------------- изометрия (Комната)
# клетка — ромб 54×27 px; вещь w×d клеток. Координаты: начало — нижний угол основания? Нет: см. iso_box.
HW, HH = 27, 13.5

def shade(c, m):
    return tuple(max(0, min(255, int(v * m))) for v in c[:3])

class Iso:
    """Холст для изометрической вещи w×d клеток высотой до height px.
    Точка (i, j, z): i — вдоль правой оси (вправо-вниз), j — вдоль левой (влево-вниз), z — вверх, в пикселях.
    Основание вещи — ромб от (0,0) до (w,d); нижний угол ромба (w,d) окажется внизу по центру спрайта при отрисовке игрой.
    """
    def __init__(self, w, d, height, scale=1):
        self.w, self.d = w, d
        self.W = int((w + d) * HW) + 4
        self.H = int((w + d) * HH + height) + 4
        self.im = Image.new('RGBA', (self.W, self.H), (0, 0, 0, 0))
        self.dr = ImageDraw.Draw(self.im)
        # (0,0,0) — верхний угол основания
        self.ox = d * HW + 2
        self.oy = height + 2
    def p(self, i, j, z=0):
        return (self.ox + (i - j) * HW, self.oy + (i + j) * HH - z)
    def poly(self, pts, fill, line=OUTLINE):
        self.dr.polygon([self.p(*q) for q in pts], fill=tuple(fill) + (255,), outline=(tuple(line) + (255,)) if line else None)
    def box(self, i0, j0, z0, i1, j1, z1, col, line=OUTLINE, top=None, left=None, right=None):
        """Параллелепипед: верх светлее, левая грань (вдоль i, смотрит влево-вниз) средняя, правая темнее."""
        t = top or shade(col, 1.12); l = left or shade(col, 0.88); r = right or shade(col, 0.68)
        # левая видимая грань: j = j1 (передняя-левая), правая: i = i1 (передняя-правая)
        self.poly([(i0, j1, z0), (i1, j1, z0), (i1, j1, z1), (i0, j1, z1)], l, line)
        self.poly([(i1, j0, z0), (i1, j1, z0), (i1, j1, z1), (i1, j0, z1)], r, line)
        self.poly([(i0, j0, z1), (i1, j0, z1), (i1, j1, z1), (i0, j1, z1)], t, line)
    def line(self, a, b, col=OUTLINE, width=1):
        self.dr.line([self.p(*a), self.p(*b)], fill=tuple(col) + (255,), width=width)
    def px(self, i, j, z, col):
        x, y = self.p(i, j, z)
        self.im.putpixel((int(x), int(y)), tuple(col) + (255,))
    def ellipse(self, i, j, z, rx, ry, fill, line=OUTLINE):
        x, y = self.p(i, j, z)
        self.dr.ellipse([x - rx, y - ry, x + rx, y + ry], fill=tuple(fill) + (255,), outline=(tuple(line) + (255,)) if line else None)
    def rect(self, x0, y0, x1, y1, fill, line=None):
        """Прямоугольник в пикселях холста (для настенных вещей и мелочи)."""
        self.dr.rectangle([x0, y0, x1, y1], fill=tuple(fill) + (255,), outline=(tuple(line) + (255,)) if line else None)
    def image(self):
        # нижний угол ромба основания: по нему игра ставит вещь (RoomAtlas.add режет низ ровно здесь)
        self.im.info['iso_bottom'] = int(round(self.oy + (self.w + self.d) * HH)) + 1
        return self.im

def wall_item(w_px, h_px):
    """Холст для настенной вещи на ЛЕВОЙ стене (правый край выше: параллелограмм с наклоном 1:2), передавать в RoomAtlas.add_wall.
    Ширина одной клетки стены ~27 px по горизонтали; картина обычно 20–26 px шириной и 24–40 px высотой.
    Возвращает (img, draw, skew) где skew(x, y) -> точка с наклоном стены."""
    W = w_px + 2; H = h_px + w_px // 2 + 2
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    def skew(x, y):
        return (1 + x, 1 + y + (w_px - x) / 2.0)
    return im, dr, skew

def scale_preview(im, k=4):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)
