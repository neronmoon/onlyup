import sys, os
from PIL import Image
DL, out_png, out_txt = sys.argv[1], sys.argv[2], sys.argv[3]
frames = []  # (name, Image)
def union_crop(ims):
    box = None
    for im in ims:
        b = im.getbbox()
        if not b: continue
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return [im.crop(box) for im in ims]
def add(name, ims):
    ims = union_crop(ims)
    if len(ims) == 1: frames.append((name, ims[0]))
    else:
        for i, im in enumerate(ims): frames.append(('%s_anim_f%d' % (name, i), im))
we = Image.open(os.path.join(DL, 'althaj/WinterEnemies.png')).convert('RGBA')
c = we.width // 2
# ny_snowkid, ny_elf, ny_present, ny_popsicle, ny_ginger, ny_slime, ny_krampling, ny_snowball, ak_gift, ak_tree —
# свой арт в стиле 0x72 (assets/own, tools/own_art.py): паковые версии выбивались по стилю и плотности пикселя
OWN = os.path.join(sys.argv[4], 'assets/own')
def own(name):
    fs = sorted((f for f in os.listdir(OWN) if f.startswith(name + '_') and f[len(name) + 1:-4].isdigit()), key=lambda f: int(f[len(name) + 1:-4]))
    add(name, [Image.open(os.path.join(OWN, f)).convert('RGBA') for f in fs])
for name in ('ny_snowkid', 'ny_elf', 'ny_present', 'ny_popsicle', 'ny_ginger', 'ny_slime', 'ny_krampling', 'ny_snowball', 'ak_gift', 'ak_tree'):
    own(name)
ad = os.path.join(DL, 'admurin85/Monster_Pack_85/Monster Pack 85 (Event 3)/Spritesheets')
for name, f in []:
    im = Image.open(os.path.join(ad, f)).convert('RGBA')
    add(name, [im.crop((i*128, 0, (i+1)*128, 128)) for i in range(4)])
# снеговик Colorsqueaks: первая полоса, кадры режем по пустым столбцам
sm = Image.open(os.path.join(DL, 'colorsq/Snowman_SpriteSheet_Colorsqueaks.png')).convert('RGBA')
band = sm.crop((0, 0, sm.width, sm.height))
# найти первую строку спрайтов: по пустым строкам
a = band.getchannel('A')
rows = [any(a.getpixel((x, y)) > 0 for x in range(band.width)) for y in range(band.height)]
y0 = rows.index(True); y1 = y0
while y1 < len(rows) and rows[y1]: y1 += 1
strip = band.crop((0, y0, band.width, y1))
sa = strip.getchannel('A')
cols = [any(sa.getpixel((x, y)) > 0 for y in range(strip.height)) for x in range(strip.width)]
segs, x = [], 0
while x < len(cols):
    if cols[x]:
        s = x
        while x < len(cols) and cols[x]: x += 1
        segs.append((s, x))
    else: x += 1
# снеговик Colorsqueaks заменён своим (ny_snowball)
ak = os.path.join(DL, 'akari/Christmas_icon_pack/Christmas icon pack/16x16')
for name, f in [('ak_snowflake', 'snowflake.png'), ('ak_mistletoe', 'mistletoe.png'), ('ak_drum', 'drum.png'), ('ak_star', 'star.png'),
                ('ak_candy', 'Candy cane.png'), ('ak_gift2', 'gift 2.png'), ('ak_trumpet', 'trumpet.png'),
                ('ak_hat', 'Christmas hat.png')]:
    add(name, [Image.open(os.path.join(ak, f)).convert('RGBA')])
# 0x72 в зимних тонах: яркость -> градиент палитры (умножение цвета не делает зелёного огра белым)
T72 = os.path.join(sys.argv[4], 'assets/0x72')
tset = Image.open(os.path.join(T72, 'tileset.png')).convert('RGBA')
rects = {}
for line in open(os.path.join(T72, 'tile_list.txt')):
    p = line.split()
    if len(p) >= 5: rects[p[0]] = tuple(int(v) for v in p[1:5])
def frames72(base):
    out = []
    for pat in ('%s_idle_anim_f%d', '%s_anim_f%d'):
        i = 0
        while (pat % (base, i)) in rects:
            x, y, w, h = rects[pat % (base, i)]; out.append(tset.crop((x, y, x + w, y + h))); i += 1
        if out: return out
    return out
PAL = {
  'ice':   [(0.08, 0.1, 0.2), (0.35, 0.55, 0.8), (0.75, 0.9, 1.0), (1, 1, 1)],
  'snow':  [(0.12, 0.14, 0.22), (0.55, 0.65, 0.8), (0.88, 0.93, 1.0), (1, 1, 1)],
  'deep':  [(0.04, 0.06, 0.18), (0.15, 0.3, 0.65), (0.45, 0.7, 1.0), (0.85, 0.95, 1)],
  'red':   [(0.12, 0.02, 0.04), (0.6, 0.1, 0.12), (0.95, 0.35, 0.25), (1, 0.9, 0.6)],
  'ginger':[(0.15, 0.07, 0.03), (0.55, 0.3, 0.12), (0.85, 0.58, 0.32), (1, 0.92, 0.8)],
  'krampus':[(0.04, 0.02, 0.02), (0.25, 0.1, 0.08), (0.6, 0.18, 0.12), (1, 0.6, 0.3)],
  'pine':  [(0.03, 0.08, 0.06), (0.12, 0.35, 0.25), (0.55, 0.8, 0.7), (0.95, 1, 1)],
}
def grad(pal, t):
    n = len(pal) - 1; t = max(0.0, min(1.0, t)); i = min(n - 1, int(t * n)); f = t * n - i
    a, b = pal[i], pal[i + 1]
    return tuple(int(255 * (a[k] + (b[k] - a[k]) * f)) for k in range(3))
def recolor(im, pal):
    im = im.copy(); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            L = (0.3 * r + 0.55 * g + 0.15 * b) / 255.0
            L = min(1.0, L * 1.35 + 0.05)
            px[x, y] = grad(pal, L) + (a,)
    return im
for name, base, pal in [
    ('ny_yeti', 'ogre', 'snow'), ('ny_frost_troll', 'ogre', 'deep'), ('ny_nutcracker', 'ogre', 'red'), ('ny_ginger_giant', 'ogre', 'ginger'),
    ('ny_ice_giant', 'big_zombie', 'ice'), ('ny_leshy', 'big_zombie', 'pine'), ('ny_blizzard_king', 'big_zombie', 'snow'),
    ('ny_ice_lord', 'big_demon', 'deep'), ('ny_krampus', 'big_demon', 'krampus'),
    ('ny_frost_rat', 'tiny_zombie', 'ice'), ('ny_ice_skel', 'skelet', 'ice'), ('ny_frost_imp', 'chort', 'ice'),
    ('ny_shaman', 'orc_shaman', 'snow'), ('ny_soldier', 'masked_orc', 'red'), ('ny_bear', 'wogol', 'ginger'), ('ny_golem', 'orc_warrior', 'deep'),
    ('ny_ice_zombie', 'ice_zombie', 'ice')]:
    fr = frames72(base)
    if fr: add(name + '_s', [recolor(f, PAL[pal]) for f in fr])
    else: print('no frames', base)

# упаковка в полосы
W = 512
x = y = rowh = 0
pos = []
for name, im in frames:
    if x + im.width > W: x = 0; y += rowh + 1; rowh = 0
    pos.append((name, x, y, im)); x += im.width + 1; rowh = max(rowh, im.height)
H = y + rowh
atlas = Image.new('RGBA', (W, H))
with open(out_txt, 'w') as f:
    for name, px, py, im in pos:
        atlas.paste(im, (px, py))
        f.write('%s %d %d %d %d\n' % (name, px, py, im.width, im.height))
atlas.save(out_png)
print(len(frames), W, H)
