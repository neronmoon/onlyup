#!/usr/bin/env python3
# Страница со всеми вещами Комнаты: docs/room-items.html.
# Картинки — CSS-спрайты из assets/room/atlas.png (атлас в репозиторий не попадает: он из лицензированного пака).
# Запуск: python3 tools/build_room_page.py
import os, re, html
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spr = {}
for l in open(os.path.join(ROOT, 'assets/room/atlas.txt')):
    p = l.split()
    if len(p) >= 5: spr[p[0]] = tuple(map(int, p[1:5]))
items = []
for l in open(os.path.join(ROOT, 'core/data/room.lua'), encoding='utf-8'):
    m = re.search(r'\{ id = "(\w+)",(.*)\},?\s*$', l)
    if not m or 'name = ' not in l: continue
    it = {'id': m.group(1)}
    for k, v in re.findall(r'(\w+) = "([^"]*)"', m.group(2)): it[k] = v
    for k, v in re.findall(r'(\w+) = (\d+)', m.group(2)): it[k] = int(v)
    for k in ('back', 'backSwap', 'oneSide', 'retired'): it[k] = (k + ' = true') in m.group(2)
    items.append(it)
SRC = [('dungeon', 'Подземелье', 'Башня и Бесконечная башня'),
       ('ny_forest', 'Новогодний', 'Заснеженный лес'),
       ('ny_caves', 'Новогодний', 'Ледяные пещеры'),
       ('ny_workshop', 'Новогодний', 'Мастерская игрушек')]
RAR = {'common': ('Обычная', '#cfcfcf'), 'rare': ('Редкая', '#5aa0ff'), 'gold': ('Золотая', '#f0b93a')}
KIND = {'floor': 'на пол', 'small': 'мелочь (на пол или стол)', 'carpet': 'ковёр', 'wall': 'на стену', 'garland': 'гирлянда'}
S = 2  # масштаб пикселей
def views(it):
    if it['kind'] in ('wall', 'garland') or it['oneSide']: order = ['_l']
    elif it['back']: order = ['_l', '_r', '_bl', '_br'] if it['backSwap'] else ['_l', '_r', '_br', '_bl']
    else: order = ['_l', '_r']
    out = []
    for suf in order:
        k = it['id'] + suf
        if k not in spr: continue
        x, y, w, h = spr[k]
        out.append('<i style="width:%dpx;height:%dpx;background-position:-%dpx -%dpx"></i>' % (w * S, h * S, x * S, y * S))
    return out
AW = 1024
rows = []
total = 0
for src, season, level in SRC:
    group = [it for it in items if it.get('src') == src]
    group.sort(key=lambda it: (['common', 'rare', 'gold'].index(it.get('rarity', 'common')), it['name']))
    cards = []
    for it in group:
        rn, rc = RAR.get(it.get('rarity'), ('?', '#888'))
        v = views(it)
        note = []
        if it['retired']: note.append('больше не падает')
        if len(v) == 4: note.append('4 стороны')
        elif len(v) == 2: note.append('2 стороны')
        if not v: note.append('НЕТ КАРТИНКИ')
        if not it['retired']: total += 1
        cards.append('<div class="c%s"><div class="v">%s</div><b>%s</b><span style="color:%s">%s</span><small>%s · %d×%d%s</small></div>' % (
            ' off' if it['retired'] else '', ''.join(v), html.escape(it['name']), rc, rn,
            KIND.get(it['kind'], it['kind']), it.get('w', 1), it.get('d', 1), (' · ' + ', '.join(note)) if note else ''))
    rows.append('<h2>%s · %s <em>%d</em></h2><div class="g">%s</div>' % (season, level, len([i for i in group if not i['retired']]), ''.join(cards)))
H = os.popen('python3 -c "from PIL import Image; print(Image.open(\'%s\').height)"' % os.path.join(ROOT, 'assets/room/atlas.png')).read().strip() or '1024'
page = '''<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Глубины — вещи Комнаты</title><style>
body{margin:0;padding:16px 20px 40px;background:#15131a;color:#e8e2d6;font:14px/1.35 -apple-system,system-ui,sans-serif}
h1{font:600 24px Georgia,serif;color:#e6c27a;margin:4px 0 2px}p.s{color:#9a93a6;margin:0 0 10px}
h2{font:600 18px Georgia,serif;color:#e6c27a;margin:26px 0 10px}h2 em{font-style:normal;color:#9a93a6;font-size:14px}
.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:10px}
.c{background:#201d27;border-radius:10px;padding:10px;display:flex;flex-direction:column;gap:2px}
.c.off{opacity:.45}.c b{font-weight:600}.c small{color:#9a93a6}
.v{display:flex;gap:8px;align-items:flex-end;justify-content:center;min-height:110px;background:#2a2633;border-radius:6px;padding:6px;margin-bottom:6px;flex-wrap:wrap}
.v i{display:block;background:url(../assets/room/atlas.png) no-repeat;background-size:%dpx %spx;image-rendering:pixelated}
</style></head><body><h1>Вещи Комнаты</h1><p class="s">%d вещей падают с финальных боссов. У вещей с 4 сторонами показаны все повороты по порядку кнопки «Повернуть».</p>%s</body></html>''' % (AW * S, int(H) * S, total, ''.join(rows))
open(os.path.join(ROOT, 'docs/room-items.html'), 'w', encoding='utf-8').write(page)
print('items', len(items), 'active', total)
