# Просмотр атласов сезона крупно: uv run --with pillow python tools/art/preview.py <id> [out_dir]
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from common import ROOT
sid = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else '/tmp'
d = os.path.join(ROOT, 'assets/seasons', sid)
for name, k in (('atlas', 4), ('room', 1)):
    p = os.path.join(d, name + '.png')
    if not os.path.exists(p): continue
    im = Image.open(p).convert('RGBA')
    bg = Image.new('RGBA', im.size, (70, 64, 80, 255)); bg.alpha_composite(im)
    bg = bg.resize((im.width * k, im.height * k), Image.NEAREST)
    o = os.path.join(out, '%s_%s.png' % (sid, name)); bg.save(o); print(o, bg.size)
