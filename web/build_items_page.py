#!/usr/bin/env python3
"""Справочник предметов docs/items.html.
Использование: python3 web/build_items_page.py <дамп items (luajit sim/itemsdump.lua)> <итоги sim/items.lua> <папка icons из --dumpicons>"""
import base64, html, os, sys

dump, sweep, icons = sys.argv[1], sys.argv[2], sys.argv[3]
items, sets = [], {}
for line in open(dump, encoding="utf-8"):
    p = line.rstrip("\n").split("\t")
    if p[0] == "I":
        items.append(dict(id=p[1], name=p[2], r=p[3], set=p[4], uniq=p[5] == "1", desc=p[6].replace("\\n", "\n")))
    elif p[0] == "S":
        sets.setdefault(p[1], {"name": p[2], "b": []})["b"].append((int(p[3]), p[4]))
base, sim = None, {}
for line in open(sweep, encoding="utf-8"):
    p = line.split()
    if len(p) == 3:
        if p[0] == "BASE": base = float(p[1])
        else: sim[p[0]] = float(p[1])
COL = {"common": "#4fc04f", "rare": "#4d99ff", "epic": "#b061ff", "legendary": "#ff8c1a", "cursed": "#d93840"}
RN = {"common": "Обычный", "rare": "Редкий", "epic": "Эпический", "legendary": "Легендарный", "cursed": "Проклятие"}
ORDER = ["common", "rare", "epic", "legendary", "cursed"]
byid = {i["id"]: i for i in items}
BUILDS = [
    ("Тень", "Любая победа даёт Скрытность, а из Скрытности атака героя бесплатна. Без брони Скрытность приходит сама — сборка играет «голой».",
     ["shadow_strike", "assassin_mark"], ["spare_armor", "dusk_cloak", "soft_boots", "shadow_hood"]),
    ("Магия", "Умение убивает монстра — мана возвращается — умение снова. Фонарь и Восковая печать превращают статусы врагов в ману.",
     ["resonance", "war_drum"], ["mana_battery", "echo", "storm_crown", "focus_lens", "overcharge", "endless_circle", "twin_rune", "lantern", "wax_seal", "philosopher_stone"]),
    ("Страж", "Броня копится от побед и отражает удары; при большой броне атаки героя ничего не стоят.",
     ["mirror_shield", "fortress"], ["bone_ward", "quiver", "living_armor", "anvil", "spiked_armor", "aegis", "iron_will", "thorn_ring"]),
    ("Клинки", "Каждая вторая победа кладёт клинок, клинок бьёт всех видимых — и эти падения тоже победы. Метеорит оставляет клинки.",
     ["soul_forge", "blade_dance"], ["whetstone", "meteor", "hungry_blade", "frost_amulet", "reaper_scythe", "crystal_ball"]),
    ("Торговец", "Победы приносят золото, золото усиливает умения и клинки и платит за умение вместо маны.",
     ["greed", "gilded_edge"], ["midas_hand", "mercenary_scales", "golden_idol", "piggy", "copper_bell", "tracker_cloak"]),
    ("Яд", "Флакон и лужи дают Яд, Яд на себе ослабляет монстров, даёт броню и усиливает клинки.",
     ["venom_vial", "toxic_blade"], ["acid_blood", "viper_cloak", "venom_shell", "salt", "death_cap", "snake_heart", "venom_tithe"]),
    ("Кости", "Победы и ловушки дают трофеи, трофеи становятся бронёй, силой умений и оплачивают Торговца.",
     ["skull_necklace", "bone_broker"], ["rabbit_foot", "bone_crown", "old_map", "soul_harvester", "quiver"]),
    ("Великан", "Копить макс. здоровье: Шлем великана гасит удары, Медный колокольчик платит за каждую единицу.",
     ["giant_helm", "phylactery"], ["thick_skin", "titan_belt", "leather_cap", "soul_jar", "dragon_liver", "copper_bell", "second_wind"]),
    ("Грех", "Проклятые предметы мешают, но Грех превращает их в золото, трофеи, здоровье и урон.",
     ["pact", "sin_price"], ["sin_ledger", "black_candle"]),
    ("Кровь", "Лечение за победы и умения; Ритуальный кинжал и Кровавая печать платят здоровьем, Топор берсерка любит раны.",
     ["vampire_fang", "leech_rune"], ["blood_seal", "ritual_dagger", "berserker_axe", "blood_trophy", "dragon_heart", "abundance_cup"]),
]

def icon_css(i):
    f = os.path.join(icons, i["id"] + ".png")
    if not os.path.exists(f): return ""
    b = base64.b64encode(open(f, "rb").read()).decode()
    return ".i-%s{background-image:url(data:image/png;base64,%s)}" % (i["id"], b)

def chip(id_):
    i = byid.get(id_)
    if not i: return ""
    return '<a class="chip" href="#%s" style="color:%s"><i class="ic i-%s"></i>%s</a>' % (i["id"], COL[i["r"]], i["id"], html.escape(i["name"]))

def pct(id_):
    if id_ not in sim or base is None: return ""
    d = round((sim[id_] - base) * 100)
    return " · в симуляции %+d%%" % d

css = "\n".join(icon_css(i) for i in items)
out = ["""<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Глубины — предметы</title><style>
body{background:#0d0b10;color:#d8d2c8;font:15px/1.45 -apple-system,Segoe UI,Roboto,sans-serif;margin:0;padding:16px;max-width:980px;margin:auto}
h1{font-size:26px;color:#f0c870;margin:8px 0}h2{color:#f0c870;font-size:20px;margin:28px 0 10px}
p.lead{color:#9a948a;margin:4px 0 14px}
.filters{position:sticky;top:0;background:#0d0b10;padding:8px 0;z-index:2;display:flex;flex-wrap:wrap;gap:6px}
.filters input{flex:1 1 200px;background:#1a161f;border:1px solid #3a3242;color:#eee;padding:7px 10px;border-radius:8px;font-size:15px}
.filters button{background:#1a161f;border:1px solid #3a3242;color:#ccc;padding:6px 10px;border-radius:8px;cursor:pointer}
.filters button.on{border-color:#f0c870;color:#f0c870}
.item{display:flex;gap:12px;padding:12px 0;border-bottom:1px solid #221d28}
.icon{width:48px;height:48px;image-rendering:pixelated;border:2px solid;border-radius:50%;background-color:#1a161f;background-position:center;background-size:32px;background-repeat:no-repeat;flex:none}
.head{display:flex;flex-wrap:wrap;gap:4px 10px;align-items:baseline}.name{font-weight:700;font-size:17px}.meta{color:#8a847a;font-size:13px}
.desc{margin:3px 0 6px;white-space:pre-line}.row{margin:3px 0;font-size:13px}.row b{color:#bfb7aa;font-weight:600;margin-right:4px}
.chip{display:inline-flex;align-items:center;gap:3px;margin:2px 8px 2px 0;text-decoration:none;white-space:nowrap}
.chip .ic{display:inline-block;width:18px;height:18px;background-position:center;background-size:16px;background-repeat:no-repeat;image-rendering:pixelated}
.build{padding:10px 0;border-bottom:1px solid #221d28}.build h3{margin:0 0 4px;font-size:17px;color:#f0d7a0}
.set{margin:6px 0}.set b{color:#f0d7a0}
.credit{color:#6d675f;font-size:12px;margin:30px 0}
""" + css + "</style></head><body>",
       "<h1>Глубины — предметы</h1>",
       '<p class="lead">%d предметов. Процент — насколько предмет, взятый с первого хода, меняет долю побед бота в симуляции (база %d%%). '
       'Сундуки и Торговец почти в половине случаев предлагают предмет из уже начатого набора.</p>' % (len(items), round((base or 0) * 100)),
       "<h2>Сборки</h2>"]
for name, text, core, sup in BUILDS:
    out.append('<div class="build"><h3>%s</h3><div>%s</div><div class="row"><b>Ядро</b> %s</div><div class="row"><b>Помогают</b> %s</div></div>'
               % (html.escape(name), html.escape(text), "".join(chip(x) for x in core), "".join(chip(x) for x in sup)))
out.append("<h2>Наборы</h2><p class=\"lead\">Разные предметы одного набора дают бонусы.</p>")
for sid, s in sorted(sets.items(), key=lambda kv: kv[1]["name"]):
    members = [i for i in items if i["set"] == sid]
    bon = "; ".join("%d предмета: %s" % (n, html.escape(d)) for n, d in sorted(s["b"]))
    out.append('<div class="set"><b>%s</b> — %s<div class="row">%s</div></div>' % (html.escape(s["name"]), bon, "".join(chip(i["id"]) for i in members)))
out.append('<h2>Все предметы</h2><div class="filters"><input id="q" placeholder="Поиск">'
           + '<button class="on" data-f="all">Все</button>' + "".join('<button data-f="%s">%s</button>' % (r, RN[r]) for r in ORDER) + "</div><div>")
for r in ORDER:
    for i in sorted([x for x in items if x["r"] == r], key=lambda x: x["name"]):
        meta = RN[r]
        if i["set"]: meta += " · набор «%s»" % sets[i["set"]]["name"]
        meta += " · уникальный" if i["uniq"] else " · копии складываются"
        meta += pct(i["id"])
        rows = ""
        if i["set"]:
            mates = [x["id"] for x in items if x["set"] == i["set"] and x["id"] != i["id"]]
            rows += '<div class="row"><b>Набор</b> %s</div>' % "".join(chip(x) for x in mates)
        if r == "cursed":
            rows += '<div class="row"><b>Окупается с</b> %s</div>' % "".join(chip(x) for x in ["sin_price", "black_candle", "pact"])
        t = (i["name"] + " " + i["desc"]).lower().replace("\n", " ")
        out.append('<section class="item" id="%s" data-r="%s" data-t="%s"><i class="icon i-%s" style="border-color:%s"></i>'
                   '<div class="body"><div class="head"><span class="name" style="color:%s">%s</span><span class="meta">%s</span></div>'
                   '<div class="desc"%s>%s</div>%s</div></section>'
                   % (i["id"], r, html.escape(t), i["id"], COL[r], COL[r], html.escape(i["name"]), meta,
                      ' style="color:#ff7a7a"' if r == "cursed" else "", html.escape(i["desc"]), rows))
out.append("</div>")
out.append('<p class="credit">Иконки предметов: Joe Williamson, «Roguelike/RPG Items», CC BY-SA 3.0.</p>')
out.append("""<script>
let f='all';const q=document.getElementById('q');
function upd(){const s=q.value.toLowerCase();document.querySelectorAll('.item').forEach(e=>{e.style.display=((f==='all'||e.dataset.r===f)&&(!s||e.dataset.t.includes(s)))?'':'none'})}
q.oninput=upd;document.querySelectorAll('.filters button').forEach(b=>b.onclick=()=>{f=b.dataset.f;document.querySelectorAll('.filters button').forEach(x=>x.classList.toggle('on',x===b));upd()});
</script></body></html>""")
open("docs/items.html", "w", encoding="utf-8").write("\n".join(out))
print("ok", len(items))
