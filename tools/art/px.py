#!/usr/bin/env python3
"""Ручной пиксель-арт: картинка — текстовый файл, каждый символ — пиксель.

  px.py new  <f.px> W H                    — пустой холст
  px.py pal  <f.px> c=#rrggbb [c=#..]      — задать/поменять цвета палитры ('.' — прозрачный)
  px.py set  <f.px> x y c [x y c ...]      — поставить пиксели (по одному, сколько угодно троек)
  px.py get  <f.px> x y                    — какой символ в точке
  px.py rows <f.px> [y0 y1]                — показать строки с номерами (текстом)
  px.py show <f.px> [out.png] [zoom]       — отрисовать: крупно с сеткой и координатами,
                                             рядом 1×, 3× и на светлом/тёмном фоне
  px.py png  <f.px> out.png [scale]        — экспорт с прозрачностью
  Кисти (ставят пиксели туда, куда укажешь):
  px.py line    <f.px> x0 y0 x1 y1 c
  px.py disc    <f.px> cx cy r c [only=abc]      — круг; only — красить лишь поверх этих символов
  px.py ellipse <f.px> cx cy rx ry c [only=abc]
  px.py rect    <f.px> x0 y0 x1 y1 c
  px.py fill    <f.px> x y c                     — заливка области одного цвета
  px.py outline <f.px> c [inner]                 — контур вокруг непустого (inner — по краю внутри)
  px.py swap    <f.px> from to x0 y0 x1 y1       — заменить цвет в прямоугольнике
  px.py stamp   <f.px> <layer.px> [dx dy]         — наложить слой (непустые пиксели) со сдвигом
  px.py gif     out.gif ms zoom a.px b.px ...     — анимация из кадров (фон светлый)
  px.py strip   out.png zoom a.px b.px ...        — кадры в ряд

Формат .px: строки «pal c #rrggbb», потом строки картинки одинаковой длины.
Запуск: uv run -q --with pillow python tools/art/px.py ...
"""
import sys
from PIL import Image, ImageDraw, ImageFont

def load(fn):
    pal, rows = {".": None}, []
    for line in open(fn, encoding="utf-8").read().splitlines():
        if line.startswith("pal "):
            _, c, v = line.split()
            pal[c] = v
        elif line.strip():
            rows.append(list(line))
    return pal, rows

def save(fn, pal, rows):
    with open(fn, "w", encoding="utf-8") as f:
        for c, v in pal.items():
            if c != "." and v: f.write(f"pal {c} {v}\n")
        for r in rows: f.write("".join(r) + "\n")

def rgba(v):
    if not v: return (0, 0, 0, 0)
    v = v.lstrip("#")
    return tuple(int(v[i:i+2], 16) for i in (0, 2, 4)) + (255,)

def image(pal, rows):
    h, w = len(rows), len(rows[0])
    im = Image.new("RGBA", (w, h))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c not in pal: raise SystemExit(f"нет цвета '{c}' в палитре ({x},{y})")
            im.putpixel((x, y), rgba(pal[c]))
    return im

def show(pal, rows, out, zoom):
    im = image(pal, rows); w, h = im.size
    font = ImageFont.load_default()
    m = 22
    big = Image.new("RGBA", (w * zoom + m, h * zoom + m), (40, 40, 48, 255))
    chk = Image.new("RGBA", (w * zoom, h * zoom))
    d = ImageDraw.Draw(chk)
    for y in range(h):
        for x in range(w):
            c = (205, 205, 210, 255) if (x + y) % 2 else (180, 180, 188, 255)
            d.rectangle([x*zoom, y*zoom, x*zoom+zoom-1, y*zoom+zoom-1], fill=c)
    chk.alpha_composite(im.resize((w*zoom, h*zoom), Image.NEAREST))
    big.paste(chk, (m, m))
    d = ImageDraw.Draw(big)
    for x in range(w + 1):
        col = (255, 80, 80, 255) if x % 5 == 0 else (70, 70, 80, 255)
        d.line([m + x*zoom, m, m + x*zoom, m + h*zoom], fill=col, width=1)
        if x < w and x % 5 == 0: d.text((m + x*zoom + 2, 4), str(x), fill=(255, 220, 120, 255), font=font)
    for y in range(h + 1):
        col = (255, 80, 80, 255) if y % 5 == 0 else (70, 70, 80, 255)
        d.line([m, m + y*zoom, m + w*zoom, m + y*zoom], fill=col, width=1)
        if y < h and y % 5 == 0: d.text((2, m + y*zoom + 2), str(y), fill=(255, 220, 120, 255), font=font)
    # превью: 1×, 3× на светлом (как карта) и на тёмном
    s3 = im.resize((w*3, h*3), Image.NEAREST)
    pw = w*3*2 + 30
    canvas = Image.new("RGBA", (big.width + pw + 20, max(big.height, h*3 + h + 60)), (30, 30, 36, 255))
    canvas.paste(big, (0, 0))
    x0 = big.width + 10
    light = Image.new("RGBA", (w*3 + 10, h*3 + 10), (236, 226, 204, 255)); light.alpha_composite(s3, (5, 5))
    dark = Image.new("RGBA", (w*3 + 10, h*3 + 10), (24, 22, 30, 255)); dark.alpha_composite(s3, (5, 5))
    canvas.paste(light, (x0, 10)); canvas.paste(dark, (x0 + w*3 + 15, 10))
    one = Image.new("RGBA", (w + 6, h + 6), (236, 226, 204, 255)); one.alpha_composite(im, (3, 3))
    canvas.paste(one, (x0, h*3 + 30))
    canvas.save(out)
    print(out)

def main(a):
    if len(a) < 2: print(__doc__); return
    cmd, fn = a[0], a[1]
    if cmd in ("gif", "strip"):
        if cmd == "gif": ms, z, files = int(a[2]), int(a[3]), a[4:]
        else: z, files = int(a[2]), a[3:]
        ims = []
        for f in files:
            p, r = load(f); im = image(p, r)
            bg = Image.new("RGBA", im.size, (236, 226, 204, 255)); bg.alpha_composite(im)
            ims.append(bg.resize((im.width * z, im.height * z), Image.NEAREST))
        if cmd == "gif":
            ims[0].convert("RGB").save(fn, save_all=True, append_images=[i.convert("RGB") for i in ims[1:]], duration=ms, loop=0)
        else:
            out = Image.new("RGBA", (sum(i.width + 8 for i in ims), ims[0].height), (30, 30, 36, 255)); x = 0
            for i in ims: out.paste(i, (x, 0)); x += i.width + 8
            out.save(fn)
        print(fn); return
    if cmd == "new":
        w, h = int(a[2]), int(a[3]); save(fn, {".": None}, [["."] * w for _ in range(h)]); return
    pal, rows = load(fn)
    if cmd == "pal":
        for kv in a[2:]:
            c, v = kv.split("=", 1); pal[c] = v
        save(fn, pal, rows)
    elif cmd == "set":
        t = a[2:]
        if len(t) % 3: raise SystemExit("нужны тройки x y c")
        for i in range(0, len(t), 3):
            x, y, c = int(t[i]), int(t[i+1]), t[i+2]
            if c not in pal: raise SystemExit(f"нет цвета '{c}' в палитре")
            rows[y][x] = c
        save(fn, pal, rows)
    elif cmd in ("line", "disc", "ellipse", "rect", "fill", "outline", "swap"):
        H, W = len(rows), len(rows[0])
        def put(x, y, c, only=None):
            if 0 <= x < W and 0 <= y < H and (only is None or rows[y][x] in only): rows[y][x] = c
        def opt(rest):
            for r in rest:
                if r.startswith("only="): return r[5:]
            return None
        if cmd == "line":
            x0, y0, x1, y1 = map(int, a[2:6]); c = a[6]
            n = max(abs(x1 - x0), abs(y1 - y0), 1)
            for i in range(n + 1):
                put(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)
        elif cmd == "disc":
            cx, cy, r = float(a[2]), float(a[3]), float(a[4]); c = a[5]; o = opt(a[6:])
            for y in range(H):
                for x in range(W):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6: put(x, y, c, o)
        elif cmd == "ellipse":
            cx, cy, rx, ry = map(float, a[2:6]); c = a[6]; o = opt(a[7:])
            for y in range(H):
                for x in range(W):
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0: put(x, y, c, o)
        elif cmd == "rect":
            x0, y0, x1, y1 = map(int, a[2:6]); c = a[6]
            for y in range(y0, y1 + 1):
                for x in range(x0, x1 + 1): put(x, y, c)
        elif cmd == "fill":
            x, y, c = int(a[2]), int(a[3]), a[4]; src = rows[y][x]
            if src != c:
                st = [(x, y)]
                while st:
                    px_, py_ = st.pop()
                    if 0 <= px_ < W and 0 <= py_ < H and rows[py_][px_] == src:
                        rows[py_][px_] = c; st += [(px_+1, py_), (px_-1, py_), (px_, py_+1), (px_, py_-1)]
        elif cmd == "outline":
            c = a[2]; inner = len(a) > 3 and a[3] == "inner"
            src = [r[:] for r in rows]
            for y in range(H):
                for x in range(W):
                    nb = [(x+1, y), (x-1, y), (x, y+1), (x, y-1)]
                    def empty(p): return not (0 <= p[0] < W and 0 <= p[1] < H) or src[p[1]][p[0]] == "."
                    if not inner and src[y][x] == "." and any(not empty(p) for p in nb): rows[y][x] = c
                    if inner and src[y][x] != "." and any(empty(p) for p in nb): rows[y][x] = c
        elif cmd == "swap":
            f, t = a[2], a[3]; x0, y0, x1, y1 = map(int, a[4:8])
            for y in range(max(0, y0), min(H, y1 + 1)):
                for x in range(max(0, x0), min(W, x1 + 1)):
                    if rows[y][x] == f: rows[y][x] = t
        save(fn, pal, rows)
    elif cmd == "stamp":
        lp, lr = load(a[2]); dx, dy = (int(a[3]), int(a[4])) if len(a) > 4 else (0, 0)
        for c, v in lp.items():
            if c not in pal: pal[c] = v
        for y, r in enumerate(lr):
            for x, c in enumerate(r):
                if c != "." and 0 <= y + dy < len(rows) and 0 <= x + dx < len(rows[0]): rows[y + dy][x + dx] = c
        save(fn, pal, rows)
    elif cmd == "get":
        print(rows[int(a[3])][int(a[2])])
    elif cmd == "rows":
        y0, y1 = (int(a[2]), int(a[3])) if len(a) > 3 else (0, len(rows) - 1)
        w = len(rows[0])
        print("    " + "".join(str(x // 10) if x % 10 == 0 else " " for x in range(w)))
        print("    " + "".join(str(x % 10) for x in range(w)))
        for y in range(y0, y1 + 1): print(f"{y:3d} " + "".join(rows[y]))
    elif cmd == "show":
        show(pal, rows, a[2] if len(a) > 2 else fn.rsplit(".", 1)[0] + "_show.png", int(a[3]) if len(a) > 3 else 16)
    elif cmd == "png":
        im = image(pal, rows); s = int(a[3]) if len(a) > 3 else 1
        im.resize((im.width * s, im.height * s), Image.NEAREST).save(a[2]); print(a[2])
    else:
        print(__doc__)

main(sys.argv[1:])
