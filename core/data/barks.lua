-- Выкрики монстров (client/barks.lua): id монстра или босса -> реплики по поводу.
--   see    — показался на поле (иногда)
--   attack — бьёт героя
--   hurt   — получил урон и жив (у боссов — каждый удар героя)
--   intro  — босс впервые виден (всегда)
--   win    — герой пал на этаже с этим боссом
-- Реплики короткие (обычно 1–4 слова), в характере монстра; шуток мало. Реплик при гибели нет.
-- Сезонные паки кладут свои в pack.barks (или прямо в описание монстра: barks = { ... }).
return {
  -- ===== Склепы =====
  rat = {
    see = { "{shake}Мясо! Мясо! Мясо!", "{whisper}Тёпленький..." },
    attack = { "{shake}Кусь! Кусь!", "Хи-хи! Кусь!" },
    hurt = { "{shake}ИИИ!", "{shout}КОРОЛЬ, СПАСИ!" },
  },
  zombie = {
    see = { "{shake,green,font=spooky}Мо-о-озги-и-и...", "{font=spooky}Э-э-э-э..." },
    attack = { "{shape=love}{wave,font=spooky}Иди сюда-а-а...", "{font=spooky}Гр-р-ам-м!" },
    hurt = { "{shape=ghost}{font=spooky}Не бо-о-ольно...", "{font=spooky}Ыэ-э-э..." },
  },
  skeleton = {
    see = { "{font=old}Стой! Кто идёт?", "{big,font=old}Пароль!" },
    attack = { "{font=old}Прохода нет!", "{shake}Клац-клац!" },
    hurt = { "{font=old}Пост не сдам", "{shake}Кости... на место!" },
  },
  bat = {
    see = { "{font=script}Больной здесь?", "{whisper,font=script}Дышите... не дышите" },
    attack = { "{whisper,font=script}Пустим кровь...", "{font=script}Это для вашего блага" },
    hurt = { "{font=script}Пациент буйный", "{font=script}Неучтиво" },
  },
  thief = {
    see = { "{wave,gold}Золотишко?..", "{whisper}Тс-с. Меня тут нет" },
    attack = { "{wave}Твоё — {gold}моё!", "{shake}Карманы выверни!" },
    hurt = { "{shake}Это не я!", "Верну! Верну!" },
  },

  -- ===== Грибные пещеры =====
  slime = {
    see = { "{shape=drip}Буль", "{shape=love}{wave,green,font=hand}Обнимемся?" },
    attack = { "{shape=drip}{shout,toxic}ХЛЮП!", "{shape=love}{toxic}Обнял!" },
    hurt = { "{shape=drip}Бульк!", "{shape=drip}{shake}Буль-буль-буль!" },
  },
  spider = {
    see = { "{font=hand}Полз-з-зу...", "{whisper}Не спеш-ш-ши" },
    attack = { "{toxic}Слизь в глаза!", "{shape=drip}Чвак" },
    hurt = { "{whisper}Тиш-ше..." },
  },
  shroom = {
    see = { "{shout,font=spooky}СЛАДОСТЬ ИЛИ ГАДОСТЬ!", "{font=spooky}Хи-хи-хи..." },
    attack = { "Споры тебе {toxic}в нос!", "{shake,font=spooky}ГАДОСТЬ!" },
    hurt = { "{shout}ТЫКВУ НЕ ТРОЖЬ!", "{font=spooky}Хи... хи..." },
  },
  goblin = {
    see = { "{shout,font=poster}НАЛЁТ!", "{wave}Есть чё?" },
    attack = { "{shout}ТЕБЕ ХАНА!", "На, получай!" },
    hurt = { "Э, ты чё?", "{shout}ПАЦАНЫ, СЮДА!" },
  },
  lizard = {
    see = { "{shape=ghost}{whisper,green}Ш-ш-ш...", "{whisper,green}Тёплая кровь-с-с..." },
    attack = { "{shake}Хвос-с-стом!", "Х-х-хап!" },
    hurt = { "{whisper,green}Отрас-с-стёт" },
  },
  slugling = {
    see = { "{font=hand}Не бей...", "{shape=drip}Плюх" },
    attack = { "{font=hand}Плюх! Прости!" },
    hurt = { "{shout}МАМА!", "{shake,font=hand}Уи-и-и!" },
  },
  crystal_slime = {
    see = { "{shape=ice}{rainbow}Динь", "{shape=ice}{wave,ice}Взгляни на себя" },
    attack = { "{shape=ice}{rainbow}Дзынь-дзынь!" },
    hurt = { "{shape=ice}{ice}Обратно!", "{shape=ice}{shake}Дзы-ы-ынь!" },
  },

  -- ===== Кузни =====
  spearman = {
    see = { "{box=fire}{shout}ВААААГХ!", "{font=poster}Человечина!" },
    attack = { "{shout}НА КОПЬЁ!", "Тыц! Тыц!" },
    hurt = { "{shake}Гр-р!", "{shout}ОРК НЕ ПАДАТЬ!" },
  },
  golem = {
    see = { "{big,font=poster}Громила тут", "{big}Ты мелкий" },
    attack = { "{shout}ГРОМИТЬ!", "{shout}ШЛЁП!" },
    hurt = { "{big}Чё, всё?", "{big}Комар, что ли?" },
  },
  imp = {
    see = { "{shape=fire}{fire}Хе-хе-хе!", "{wave}Огоньку не найдётся?" },
    attack = { "{shape=fire}Подкинем {fire}дровишек!", "{fire}Жарко? Хе-хе!" },
    hurt = { "{shake}Ай-ай-ай!", "{shake}Копыто! Копыто!" },
  },
  totem = {
    see = { "{shout}ГР-Р-Р!", "{wave,blood}Духи крови, сюда..." },
    attack = { "{box=blood}{shout}ЯРОСТЬ!", "{shake,blood}Бум. Бум. Бум" },
    hurt = { "{shout}ЗЛЮСЬ!", "{blood}Кровь — духам!" },
  },
  fiend = {
    see = { "{font=hand}Я вырасту!", "{font=hand}Хи-хи!" },
    attack = { "{shape=fire}{fire}Жжём!", "{font=hand}Я уже большой!" },
    hurt = { "{shake,font=hand}Ай, мамочки!" },
  },
  mirror_golem = {
    see = { "{shape=ice}{wave,ice,font=old}Свет мой, зеркальце...", "{shape=ice}Бей. Посмотрим" },
    attack = { "{shape=ice}{ice}Получай своё" },
    hurt = { "{shape=ice}Твоё же", "{shape=ice}{shake}Отражаю" },
  },

  -- ===== Бездна =====
  witch = {
    see = { "{whisper,green}Тина зовё-ё-ёт...", "{shape=drip}{font=spooky}Бу-уль... в трясину..." },
    attack = { "{shape=drip}{toxic}Ко дну!", "{toxic}Тиной в лицо!" },
    hurt = { "{shape=drip}Буль!", "{shape=drip}{shake}Бульк-бульк!" },
  },
  wraith = {
    see = { "{shape=ghost}{wave}У-у-у-у...", "{shout}БУ!" },
    attack = { "{shape=cloud}{whisper}Холодно-о?", "{shape=ghost}{whisper,ice}Ху-у-у..." },
    hurt = { "{shape=ghost}{whisper}Сквозь меня-а..." },
  },
  cultist = {
    see = { "{box=dark}{wave}Бездна ждёт. Бездна ждёт", "{font=old}Присоединяйся к нам" },
    attack = { "{shape=scroll}{void}Печать!", "{shout}ВО ИМЯ БЕЗДНЫ!" },
    hurt = { "{font=old}Еретик!", "{wave,void}Бездна примет меня..." },
  },
  faceless = {
    see = { "{box=dark}...", "{box=dark}{whisper}Посмотри на меня" },
    attack = { "{box=dark}{whisper}Тише", "{box=dark}{whisper}Тс-с-с" },
    hurt = { "{box=dark}...", "{box=dark}{shake}......" },
  },
  dark_elf = {
    see = { "{font=script}Чую ману. Фи", "{font=script}Магия? Уже нет" },
    attack = { "{shape=scroll}Твоя мана — {magic}моя", "{font=script}Знай своё место" },
    hurt = { "{font=script}Грязь!", "{font=script}Как ты посмел?" },
  },
  fallen = {
    see = { "{shape=cloud}{whisper}Я тоже был светом", "{whisper}Не смотри наверх" },
    attack = { "{font=old}Небо не поможет", "{shape=cloud}{whisper}Падай со мной" },
    hurt = { "{whisper}Я падал больнее" },
  },
  mirror_shade = {
    see = { "{shape=ghost}{whisper}Ты — это я", "{shape=ghost}{whisper}...это я. ...это я" },
    attack = { "{font=hand}Повторяю", "{wave}Твой удар. Мой" },
    hurt = { "Ай! {void}И тебе", "{shape=ghost}Отражаю" },
  },

  -- ===== Боссы Подземелья =====
  rat_king = {
    intro = { "{shout}НА КОЛЕНИ, МЯСО!", "{gold,font=old}Ко мне, мои упыри!" },
    attack = { "{font=old}Кланяйся королю!", "{shout}ВЗЯТЬ ЕГО!" },
    hurt = { "{shout}СТРАЖА! СТРАЖА!", "{gold,font=old}Корону поцарапал!", "{shake}Ии-и! Моя мантия!" },
    win = { "{font=old}Мясо — на кухню", "{gold,font=old}Королевский ужин!" },
  },
  colossus = {
    intro = { "{shout}ОГР ГОЛОДНЫЙ!!!", "{big}Ты... {shout}ЕДА!", "{shake}Хрум-хрум... {shout}ЕЩЁ!" },
    attack = { "{shout}ОГР ДАВИТЬ!", "{shout}ХРЯСЬ!", "{shout}БРОНЯ — ТОЖЕ ЕДА!" },
    hurt = { "{shout}ОГР ЗЛОЙ!!", "{big}Щекотно", "{shake}{blood}ГРРРАААХ!" },
    win = { "{shout}ОГР КУШАТЬ!", "{big}Хрустящий..." },
  },
  brood = {
    intro = { "{shout}КТО ТОПЧЕТ МОЁ БОЛОТО?", "{shape=drip}{toxic}Хр-р-р... Свежатинка" },
    attack = { "{shout}РАЗДАВЛЮ!", "{shout}В ТРЯСИНУ!" },
    hurt = { "{shape=drip}{wave,toxic}Отравишься", "{big}Бей-бей. Я ядовитый", "{shake,toxic}ГРРУЛЬ!" },
    win = { "{shape=drip}{toxic}Болото не отпускает", "{big}Буль. И нету" },
  },
  devourer = {
    intro = { "{shape=love}{wave,font=hand}Иди ко мне...", "{whisper}Я так голоден..." },
    attack = { "{box=blood}{shout}АМ!", "{shape=love}Ням" },
    hurt = { "{whisper}Голод сильнее", "{shake,blood}Ещё... ещё... ЕЩЁ!" },
    win = { "{whisper}Мало", "{shape=love}{whisper}Добавки..." },
  },
  forgelord = {
    intro = { "{box=fire}{font=poster}Добро пожаловать в горн", "{big,fire}В переплавку!" },
    attack = { "{box=fire}{shout}КУЙ, ПОКА ГОРЯЧО!", "{shout}ПОД МОЛОТ!" },
    hurt = { "{shape=fire}{fire}Искры! Ещё искр!", "{fire}Твоя броня — мой металл" },
    win = { "{fire}Остынь", "{box=fire}{big}Хороший слиток" },
  },
  abyss_lord = {
    intro = { "{box=void}{whisper}Наконец-то ты пришёл...", "{box=void}{font=old}Глубже пути нет" },
    attack = { "{shape=ghost}{void}Тьма", "{box=void}{whisper}Падай. Падай. Падай" },
    hurt = { "{font=old}Неплохо... для смертного", "{void}Я расту" },
    win = { "{box=void}{whisper}Ещё один", "{box=void}{void}Добро пожаловать домой" },
  },

  lich = {
    intro = { "{box=dark}{font=old}Кто тревожит мёртвых?", "{whisper,ice}Холод могилы..." },
    attack = { "{whisper,ice}Остынь", "{font=old}Ложись к остальным" },
    hurt = { "{font=old}Смерть терпелива", "{whisper}Я уже мёртв" },
    win = { "{whisper}Встанешь. Позже", "{font=old}Ещё один в склеп" },
  },

  -- ===== Новый год =====
  ny_snowkid = {
    see = { "{font=hand}Ноги вытирай!", "{shake}Ходят тут, топчут!" },
    attack = { "{shout}МЕТЛОЙ!", "Кыш! Кыш отсюда!" },
    hurt = { "{shout}НОС НЕ ТРОЖЬ!", "{shake,ice}Я ж подмёл!" },
  },
  ny_snowball = {
    see = { "{font=hand}Я маленький!", "{wave,ice,font=hand}Покатаемся?" },
    attack = { "{shout}БУХ!", "{font=hand}Кувырк!" },
    hurt = { "{shake}Рассыпаюсь!", "{font=hand}Слепи обратно!" },
  },
  ny_elf = {
    see = { "{box=blood}{shout}ЭЛЬФ В ЯРОСТИ!", "{shake}Где мой топорик?!" },
    attack = { "Ап! Капкан!", "{shout}ЗА ДЕДА!" },
    hurt = { "{shout}ЭЛЬФ ЗЛЕЕ!", "{shake}Колпачок!!" },
  },
  ny_mimic = {
    see = { "{shape=love}{wave,rainbow,font=hand}Открой меня...", "{whisper}Шурх... шурх..." },
    attack = { "{box=rainbow}{shout}СЮРПРИЗ!", "{shout}ХАМ!" },
    hurt = { "Бант не тяни!", "{shake}Обёртку порвал!" },
  },
  ny_popsicle = {
    see = { "{shape=ice}{wave,ice,font=old}Замри", "{ice,font=old}Холод, ко мне" },
    attack = { "{shout,ice}ЗАСТЫНЬ!", "Посохом — тук!" },
    hurt = { "{font=old}Дерзкий!", "{shake,ice}Мой посох!" },
  },
  ny_ginger = {
    see = { "{wave,orange,font=hand}Не догонишь!", "{font=hand}Я от бабушки ушёл!" },
    attack = { "{font=hand}Тук-тук! Ха-ха!", "{wave,orange}И от тебя уйду!" },
    hurt = { "{shout}ТОЛЬКО НЕ ПУГОВКИ!", "{shake}Крошусь!" },
  },
  ny_slime = {
    see = { "{shape=drip}Буль", "{shape=drip}Хлюп. С праздником" },
    attack = { "{shape=drip}{toxic}Чвак!" },
    hurt = { "{shape=drip}Колпак не трожь!", "{shape=drip}{shake}Бульк!" },
  },
  ny_krampling = {
    see = { "{box=fire}{shout}ХОЗЯИН ИДЁТ!", "{wave}Кто тут шали-и-ил?" },
    attack = { "{shape=spiky}{fire}Бах! Ба-бах!", "Жжём {fire}бенгальские!" },
    hurt = { "{shake}Фитиль потух!", "{shout}ВСЁ СКАЖУ ХОЗЯИНУ!" },
  },
  ny_ice_zombie = {
    see = { "{shake,ice,font=spooky}Хо-о-олодно...", "{font=spooky}Согре-е-ей..." },
    attack = { "{shape=love}{wave,ice,font=spooky}Обними-и-и..." },
    hurt = { "{shape=ghost}{font=spooky}Не чу-у-увствую..." },
  },
  ny_frost_rat = {
    see = { "{whisper}Хр-р-р...", "{shake}Тёплый! Тёплый!" },
    attack = { "{shape=ice}{ice}Кусь!", "{shake}Кусь-кусь!" },
    hurt = { "{shake}Ии-и!" },
  },
  ny_ice_skel = {
    see = { "{font=old}Стой. Замёрзни", "{shake,ice}Зуб на зуб..." },
    attack = { "{shape=ice}Хрусть!", "{shake}Клац-клац-клац!" },
    hurt = { "{shake,ice}Звеню-у!" },
  },
  ny_frost_imp = {
    see = { "{wave,ice}Хи-хи!", "{font=hand}Я вырасту!" },
    attack = { "{ice}За шиворот!", "{wave,ice}Снежок! Хи-хи!" },
    hurt = { "{shake}Ой-ой!" },
  },
  ny_shaman = {
    see = { "{whisper,ice}Метель идёт...", "{shape=ghost}{wave}Ветер, приди-и..." },
    attack = { "{box=ice}{shout}ВЬЮГА!", "{wave,ice}У-у-у-у-у!" },
    hurt = { "{whisper}Буря не кончится" },
  },
  ny_soldier = {
    shape = "robot", -- заводной солдатик
    see = { "Ать-два, левой!", "Рота, стройсь!" },
    attack = { "Ать! Два!", "{shout}ПЛИ!" },
    hurt = { "{shake}Завод кончается!" },
  },
  ny_bear = {
    shape = "robot", -- заводная игрушка
    see = { "Завели!", "{shake}Тр-р-р-р..." },
    attack = { "Топ-топ!", "{shake}Бум-бум!" },
    hurt = { "{shake}Пружина!" },
  },
  ny_golem = {
    see = { "{big,font=poster}Стой", "{big}Лёд. Не. Тает" },
    attack = { "{shout}ХРУСТЬ!", "{shout}ГЛЫБОЙ!" },
    hurt = { "{big}Трещина", "{shake}Хр-р-рк" },
  },
  ny_crystal = {
    see = { "{shape=ice}{rainbow}Хрусталь.{/} Не трогать", "{shape=ice}Дзинь" },
    attack = { "{shape=ice}Дзынь!" },
    hurt = { "{shape=ice}{ice}Получай обратно!" },
  },

  -- ===== Боссы Нового года =====
  ny_yeti = {
    intro = { "{shout}ГРРАААУ!", "{shape=cloud}{big}Кто в моём снегу?" },
    attack = { "{shout}ЛАПОЙ!", "{shout}ЙЕТИ РВАТЬ!" },
    hurt = { "{shake}Р-р-р!", "{big}Р-р-р. Больно" },
    win = { "{big,font=poster}Йети сыт", "{shout}АУУУУ!" },
  },
  ny_leshy = {
    intro = { "{wave,green,font=spooky}Заблуди-и-ился?", "{whisper}Мой лес. Мой снег" },
    attack = { "{shout}УПЫРЬКИ, ВЗЯТЬ!", "{wave}Кружи его, кружи..." },
    hurt = { "{font=old}Лес не отпустит", "{wave,green}Ау-у! Ау-у!", "{shake}Ух! Ух!" },
    win = { "{whisper,green}Вот и заблудился", "{wave,green,font=spooky}Хо-хо-хо-о..." },
  },
  ny_frost_troll = {
    intro = { "{box=ice}{shout}ТРОЛЛЬ ЗАМЁРЗ. ТРОЛЛЬ ЗЛОЙ", "{big,ice}Холодно? Будет хуже" },
    attack = { "{shape=ice}{shout}ЗАСТЫНЬ!", "{shout}ТРОЛЛЬ ДАВИТ!" },
    hurt = { "{big}Бьёшь — мёрзнешь", "{shake,ice}Бррр! ТРОЛЛЬ ЗЛОЙ!" },
    win = { "{shape=ice}Ледышка", "{big,ice}Тролль рад. Ледышка" },
  },
  ny_ice_giant = {
    intro = { "{box=ice}{big,font=poster}Я — ледник", "{big}Мал ты" },
    attack = { "{ice}Броня — в лёд", "{shout}СОКРУШУ!" },
    hurt = { "{shake,ice}Трещу-у...", "{big}Ледник не спешит" },
    win = { "{shape=ice}{big}Вмёрз" },
  },
  ny_nutcracker = {
    intro = { "{font=old}Солдаты, к бою!", "{big}Тебя я разгрызу" },
    attack = { "{shout}ЩЁЛК!", "{shake}Крак! Крак!" },
    hurt = { "{font=old}Ах, челюсть!", "{shout}РОТА, НА ПОМОЩЬ!" },
    win = { "{font=old}Орешек расколот" },
  },
  ny_ginger_giant = {
    intro = { "{wave,orange}Пряники, ко мне!", "{shout,font=poster}РАСТОПЧУ!" },
    attack = { "{shout}ХРУСТЬ!", "{shake}Топ! Топ!" },
    hurt = { "{shake}Глазурь!", "{font=hand}Не откусывай!" },
    win = { "{font=hand}Раскрошил" },
  },
  ny_blizzard_king = {
    intro = { "{box=ice}{whisper}Зима пришла", "{ice,font=old}На колени перед бурей" },
    attack = { "{shout}В АТАКУ, МЕТЕЛЬ!", "{wave,ice}Мороз крепчает..." },
    hurt = { "{shake,ice}Минус сорок!", "{shout}ВЕТЕР, СИЛЬНЕЕ!" },
    win = { "{shape=ice}{whisper}Ещё один замёрз" },
  },
  ny_ice_lord = {
    intro = { "{box=ice}{font=old}Всё замёрзнет", "{ice}Ты в моём дворце" },
    attack = { "{whisper,ice}Сними броню", "{shout,ice}ЛЁД!" },
    hurt = { "{font=old}Как ты смеешь?", "{shake,ice}Тепло... мерзость" },
    win = { "{shape=ice}{whisper}Вечный лёд" },
  },
  ny_wolf = {
    intro = { "{shout}АУУУУУ!", "{whisper}Р-р-р..." },
    attack = { "{shout}РРРАВ!", "{shake}Клац!" },
    hurt = { "{shake}Ау-у!", "{shout}СТАЯ, КО МНЕ!" },
    win = { "{shout}АУУУУ!" },
  },
  ny_baba_yaga = {
    intro = { "{font=spooky}Фу-фу, русским духом пахнет", "{wave,green,font=spooky}Заходи, касатик..." },
    attack = { "{shout}В ПЕЧЬ!", "{font=spooky}Помелом-то!" },
    hurt = { "{font=spooky}Ах ты ж!", "{shake}Ступу не трожь!" },
    win = { "{font=spooky}Печь натоплена" },
  },
  ny_vodyanoy = {
    intro = { "{shape=drip}{wave,ice}Под лёд, под лёд...", "{big}Кто на моём льду?" },
    attack = { "{shape=drip}{ice}Ко дну!", "{shout}ПОД ЛЁД!" },
    hurt = { "{shape=drip}{shake}Буль!", "{wave,ice}Вода холодная" },
    win = { "{shape=drip}{whisper,ice}Спи подо льдом" },
  },
  ny_kikimora = {
    intro = { "{whisper,green}Хи-хи... Заплутал?", "{font=spooky}Чьи это ножки?" },
    attack = { "{wave,green}Запутаю!", "{font=spooky}Ремешки — развяжу!" },
    hurt = { "{shake}Ай-яй!", "{whisper,green}Хи... хи..." },
    win = { "{whisper,green}Заплутал. Навсегда" },
  },
  ny_ice_spider = {
    intro = { "{whisper,ice}Щёлк-щёлк...", "{shape=ice}{whisper}Ссс..." },
    attack = { "{shake}Кусь!", "{toxic}Щёлк!" },
    hurt = { "{shake}Ссс!" },
    win = { "{whisper,ice}В кокон" },
  },
  ny_ice_worm = {
    intro = { "{shake}Хр-р-р-р-р...", "{big}Лёд трещит" },
    attack = { "{shout}ХРУМ!", "{shake}Хр-р-русть!" },
    hurt = { "{shake}Хрррк!" },
    win = { "{big}Хрум" },
  },
  ny_snow_queen = {
    intro = { "{box=ice}{font=old}Сложи слово «вечность»", "{ice,font=old}Тебе не холодно?" },
    attack = { "{whisper,ice}Сердце — в лёд", "{ice}Поцелуй зимы" },
    hurt = { "{font=old}Какая дерзость", "{shake,ice}Мои льдинки!" },
    win = { "{whisper,ice}Теперь ты мой" },
  },
  ny_ice_wyrm = {
    intro = { "{shout,ice}ГРРРААА!", "{shape=ice}{big}Тепло... чую" },
    attack = { "{shape=ice}{shout}ЛЕДЯНОЕ ДЫХАНИЕ!", "{shout}ХРРА!" },
    hurt = { "{shake,ice}Ррр!", "{big}Чешуя крепка" },
    win = { "{shape=ice}{big}Ещё одна ледышка" },
  },
  ny_mouse_king = {
    intro = { "{font=old}Семь голов — семь корон!", "{shout}МЫШИ, ВПЕРЁД!" },
    attack = { "{shake}Кусь! Кусь! Кусь!", "{shout}ПИ-И-И!" },
    hurt = { "{font=old}Корона!", "{shake}Пи-и!" },
    win = { "{font=old}Мышиное царство!" },
  },
  ny_jack_box = {
    intro = { "{shake}Тик... тик... тик...", "{wave,rainbow}Крути ручку!" },
    attack = { "{box=rainbow}{shout}ХА-ХА!", "{shout}ПРЫГ!" },
    hurt = { "{shake}Пружина!", "{wave}Ещё раз!" },
    win = { "{wave,rainbow}Сюрприз!" },
  },
  ny_yule_cat = {
    intro = { "{whisper}Мр-р... Обновки есть?", "{big}Где твоя новая одёжка?" },
    attack = { "{shout}МЯУ!", "{shake}Шшш!" },
    hurt = { "{shake}Мяв!", "{whisper}Мр-р-р..." },
    win = { "{whisper}Мр-р. Сыт" },
  },
  ny_perchta = {
    intro = { "{font=old}Прял ли ты в святки?", "{whisper,ice}Я всё вижу" },
    attack = { "{ice}Холодом — по лентяям", "{shout}ЗА ПРЯЛКУ!" },
    hurt = { "{font=old}Наглец", "{shake,ice}Ах!" },
    win = { "{whisper,ice}Наказан" },
  },
  ny_krampus = {
    intro = { "{box=fire}{shout}КТО ШАЛИЛ?", "{font=spooky}Плохих детей — в мешок" },
    attack = { "{shake}Розгой! Розгой!", "{shout}В МЕШОК!" },
    hurt = { "{shake}Звени, цепь!", "{big,fire}Я только злее" },
    win = { "{font=spooky}Ещё один в мешке", "{wave,font=spooky}Хе-хе-хе-хе..." },
  },
}
