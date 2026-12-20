#!/usr/bin/env python3
"""Атлас спрайтов, нарисованных вручную (tools/art/px.py).

assets/hand/src/<имя>/f0.px, f1.px, ... -> assets/hand/atlas.png + atlas.txt
(формат как у 0x72: <имя>_anim_fN x y w h). Игра грузит этот атлас последним,
так что спрайт с тем же именем заменяет сгенерированный. Кадры обрезаются по
общему bbox (анимация не прыгает) с запасом 1 px.
Запуск: tools/art/hand_build.sh (с блокировкой — несколько художников сразу)
"""
import glob, os, re, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import importlib.util
spec = importlib.util.spec_from_file_location("px", os.path.join(os.path.dirname(__file__), "px.py"))
src = open(spec.origin, encoding="utf-8").read().replace("main(sys.argv[1:])", "")
px = {}; exec(compile(src, "px.py", "exec"), px)

root = "assets/hand"
sprites = []
for d in sorted(glob.glob(os.path.join(root, "src", "*"))):
    files = sorted(glob.glob(os.path.join(d, "f*.px")), key=lambda f: int(re.search(r"f(\d+)", os.path.basename(f)).group(1)))
    if not files: continue
    ims = [px["image"](*px["load"](f)) for f in files]
    box = None
    for im in ims:
        b = im.getbbox()
        if b: box = b if not box else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    x0, y0, x1, y1 = box[0] - 1, box[1] - 1, box[2] + 1, box[3] + 1
    sprites.append((os.path.basename(d), [im.crop((x0, y0, x1, y1)) for im in ims]))
# раскладка рядами не шире MAXW (текстура на телефоне — до 4096).
# Два атласа: assets/hand — Подземелье (в обе версии), assets/hand_friends — сезоны (mg_, vd_, dr_, ny_), только friends.
MAXW = 2048
FRIENDS = ("h_mg_", "h_vd_", "h_dr_", "h_ny_")
def pack(out, group):
  if not group:
    for f in ("atlas.png", "atlas.txt"):
      p = os.path.join(out, f)
      if os.path.exists(p): os.remove(p)
    return
  os.makedirs(out, exist_ok=True)
  pos = []; x = y = rowh = 0
  for name, fr in group:
    need = sum(f.width + 2 for f in fr)
    if x and x + need > MAXW: x, y, rowh = 0, y + rowh + 2, 0
    for i, f in enumerate(fr):
      pos.append((name, i, f, x, y)); x += f.width + 2; rowh = max(rowh, f.height)
  W = max(p[3] + p[2].width for p in pos); H = y + rowh
  atlas = Image.new("RGBA", (W, H)); lines = []
  for name, i, f, x, y in pos:
    atlas.paste(f, (x, y)); lines.append(f"{name}_anim_f{i} {x} {y} {f.width} {f.height}")
  atlas.save(os.path.join(out, "atlas.png"))
  open(os.path.join(out, "atlas.txt"), "w").write("\n".join(lines) + "\n")
  print(out, len(group), "спрайтов,", len(lines), "кадров, атлас", W, "x", H)
pack("assets/hand", [s for s in sprites if not s[0].startswith(FRIENDS)])
pack("assets/hand_friends", [s for s in sprites if s[0].startswith(FRIENDS)])
