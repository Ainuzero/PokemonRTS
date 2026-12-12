extends Control
## DeckBuilderScreen: Pembuat Deck 10 Kartu (1 Worker/Scout utama + 9 Fighter/Tank/Healer/Stealth)
## dari database 50 spesies Pokémon (Bulbasaur #0001 s/d Piloswine #0221).

var _filter_role: String = "all"
var _catalog_grid: GridContainer
var _deck_strip: HBoxContainer
var _info_lbl: Label
var _slot_lbl: Label
var _btn_set_slot1: Button
var _selected_species_id: String = "bulbasaur"


func _ready() -> void:
	_build_ui()
	_refresh_catalog()
	_refresh_deck_strip()
	_show_species_info(_selected_species_id)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#111822")
	add_child(bg)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vb.offset_left = 6
	main_vb.offset_top = 4
	main_vb.offset_right = -6
	main_vb.offset_bottom = -4
	main_vb.add_theme_constant_override("separation", 4)
	add_child(main_vb)

	# Header + Filter
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 4)
	main_vb.add_child(hdr_hb)

	var btn_back := Button.new()
	btn_back.text = "< Menu"
	UIThemeHelper.style_button(btn_back, Color("#3d405b"), Color("#adb5bd"), 7)
	btn_back.pressed.connect(func() -> void:
		GameState.save_profile()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	hdr_hb.add_child(btn_back)

	var filters: Array[Dictionary] = [
		{"id": "all", "txt": "Semua(50)"},
		{"id": "worker", "txt": "Worker"},
		{"id": "scout", "txt": "Scout"},
		{"id": "fighter", "txt": "Fighter"},
		{"id": "tank", "txt": "Tank"},
		{"id": "stealth", "txt": "Stealth"},
		{"id": "healer", "txt": "Healer"},
	]
	for rf: Dictionary in filters:
		var role_id: String = str(rf["id"])
		var fb := Button.new()
		fb.text = str(rf["txt"])
		UIThemeHelper.style_button(fb, Color("#1d3557"), Color("#4cc9f0"), 6)
		fb.pressed.connect(func() -> void:
			_filter_role = role_id
			AudioManager.play_sfx("tap")
			_refresh_catalog()
		)
		hdr_hb.add_child(fb)

	# Tengah: Katalog 50 Pokémon + Detail Panel
	var mid_hb := HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 6)
	main_vb.add_child(mid_hb)

	var cat_panel := PanelContainer.new()
	cat_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_panel(cat_panel, Color(0.08, 0.11, 0.16, 0.95), Color("#457b9d"))
	mid_hb.add_child(cat_panel)

	var cat_scroll := ScrollContainer.new()
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_panel.add_child(cat_scroll)

	_catalog_grid = GridContainer.new()
	_catalog_grid.columns = 5
	_catalog_grid.add_theme_constant_override("h_separation", 4)
	_catalog_grid.add_theme_constant_override("v_separation", 4)
	cat_scroll.add_child(_catalog_grid)

	# Panel Detail & Preset
	var det_panel := PanelContainer.new()
	det_panel.custom_minimum_size = Vector2(148, 0)
	UIThemeHelper.style_panel(det_panel, Color(0.08, 0.11, 0.16, 0.95), Color("#e9c46a"))
	mid_hb.add_child(det_panel)

	var det_vb := VBoxContainer.new()
	det_vb.add_theme_constant_override("separation", 4)
	det_panel.add_child(det_vb)

	_info_lbl = Label.new()
	_info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_lbl.add_theme_font_size_override("font_size", 7)
	det_vb.add_child(_info_lbl)

	_btn_set_slot1 = Button.new()
	_btn_set_slot1.text = "Set Slot 1 (Worker/Scout)"
	_btn_set_slot1.visible = false
	UIThemeHelper.style_button(_btn_set_slot1, Color("#3a5a40"), Color("#ffd166"), 6)
	_btn_set_slot1.pressed.connect(func() -> void:
		var sp: Dictionary = PokemonDB.get_species(_selected_species_id)
		var r: String = str(sp.get("role", ""))
		if r == "worker" or r == "scout":
			GameState.deck_worker_id = _selected_species_id
			GameState.save_profile()
			AudioManager.play_sfx("select")
			_refresh_deck_strip()
	)
	det_vb.add_child(_btn_set_slot1)

	var preset_lbl := Label.new()
	preset_lbl.text = "Preset Cepat:"
	preset_lbl.add_theme_font_size_override("font_size", 7)
	preset_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	det_vb.add_child(preset_lbl)

	var p_grid := GridContainer.new()
	p_grid.columns = 2
	p_grid.add_theme_constant_override("h_separation", 3)
	p_grid.add_theme_constant_override("v_separation", 3)
	det_vb.add_child(p_grid)

	var presets: Array[Dictionary] = [
		{"id": "balanced", "txt": "Seimbang"},
		{"id": "sky_rush", "txt": "Udara"},
		{"id": "iron_wall", "txt": "Tank"},
		{"id": "shadow_ops", "txt": "Stealth"},
	]
	for pr: Dictionary in presets:
		var preset_id: String = str(pr["id"])
		var pb := Button.new()
		pb.text = str(pr["txt"])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_button(pb, Color("#264653"), Color("#06d6a0"), 6)
		pb.pressed.connect(func() -> void:
			GameState.apply_preset(preset_id)
			AudioManager.play_sfx("select")
			_refresh_deck_strip()
		)
		p_grid.add_child(pb)

	var btn_fight := Button.new()
	btn_fight.text = "Mainkan Deck Ini!"
	UIThemeHelper.style_button(btn_fight, Color("#2a9d8f"), Color("#ffd166"), 8)
	btn_fight.pressed.connect(func() -> void:
		GameState.save_profile()
		get_tree().change_scene_to_file("res://scenes/GameWorld.tscn")
	)
	det_vb.add_child(btn_fight)

	# Bawah: Deck 10 Kartu Aktif
	var deck_panel := PanelContainer.new()
	deck_panel.custom_minimum_size = Vector2(0, 52)
	UIThemeHelper.style_panel(deck_panel, Color(0.07, 0.10, 0.15, 0.96), Color("#ffd166"))
	main_vb.add_child(deck_panel)

	var deck_vb := VBoxContainer.new()
	deck_vb.add_theme_constant_override("separation", 2)
	deck_panel.add_child(deck_vb)

	_slot_lbl = Label.new()
	_slot_lbl.add_theme_font_size_override("font_size", 7)
	_slot_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	deck_vb.add_child(_slot_lbl)

	var d_scroll := ScrollContainer.new()
	d_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_vb.add_child(d_scroll)

	_deck_strip = HBoxContainer.new()
	_deck_strip.add_theme_constant_override("separation", 4)
	d_scroll.add_child(_deck_strip)


func _refresh_catalog() -> void:
	for c in _catalog_grid.get_children():
		c.queue_free()
	var list: Array = PokemonDB.get_all_species() if _filter_role == "all" else PokemonDB.get_species_by_role(_filter_role)
	for sp: Dictionary in list:
		var sp_id: String = str(sp["id"])
		var role: String = str(sp["role"])
		var col: Color = GameConfig.ROLE_COLORS.get(role, Color("#457b9d"))
		var b := Button.new()
		b.custom_minimum_size = Vector2(56, 36)
		b.text = "#%03d\n%s" % [int(sp["dex"]), str(sp["name"]).substr(0, 7)]
		b.icon = PokemonDB.get_portrait(sp_id)
		b.expand_icon = true
		UIThemeHelper.style_button(b, col.darkened(0.60), col, 6)
		b.pressed.connect(func() -> void:
			_selected_species_id = sp_id
			_show_species_info(sp_id)
			_add_to_deck(sp)
		)
		_catalog_grid.add_child(b)


func _add_to_deck(sp: Dictionary) -> void:
	var sp_id: String = str(sp["id"])
	var role: String = str(sp["role"])
	AudioManager.play_sfx("select")
	if role == "worker" or role == "scout":
		if role == "worker":
			GameState.deck_worker_id = sp_id
		else:
			if GameState.deck_worker_id == sp_id:
				return
			if not (sp_id in GameState.deck_combat_ids):
				GameState.deck_combat_ids.pop_back()
				GameState.deck_combat_ids.push_front(sp_id)
	else:
		if sp_id in GameState.deck_combat_ids:
			return
		GameState.deck_combat_ids.pop_back()
		GameState.deck_combat_ids.push_front(sp_id)
	GameState.save_profile()
	_refresh_deck_strip()


func _refresh_deck_strip() -> void:
	for c in _deck_strip.get_children():
		c.queue_free()

	var full: Array = GameState.get_full_deck()
	_slot_lbl.text = "DECK AKTIF (%d/10): [Slot 1 = Worker/Scout Utama] + [Slot 2-10 = Pasukan]" % full.size()
	for i in range(full.size()):
		var sp_id: String = str(full[i])
		var b := Button.new()
		b.custom_minimum_size = Vector2(42, 30)
		b.icon = PokemonDB.get_portrait(sp_id)
		b.expand_icon = true
		b.text = "W1" if i == 0 else str(i + 1)
		var border: Color = Color("#ffd166") if i == 0 else Color("#4cc9f0")
		UIThemeHelper.style_button(b, Color("#1b263b"), border, 6)
		b.pressed.connect(func() -> void: _show_species_info(sp_id))
		_deck_strip.add_child(b)


func _show_species_info(sp_id: String) -> void:
	var sp: Dictionary = PokemonDB.get_species(sp_id)
	if sp.is_empty():
		return
	var r: String = str(sp.get("role", ""))
	if _btn_set_slot1 != null:
		_btn_set_slot1.visible = (r == "worker" or r == "scout")
	var evo: String = str(sp.get("evolves_to", ""))
	var evo_txt: String = str(PokemonDB.get_species(evo).get("name", "-")) if evo != "" else "Final"
	var vis_bonus: String = " (+Bonus)" if bool(PokemonDB.has_vision_bonus(sp)) else ""
	var types_arr: Array = sp.get("types", [])
	var types_str: String = "/".join(PackedStringArray(types_arr))
	var role_label: String = str(GameConfig.ROLE_LABELS.get(r, r))
	_info_lbl.text = "#%03d %s\nTipe: %s\nPeran: %s\nHP:%d ATK:%d SPD:%d\nVis:%d%s | Food:%0.1f\nEvo: %s\n%s" % [
		int(sp["dex"]),
		str(sp["name"]),
		types_str,
		role_label,
		int(sp["hp"]),
		int(sp["atk"]),
		int(sp["spd"]),
		int(sp["vision"]),
		vis_bonus,
		float(sp["upkeep"]),
		evo_txt,
		str(sp.get("ability", "")),
	]