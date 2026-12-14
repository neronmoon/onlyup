#!/usr/bin/env python3
# Атлас героев из пака Superdark «16x16 Fantasy RPG Characters» (бесплатный, можно в коммерческих играх).
# python3 tools/build_heroes_atlas.py <папка "All" с кадрами> assets/heroes
# Кадры: hero_<id>_anim_f0..3 (стоит), hero_<id>_run_anim_f0..3 (идёт); все кадры одного героя обрезаны по общему bbox.
import sys, os
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
HEROES = {'exec': 'Executioner', 'archer': 'Archer', 'bishop': 'Bishop', 'king': 'King', 'mage': 'MagicShopKeeper', 'smith': 'Blacksmith'}
def frames(prefix):
    for pat in ('%s_Idle_%d.png', '%s_Idle + Walk_%d.png'):
        fs = [os.path.join(src, pat % (prefix, i)) for i in range(1, 5)]
        if all(os.path.exists(f) for f in fs): break
    idle = [Image.open(f).convert('RGBA') for f in fs]
    ws = [os.path.join(src, '%s_Walk_%d.png' % (prefix, i)) for i in range(1, 5)]
    walk = [Image.open(f).convert('RGBA') for f in ws] if all(os.path.exists(f) for f in ws) else idle
    return idle, walk
items = []
for hid, prefix in HEROES.items():
    idle, walk = frames(prefix)
    box = None
    for im in idle + walk:
        b = im.getbbox()
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    for i, im in enumerate(idle): items.append(('hero_%s_anim_f%d' % (hid, i), im.crop(box)))
    for i, im in enumerate(walk): items.append(('hero_%s_run_anim_f%d' % (hid, i), im.crop(box)))
W = sum(im.width + 1 for _, im in items); H = max(im.height for _, im in items)
atlas = Image.new('RGBA', (W, H))
os.makedirs(out, exist_ok=True)
x = 0
with open(os.path.join(out, 'atlas.txt'), 'w') as f:
    for name, im in items:
        atlas.paste(im, (x, 0)); f.write('%s %d %d %d %d\n' % (name, x, 0, im.width, im.height)); x += im.width + 1
atlas.save(os.path.join(out, 'atlas.png'))
print(len(items), W, H)
