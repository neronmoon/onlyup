#!/usr/bin/env python3
"""Витрина сделанного: один самодостаточный HTML (картинки и шрифты внутри).
Запуск из корня проекта: python3 tools/showcase.py [--shots ПАПКА ...] [--out docs/showcase.html]
Данные — из кода (tools/showcase_dump.lua, версия friends), спрайты — из атласов, картинки ужимает ImageMagick (magick).
Скриншоты: ищутся файлы <уровень>_run.png / <уровень>_room.png в папках --shots (снять: CG_PACKS=<id> tools/shot.sh <уровень> <этаж> <папка>)."""
import argparse, base64, html, json, os, re, subprocess, sys, zlib, struct
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

ap = argparse.ArgumentParser()
ap.add_argument("--out", default="docs/showcase.html")
ap.add_argument("--shots", nargs="*", default=[])
ap.add_argument("--cards", default=os.path.expanduser("~/.local/share/love/cardgame"),
                help="папка с card_<id>_f0..3.png из: CARDS_SINGLE=1 tools/headless.sh love . --cards all")
args = ap.parse_args()

env = dict(os.environ); env.setdefault("EDITION", "friends"); env.pop("CG_PACKS", None)
D = json.loads(subprocess.run(["luajit", "tools/showcase_dump.lua"], capture_output=True, check=True, env=env).stdout)

esc = html.escape
def b64(data, mime): return "data:%s;base64,%s" % (mime, base64.b64encode(data).decode())

# ---------- атласы: имя -> (файл, x, y, w, h); тот же порядок, что в client/sprites.lua ----------
SPR = {}
def read_list(path):
    out = []
    if not os.path.exists(path): return out
    for line in open(path, encoding="utf-8"):
        p = line.split()
        if len(p) >= 5 and all(x.isdigit() for x in p[1:5]): out.append((p[0], *map(int, p[1:5])))
    return out

def png_size(path):
    with open(path, "rb") as f: h = f.read(24)
    return struct.unpack(">II", h[16:24])

# 0x72
groups, rects = {}, {}
for n, x, y, w, h in read_list("assets/0x72/tile_list.txt"):
    rects[n] = (x, y, w, h)
    m = re.match(r"^(.*?)_idle_anim_f(\d+)$", n) or re.match(r"^(.*?)_anim_f(\d+)$", n) or re.match(r"^(.*?)_f(\d+)$", n)
    if m and "_run_anim_" not in n: groups.setdefault(m.group(1), {})[int(m.group(2))] = (x, y, w, h)
SPRF = {}   # все кадры анимации: имя -> (файл, [(x, y, w, h), ...])
for base, fr in groups.items():
    SPR[base] = ("assets/0x72/tileset.png",) + fr[min(fr)]
    if len(fr) > 1: SPRF[base] = ("assets/0x72/tileset.png", [fr[k] for k in sorted(fr)])
for n, r in rects.items(): SPR.setdefault(n, ("assets/0x72/tileset.png",) + r)
# иконки умений и предметов: листы по 16 px
for sheet, pre in (("assets/icons/skills.png", "sk"), ("assets/icons/items.png", "it")):
    W, H = png_size(sheet)
    for r in range(H // 16):
        for c in range(W // 16): SPR["%s_%d_%d" % (pre, r, c)] = (sheet, c * 16, r * 16, 16, 16)
W, H = png_size("assets/portal/portal.png"); SPR["portal"] = ("assets/portal/portal.png", 0, 0, H, H)
# сезонные атласы и герои
dirs = ["assets/seasons/newyear", "assets/heroes"] + ["assets/seasons/" + s for s in ("magic", "void", "dragons")]
for d in dirs:
    grp = {}
    for n, x, y, w, h in read_list(d + "/atlas.txt"):
        m = re.match(r"^(.*?)_anim_f(\d+)$", n)
        base, f = (m.group(1), int(m.group(2))) if m else (n, 0)
        grp.setdefault(base, {})[f] = (x, y, w, h)
    for base, fr in grp.items():
        SPR[base] = (d + "/atlas.png",) + fr[min(fr)]
        if len(fr) > 1: SPRF[base] = (d + "/atlas.png", [fr[k] for k in sorted(fr)])
# вещи Комнаты
ROOMSPR = {}
for d in ["assets/room"] + ["assets/seasons/" + s for s in ("magic", "void", "dragons")]:
    txt = d + ("/atlas.txt" if d == "assets/room" else "/room.txt")
    png = d + ("/atlas.png" if d == "assets/room" else "/room.png")
    for n, x, y, w, h in read_list(txt): ROOMSPR[n] = (png, x, y, w, h)

# свои пиксельные иконки px_*: собираем PNG сами
def png_bytes(w, h, px):
    raw = b"".join(b"\x00" + bytes(px[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    return b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b"")
ARTPNG = {}
for name, a in D["art"].items():
    rows, pal = a["rows"], a["pal"]
    w, h = max(len(r) for r in rows), len(rows)
    px = bytearray(w * h * 4)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            c = pal.get(ch)
            if c:
                i = (y * w + x) * 4
                px[i:i + 4] = bytes([int(c[0] * 255), int(c[1] * 255), int(c[2] * 255), 255])
    ARTPNG[name] = png_bytes(w, h, px)

def magick(argv, inp=None):
    r = subprocess.run(["magick"] + argv, input=inp, capture_output=True)
    if r.returncode != 0: raise RuntimeError(r.stderr.decode()[:300])
    return r.stdout

MISSING = []
def tint_args(t):
    if not t: return []
    a = []
    for ch, v in zip("RGB", t): a += ["-channel", ch, "-evaluate", "multiply", "%.3f" % v]
    return a + ["+channel"]

def sprite_uri(name, tint=None, maxpx=128, what=""):
    """первый кадр, обрезан по альфе, увеличен nearest-neighbor (x4 или меньше, чтобы влезть в maxpx)"""
    if name in ARTPNG:
        src = ["png:-"]; inp = ARTPNG[name]
    elif name in SPRF and os.path.exists(SPRF[name][0]):
        return anim_uri(name, tint, maxpx, what)
    elif name in SPR:
        f, x, y, w, h = SPR[name]
        if not os.path.exists(f): MISSING.append("%s (%s): нет файла %s" % (what, name, f)); return None
        src = [f, "-crop", "%dx%d+%d+%d" % (w, h, x, y), "+repage"]; inp = None
    else:
        MISSING.append("%s: нет спрайта %s" % (what, name)); return None
    try:
        dims = magick(src + ["-trim", "+repage", "-format", "%w %h", "info:"], inp).split()
        w, h = int(dims[0]), int(dims[1])
        s = max(1, min(4, maxpx // max(w, h, 1)))
        data = magick(src + ["-trim", "+repage"] + tint_args(tint) + ["-filter", "point", "-resize", "%d%%" % (s * 100), "-strip", "png:-"], inp)
        return b64(data, "image/png")
    except Exception as e:
        MISSING.append("%s (%s): %s" % (what, name, e)); return None

def anim_uri(name, tint, maxpx, what):
    """все кадры одной лентой (общая обрезка по альфе) — на странице крутятся через CSS steps()"""
    f, frs = SPRF[name]
    try:
        w0, h0 = frs[0][2], frs[0][3]
        frames = []
        for (x, y, w, h) in frs:
            frames += ["(", f, "-crop", "%dx%d+%d+%d" % (w0, h0, x, y), "+repage", ")"]
        box = magick(frames + ["-background", "none", "-flatten", "-format", "%@", "info:"]).decode().strip()
        m = re.match(r"(\d+)x(\d+)\+(\d+)\+(\d+)", box)
        bw, bh, bx, by = (int(v) for v in m.groups())
        s = max(1, min(4, maxpx // max(bw, bh, 1)))
        parts = []
        for (x, y, w, h) in frs:
            parts += ["(", f, "-crop", "%dx%d+%d+%d" % (bw, bh, x + bx, y + by), "+repage", ")"]
        data = magick(parts + ["-background", "none", "+append"] + tint_args(tint) + ["-filter", "point", "-resize", "%d%%" % (s * 100), "-strip", "png:-"])
        return {"uri": b64(data, "image/png"), "w": bw * s, "h": bh * s, "n": len(frs)}
    except Exception as e:
        MISSING.append("%s (%s): %s" % (what, name, e)); return None

def room_uri(rid, what=""):
    r = ROOMSPR.get(rid + "_l") or ROOMSPR.get(rid + "_r") or ROOMSPR.get(rid)
    if not r: MISSING.append("%s: нет картинки %s_l" % (what, rid)); return None
    f, x, y, w, h = r
    if not os.path.exists(f): MISSING.append("%s: нет файла %s" % (what, f)); return None
    s = 2 if max(w, h) < 70 else 1
    data = magick([f, "-crop", "%dx%d+%d+%d" % (w, h, x, y), "+repage", "-filter", "point", "-resize", "%d%%" % (s * 100), "-strip", "png:-"])
    return b64(data, "image/png")

def shot_uri(path):
    # окно шире игры: срезаем чёрные поля по бокам, оставляем только экран игры
    data = magick([path, "-bordercolor", "black", "-border", "1", "-fuzz", "6%", "-trim", "+repage", "-resize", "360x", "-quality", "80", "-strip", "jpg:-"])
    return b64(data, "image/jpeg")

# ---------- раскладка по сезонам ----------
ORDER = D["order"]
SEASONS, LEVELS, ENEMIES, BARKS, ITEMS = D["seasons"], D["levels"], D["enemies"], D["barks"], D["items"]
BOSSES = {b["id"]: b for b in D["bosses"]}
BOSS_ORDER = [b["id"] for b in D["bosses"]]
BIOMES = {b["id"]: b for b in D["biomes"]}

def season_of_biome(b): return b.get("season") or ("newyear" if b["id"].startswith("ny_") else "dungeon")
enemy_season, boss_season = {}, {}
for b in D["biomes"]:
    s = season_of_biome(b)
    for e in b["pool"]: enemy_season.setdefault(e, s)
    for e in b.get("bosses", []): boss_season.setdefault(e, s)
for lid, L in LEVELS.items():
    if L.get("final"): boss_season.setdefault(L["final"], L["season"])
def guess(eid, d): return d.get("season") or ("newyear" if eid.startswith("ny_") else "dungeon")
for eid, e in ENEMIES.items(): enemy_season.setdefault(eid, guess(eid, e))
for bid, b in BOSSES.items(): boss_season.setdefault(bid, guess(bid, b))
# порядок монстров: как встречаются по типам этажей
def ordered(ids_season, season, order_hint):
    seen, out = set(), []
    for x in order_hint:
        if ids_season.get(x) == season and x not in seen: seen.add(x); out.append(x)
    return out
enemy_hint = [e for b in D["biomes"] for e in b["pool"]] + sorted(ENEMIES)
boss_hint = [e for b in D["biomes"] for e in b.get("bosses", [])] + [L.get("final") for L in LEVELS.values() if L.get("final")] + BOSS_ORDER
# где встречается монстр
where = {}
for lid, L in LEVELS.items():
    for bid in L.get("biomes") or []:
        b = BIOMES.get(bid)
        if not b: continue
        for e in b["pool"] + b.get("bosses", []): where.setdefault(e, []).append(L["short"] or L["name"])
    if L.get("final"): where.setdefault(L["final"], []).append(L["short"] or L["name"])

level_season = {lid: L["season"] for lid, L in LEVELS.items()}
def item_season(it): return it.get("season") or "dungeon"
def room_season(it):
    if it.get("season"): return it["season"]
    src = it.get("src", "dungeon")
    return level_season.get(src, "dungeon") if src != "dungeon" else "dungeon"

# ---------- описания монстров Подземелья и Нового года (у них нет desc — собираем из полей, как в игре) ----------
ZONE = {"front": "Бьёт прямо перед собой", "fan": "Бьёт прямо и по диагоналям", "passive": "Сам не нападает: бой — только если наступишь",
        "frontleft": "Бьёт прямо и наискосок влево"}
STATUS = {"poison": "травит ядом", "blind": "ослепляет", "powerless": "лишает сил на умения", "chill": "морозит (Холод)"}
def enemy_desc(e):
    if e.get("desc"): return e["desc"]
    L = [ZONE.get(e.get("zone"), "")]
    if e.get("status"): L.append("Удар " + STATUS.get(e["status"], e["status"]))
    if e.get("steal"): L.append("Крадёт золото вместо урона")
    if e.get("burn"): L.append("Удар сжигает %d маны" % e["burn"])
    if e.get("grow"): L.append("Пока виден, растёт: каждые 2 хода сила +1")
    if e.get("twice"): L.append("Заводной: бьёт дважды вполсилы")
    if e.get("mirror"): L.append("Зеркальный: урон от умений отражает в героя")
    if e.get("reward") == "maxhp": L.append("Победа даёт +1 к макс. здоровью")
    return "\n".join(x for x in L if x)
def chips(e):
    c = []
    bo = e.get("bonus") or 0
    if bo: c.append(("сила %+d" % bo, "pow"))
    if e.get("late"): c.append(("со 2-го этажа", ""))
    if e.get("final"): c.append(("финальный босс", "fin"))
    return c

# ---------- выкрики: разметка client/barks.lua -> HTML ----------
COLORS = {"red": "#d11a14", "green": "#1a8c26", "blue": "#1a4dcc", "purple": "#8026b3", "pink": "#e64d99", "orange": "#e67308", "gray": "#736e6b", "brown": "#73401a"}
GRADS = {"rainbow", "fire", "ice", "toxic", "magic", "blood", "gold", "void"}
MOTION = {"wave", "shake", "shout", "whisper", "big", "pulse"}
AUTO_FONT = {"spiky": "poster", "robot": "pixel", "scroll": "script", "cloud": "hand", "ghost": "spooky"}
def parse(text):
    parts, style, pos, box, shape = [], None, 0, None, None
    for m in re.finditer(r"\{([^{}]*)\}", text):
        if m.start() > pos: parts.append((text[pos:m.start()], style))
        tag = m.group(1)
        if tag in ("/", ""): style = None
        elif tag.startswith("box="): box = tag[4:]
        elif tag.startswith("shape="): shape = tag[6:]
        else:
            st = {}
            for w in re.split(r"[,\s]+", tag):
                if w in MOTION or w in COLORS or w in GRADS: st[w] = True
                elif re.match(r"^font=[a-z]+$", w): st["font"] = w[5:]
                elif re.match(r"^#[0-9a-fA-F]{6}$", w): st["rgb"] = w
            style = st or None
        pos = m.end()
    if pos < len(text): parts.append((text[pos:], style))
    return parts, box, shape

def no_dot(t):
    # одиночная точка в конце не нужна, многоточие остаётся (как B.noDot в client/barks.lua)
    m = re.search(r"(\{/\}\s*|\s*)$", t)
    tail = m.group(1) if m else ""
    body = t[:len(t) - len(tail)]
    if body.endswith(".") and not body.endswith(".."): body = body[:-1]
    return body + tail

def bubble(text, defshape=None, boss=False):
    text = no_dot(text)
    parts, box, shape = parse(text)
    shout = any(s and s.get("shout") for _, s in parts)
    whisper = any(s and s.get("whisper") for _, s in parts)
    if not shape:
        if shout: shape = "spiky"
        elif box == "ice": shape = "ice"
        elif box == "fire": shape = "fire"
        elif box in ("blood", "toxic"): shape = "drip"
        elif box in ("dark", "void"): shape = "ghost"
        elif whisper: shape = "cloud"
    autofont = AUTO_FONT.get(shape or defshape or "")
    shape = shape or defshape or "round"
    out, k = [], 0
    for t, st in parts:
        st = st or {}
        cls = [c for c in ("wave", "shake", "shout", "whisper", "big", "pulse") if st.get(c)]
        g = [c for c in GRADS if st.get(c)]
        if g: cls.append("g-" + g[0])
        style = []
        for c in COLORS:
            if st.get(c): style.append("color:" + COLORS[c])
        if st.get("rgb"): style.append("color:" + st["rgb"])
        f = st.get("font") or autofont
        if f: cls.append("f-" + f)
        per_char = st.get("wave") or st.get("shake") or st.get("shout")
        if per_char:
            inner = []
            for ch in t:
                if ch == " ": inner.append(" ")
                else: inner.append('<i style="--k:%d">%s</i>' % (k, esc(ch))); k += 1
            body = "".join(inner)
        else:
            body = esc(t)
        if cls or style:
            out.append('<span class="%s"%s>%s</span>' % (" ".join(cls), (' style="%s"' % ";".join(style)) if style else "", body))
        else:
            out.append(body)
    bcls = ["bub", "sh-" + shape]
    if box: bcls.append("box-" + box)
    if shout: bcls.append("loud")
    if boss: bcls.append("bossb")
    return '<div class="%s" title="%s"><div class="bi">%s</div></div>' % (" ".join(bcls), esc(text), "".join(out))

KIND_NAME = [("intro", "Вступление"), ("see", "Появился"), ("attack", "Атакует"), ("hurt", "Ранен"), ("death", "Погиб"), ("win", "Победа над героем")]
BARK_SHOWN = 0
def barks_html(eid, boss=False):
    global BARK_SHOWN
    bk = BARKS.get(eid)
    if not bk: return '<div class="nob">Реплик нет</div>'
    defshape = bk.get("shape") if isinstance(bk.get("shape"), str) else None
    kinds = [k for k, _ in KIND_NAME] + sorted(k for k in bk if k not in dict(KIND_NAME) and isinstance(bk[k], list))
    out = []
    for k in kinds:
        lines = bk.get(k)
        if not isinstance(lines, list) or not lines: continue
        BARK_SHOWN += len(lines)
        out.append('<div class="bk"><div class="bkk">%s</div><div class="bkl">%s</div></div>' % (dict(KIND_NAME).get(k, k), "".join(bubble(l, defshape, boss) for l in lines)))
    return "".join(out)

def ml(t): return "<br>".join(esc(x) for x in (t or "").split("\n"))

def img_tag(uri, cls="spr", alt=""):
    if not uri: return '<div class="%s ph" title="картинка не найдена"></div>' % cls
    if isinstance(uri, dict):
        u = uri
        return ('<div class="%s spa" role="img" aria-label="%s" style="width:%dpx;height:%dpx;background-image:url(%s);'
                'background-size:%dpx %dpx;--sw:-%dpx;--n:%d;animation-duration:%.2fs"></div>'
                % (cls, esc(alt), u["w"], u["h"], u["uri"], u["w"] * u["n"], u["h"], u["w"] * u["n"], u["n"], 0.17 * u["n"]))
    return '<img class="%s" src="%s" alt="%s">' % (cls, uri, esc(alt))

def card_uri(cid, width):
    """Настоящая карта из игры, 4 кадра анимации лентой: CARDS_SINGLE=1 ... --cards all"""
    fs = [os.path.join(args.cards, "card_%s_f%d.png" % (cid, k)) for k in range(4)]
    if not all(os.path.exists(f) for f in fs): return None
    w0, h0 = png_size(fs[0])
    h = round(h0 * width / w0)
    data = magick(fs + ["-resize", "%dx%d!" % (width, h), "+append", "-define", "webp:lossless=true", "webp:-"])
    return {"uri": b64(data, "image/webp"), "w": width, "h": h, "n": 4}

# ---------- картинки параллельно ----------
jobs = {}
def want(key, fn, *a): jobs[key] = (fn, a)
for eid, e in ENEMIES.items():
    sp = e.get("sprite") or {}
    want(("e", eid), sprite_uri, sp.get("name", "?"), sp.get("tint"), 112, "монстр " + eid)
    want(("ce", eid), card_uri, eid, 164)
for bid, b in BOSSES.items():
    sp = b.get("sprite") or {}
    want(("b", bid), sprite_uri, sp.get("name", "?"), sp.get("tint"), 160, "босс " + bid)
    want(("cb", bid), card_uri, bid, 356)
for iid, it in ITEMS.items():
    if it.get("icon"): want(("i", iid), sprite_uri, it["icon"], None, 64, "предмет " + iid)
    else: want(("i", iid), sprite_uri, "px_gem", None, 64, "предмет " + iid)
# снятые с выпадения вещи (retired) в игре больше не встречаются — на витрину не идут
RETIRED = [it["id"] for it in D["room"] if it.get("retired")]
D["room"] = [it for it in D["room"] if not it.get("retired")]
for it in D["room"]: want(("r", it["id"]), room_uri, it["id"], "вещь " + it["id"])
SHOTDIRS = args.shots
shots = {}
for lid in LEVELS:
    for kind in ("run", "room"):
        for d in SHOTDIRS:
            p = os.path.join(d, "%s_%s.png" % (lid, kind))
            if os.path.exists(p): want(("s", lid, kind), shot_uri, p); break
with ThreadPoolExecutor(12) as ex:
    futs = {k: ex.submit(fn, *a) for k, (fn, a) in jobs.items()}
    IMG = {}
    for k, f in futs.items():
        try: IMG[k] = f.result()
        except Exception as e: MISSING.append("%s: %s" % (k, e)); IMG[k] = None

# ---------- шрифты ----------
FONTS = [("hand", "Neucha", "рукописный — шёпот, облачка"), ("pixel", "Press Start 2P", "пиксельный — роботы"),
         ("script", "Philosopher", "волшебный — свитки"), ("poster", "Russo One", "плакатный — крики"),
         ("old", "Ruslan Display", "старорусский — древние стражи"), ("spooky", "Underdog", "жуткий — призраки, нежить")]
fontcss = "".join("@font-face{font-family:'b-%s';src:url(%s) format('truetype')}\n.f-%s{font-family:'b-%s',sans-serif}\n" % (
    f, b64(open("assets/fonts/barks/%s.ttf" % f, "rb").read(), "font/ttf"), f, f) for f, _, _ in FONTS)

RAR = {"common": ("Обычный", "#5fc05a"), "rare": ("Редкий", "#5a8ff0"), "epic": ("Эпический", "#b06ae8"), "legendary": ("Легендарный", "#f0962e"), "gold": ("Золотой", "#e8c24a")}
RAR_ORDER = {"common": 0, "rare": 1, "epic": 2, "legendary": 3, "gold": 4}

# ---------- HTML ----------
H = []
w = H.append
cnt = {"enemies": 0, "bosses": 0, "items": 0, "room": 0}

def mon_card(eid, d, boss):
    uri = IMG.get(("cb" if boss else "ce", eid)) or IMG.get(("b" if boss else "e", eid))
    ch = "".join('<span class="chip %s">%s</span>' % (c, esc(t)) for t, c in chips(d))
    wh = where.get(eid)
    whs = '<div class="where">%s</div>' % esc(" · ".join(dict.fromkeys(wh))) if wh else ""
    desc = d.get("desc") if boss else enemy_desc(d)
    return ('<div class="mon%s" id="m-%s"><div class="mh">%s<div><div class="mn">%s</div>%s%s</div></div>'
            '<div class="md">%s</div><div class="barks">%s</div></div>') % (
        " boss" if boss else "", eid, img_tag(uri, "spr big" if boss else "spr"), esc(d.get("name", eid)), ch, whs, ml(desc), barks_html(eid, boss))

NEW = """
<section id="new" class="new"><h2>Что нового</h2><div class="newgrid">
<div class="nc"><b>Три сезона по книгам</b><p>Хогвартс (Гарри Поттер), Империум (Warhammer 40&nbsp;000) и Четвёртое крыло. В каждом по три башни со своей механикой, монстрами и боссами из канона, своим набором предметов и вещами для Комнаты.</p></div>
<div class="nc"><b>Новый арт всех карт</b><p>Все монстры и боссы нарисованы заново: крупный пиксель-арт на всю карту и 4 кадра анимации. Боссы — целые сцены с фоном. Ниже каждая карта такой, как её рисует игра.</p></div>
<div class="nc"><b>Выкрики монстров</b><p>Монстры и боссы кричат, шепчут и ругаются. У реплик цвета и переливы, волна и дрожь, разные облачка (крик, шёпот, лёд, огонь, призрак, робот, свиток, сердечко) и шесть шрифтов.</p></div>
<div class="nc"><b>Меньше подписей</b><p>В интерфейсе меньше пояснений: игра больше показывает, чем рассказывает. Выкрики звучат реже, а облачка едут вместе с картами.</p></div>
<div class="nc"><b>Зеркальные монстры</b><p>Урон от умений получают, но столько же отражают в героя. Хрустальный слизень, Зеркальный голем, Зеркальник, Снеговик из серванта.</p></div>
</div></section>"""

nav = "".join('<a href="#s-%s">%s</a>' % (s, esc(SEASONS[s]["name"])) for s in ORDER)

body = []
b = body.append
b('<header><div class="top"><h1>Глубины — что сделано</h1><a class="play" href="https://vkrasnoperov.me/onlyup/">Играть</a></div>'
  '<nav><a href="#new">Что нового</a>%s<a href="#fonts">Шрифты</a></nav></header>' % nav)
b(NEW)
# шрифты
fb = ['<section id="fonts"><h2>Шрифты выкриков</h2><div class="fonts">']
for f, fam, what in FONTS:
    fb.append('<div class="fontc"><div class="fname">%s <span>{font=%s}</span></div><div class="fwhat">%s</div>'
              '<div class="fs f-%s">Съешь ещё этих мягких французских булок</div><div class="fs2 f-%s">ВААААГХ! 0123</div></div>' % (esc(fam), f, esc(what), f, f))
fb.append("</div><h3>Облачка</h3><div class='shapes'>")
for sh, sample in [("round", "Обычная реплика"), ("spiky", "{shout}КРИК!"), ("cloud", "{whisper}Шёпот..."), ("ice", "{box=ice}{ice}Холодно?"),
                   ("fire", "{box=fire}{fire}Гори!"), ("drip", "{box=toxic}{toxic}Хлюп"), ("ghost", "{box=dark}{whisper}Ххх-х-х..."),
                   ("robot", "{shape=robot}БИП. ЦЕЛЬ НАЙДЕНА"), ("scroll", "{shape=scroll}Свиток гласит"), ("love", "{shape=love}{pink}Обнимашки!")]:
    fb.append('<div class="shc"><div class="shn">%s</div>%s</div>' % (sh, bubble(sample)))
fb.append("</div><h3>Стили текста</h3><div class='shapes'>")
for st in ["wave", "shake", "pulse", "big", "rainbow", "fire", "ice", "toxic", "magic", "blood", "gold", "void", "red", "green", "blue", "purple"]:
    fb.append('<div class="shc"><div class="shn">{%s}</div>%s</div>' % (st, bubble("{%s}Текст со стилем" % st)))
fb.append("</div></section>")
b("".join(fb))

for sid in ORDER:
    S = SEASONS[sid]
    b('<section class="season" id="s-%s"><h2>%s</h2><p class="about">%s</p>' % (sid, esc(S["name"]), esc(S.get("about") or "")))
    # башни
    b('<h3>Башни</h3><div class="towers">')
    for lid in S["levels"]:
        L = LEVELS[lid]
        bl = [BIOMES[x]["name"] for x in (L.get("biomes") or []) if x in BIOMES]
        fin = BOSSES.get(L.get("final") or "", {}).get("name")
        sh = "".join('<figure><img class="shot" src="%s"><figcaption>%s</figcaption></figure>' % (IMG[("s", lid, k)], "Забег" if k == "run" else "Комната")
                     for k in ("run", "room") if IMG.get(("s", lid, k)))
        b('<div class="tower" id="l-%s"><div class="tn">%s</div><div class="tf">%s%s</div><p>%s</p><div class="tb">%s</div><div class="shots">%s</div></div>' % (
            lid, esc(L["name"]), ("%d этажей" % L["floors"]) if L["floors"] else "без конца", (" · финал: " + esc(fin)) if fin else "",
            esc(L.get("about") or ""), esc(" → ".join(bl)), sh))
    b("</div>")
    mons = ordered(enemy_season, sid, enemy_hint)
    b('<h3>Монстры <span class="n">%d</span></h3><div class="mons">' % len(mons))
    for eid in mons: b(mon_card(eid, ENEMIES[eid], False)); cnt["enemies"] += 1
    b("</div>")
    bs = ordered(boss_season, sid, boss_hint)
    b('<h3>Боссы <span class="n">%d</span></h3><div class="mons">' % len(bs))
    for bid in bs: b(mon_card(bid, BOSSES[bid], True)); cnt["bosses"] += 1
    b("</div>")
    its = sorted([i for i, it in ITEMS.items() if item_season(it) == sid], key=lambda i: (bool(ITEMS[i].get("cursed")), RAR_ORDER.get(ITEMS[i].get("rarity"), 9), ITEMS[i].get("name", "")))
    b('<h3>Предметы <span class="n">%d</span></h3><div class="items">' % len(its))
    for iid in its:
        it = ITEMS[iid]
        rn, rc = RAR.get(it.get("rarity"), (it.get("rarity") or "", "#aaa"))
        if it.get("cursed"): rn, rc = "Проклятие", "#e05050"
        extra = []
        if it.get("unique"): extra.append("уникальный")
        if it.get("set") and it["set"] in D["sets"]: extra.append("набор «%s»" % D["sets"][it["set"]]["name"])
        if it.get("level") and it["level"] in LEVELS: extra.append("только: " + LEVELS[it["level"]]["short"])
        b('<div class="item"><div class="ii">%s</div><div><div class="in" style="color:%s">%s</div><div class="ir">%s%s</div><div class="id">%s</div></div></div>' % (
            img_tag(IMG.get(("i", iid)), "spr ic"), rc, esc(it.get("name", iid)), esc(rn), (" · " + esc(", ".join(extra))) if extra else "", ml(it.get("desc"))))
        cnt["items"] += 1
    b("</div>")
    sets = [s for s, st in D["sets"].items() if (st.get("season") or "dungeon") == sid]
    if sets:
        b('<div class="sets">')
        for s in sorted(sets):
            st = D["sets"][s]
            b('<div class="set"><b>Набор «%s»</b>%s</div>' % (esc(st["name"]), "".join("<div>%d предмета: %s</div>" % (x["need"], esc(x["desc"])) for x in st["bonuses"])))
        b("</div>")
    rm = [it for it in D["room"] if room_season(it) == sid]
    b('<h3>Вещи для Комнаты <span class="n">%d</span></h3><div class="room">' % len(rm))
    for it in rm:
        rn, rc = RAR.get(it.get("rarity"), ("", "#aaa"))
        src = LEVELS.get(it.get("src"), {}).get("short") or ""
        b('<div class="ri"><div class="rimg">%s</div><div class="rn" style="color:%s">%s</div><div class="rs">%s%s</div></div>' % (
            img_tag(IMG.get(("r", it["id"])), "rsp"), rc, esc(it.get("name", it["id"])), esc(rn), (" · " + esc(src)) if src else ""))
        cnt["room"] += 1
    b("</div></section>")

# реплики, у которых нет монстра на странице
shown_ids = set(ENEMIES) | set(BOSSES)
orph = sorted(k for k in BARKS if k not in shown_ids)
if orph:
    b('<section class="season" id="other"><h2>Другие реплики</h2><div class="mons">')
    for k in orph: b('<div class="mon"><div class="mn">%s</div><div class="barks">%s</div></div>' % (esc(k), barks_html(k)))
    b("</div></section>")
b('<footer>Собрано из кода игры: tools/showcase.py · <a href="https://vkrasnoperov.me/onlyup/">vkrasnoperov.me/onlyup</a></footer>')

CSS = r"""
:root{--bg:#1d1612;--fg:#f4ead8;--ac:#c9a877;--card:#2a201a;--line:#4a3a2c;--dim:#a8977f}
*{box-sizing:border-box}html{scroll-behavior:smooth}
body{margin:0;background:var(--bg);color:var(--fg);font:15px/1.45 system-ui,-apple-system,'Segoe UI',sans-serif}
header{position:sticky;top:0;z-index:5;background:rgba(29,22,18,.96);border-bottom:1px solid var(--line);padding:10px 24px}
.top{display:flex;align-items:center;gap:16px}h1{margin:0;font-size:22px;color:var(--ac)}
.play{margin-left:auto;background:var(--ac);color:#1d1612;padding:6px 16px;border-radius:8px;font-weight:700;text-decoration:none}
nav{display:flex;gap:6px;flex-wrap:wrap;margin-top:8px}nav a{color:var(--fg);text-decoration:none;padding:3px 10px;border:1px solid var(--line);border-radius:14px;font-size:13px}
nav a:hover{border-color:var(--ac);color:var(--ac)}
section{padding:18px 24px 30px;max-width:1500px;margin:0 auto}h2{color:var(--ac);font-size:28px;margin:10px 0 6px;border-bottom:2px solid var(--line);padding-bottom:6px}
h3{color:var(--ac);font-size:19px;margin:26px 0 10px}h3 .n{color:var(--dim);font-size:14px;font-weight:400}
.about{color:var(--dim);max-width:900px}
a{color:var(--ac)}
.newgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:12px}
.nc{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px 14px}.nc b{color:var(--ac);font-size:16px}.nc p{margin:6px 0 0;color:#e4d8c4}
.fonts{display:grid;grid-template-columns:repeat(auto-fill,minmax(330px,1fr));gap:12px}
.fontc{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px}.fname{font-weight:700;color:var(--ac)}.fname span{color:var(--dim);font-weight:400;font-size:12px;font-family:monospace}
.fwhat{color:var(--dim);font-size:13px}.fs{font-size:24px;margin-top:8px}.fs2{font-size:30px;color:#ffcf8a}
.shapes{display:flex;flex-wrap:wrap;gap:14px;align-items:flex-start}.shc{min-width:120px}.shn{color:var(--dim);font-size:12px;font-family:monospace;margin-bottom:4px}
.towers{display:grid;grid-template-columns:repeat(auto-fill,minmax(440px,1fr));gap:14px}
.tower{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px}.tn{font-size:19px;font-weight:700;color:var(--ac)}
.tf{color:var(--dim);font-size:13px}.tower p{margin:6px 0}.tb{font-size:13px;color:#d8c8ae}
.shots{display:flex;gap:8px;margin-top:8px;flex-wrap:wrap}.shots figure{margin:0;flex:1;min-width:200px}.shot{width:100%;border-radius:6px;border:1px solid var(--line);display:block}
figcaption{font-size:12px;color:var(--dim)}
.mons{columns:3 380px;column-gap:14px}
.mon{break-inside:avoid;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:10px 12px;margin:0 0 14px}
.mon.boss{border-color:#7a5a30;background:#2f2218}
.mh{display:flex;gap:12px;align-items:center}.mn{font-size:17px;font-weight:700}
.spr{image-rendering:pixelated;image-rendering:crisp-edges;display:block}
.mh .spr{min-width:64px;max-width:112px;max-height:112px;object-fit:contain;background:radial-gradient(#3a2c22,transparent 70%);padding:4px}
.mh .spr.big{max-width:160px;max-height:160px}
.mon .mh{flex-wrap:wrap}.mh .spr.spa{background:none;padding:0;max-width:none;max-height:none;animation-duration:.8s!important}
.ph{width:64px;height:64px;background:#555;border-radius:6px}
.chip{display:inline-block;font-size:11px;padding:1px 7px;border-radius:9px;border:1px solid var(--line);margin:2px 4px 0 0;color:var(--dim)}
.chip.pow{color:#ffb070}.chip.fin{color:#ff8080;border-color:#804040}
.where{font-size:12px;color:var(--dim)}.md{font-size:13px;color:#e4d8c4;margin:6px 0}
.bk{display:flex;gap:8px;margin-top:6px;align-items:flex-start}.bkk{flex:0 0 74px;font-size:11px;color:var(--dim);padding-top:8px;text-transform:uppercase;letter-spacing:.03em}
.bkl{display:flex;flex-wrap:wrap;gap:8px 10px}.nob{font-size:12px;color:var(--dim)}
.items{display:grid;grid-template-columns:repeat(auto-fill,minmax(330px,1fr));gap:10px}
.item{display:flex;gap:10px;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:8px 10px}
.ii{flex:0 0 64px;display:flex;align-items:center;justify-content:center}.ic{max-width:64px;max-height:64px}
.in{font-weight:700}.ir{font-size:12px;color:var(--dim)}.id{font-size:13px;color:#e4d8c4;margin-top:3px}
.sets{display:flex;flex-wrap:wrap;gap:10px;margin-top:10px}.set{background:#2f2418;border:1px dashed var(--ac);border-radius:8px;padding:8px 12px;font-size:13px}.set b{color:var(--ac)}
.room{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:10px}
.ri{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:8px;text-align:center}
.rimg{height:130px;display:flex;align-items:flex-end;justify-content:center;background:linear-gradient(#3a2e26,#2a201a);border-radius:6px}
.rsp{max-width:100%;max-height:126px;image-rendering:pixelated}.rn{font-size:13px;font-weight:600;margin-top:5px}.rs{font-size:11px;color:var(--dim)}
footer{text-align:center;color:var(--dim);padding:30px;font-size:13px}
/* --- облачка выкриков --- */
.bub{--bb:#3a2a1e;--bf:#fbf3e3;--ink:#2b1d12;display:inline-block;position:relative;filter:drop-shadow(2px 0 0 var(--bb)) drop-shadow(-2px 0 0 var(--bb)) drop-shadow(0 2px 0 var(--bb)) drop-shadow(0 -2px 0 var(--bb)) drop-shadow(2px 3px 0 rgba(0,0,0,.35));max-width:330px}
.bub .bi{background:var(--bf);color:var(--ink);padding:6px 12px;font:600 15px/1.25 system-ui,sans-serif;border-radius:12px}
.bub.loud{--bb:#c01810;animation:pulse .5s ease-in-out infinite alternate}
.sh-spiky .bi{clip-path:polygon(0 12%,8% 0,16% 10%,26% 0,36% 10%,46% 0,56% 10%,66% 0,76% 10%,86% 0,94% 8%,100% 0,97% 30%,100% 50%,97% 70%,100% 100%,92% 92%,84% 100%,74% 90%,64% 100%,54% 90%,44% 100%,34% 90%,24% 100%,14% 90%,6% 100%,0 88%,3% 68%,0 50%,3% 30%);padding:12px 20px;border-radius:0}
.sh-cloud .bi{border-radius:999px;padding:7px 18px}
.sh-ice{--bb:#6fb6ff}.sh-ice .bi{border-radius:2px;clip-path:polygon(6px 0,calc(100% - 10px) 0,100% 8px,100% calc(100% - 5px),calc(100% - 6px) 100%,10px 100%,0 calc(100% - 9px),0 6px);background:linear-gradient(#f2fbff,#d3ecff)}
.sh-fire{--bb:#e0541a}.sh-fire .bi{border-radius:40% 40% 12px 12px/20px 20px 12px 12px;background:linear-gradient(#fff3d6,#ffd9a8)}
.sh-drip .bi{border-radius:12px 12px 8px 8px}.sh-drip .bi::after{content:"";position:absolute;left:18%;right:18%;bottom:-8px;height:10px;background:radial-gradient(circle at 15% 0,var(--bf) 4px,transparent 5px),radial-gradient(circle at 55% 0,var(--bf) 6px,transparent 7px),radial-gradient(circle at 85% 0,var(--bf) 3px,transparent 4px)}
.sh-ghost .bi{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 86%,90% 100%,80% 86%,70% 100%,60% 86%,50% 100%,40% 86%,30% 100%,20% 86%,10% 100%,0 86%);padding-bottom:12px;border-radius:0}
.sh-robot{--bb:#7d8a99}.sh-robot .bi{border-radius:2px;background:#e8eef4;box-shadow:inset 0 0 0 2px #b5c2cf;font-family:'b-pixel',monospace;font-size:11px;letter-spacing:.02em}
.sh-scroll{--bb:#8a5a2a}.sh-scroll .bi{background:#f3e2b8;border-radius:3px;box-shadow:inset 7px 0 0 #d8bb80,inset -7px 0 0 #d8bb80;padding:6px 18px}
.sh-love{--bb:#e0508a}.sh-love .bi{background:#ffe6f0;border-radius:18px}.sh-love .bi::before{content:"\2665";color:#e0508a;margin-right:5px}
.box-dark,.box-void{--bb:#8a70b0;--bf:#211a2e;--ink:#efe6ff}.box-void{--bf:#160d22}
.box-ice{--bb:#5fa8ff;--bf:#e6f5ff}.box-fire{--bb:#e86a1a;--bf:#fff0dc}.box-toxic{--bb:#56b030;--bf:#ecf9df}
.box-magic{--bb:#a050e0;--bf:#f6ecff}.box-blood{--bb:#a01010;--bf:#ffe8e4}.box-gold{--bb:#d4a020;--bf:#fff6d4}
.box-rainbow{--bb:#e050a0;animation:hue 3s linear infinite}
.box-dark .bi,.box-void .bi,.box-ice .bi,.box-fire .bi{background:var(--bf)}
.bossb .bi{font-size:16px}
.bub i{font-style:normal;display:inline-block}
.wave i{animation:wave 1.1s ease-in-out infinite;animation-delay:calc(var(--k) * -90ms)}
.shake i,.shout i{animation:shake .18s steps(2) infinite;animation-delay:calc(var(--k) * -37ms)}
.shout{color:#d01a10;font-size:19px;font-weight:900;text-transform:none}
.whisper{color:#5a4a3c;font-size:13px;font-style:italic}.box-dark .whisper,.box-void .whisper{color:#d8ccec}
.big{font-size:20px;font-weight:800}
.pulse{animation:glow 1s ease-in-out infinite alternate}
[class*=" g-"],[class^="g-"]{background-size:300% 100%;-webkit-background-clip:text;background-clip:text;color:transparent!important;animation:slide 3s linear infinite}
[class*=" g-"] i,[class^="g-"] i{background:inherit;background-size:inherit;-webkit-background-clip:text;background-clip:text}
.g-rainbow{background-image:linear-gradient(90deg,#f33,#fa3,#ee3,#3c3,#39f,#a3f,#f33)}
.g-fire{background-image:linear-gradient(90deg,#f22609,#ff8c0d,#ffd933,#ff730d,#f22609)}
.g-ice{background-image:linear-gradient(90deg,#3380f2,#73ccff,#bff2ff,#4d99f2,#3380f2)}
.g-toxic{background-image:linear-gradient(90deg,#33bf1a,#8cf21a,#1a8c33,#b3e633,#33bf1a)}
.g-magic{background-image:linear-gradient(90deg,#9933f2,#f24dbf,#4db3ff,#bf59ff,#9933f2)}
.g-blood{background-image:linear-gradient(90deg,#8c0505,#d9140d,#660005,#8c0505)}
.g-gold{background-image:linear-gradient(90deg,#b8800d,#d9a61f,#fff1b0,#d9a61f,#99660a)}
.g-void{background-image:linear-gradient(90deg,#591a80,#1a0d33,#8033b3,#591a80)}
.box-dark .g-void,.box-void .g-void{background-image:linear-gradient(90deg,#b070e0,#6a4a9a,#d0a0ff,#b070e0)}/* читаемость: на светлом облачке переливы тёмные (тот же оттенок), яркие — только на тёмном */.bub:not(.box-dark):not(.box-void) .g-rainbow{background-image:linear-gradient(90deg,#b81c1c,#b35400,#8a6a00,#1a7a1a,#1a55b0,#6a1fb0,#b81c1c)}.bub:not(.box-dark):not(.box-void) .g-fire{background-image:linear-gradient(90deg,#a81805,#c24a00,#9c5c00,#b83a00,#a81805)}.bub:not(.box-dark):not(.box-void) .g-ice{background-image:linear-gradient(90deg,#174aa8,#1d6496,#2a5a8f,#174aa8)}.bub:not(.box-dark):not(.box-void) .g-toxic{background-image:linear-gradient(90deg,#1c6e0e,#3a6e0a,#12561f,#1c6e0e)}.bub:not(.box-dark):not(.box-void) .g-magic{background-image:linear-gradient(90deg,#641caa,#a81c74,#1c62a8,#7f2ab3,#641caa)}.bub:not(.box-dark):not(.box-void) .g-gold{background-image:linear-gradient(90deg,#7a4e04,#966a0c,#b8892a,#966a0c,#7a4e04)}
@keyframes wave{0%,100%{transform:translateY(2px)}50%{transform:translateY(-3px)}}
@keyframes shake{0%{transform:translate(-1px,1px)}50%{transform:translate(1px,-1px)}100%{transform:translate(0,0)}}
@keyframes pulse{to{transform:scale(1.04)}}
@keyframes glow{from{opacity:1}to{opacity:.45}}
@keyframes slide{to{background-position:300% 0}}
@keyframes hue{to{filter:hue-rotate(360deg) drop-shadow(2px 0 0 var(--bb)) drop-shadow(-2px 0 0 var(--bb))}}
/* --- анимации рамок, как в игре (client/barks.lua shapeDraw) --- */
.sh-spiky .bi{animation:spk .45s linear infinite}
@keyframes spk{0%{clip-path:polygon(0% 2%,10% 12%,20% 0%,30% 12%,40% 4.6%,50% 12%,60% 2.1%,70% 12%,80% 0%,90% 12%,100% 4.5%,98.5% 25%,96% 50%,100% 75%,100% 88%,90% 97.6%,80% 88%,70% 99.9%,60% 88%,50% 95.2%,40% 88%,30% 100%,20% 88%,10% 95.8%,0% 88%,0.9% 75%,4% 50%,1.1% 25%)}25%{clip-path:polygon(0% 5%,10% 12%,20% 0.5%,30% 12%,40% 0.4%,50% 12%,60% 5%,70% 12%,80% 0.6%,90% 12%,100% 0.4%,100% 25%,96% 50%,99.4% 75%,100% 88%,90% 95%,80% 88%,70% 100%,60% 88%,50% 97%,40% 88%,30% 97.4%,20% 88%,10% 100%,0% 88%,1.2% 75%,4% 50%,0% 25%)}50%{clip-path:polygon(0% 2%,10% 12%,20% 4.6%,30% 12%,40% 0%,50% 12%,60% 1.9%,70% 12%,80% 4.7%,90% 12%,100% 0%,100% 25%,96% 50%,98.6% 75%,100% 88%,90% 98.4%,80% 88%,70% 96.1%,60% 88%,50% 100%,40% 88%,30% 95.1%,20% 88%,10% 100%,0% 88%,0% 75%,4% 50%,0% 25%)}75%{clip-path:polygon(0% 0%,10% 12%,20% 3.5%,30% 12%,40% 3.6%,50% 12%,60% 0%,70% 12%,80% 3.4%,90% 12%,100% 3.6%,99.8% 25%,96% 50%,100% 75%,100% 88%,90% 100%,80% 88%,70% 95.7%,60% 88%,50% 99%,40% 88%,30% 98.6%,20% 88%,10% 96%,0% 88%,0% 75%,4% 50%,1% 25%)}100%{clip-path:polygon(0% 2%,10% 12%,20% 0%,30% 12%,40% 4.6%,50% 12%,60% 2.1%,70% 12%,80% 0%,90% 12%,100% 4.5%,98.5% 25%,96% 50%,100% 75%,100% 88%,90% 97.6%,80% 88%,70% 99.9%,60% 88%,50% 95.2%,40% 88%,30% 100%,20% 88%,10% 95.8%,0% 88%,0.9% 75%,4% 50%,1.1% 25%)}}
.sh-ghost .bi{animation:gst 1.6s linear infinite}
@keyframes gst{0%{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 98.3%,90% 83%,80% 96.7%,70% 87.3%,60% 96%,50% 86.9%,40% 96.5%,30% 83.2%,20% 97.9%,10% 89.9%,0% 100%)}25%{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 96.4%,90% 88.6%,80% 97.8%,70% 82.2%,60% 99.8%,50% 89.9%,40% 98.1%,30% 83.1%,20% 96.6%,10% 87.1%,0% 96%)}50%{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 98.3%,90% 89%,80% 96.7%,70% 84.7%,60% 96%,50% 85.1%,40% 96.5%,30% 88.8%,20% 97.9%,10% 82.1%,0% 100%)}75%{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 96.4%,90% 83.4%,80% 97.8%,70% 89.8%,60% 99.8%,50% 82.1%,40% 98.1%,30% 88.9%,20% 96.6%,10% 84.9%,0% 96%)}100%{clip-path:polygon(0 8px,8px 0,calc(100% - 8px) 0,100% 8px,100% 98.3%,90% 83%,80% 96.7%,70% 87.3%,60% 96%,50% 86.9%,40% 96.5%,30% 83.2%,20% 97.9%,10% 89.9%,0% 100%)}}
.sh-cloud{animation:bob 2.4s ease-in-out infinite}.sh-cloud .bi{animation:puff 3s ease-in-out infinite}
@keyframes bob{50%{transform:translateY(-2px)}}
@keyframes puff{0%,100%{border-radius:999px 940px 999px 900px}50%{border-radius:900px 999px 920px 999px;transform:scale(1.02,.97)}}
.sh-fire::before{content:"";position:absolute;left:4px;right:4px;top:-11px;height:14px;background:var(--bf);clip-path:polygon(0 100%,4% 30%,9% 100%,15% 10%,21% 100%,28% 40%,34% 100%,41% 0,48% 100%,55% 35%,61% 100%,68% 5%,75% 100%,82% 30%,88% 100%,94% 15%,100% 100%);animation:flame .35s steps(3) infinite;transform-origin:bottom}
@keyframes flame{0%{transform:scaleY(1)}33%{transform:scaleY(.65) translateX(1px)}66%{transform:scaleY(1.2) translateX(-1px)}}
.sh-drip .bi::after{animation:drip 2s ease-in infinite;transform-origin:top}
@keyframes drip{0%{transform:scaleY(.4);opacity:1}80%{transform:scaleY(1.6);opacity:1}100%{transform:scaleY(1.7);opacity:0}}
.sh-ice .bi{position:relative;overflow:hidden}.sh-ice .bi::after{content:"";position:absolute;inset:0;background:linear-gradient(105deg,transparent 40%,rgba(255,255,255,.85) 50%,transparent 60%);background-size:300% 100%;animation:glint 2.6s linear infinite}
@keyframes glint{from{background-position:150% 0}to{background-position:-150% 0}}
.sh-ice::after{content:"";position:absolute;left:10%;right:10%;bottom:-9px;height:10px;background:var(--bf);clip-path:polygon(0 0,6% 100%,12% 0,22% 0,30% 70%,38% 0,50% 0,58% 100%,66% 0,78% 0,85% 60%,92% 0,100% 0)}
.sh-love .bi::before{display:inline-block;animation:beat .6s ease-in-out infinite}
@keyframes beat{0%,100%{transform:scale(1)}30%{transform:scale(1.35)}50%{transform:scale(.95)}}
.sh-robot .bi::after{content:"_";margin-left:2px;animation:blink 1s steps(1) infinite}
@keyframes blink{50%{opacity:0}}
.sh-scroll{animation:sway 3s ease-in-out infinite}@keyframes sway{50%{transform:rotate(-1deg)}}
.box-fire .bi,.box-ice .bi,.box-toxic .bi,.box-magic .bi,.box-blood .bi,.box-gold .bi,.box-dark .bi,.box-void .bi{background-image:linear-gradient(120deg,var(--bf),color-mix(in srgb,var(--bf) 82%,var(--bb)),var(--bf));background-size:300% 100%;animation:bgflow 4s linear infinite}
.sh-spiky.box-fire .bi,.sh-spiky.box-blood .bi{animation:spk .45s linear infinite,bgflow 4s linear infinite}
.sh-ghost.box-dark .bi,.sh-ghost.box-void .bi{animation:gst 1.6s linear infinite,bgflow 4s linear infinite}
@keyframes bgflow{to{background-position:300% 0}}
.box-dark,.box-void{animation:darkb 3s ease-in-out infinite alternate}@keyframes darkb{to{--bb:#c08aff}}
.spa{display:inline-block;background-repeat:no-repeat;image-rendering:pixelated;animation-name:spa;animation-timing-function:steps(var(--n));animation-iteration-count:infinite;max-width:none!important;max-height:none!important}
@keyframes spa{to{background-position-x:var(--sw)}}
.spr.spa{padding:0!important;min-width:0!important;object-fit:initial;background-color:transparent;background-origin:border-box;box-sizing:content-box;animation-timing-function:steps(4)}
.spr.spa[style*="--n:2;"]{animation-timing-function:steps(2)}.spr.spa[style*="--n:3;"]{animation-timing-function:steps(3)}.spr.spa[style*="--n:6;"]{animation-timing-function:steps(6)}.spr.spa[style*="--n:8;"]{animation-timing-function:steps(8)}
/* бегущий край: зубцы крика и волна призрака скроллятся по контуру */
.sh-spiky .bi,.sh-spiky.box-fire .bi,.sh-spiky.box-blood .bi{clip-path:none!important;border-radius:2px;position:relative;padding:8px 16px}
.sh-spiky .bi{animation:none}.sh-spiky.box-fire .bi,.sh-spiky.box-blood .bi{animation:bgflow 4s linear infinite}
.sh-spiky .bi::before,.sh-spiky .bi::after{content:"";position:absolute;left:0;right:0;height:10px;background:var(--bf);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='10'%3E%3Cpolygon points='0,10 8,0 16,10'/%3E%3C/svg%3E") 0 0/16px 10px repeat-x;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='10'%3E%3Cpolygon points='0,10 8,0 16,10'/%3E%3C/svg%3E") 0 0/16px 10px repeat-x;animation:runx .45s linear infinite}
.sh-spiky .bi::before{top:-9px}
.sh-spiky .bi::after{bottom:-9px;transform:scaleY(-1);animation-direction:reverse}
.sh-spiky::before,.sh-spiky::after{content:"";position:absolute;top:0;bottom:0;width:8px;background:var(--bf);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='8' height='14'%3E%3Cpolygon points='8,0 0,7 8,14'/%3E%3C/svg%3E") 0 0/8px 14px repeat-y;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='8' height='14'%3E%3Cpolygon points='8,0 0,7 8,14'/%3E%3C/svg%3E") 0 0/8px 14px repeat-y;animation:runy .45s linear infinite}
.sh-spiky::before{left:-7px}
.sh-spiky::after{right:-7px;transform:scaleX(-1);animation-direction:reverse}
@keyframes runx{to{-webkit-mask-position:16px 0;mask-position:16px 0}}
@keyframes runy{to{-webkit-mask-position:0 14px;mask-position:0 14px}}
.sh-ghost .bi,.sh-ghost.box-dark .bi,.sh-ghost.box-void .bi{clip-path:none!important;border-radius:8px 8px 0 0;position:relative;padding-bottom:6px}
.sh-ghost .bi{animation:none}.sh-ghost.box-dark .bi,.sh-ghost.box-void .bi{animation:bgflow 4s linear infinite}
.sh-ghost .bi::after{content:"";position:absolute;left:0;right:0;bottom:-8px;height:9px;background:var(--bf);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='9'%3E%3Cpath d='M0,0 H16 V2 A8,7 0 0 1 0,2 Z'/%3E%3C/svg%3E") 0 0/16px 9px repeat-x;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='9'%3E%3Cpath d='M0,0 H16 V2 A8,7 0 0 1 0,2 Z'/%3E%3C/svg%3E") 0 0/16px 9px repeat-x;animation:runx 1.2s linear infinite}
/* призрак: волна по всем сторонам; облачко мыслей: клубы по всем сторонам */
.sh-ghost .bi,.sh-ghost.box-dark .bi,.sh-ghost.box-void .bi{border-radius:0!important;padding:6px 14px}
.sh-ghost .bi::before{content:"";position:absolute;left:0;right:0;top:-8px;height:9px;background:var(--bf);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='9'%3E%3Cpath d='M0,9 H16 V7 A8,7 0 0 0 0,7 Z'/%3E%3C/svg%3E") 0 0/16px 9px repeat-x;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='9'%3E%3Cpath d='M0,9 H16 V7 A8,7 0 0 0 0,7 Z'/%3E%3C/svg%3E") 0 0/16px 9px repeat-x;animation:runx 1.2s linear infinite reverse}
.sh-ghost::before,.sh-ghost::after{content:"";position:absolute;top:0;bottom:0;width:9px;background:var(--bf);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='9' height='16'%3E%3Cpath d='M0,0 V16 H2 A7,8 0 0 0 2,0 Z'/%3E%3C/svg%3E") 0 0/9px 16px repeat-y;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='9' height='16'%3E%3Cpath d='M0,0 V16 H2 A7,8 0 0 0 2,0 Z'/%3E%3C/svg%3E") 0 0/9px 16px repeat-y;animation:runy 1.2s linear infinite}
.sh-ghost::before{right:-8px}
.sh-ghost::after{left:-8px;transform:scaleX(-1);animation-direction:reverse}
.sh-ghost .bi{z-index:1}
/* по кругу по часовой: верх → вправо, правый край → вниз, низ → влево, левый край → вверх */
.sh-spiky .bi::before{animation:runx .45s linear infinite normal}
.sh-spiky .bi::after{animation:runx .45s linear infinite reverse}
.sh-spiky::before{animation:runy .39s linear infinite reverse}
.sh-spiky::after{animation:runy .39s linear infinite normal}
.sh-ghost .bi::before{animation:runx 1.2s linear infinite normal}
.sh-ghost .bi::after{animation:runx 1.2s linear infinite reverse}
.sh-ghost::before{animation:runy 1.2s linear infinite normal}
.sh-ghost::after{animation:runy 1.2s linear infinite reverse}
/* быстродействие: вне экрана не рисуем и не анимируем */
.bub:not(.vis),.bub:not(.vis) *,.bub:not(.vis)::before,.bub:not(.vis)::after,.bub:not(.vis) .bi::before,.bub:not(.vis) .bi::after,.spa:not(.vis){animation-play-state:paused!important}
.bub{will-change:auto}
@media (prefers-reduced-motion:reduce){*{animation:none!important}}
"""

doc = ('<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
       '<title>Глубины — что сделано</title><style>%s%s</style></head><body>%s<script>(function(){var io=new IntersectionObserver(function(es){es.forEach(function(e){e.target.classList.toggle("vis",e.isIntersecting)})},{rootMargin:"200px"});document.querySelectorAll(".bub,.spa").forEach(function(el){io.observe(el)})})()</script></body></html>') % (fontcss, CSS, "".join(body))
os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
open(args.out, "w", encoding="utf-8").write(doc)

# сверка: в данных -> на странице
bark_total = sum(len(v) for bk in BARKS.values() for k, v in bk.items() if isinstance(v, list))
print("файл: %s, %.1f МБ" % (args.out, os.path.getsize(args.out) / 1e6))
print("монстры: %d в данных -> %d на странице" % (len(ENEMIES), cnt["enemies"]))
print("боссы:   %d -> %d" % (len(BOSSES), cnt["bosses"]))
print("реплики: %d -> %d (у %d монстров/боссов; без монстра: %s)" % (bark_total, BARK_SHOWN, len(BARKS), ", ".join(orph) or "нет"))
print("предметы: %d -> %d" % (len(ITEMS), cnt["items"]))
print("вещи Комнаты: %d -> %d (снятые с выпадения, не показаны: %s)" % (len(D["room"]), cnt["room"], ", ".join(RETIRED) or "нет"))
noBark = [x for x in list(ENEMIES) + list(BOSSES) if x not in BARKS]
print("без реплик: %s" % (", ".join(noBark) or "нет"))
print("скриншоты: %d" % sum(1 for k in IMG if k[0] == "s" and IMG[k]))
for m in MISSING: print("не нашлось:", m)
