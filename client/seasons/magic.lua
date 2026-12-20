-- Хогвартс (канон и бриф художнику — docs/seasons/magic-canon.md): спрайты монстров, боссов, следов, своих карт и святилища (assets/seasons/magic/atlas.png)
return {
  enemy = {
    mg_book = "mg_book", mg_inkling = "mg_inkling", mg_shusher = "mg_shusher", mg_bookworm = "mg_bookworm",
    mg_gargoyle = "mg_gargoyle", mg_mimicbook = "mg_mimicbook", mg_quill = "mg_quill", mg_ghost = "mg_ghost",
    mg_vine = "mg_vine", mg_pod = "mg_pod", mg_bramble = "mg_bramble", mg_toad = "mg_toad", mg_wisp = "mg_wisp",
    mg_wolf = "mg_wolf", mg_armor = "mg_armor", mg_portrait = "mg_portrait", mg_duelist = "mg_duelist", mg_acolyte = "mg_acolyte",
    mg_diary = "mg_diary", mg_baron = "mg_baron", mg_basilisk = "mg_basilisk", mg_spider = "mg_spider", mg_skrewt = "mg_skrewt",
    mg_niffler = "mg_niffler", mg_umbridge = "mg_umbridge", mg_bludger = "mg_bludger", mg_bellatrix = "mg_bellatrix",
  },
  boss = {
    mg_bookgolem = { "mg_bookgolem" }, mg_archivist = { "mg_archivist" }, mg_strangler = { "mg_strangler" },
    mg_packlord = { "mg_packlord" }, mg_stoneguard = { "mg_stoneguard" }, mg_phantom = { "mg_phantom" },
    mg_keeper = { "mg_keeper" }, mg_rootking = { "mg_rootking" }, mg_darkmaster = { "mg_darkmaster" },
    -- новые боссы: заглушки до ручного арта (h_<id>)
    mg_b_monsterbook = { "mg_mimicbook" }, mg_b_riddle = { "mg_diary" }, mg_b_screamer = { "mg_c_tome" }, mg_b_darkarts = { "mg_diary" },
    mg_b_pixies = { "mg_book" }, mg_b_snare = { "mg_vine" }, mg_b_tentacula = { "mg_pod" }, mg_b_skrewt = { "mg_skrewt" },
    mg_b_quirrell = { "mg_acolyte" }, mg_b_basilisk = { "mg_basilisk" }, mg_b_umbridge = { "mg_umbridge" }, mg_b_crouch = { "mg_duelist" },
  },
  trace = { mg_ink = "mg_t_ink", mg_seed = "mg_t_seed", mg_cinder = "mg_t_cinder", mg_rune = "mg_t_rune" },
  kind = { mg_tome = "mg_c_tome", mg_root = "mg_c_root", mg_lever = "mg_c_lever" },
  shrine = "mg_owlery",
}
