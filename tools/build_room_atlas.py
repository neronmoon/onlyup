import sys, os, json
from PIL import Image
root, lst, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]
items = json.load(open(lst))
ims = []
for name, rel in items:
    im = Image.open(os.path.join(root, rel)).convert('RGBA')
    # пак нарисован в масштабе 3: возвращаем родные пиксели
    im = im.resize((max(1, im.width // 3), max(1, im.height // 3)), Image.NEAREST)
    bb = im.getbbox()
    ox = oy = 0
    if bb:
        ox, oy = bb[0], bb[1]
        im = im.crop(bb)
    ims.append((name, im, ox, oy))
# сортировка по высоте для плотной упаковки
ims.sort(key=lambda t: -t[1].height)
W = 1024
x = y = rowh = 0
pos = []
for name, im, ox, oy in ims:
    if x + im.width > W: x = 0; y += rowh + 1; rowh = 0
    pos.append((name, x, y, im, ox, oy)); x += im.width + 1; rowh = max(rowh, im.height)
H = y + rowh
atlas = Image.new('RGBA', (W, H))
os.makedirs(out_dir, exist_ok=True)
with open(os.path.join(out_dir, 'atlas.txt'), 'w') as f:
    for name, px, py, im, ox, oy in pos:
        atlas.paste(im, (px, py))
        f.write('%s %d %d %d %d %d %d\n' % (name, px, py, im.width, im.height, ox, oy))
atlas.save(os.path.join(out_dir, 'atlas.png'))
print(len(pos), W, H)
