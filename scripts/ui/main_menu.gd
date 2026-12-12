extends Control
## MainMenu: Menu utama PokemonRTS dengan pratinjau Pokémon hidup, tombol Mulai,
## Deck Builder (10 Kartu), pilihan tingkat kesulitan, dan Kredit/Lisensi.

var _diff_btn: Button
var _preview_box: HBoxContainer


func _ready() -> void:
	AudioManager.play_bgm("menu")
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#121a24")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Dekorasi strip tanah hijau GBA di bawah
	var grass := ColorRect.new()
	grass.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	grass.offset_top = -36
	grass.color = Color("#2d6a4f")
	grass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grass)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(Control.PRESET_CENTER)
	main_vb.offset_left = -165
	main_vb.offset_top = -112
	main_vb.offset_right = 165
	main_vb.offset_bottom = 112
	main_vb.add_theme_constant_override("separation", 6)
	add_child(main_vb)

	var title := Label.new()
	title.text = "POKEMON RTS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#ffd166"))
	title.add_theme_color_override("font_outline_color", Color("#1b263b"))
	title.add_theme_constant_override("outline_size", 4)
	main_vb.add_child(title)

	var sub := Label.new()
	sub.text = "Edisi Strategi Pixel GBA • 50 Spesies • 480x270 Android"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 8)
	sub.add_theme_color_override("font_color", Color("#a8dadc"))
	main_vb.add_child(sub)

	_preview_box = HBoxContainer.new()
	_preview_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_preview_box.add_theme_constant_override("separation", 10)
	main_vb.add_child(_preview_box)
	var starters: Array[String] = ["bulbasaur", "charmander", "squirtle", "pikachu", "dragonite"]
	for sp_id: String in starters:
		var tr := TextureRect.new()
		tr.texture = PokemonDB.get_portrait(sp_id)
		tr.custom_minimum_size = Vector2(28, 28)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_preview_box.add_child(tr)

	var card := PanelContainer.new()
	UIThemeHelper.style_panel(card, Color(0.09, 0.13, 0.19, 0.92), Color("#e9c46a"))
	main_vb.add_child(card)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	card.add_child(grid)

	var btn_play := Button.new()
	btn_play.text = "Mulai Main (Pilih Raja/Ratu)"
	btn_play.custom_minimum_size = Vector2(150, 26)
	UIThemeHelper.style_button(btn_play, Color("#2a9d8f"), Color("#ffd166"), 8)
	btn_play.pressed.connect(func() -> void:
		AudioManager.play_sfx("tap")
		get_tree().change_scene_to_file("res://scenes/KingSelectScreen.tscn")
	)
	grid.add_child(btn_play)

	var btn_deck := Button.new()
	btn_deck.text = "Susun Deck 10 Kartu (50 Dex)"
	btn_deck.custom_minimum_size = Vector2(150, 26)
	UIThemeHelper.style_button(btn_deck, Color("#264653"), Color("#4cc9f0"), 8)
	btn_deck.pressed.connect(func() -> void:
		AudioManager.play_sfx("tap")
		get_tree().change_scene_to_file("res://scenes/DeckBuilderScreen.tscn")
	)
	grid.add_child(btn_deck)

	_diff_btn = Button.new()
	_diff_btn.custom_minimum_size = Vector2(150, 24)
	_refresh_diff_label()
	UIThemeHelper.style_button(_diff_btn, Color("#3d405b"), Color("#f4a261"), 8)
	_diff_btn.pressed.connect(_cycle_difficulty)
	grid.add_child(_diff_btn)

	var btn_cred := Button.new()
	btn_cred.text = "Kredit, Lisensi & Disclaimer"
	btn_cred.custom_minimum_size = Vector2(150, 24)
	UIThemeHelper.style_button(btn_cred, Color("#1d3557"), Color("#a8dadc"), 8)
	btn_cred.pressed.connect(func() -> void:
		AudioManager.play_sfx("tap")
		get_tree().change_scene_to_file("res://scenes/CreditsScreen.tscn")
	)
	grid.add_child(btn_cred)

	var sp_worker: Dictionary = PokemonDB.get_species(GameState.deck_worker_id)
	var worker_name: String = str(sp_worker.get("name", GameState.deck_worker_id))
	var deck_info := Label.new()
	deck_info.text = "Deck Aktif: Worker [%s] + %d Pasukan | Raja: %s (%s)" % [
		worker_name,
		GameState.deck_combat_ids.size(),
		GameState.ruler_name,
		"King" if GameState.ruler_gender == "king" else "Queen"
	]
	deck_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_info.add_theme_font_size_override("font_size", 7)
	deck_info.add_theme_color_override("font_color", Color("#e9c46a"))
	main_vb.add_child(deck_info)


func _cycle_difficulty() -> void:
	AudioManager.play_sfx("tap")
	match GameState.difficulty:
		"easy":
			GameState.difficulty = "normal"
		"normal":
			GameState.difficulty = "hard"
		_:
			GameState.difficulty = "easy"
	GameState.save_profile()
	_refresh_diff_label()


func _refresh_diff_label() -> void:
	var label_map: Dictionary = {"easy": "Mudah", "normal": "Normal", "hard": "Sulit"}
	_diff_btn.text = "Kesulitan AI: %s" % str(label_map.get(GameState.difficulty, "Normal"))
