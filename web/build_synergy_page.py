#!/usr/bin/env python3
"""Матрица синергий предметов docs/synergy.html.
Использование: python3 web/build_synergy_page.py <дамп items (luajit sim/itemsdump.lua)> [docs/items.html — оттуда берутся иконки]
Каждый предмет размечен: что он ДАЁТ (P) и чем ПИТАЕТСЯ (C) или чему МЕШАЕТ (X). Пара синергирует, если один
даёт то, чем питается другой; конфликтует, если один даёт то, чему другой мешает. Текст ячейки собирается из фраз."""
import html, json, re, sys

dump = sys.argv[1]
items_html = sys.argv[2] if len(sys.argv) > 2 else "docs/items.html"
items, sets = [], {}
for line in open(dump, encoding="utf-8"):
    p = line.rstrip("\n").split("\t")
    if p[0] == "I":
        items.append(dict(id=p[1], name=p[2], r=p[3], set=p[4], desc=p[6].replace("\\n", "\n")))
    elif p[0] == "S":
        sets.setdefault(p[1], {"name": p[2], "b": []})["b"].append((int(p[3]), p[4]))
byid = {i["id"]: i for i in items}

# ---------- ресурсы: как их называет производитель ----------
# T: id ресурса -> короткое имя для легенды
T = {"trophy": "трофеи", 
    "armor": "броня", "shield": "сильные щиты", "mana": "мана", "cheap": "дешёвое умение", "costly": "дорогое умение",
    "pdmg": "урон умений", "bdmg": "урон клинков", "blade": "клинки на поле", "effkill": "добивание эффектами",
    "weaken": "ослабление монстров", "kills": "больше побед", "stealth": "Скрытность", "gold": "золото",
    "cardgold": "золото с карт", "heal": "лечение", "maxhp": "макс. здоровье", "hploss": "потеря здоровья",
    "curse": "проклятие", "rows": "видимые ряды", "poisonlong": "долгий Яд", "poisonless": "меньше Яда",
    "fewrows": "меньше видимых рядов", "blind": "Слепота", "powerless": "Бессилие", "nokillmana": "нет маны за победы",
}
# P: что даёт предмет (ресурс -> как сказать «предмет …»)
P = {
 "rivets": {"shield": "усиливает щиты", "armor": "даёт броню через щиты"},
 "iron_ring": {"armor": "даёт броню в начале этажа"},
 "soft_boots": {"stealth": "даёт Скрытность в начале этажа"},
 "candle": {"mana": "добавляет ману от зелий"},
 "mana_shard": {"mana": "даёт ману в начале этажа"},
 "whetstone": {"bdmg": "усиливает клинки"},
 "throwing_knife": {"weaken": "ранит всех видимых в начале этажа", "effkill": "добивает слабых монстров"},
 "antidote_root": {"heal": "лечит при отравлении", "poisonless": "укорачивает Яд"},
 "salt": {"armor": "даёт броню при отравлении"},
 "venom_vial": {"poisonlong": "даёт Яд в начале этажа"},
 "death_cap": {"poisonlong": "удваивает Яд от луж и спор"},
 "skull_necklace": {"armor": "даёт броню за трофеи"},
 "bone_broker": {},
 "giant_helm": {},
 "sin_ledger": {"gold": "приносит золото за проклятия", "trophy": "приносит трофеи за проклятия"},
 "apple": {"heal": "лечит в начале этажа"},
 "bread": {"heal": "понемногу лечит"},
 "old_map": {"trophy": "превращает капканы и пламя в трофеи"},
 "rabbit_foot": {"trophy": "приносит трофеи за победы"},
 "bone_crown": {"trophy": "приносит трофеи за кости"},
 "soul_harvester": {"trophy": "приносит трофеи за добитых эффектами"},
 "iron_will": {"armor": "даёт броню вместо Бессилия"},
 "lantern": {"mana": "даёт ману вместо Слепоты"},
 "torch": {"armor": "даёт броню"},
 "wax_seal": {"mana": "даёт ману при Бессилии"},
 "lucky_coin": {"gold": "приносит золото", "cardgold": "добавляет золото к картам золота"},
 "coin_purse": {"gold": "приносит золото"},
 "piggy": {"gold": "приносит золото за победы"},
 "thick_skin": {"maxhp": "поднимает макс. здоровье"},
 "herbs": {"heal": "усиливает зелья здоровья"},
 "bandage": {"heal": "лечит за щиты"},
 "flask_belt": {"heal": "лечит за зелья маны"},
 "spoon": {"mana": "даёт ману за зелья здоровья"},
 "copper_bell": {"gold": "приносит золото за рост макс. здоровья"},
 "flint": {"armor": "даёт броню за клинки"},
 "quiver": {"armor": "даёт броню за победы над слабыми"},
 "venom_tithe": {"gold": "приносит золото при отравлении"},
 "leather_cap": {"maxhp": "поднимает макс. здоровье", "armor": "даёт немного брони"},
 "crystal_ball": {"rows": "открывает лишний ряд"},
 "dragon_liver": {"maxhp": "поднимает макс. здоровье от сердец"},
 "bone_ward": {"armor": "копит броню за победы"},
 "blood_trophy": {"heal": "лечит за победы"},
 "acid_blood": {"weaken": "ослабляет атакующих монстров"},
 "sin_price": {"cheap": "удешевляет умение за проклятия"},
 "black_candle": {"bdmg": "усиливает клинки за проклятия"},
 "echo": {"weaken": "каждым умением ранит всех видимых", "effkill": "добивает монстров умением"},
 "chain_lightning": {"weaken": "ранит соседних монстров", "effkill": "добивает соседних монстров"},
 "war_drum": {"mana": "даёт ману за победы"},
 "spiked_armor": {"weaken": "навсегда ослабляет атакующих монстров"},
 "mercenary_scales": {"gold": "приносит золото за победы"},
 "tracker_cloak": {"gold": "превращает следы в золото"},
 "abundance_cup": {"armor": "превращает лишнее лечение в броню"},
 "iron_skin": {},
 "guardian_amulet": {"armor": "даёт броню через Защиту"},
 "shadow_hood": {"stealth": "даёт Скрытность за умения"},
 "focus_lens": {"pdmg": "усиливает умения"},
 "conduit": {"armor": "даёт броню за умения"},
 "mana_battery": {"mana": "возвращает ману за умения"},
 "hungry_blade": {"heal": "лечит за добитых эффектами"},
 "hunter_bow": {"weaken": "ранит сильнейшего в начале этажа", "effkill": "добивает сильнейшего монстра"},
 "thorn_ring": {"weaken": "отвечает уроном на удары", "effkill": "добивает сильнейшего в ответ на удар"},
 "spare_armor": {"stealth": "даёт Скрытность, пока брони нет"},
 "viper_cloak": {"armor": "даёт броню под Ядом"},
 "miner_pick": {"gold": "приносит золото за сильных монстров"},
 "anvil": {"armor": "складывает щиты в большую броню"},
 "living_armor": {"armor": "копит броню за ходы без урона"},
 "meteor": {"weaken": "ранит всех видимых в начале этажа", "effkill": "добивает слабых в начале этажа", "blade": "оставляет клинки с павших"},
 "vampire_fang": {"heal": "лечит за победы"},
 "storm_crown": {"weaken": "каждым умением ранит всех видимых", "effkill": "добивает монстров умением"},
 "golden_idol": {"gold": "удваивает золото с карт"},
 "titan_belt": {"maxhp": "сильно поднимает макс. здоровье"},
 "soul_jar": {"maxhp": "растит макс. здоровье за сильных монстров"},
 "frost_amulet": {"weaken": "ранит всех видимых каждый 3-й ход", "effkill": "добивает слабых каждый 3-й ход"},
 "philosopher_stone": {"mana": "превращает лишнее лечение зелий в ману", "heal": "превращает лишнюю ману в здоровье"},
 "heavy_plate": {"shield": "сильно усиливает щиты", "armor": "даёт много брони через щиты", "costly": "делает умение дороже"},
 "resonance": {"mana": "возвращает ману за добитых умением"},
 "mirror_shield": {"weaken": "отражает удары в сильнейшего", "effkill": "добивает отражённым уроном"},
 "soul_forge": {"blade": "кладёт клинки на поле", "effkill": "добивает клинками"},
 "assassin_mark": {"stealth": "даёт Скрытность за каждую победу"},
 "ancient_tome": {"mana": "даёт ману в начале этажа"},
 "leech_rune": {"heal": "лечит за каждое умение"},
 "overcharge": {"pdmg": "сильно усиливает умения", "costly": "делает умение дороже"},
 "ritual_dagger": {"cheap": "удешевляет умение", "hploss": "отнимает здоровье за умения"},
 "endless_circle": {"cheap": "делает первое умение бесплатным"},
 "pact": {"maxhp": "поднимает макс. здоровье за проклятия"},
 "twin_rune": {"pdmg": "удваивает удар умения", "costly": "делает умение дороже"},
 "blood_seal": {"hploss": "платит здоровьем за ману"},
 "dragon_heart": {"heal": "лечит половину здоровья каждый этаж"},
 "reaper_scythe": {"effkill": "добивает монстров силой до 2"},
 "midas_hand": {"gold": "приносит много золота за победы"},
 "phylactery": {"maxhp": "растит макс. здоровье за победы"},
 "storm_eye": {"weaken": "ранит соседей при победе", "effkill": "добивает соседей при победе"},
 "fortress": {"kills": "делает атаки героя бесплатными"},
 "shadow_strike": {"kills": "делает атаки из Скрытности бесплатными"},
 "gilded_edge": {}, "greed": {}, "snake_heart": {"poisonlong": "делает Яд безопасным, его можно копить"},
 "venom_shell": {}, "toxic_blade": {}, "blade_dance": {}, "dusk_cloak": {}, "berserker_axe": {},
 "aegis": {}, "second_wind": {},
 # проклятия
 "rusty_chain": {"curse": "это проклятие", "hploss": "отнимает здоровье каждый этаж"},
 "fog_eye": {"curse": "это проклятие", "fewrows": "прячет ряд"},
 "whisper": {"curse": "это проклятие"},
 "hive": {"curse": "это проклятие", "kills": "добавляет монстров", "nokillmana": "отнимает ману за победы"},
 "holey_pocket": {"curse": "это проклятие"},
 "cracked_flask": {"curse": "это проклятие"},
 "dull_edge": {"curse": "это проклятие"},
 "leaden_heart": {"curse": "это проклятие", "costly": "делает умение дороже"},
 "bleeding": {"curse": "это проклятие", "hploss": "отнимает здоровье"},
 "brittle_bones": {"curse": "это проклятие"},
}
# C: чем предмет питается: ресурс -> (сила 1|2, как сказать «предмет …»)
C = {
 "fortress": {"armor": (2, "делает атаки героя бесплатными, пока брони не меньше силы монстра")},
 "mirror_shield": {"armor": (2, "отражает поглощённый бронёй урон в сильнейшего монстра")},
 "anvil": {"shield": (2, "складывает щиты, поэтому каждый щит даёт ещё больше")},
 "abundance_cup": {"heal": (1, "превращает лечение сверх максимума в броню")},
 "dragon_heart": {"maxhp": (2, "лечит половину максимума — чем он выше, тем больше")},
 "giant_helm": {"maxhp": (2, "ослабляет удары на 1 за каждые 10 макс. здоровья")},
 "copper_bell": {"maxhp": (2, "даёт 2 золота за каждую единицу макс. здоровья")},
 "skull_necklace": {"trophy": (2, "даёт броню за каждые 5 трофеев")},
 "bone_broker": {"trophy": (1, "позволяет платить трофеями у Торговца")},
 "sin_ledger": {"curse": (2, "приносит золото и трофеи за каждое проклятие")},
 "philosopher_stone": {"heal": (1, "превращает лечение зелий сверх максимума в ману")},
 "berserker_axe": {"hploss": (1, "снижает урон при атаке героя, когда здоровья не хватает")},
 "blood_seal": {"heal": (1, "платит здоровьем за ману, а лечение это возмещает")},
 "ritual_dagger": {"heal": (1, "отнимает здоровье за умения, а лечение это возмещает")},
 "shadow_strike": {"stealth": (2, "из Скрытности атакует без урона")},
 "gilded_edge": {"gold": (2, "превращает накопленное золото в урон умений и клинков"),
                  "blade": (1, "усиливает клинки золотом")},
 "greed": {"gold": (2, "оплачивает нехватку маны золотом"), "costly": (1, "покрывает подорожание умения золотом")},
 "golden_idol": {"cardgold": (2, "удваивает золото с карт, включая надбавку")},
 "blade_dance": {"bdmg": (2, "бьёт клинком дважды, удваивая надбавку"), "blade": (2, "заставляет каждый клинок бить дважды")},
 "whetstone": {"blade": (1, "усиливает каждый клинок")},
 "black_candle": {"blade": (1, "усиливает каждый клинок"), "curse": (2, "даёт +1 к урону клинков за каждое проклятие")},
 "toxic_blade": {"blade": (1, "добавляет клинкам урон, равный Яду"), "poisonlong": (2, "бьёт клинками сильнее, пока Яд копится")},
 "flint": {"blade": (1, "даёт броню за каждый клинок")},
 "twin_rune": {"pdmg": (2, "повторяет умение, удваивая надбавку к урону")},
 "resonance": {"pdmg": (2, "даёт ману за каждого монстра, павшего от умения: сильнее удар — больше убийств"),
               "cheap": (1, "делает цепочку умение → мана → умение короче по стоимости")},
 # всё, что срабатывает на умение, любит ману, скидки и мешает подорожанию
 **{k: {"mana": (1, v), "cheap": (1, v)} for k, v in {
   "echo": "ранит всех видимых каждым умением", "storm_crown": "бьёт монстров каждым умением",
   "shadow_hood": "даёт Скрытность за каждое 2-е умение", "conduit": "даёт броню за каждое умение",
   "mana_battery": "возвращает ману за каждое умение", "leech_rune": "лечит за каждое умение",
   "focus_lens": "усиливает каждое умение", "overcharge": "делает умение очень сильным, но дорогим",
   "twin_rune": "повторяет каждое умение", "endless_circle": "даёт бесплатное первое умение"}.items()},
 "sin_price": {"curse": (2, "дешевеет на 1 за каждое проклятие")},
 "pact": {"curse": (2, "даёт +2 к макс. здоровью за каждое проклятие")},
 "hungry_blade": {"effkill": (2, "лечит 2 за каждого монстра, павшего не от атаки героя"), "blade": (1, "лечит за убийства клинками")},
 "soul_harvester": {"effkill": (2, "даёт трофеи за монстров, павших не от атаки героя"), "blade": (1, "даёт трофеи за убийства клинками")},
 "soul_forge": {"effkill": (1, "считает и добитых эффектами — клинки появляются чаще"),
                "kills": (2, "кладёт клинок за каждую 2-ю победу")},
 "quiver": {"weaken": (1, "даёт броню за победы над монстрами силой до 3 — ослабленные подходят"),
            "kills": (1, "даёт броню за победы")},
 "reaper_scythe": {"weaken": (2, "добивает монстров, сбитых до силы 2")},
 "thorn_ring": {"hploss": (0, "")},
 "dusk_cloak": {}, "spare_armor": {},
 "crystal_ball": {},
 # предметы, которые бьют «всех видимых» или «сильнейшего видимого», любят лишний ряд
 **{k: {"rows": (1, v)} for k, v in {
   "throwing_knife": "ранит больше монстров", "meteor": "ранит больше монстров",
   "frost_amulet": "ранит больше монстров", "hunter_bow": "выбирает цель из большего числа монстров"}.items()},
 "snake_heart": {"poisonlong": (2, "делает этот Яд безопасным — его можно копить")},
 "acid_blood": {"poisonlong": (2, "ослабляет монстров при Яде 3+")},
 "venom_shell": {"poisonlong": (2, "снижает урон при атаке героя на величину Яда")},
 "viper_cloak": {"poisonlong": (2, "даёт броню каждый ход, пока длится Яд")},
 "venom_tithe": {"poisonlong": (1, "приносит золото за каждое отравление")},
 "antidote_root": {"poisonlong": (1, "лечит при каждом отравлении")},
 "salt": {"poisonlong": (1, "даёт броню при каждом отравлении")},
}
# победы над монстром: всё, что «за каждую победу»
ONKILL = {"piggy": "приносит золото", "rabbit_foot": "приносит трофеи", "bone_ward": "копит броню",
          "blood_trophy": "лечит", "war_drum": "даёт ману", "mercenary_scales": "приносит золото",
          "miner_pick": "приносит золото за сильных", "vampire_fang": "лечит", "soul_jar": "растит макс. здоровье",
          "assassin_mark": "даёт Скрытность", "midas_hand": "приносит много золота", "phylactery": "растит макс. здоровье",
          "storm_eye": "ранит соседей"}
for k, v in ONKILL.items():
    C.setdefault(k, {})["kills"] = (1, v + " за каждую победу")
for k in ["echo", "storm_crown", "throwing_knife", "meteor", "frost_amulet", "reaper_scythe", "soul_forge"]:
    C.setdefault(k, {}).setdefault("rows", (1, "задевает больше монстров"))
C["soul_forge"]["rows"] = (1, "клинки бьют больше монстров")
for k in ["mirror_shield", "thorn_ring"]:
    pass
# X: чему предмет мешает/что ему мешает: ресурс -> (как сказать «предмет …»)
X = {
 "dusk_cloak": {"armor": "работает только пока брони нет"},
 "berserker_axe": {"heal": "слабеет, когда здоровье восполнено"},
 "living_armor": {"hploss": "копит броню только в ходы без урона"},
 "torch": {}, "salt": {}, "antidote_root": {},
 "spare_armor": {"armor": "работает только пока брони нет"},
 "snake_heart": {"poisonless": "ценен, только если Яд копится"},
 "acid_blood": {"poisonless": "требует Яд 3+"},
 "venom_shell": {"poisonless": "сильнее при большом Яде"},
 "toxic_blade": {"poisonless": "сильнее при большом Яде"},
 "viper_cloak": {"poisonless": "работает, пока длится Яд"},
 "gilded_edge": {}, "greed": {},
 "mercenary_scales": {"weaken": "платит по текущей силе монстра"},
 "midas_hand": {"weaken": "платит по текущей силе монстра"},
 "miner_pick": {"weaken": "платит только за монстров силой 6+"},
 "vampire_fang": {"weaken": "лечит по текущей силе монстра", "maxhp": ""},
 "soul_jar": {"weaken": "растёт только за монстров силой 5+"},
 "dragon_heart": {},
 **{k: {"costly": v, "nokillmana": v} for k, v in {
   "echo": "срабатывает реже, если умение дорогое", "storm_crown": "срабатывает реже, если умение дорогое",
   "shadow_hood": "срабатывает реже, если умение дорогое", "conduit": "срабатывает реже, если умение дорогое",
   "mana_battery": "срабатывает реже, если умение дорогое", "leech_rune": "срабатывает реже, если умение дорогое",
   "resonance": "крутит петлю медленнее, если умение дорогое", "endless_circle": "экономит меньше, если умение дорогое",
   "focus_lens": "срабатывает реже, если умение дорогое"}.items()},
 **{k: {"fewrows": "задевает меньше монстров"} for k in
    ["throwing_knife", "meteor", "frost_amulet", "echo", "storm_crown", "reaper_scythe", "hunter_bow", "soul_forge", "crystal_ball"]},
}
for k in ["echo", "storm_crown", "shadow_hood", "conduit", "mana_battery", "leech_rune", "resonance", "endless_circle", "focus_lens"]:
    X[k].pop("nokillmana", None)
for k in ["war_drum", "mana_shard", "ancient_tome", "resonance", "mana_battery", "echo", "storm_crown", "shadow_hood", "conduit"]:
    X.setdefault(k, {})["nokillmana"] = "без маны за победы умения реже"
# Прямые пары (по id), которые не выражаются через ресурсы: (a, b, вид, текст) — вид: 2 сильно, 1 синергия, -1 мешают
PAIRS = [
 ("wax_seal", "iron_will", -1, "Железная воля не даёт получить Бессилие, а Восковая печать даёт ману именно при Бессилии."),
 ("herbs", "cracked_flask", -1, "Треснувшая фляга режет лечение зелий и съедает надбавку Травяного сбора."),
 ("lucky_coin", "holey_pocket", -1, "Дырявый карман отнимает с карт золота больше, чем добавляет Счастливая монета."),
 ("golden_idol", "holey_pocket", -1, "Дырявый карман уменьшает золото с карт, которое Золотой идол удваивает."),
 ("rivets", "brittle_bones", -1, "Ломкие кости отнимают у щитов больше, чем добавляют Заклёпки."),
 ("heavy_plate", "brittle_bones", -1, "Ломкие кости срезают часть надбавки Тяжёлых лат к щитам."),
 ("anvil", "brittle_bones", -1, "Ломкие кости ослабляют каждый щит, который складывает Наковальня."),
 ("sin_price", "leaden_heart", 1, "Свинцовое сердце дорожает умение на 2, но как проклятие само снимает 1 через Цену греха."),
 ("shadow_strike", "dusk_cloak", 1, "Оба защищают без брони: Скрытность от Удара из тени и ослабление ударов от Плаща сумерек."),
 ("assassin_mark", "shadow_strike", 2, "Метка даёт Скрытность за победу, а из Скрытности следующая атака бесплатна — цепочка бесплатных побед."),
 ("soul_forge", "blade_dance", 2, "Кузня кладёт клинки, Танец заставляет каждый бить дважды — двойное число добиваний и новых клинков."),
 ("resonance", "mana_battery", 2, "Умение убивает → Резонанс даёт ману, Батарея возвращает ещё — умения почти бесплатны."),
 ("greed", "gilded_edge", 1, "Оба тратят и копят одно золото: Лезвие сильнее от запаса, Жадность его расходует — придётся выбирать."),
 ("snake_heart", "antidote_root", -1, "Корень укорачивает Яд, который Змеиное сердце позволяет копить."),
 ("vampire_fang", "dragon_heart", -1, "Клык вампира снижает макс. здоровье на 4, а от него зависит лечение Сердца дракона."),
 ("vampire_fang", "phylactery", 1, "Филактерия возвращает макс. здоровье, отнятое Клыком вампира."),
 ("fortress", "mirror_shield", 1, "Оба опираются на большую броню, но Крепость делает атаки героя бесплатными без поглощения — Щиту нечего отражать."),
 ("thorn_ring", "aegis", -1, "Эгида гасит первый удар — Кольцо шипов на него не ответит."),
 ("thorn_ring", "berserker_axe", 1, "Кольцо отвечает на каждый удар, а Топор как раз требует пропускать удары."),
 ("hive", "war_drum", 1, "Улей отключает ману за победы, но Боевой барабан даёт её сам — и монстров больше."),
 ("tracker_cloak", "old_map", -1, "Оба переделывают капканы и пламя: Плащ — в золото, Карта — в трофеи; срабатывает только один."),
 ("lantern", "torch", -1, "Фонарь не даёт получить Слепоту, а Факел даёт броню именно при Слепоте."),
 ("chain_lightning", "candle", 1, "Огарок делает зелья маны ценнее, а Цепная молния превращает те же зелья в урон."),
 ("spoon", "herbs", 1, "Оба усиливают зелья здоровья: лечение больше и мана сверху."),
 ("second_wind", "ritual_dagger", 0, ""),
]
missing = [i["id"] for i in items if i["id"] not in P and i["id"] not in C]
if missing: print("нет разметки:", ", ".join(missing), file=sys.stderr)

def nm(i): return byid[i]["name"]
cells = {}
def add(a, b, kind, text):
    if a == b or a not in byid or b not in byid or not text: return
    key = tuple(sorted((a, b)))
    cells.setdefault(key, []).append((kind, text))
ids = [i["id"] for i in items]
for a in ids:
    for res, pp in P.get(a, {}).items():
        for b in ids:
            if b == a: continue
            c = C.get(b, {}).get(res)
            if c and c[1]:
                add(a, b, c[0], "%s %s → %s %s." % (nm(a), pp, nm(b), c[1]))
            x = X.get(b, {}).get(res)
            if x:
                add(a, b, -1, "%s %s, а %s %s." % (nm(a), pp, nm(b), x))
for a, b, k, t in PAIRS:
    if k: add(a, b, k, t)
for i in items:
    for j in items:
        if i["id"] < j["id"] and i["set"] and i["set"] == j["set"] and i["set"] in sets:
            s = sets[i["set"]]
            add(i["id"], j["id"], 0, "Один набор «%s» — вместе приближают его бонусы." % s["name"])
# убрать дубли текста
for k in cells:
    seen, out = set(), []
    for kind, t in cells[k]:
        if t not in seen: seen.add(t); out.append((kind, t))
    cells[k] = out
def grade(lst):
    pos = max([k for k, _ in lst if k > 0], default=0)
    neg = any(k < 0 for k, _ in lst)
    if pos and neg: return "m"
    if neg: return "x"
    return {2: "s", 1: "y"}.get(pos, "t")

# порядок: по наборам/сборкам, внутри по редкости
SETORD = ["guard", "shadow", "arcane", "blades", "gold", "venom", "blood", ""]
RORD = ["common", "rare", "epic", "legendary", "cursed"]
items.sort(key=lambda i: (i["r"] == "cursed", SETORD.index(i["set"]) if i["set"] in SETORD else 9, RORD.index(i["r"]), i["name"]))
order = [i["id"] for i in items]
data = {"sets": {s["name"]: "; ".join("%d — %s" % b for b in sorted(s["b"])) for s in sets.values()}, "items": [[i["id"], i["name"], i["r"], sets.get(i["set"], {}).get("name", ""), i["desc"]] for i in items],
        "cells": {"%s|%s" % k: [grade(v), v] for k, v in cells.items()}}
icons = "\n".join(re.findall(r"\.i-[a-z_0-9]+\{background-image:url\([^)]*\)\}", open(items_html, encoding="utf-8").read()))
stats = {g: sum(1 for v in data["cells"].values() if v[0] == g) for g in "sytxm"}
lonely = [byid[i]["name"] for i in order if not any(i in k and grade(v) in "sym" for k, v in cells.items())]

page = """<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Глубины — синергии предметов</title><style>
body{background:#0d0b10;color:#d8d2c8;font:14px/1.4 -apple-system,Segoe UI,Roboto,sans-serif;margin:0}
header{padding:12px 16px}h1{font-size:22px;color:#f0c870;margin:0 0 4px}p{margin:4px 0;color:#9a948a}
.lg span{display:inline-block;margin-right:12px}.sw{display:inline-block;width:12px;height:12px;border-radius:2px;vertical-align:-1px;margin-right:4px}
.s{background:#e0a020}.y{background:#3f9a4a}.t{background:#3a3a55}.x{background:#b8323a}.m{background:linear-gradient(135deg,#3f9a4a 50%,#b8323a 50%)}
body.noset td.t{background:none}
.ctl{display:flex;gap:12px;flex-wrap:wrap;margin-top:8px;align-items:center}.ctl input#q{background:#1a161f;border:1px solid #3a3242;color:#eee;padding:6px 10px;border-radius:8px;font-size:14px;flex:0 1 260px}
.ctl label{color:#bbb;display:flex;align-items:center;gap:4px}
#gridbox{overflow:auto;height:calc(100vh - 150px);border-top:1px solid #221d28}
table{border-collapse:separate;border-spacing:0}
td,th{padding:0;width:20px;height:20px;min-width:20px}
td.c{border-right:1px solid #1b1720;border-bottom:1px solid #1b1720;cursor:default}
th{background:#0d0b10;position:sticky;z-index:2}
thead th{top:0;height:150px;vertical-align:bottom;border-bottom:1px solid #221d28}
thead th div{writing-mode:vertical-rl;transform:rotate(180deg);white-space:nowrap;font-size:11px;font-weight:400;padding:4px 0}
tbody th{left:0;text-align:right;white-space:nowrap;font-size:11px;font-weight:400;padding:0 6px;width:auto;border-right:1px solid #221d28}
thead th.corner{left:0;z-index:3}
.ic{display:inline-block;width:16px;height:16px;background-size:16px;background-repeat:no-repeat;background-position:center;image-rendering:pixelated;vertical-align:middle}
thead .ic{margin-top:4px}tbody th .ic{margin-left:4px}
td.c:hover{outline:2px solid #fff;outline-offset:-2px}
tr.hl th,th.hl{background:#2a2333}
.hide{display:none}
#tip{position:fixed;z-index:10;max-width:380px;background:#1c1722;border:1px solid #4a4055;border-radius:8px;padding:8px 10px;font-size:13px;pointer-events:none;box-shadow:0 6px 20px #000a;display:none}
#tip h3{margin:0 0 4px;font-size:14px}#tip .d{white-space:pre-line;color:#9a948a;font-size:12px;margin-bottom:6px}
#tip ul{padding-left:0;list-style:none;margin:0}#tip li{margin:4px 0;padding-left:8px;border-left:3px solid #333}
#tip li.k2{border-color:#e0a020}#tip li.k1{border-color:#3f9a4a}#tip li.k0{border-color:#3a3a55}#tip li.k-1{border-color:#b8323a}
@@icons@@
</style></head><body><header>
<h1>Синергии предметов</h1>
<p>Все предметы (@@n@@), сгруппированы по наборам. Наведите на клетку — описание пары; на название — что делает предмет.</p>
<div class="lg"><span><i class="sw s"></i>сильная связка (@@s@@)</span><span><i class="sw y"></i>синергия (@@y@@)</span><span><i class="sw t"></i>только общий набор (@@t@@)</span><span><i class="sw x"></i>мешают друг другу (@@x@@)</span><span><i class="sw m"></i>и помогают, и мешают (@@m@@)</span></div>
<p>Монстры, добитые эффектами (умения, клинки, предметы), не считаются победой: предметы «за победу» на них не срабатывают. Без единой синергии: @@lonely@@.</p>
<div class="ctl"><input id="q" placeholder="Поиск предмета…"><label><input type="checkbox" id="onlyLinked"> только связанные с найденным</label><label><input type="checkbox" id="noSet"> не показывать «только набор»</label></div>
</header><div id="gridbox"><table id="t"></table></div><div id="tip"></div>
<script>
const D=@@data@@;const COL={common:"#4fc04f",rare:"#4d99ff",epic:"#b061ff",legendary:"#ff8c1a",cursed:"#d93840"};
const N=D.items.length,byId={};D.items.forEach((it,i)=>byId[it[0]]=i);
const key=(a,b)=>a<b?a+"|"+b:b+"|"+a;
const esc=s=>s.replace(/[&<>]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;"})[c]);
const T=document.getElementById("t"),tip=document.getElementById("tip");
// верхний треугольник: строка i — предметы 0..N-2, столбец j — предметы 1..N-1, клетка только при j>i
let h='<thead><tr><th class="corner"></th>';
for(let j=1;j<N;j++){const it=D.items[j];h+='<th data-id="'+it[0]+'"><div style="color:'+COL[it[2]]+'">'+esc(it[1])+'<i class="ic i-'+it[0]+'"></i></div></th>'}
h+='</tr></thead><tbody>';
for(let i=0;i<N-1;i++){const a=D.items[i];h+='<tr><th data-id="'+a[0]+'" style="color:'+COL[a[2]]+'">'+esc(a[1])+'<i class="ic i-'+a[0]+'"></i></th>';
 for(let j=1;j<N;j++){if(j<=i){h+='<td></td>';continue}const b=D.items[j],c=D.cells[key(a[0],b[0])];
  h+='<td class="c'+(c?' '+c[0]:'')+'" data-a="'+a[0]+'" data-b="'+b[0]+'"></td>'}h+='</tr>'}
T.innerHTML=h+'</tbody>';
function title(id){const it=D.items[byId[id]];return '<span class="ic i-'+id+'"></span> <span style="color:'+COL[it[2]]+'">'+esc(it[1])+'</span>'}
function li(k,t){return '<li class="k'+k+'">'+esc(t)+'</li>'}
function pairHtml(a,b){const c=D.cells[key(a,b)];
 return '<h3>'+title(a)+' + '+title(b)+'</h3><div class="d">'+esc(D.items[byId[a]][4])+'\\n—\\n'+esc(D.items[byId[b]][4])+'</div>'+
 (c?'<ul>'+c[1].map(x=>li(x[0],x[1])).join("")+'</ul>':'<div class="d">Связи нет.</div>')}
function itemHtml(a){const it=D.items[byId[a]];let n={s:0,y:0,x:0,m:0};
 D.items.forEach(b=>{const c=b[0]!=a&&D.cells[key(a,b[0])];if(c&&c[0] in n)n[c[0]]++});
 return '<h3>'+title(a)+'</h3><div class="d">'+esc(it[4])+(it[3]?'\\nНабор «'+esc(it[3])+'»'+(D.sets[it[3]]?': '+esc(D.sets[it[3]]):''):'')+'</div>'+
  '<div class="d">Сильных связок: '+n.s+', синергий: '+n.y+', мешают: '+(n.x+n.m)+'</div>'}
function place(e){const W=innerWidth,H=innerHeight,r=tip.getBoundingClientRect();
 let x=e.clientX+14,y=e.clientY+14;if(x+r.width>W-8)x=e.clientX-r.width-14;if(y+r.height>H-8)y=Math.max(8,H-r.height-8);
 tip.style.left=Math.max(8,x)+"px";tip.style.top=y+"px"}
let hlRow=null,hlCol=null;
function clearHl(){if(hlRow)hlRow.classList.remove("hl");if(hlCol)hlCol.classList.remove("hl");hlRow=hlCol=null}
function over(e){const td=e.target.closest("td.c"),th=e.target.closest("th[data-id]");clearHl();
 if(td){hlRow=td.parentNode;hlRow.classList.add("hl");hlCol=T.tHead.rows[0].children[td.cellIndex];hlCol.classList.add("hl");
  tip.innerHTML=pairHtml(td.dataset.a,td.dataset.b)}
 else if(th)tip.innerHTML=itemHtml(th.dataset.id);
 else{tip.style.display="none";return}
 tip.style.display="block";place(e)}
T.addEventListener("mousemove",over);T.addEventListener("click",over);
T.addEventListener("mouseleave",()=>{tip.style.display="none";clearHl()});
document.getElementById("gridbox").addEventListener("scroll",()=>{tip.style.display="none"});
const q=document.getElementById("q"),only=document.getElementById("onlyLinked"),noSet=document.getElementById("noSet");
function filt(){document.body.classList.toggle("noset",noSet.checked);
 const s=q.value.trim().toLowerCase();const hit=D.items.filter(it=>s&&it[1].toLowerCase().includes(s)).map(it=>it[0]);
 const keep=new Set(D.items.map(it=>it[0]).filter(id=>!s||(only.checked?hit.includes(id)||hit.some(x=>{const c=D.cells[key(x,id)];return c&&(!noSet.checked||c[0]!="t")}):true)));
 const mark=new Set(hit);
 for(let i=0;i<N-1;i++){const id=D.items[i][0],r=T.tBody.rows[i];r.classList.toggle("hide",!keep.has(id));r.children[0].style.background=mark.has(id)?"#3a3020":""}
 for(let j=1;j<N;j++){const id=D.items[j][0],v=keep.has(id),hc=T.tHead.rows[0].children[j];hc.classList.toggle("hide",!v);hc.style.background=mark.has(id)?"#3a3020":"";
  for(const r of T.tBody.rows)r.children[j].classList.toggle("hide",!v)}}
q.oninput=filt;only.onchange=filt;noSet.onchange=filt;
</script></body></html>"""
out = page
for k, v in dict(icons=icons, n=len(items), data=json.dumps(data, ensure_ascii=False), lonely=", ".join(lonely) or "нет", **stats).items():
    out = out.replace("@@%s@@" % k, str(v))
open("docs/synergy.html", "w", encoding="utf-8").write(out)
print("docs/synergy.html: %d предметов, связей: %s" % (len(items), stats), file=sys.stderr)
print("без синергий:", ", ".join(lonely), file=sys.stderr)
