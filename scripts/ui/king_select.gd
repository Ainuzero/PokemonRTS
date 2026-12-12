extends Control
## KingSelectScreen: Pemilihan awal King Cowok atau Queen Cewek beserta gaya rambut
## (menggunakan Sunnyside World jika tersedia atau fallback prosedural GBA) & nama penguasa.

var _preview: TextureRect
var _name_input: LineEdit
var _frame_idx := 0
var _anim_t := 0.0
var _gender_lbl: Label
var _hair_lbl: Label


func _ready() -> void:
	_build_ui()


func _process(delta: float) -> void:
	_anim_t += delta * 5.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_frame_idx = (_frame_idx + 1) % 4
		_refresh_preview()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#16202c")
	add_child(bg)

	var root_vb := VBoxContainer.new()
	root_vb.name = "Layout"
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.offset_left = 8; root_vb.offset_top = 6; root_vb.offset_right = -8; root_vb.offset_bottom = -6
	root_vb.add_theme_constant_override("separation", 3)
	add_child(root_vb)

	var hdr := Label.new()
	hdr.text = "PILIH PENGUASA KERAJAAN (KING / QUEEN)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 9)
	hdr.add_theme_color_override("font_color", Color("#ffd166"))
	root_vb.add_child(hdr)

	var body_hb := HBoxContainer.new()
	body_hb.name = "OptionsRow"
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(body_hb)

	# Panel Pratinjau Karakter
	var prev_card := PanelContainer.new()
	prev_card.custom_minimum_size = Vector2(64, 0)
	UIThemeHelper.style_panel(prev_card, Color(0.08, 0.11, 0.16, 0.95), Color("#4cc9f0"))
	body_hb.add_child(prev_card)

	var prev_vb := VBoxContainer.new()
	prev_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_vb.add_theme_constant_override("separation", 4)
	prev_card.add_child(prev_vb)

	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(38, 38)
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_vb.add_child(_preview)

	_gender_lbl = Label.new()
	_gender_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gender_lbl.add_theme_font_size_override("font_size", 6)
	prev_vb.add_child(_gender_lbl)

	_hair_lbl = Label.new()
	_hair_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hair_lbl.add_theme_font_size_override("font_size", 6)
	_hair_lbl.add_theme_color_override("font_color", Color("#a8dadc"))
	prev_vb.add_child(_hair_lbl)

	# Panel Pilihan
	var opt_card := PanelContainer.new()
	opt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_panel(opt_card, Color(0.09, 0.13, 0.19, 0.95), Color("#e9c46a"))
	body_hb.add_child(opt_card)

	var options_scroll := ScrollContainer.new()
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opt_card.add_child(options_scroll)

	var opt_vb := VBoxContainer.new()
	opt_vb.add_theme_constant_override("separation", 3)
	opt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.add_child(opt_vb)

	var match_grid := GridContainer.new()
	match_grid.columns = 2
	match_grid.add_theme_constant_override("h_separation", 5)
	match_grid.add_theme_constant_override("v_separation", 3)
	opt_vb.add_child(match_grid)

	var difficulty_label := Label.new()
	difficulty_label.text = "Kesulitan AI"
	difficulty_label.add_theme_font_size_override("font_size", 6)
	match_grid.add_child(difficulty_label)

	var difficulty_picker := OptionButton.new()
	difficulty_picker.name = "DifficultyPicker"
	difficulty_picker.custom_minimum_size = Vector2(88, 18)
	difficulty_picker.add_theme_font_size_override("font_size", 7)
	for option in [{"id": "easy", "text": "Mudah"}, {"id": "normal", "text": "Normal"}, {"id": "hard", "text": "Sulit"}]:
		difficulty_picker.add_item(str(option["text"]))
		difficulty_picker.set_item_metadata(difficulty_picker.item_count - 1, str(option["id"]))
		if str(option["id"]) == GameState.difficulty:
			difficulty_picker.select(difficulty_picker.item_count - 1)
	difficulty_picker.item_selected.connect(func(index: int) -> void:
		GameState.difficulty = str(difficulty_picker.get_item_metadata(index))
		GameState.save_profile()
	)
	match_grid.add_child(difficulty_picker)

	var map_label := Label.new()
	map_label.text = "Ukuran Peta"
	map_label.add_theme_font_size_override("font_size", 6)
	match_grid.add_child(map_label)

	var map_picker := OptionButton.new()
	map_picker.name = "MapSizePicker"
	map_picker.custom_minimum_size = Vector2(100, 18)
	map_picker.add_theme_font_size_override("font_size", 7)
	var map_options: Array[Dictionary] = [
		{"id": "small", "text": "Kecil 96x72"},
		{"id": "large", "text": "Besar 128x96"},
		{"id": "massive", "text": "Masif 160x120"},
		{"id": "huge", "text": "Raksasa 192x144"},
		{"id": "colossal", "text": "Kolose 224x168"},
	]
	for option: Dictionary in map_options:
		map_picker.add_item(str(option["text"]))
		map_picker.set_item_metadata(map_picker.item_count - 1, str(option["id"]))
		if str(option["id"]) == GameState.map_size:
			map_picker.select(map_picker.item_count - 1)
	map_picker.item_selected.connect(func(index: int) -> void:
		GameState.map_size = str(map_picker.get_item_metadata(index))
		GameState.save_profile()
	)
	match_grid.add_child(map_picker)

	var g_hb := HBoxContainer.new()
	g_hb.add_theme_constant_override("separation", 6)
	opt_vb.add_child(g_hb)

	var btn_king := Button.new()
	btn_king.text = "King (Cowok)"
	btn_king.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn_king, Color("#1d3557"), Color("#4cc9f0"), 7)
	btn_king.pressed.connect(func():
		GameState.ruler_gender = "king"
		if GameState.ruler_name == "Evelyn":
			GameState.ruler_name = "Arthur"
			_name_input.text = "Arthur"
		AudioManager.play_sfx("select")
		_refresh_preview()
	)
	g_hb.add_child(btn_king)

	var btn_queen := Button.new()
	btn_queen.text = "Queen (Cewek)"
	btn_queen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn_queen, Color("#5c1a3b"), Color("#ff758f"), 7)
	btn_queen.pressed.connect(func():
		GameState.ruler_gender = "queen"
		if GameState.ruler_name == "Arthur":
			GameState.ruler_name = "Evelyn"
			_name_input.text = "Evelyn"
		AudioManager.play_sfx("select")
		_refresh_preview()
	)
	g_hb.add_child(btn_queen)

	var hair_title := Label.new()
	hair_title.text = "Gaya Rambut:"
	hair_title.add_theme_font_size_override("font_size", 7)
	opt_vb.add_child(hair_title)

	var h_grid := GridContainer.new()
	h_grid.columns = 2
	h_grid.add_theme_constant_override("h_separation", 4)
	h_grid.add_theme_constant_override("v_separation", 4)
	opt_vb.add_child(h_grid)

	for h in GameConfig.HAIR_STYLES:
		var hb := Button.new()
		hb.text = h["name"]
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_button(hb, Color("#264653"), h["color"], 6)
		hb.pressed.connect(func():
			GameState.ruler_hair = h["id"]
			AudioManager.play_sfx("tap")
			_refresh_preview()
		)
		h_grid.add_child(hb)

	var name_hb := HBoxContainer.new()
	name_hb.add_theme_constant_override("separation", 6)
	opt_vb.add_child(name_hb)

	var nl := Label.new()
	nl.text = "Nama:"
	nl.add_theme_font_size_override("font_size", 7)
	name_hb.add_child(nl)

	_name_input = LineEdit.new()
	_name_input.text = GameState.ruler_name
	_name_input.max_length = 14
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.add_theme_font_size_override("font_size", 7)
	name_hb.add_child(_name_input)

	var note := Label.new()
	note.text = "10 rival, tiap markas dijaga King/Queen."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 6)
	note.add_theme_color_override("font_color", Color("#80ed99"))
	opt_vb.add_child(note)

	# Tombol Bawah
	var foot_hb := HBoxContainer.new()
	foot_hb.name = "Footer"
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(foot_hb)

	var btn_back := Button.new()
	btn_back.text = "< Kembali"
	btn_back.custom_minimum_size = Vector2(76, 20)
	UIThemeHelper.style_button(btn_back, Color("#3d405b"), Color("#adb5bd"), 8)
	btn_back.pressed.connect(func():
		_save_name()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	foot_hb.add_child(btn_back)

	var btn_deck := Button.new()
	btn_deck.text = "Atur Deck (10)"
	btn_deck.custom_minimum_size = Vector2(90, 20)
	UIThemeHelper.style_button(btn_deck, Color("#264653"), Color("#4cc9f0"), 8)
	btn_deck.pressed.connect(func():
		_save_name()
		get_tree().change_scene_to_file("res://scenes/DeckBuilderScreen.tscn")
	)
	foot_hb.add_child(btn_deck)

	var btn_start := Button.new()
	btn_start.text = "Mulai Pertempuran!"
	btn_start.custom_minimum_size = Vector2(124, 20)
	UIThemeHelper.style_button(btn_start, Color("#2a9d8f"), Color("#ffd166"), 8)
	btn_start.pressed.connect(func():
		_save_name()
		AudioManager.play_sfx("battle_horn")
		get_tree().change_scene_to_file("res://scenes/GameWorld.tscn")
	)
	foot_hb.add_child(btn_start)

	_refresh_preview()


func _save_name() -> void:
	var t := _name_input.text.strip_edges()
	if t != "":
		GameState.ruler_name = t
	GameState.save_profile()


func _refresh_preview() -> void:
	_preview.texture = GameConfig.get_ruler_texture(GameState.ruler_gender, GameState.ruler_hair, _frame_idx)
	_gender_lbl.text = "King Cowok" if GameState.ruler_gender == "king" else "Queen Cewek"
	var hname := GameState.ruler_hair
	for h in GameConfig.HAIR_STYLES:
		if h["id"] == GameState.ruler_hair:
			hname = h["name"]
			break
	_hair_lbl.text = "Rambut: %s" % hname
