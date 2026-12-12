extends CanvasLayer
class_name GameHUD
## GameHUD: Antarmuka layar sentuh 480x270 (bar sumber daya, status penalti/singgasana,
## minimap interaktif, deck 10 kartu, bangun/upgrade lv 1-5, perintah Raja, dan modal akhir).

var _world: GameWorld
var _active_tab := "deck" # "deck", "build", "king"

var _lbl_wood: Label
var _lbl_stone: Label
var _lbl_gold: Label
var _lbl_food: Label
var _lbl_status: Label
var _lbl_wave: Label

var _dock_content: HBoxContainer
var _sel_panel: PanelContainer
var _sel_label: Label
var _sel_action_btn: Button
var _build_cancel_btn: Button

var _minimap_rect: TextureRect
var _minimap_img: Image
var _minimap_tex: ImageTexture
var _minimap_timer := 0.0

var _end_overlay: ColorRect
var _end_title: Label
var _end_body: Label
var _pause_overlay: ColorRect


func setup(world_ref: GameWorld) -> void:
	_world = world_ref
	_build_ui()
	_world.hud_dirty.connect(refresh_hud)
	_world.match_finished.connect(_on_match_finished)
	_world.economy.resources_changed.connect(refresh_hud)
	refresh_hud()


func _process(delta: float) -> void:
	if _world == null or _world.match_ended:
		return
	_minimap_timer += delta
	if _minimap_timer >= 0.25:
		_minimap_timer = 0.0
		_update_minimap()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# === TOP BAR ===
	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_bottom = 22
	UIThemeHelper.style_panel(top_panel, Color(0.08, 0.11, 0.16, 0.90), Color("#457b9d"))
	root.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	top_panel.add_child(top_hb)

	_lbl_wood = _make_res_label(Color("#80ed99"))
	_lbl_stone = _make_res_label(Color("#adb5bd"))
	_lbl_gold = _make_res_label(Color("#ffd166"))
	_lbl_food = _make_res_label(Color("#ff758f"))
	_lbl_status = _make_res_label(Color("#4cc9f0"))
	_lbl_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_wave = _make_res_label(Color("#f8f9fa"))

	for l in [_lbl_wood, _lbl_stone, _lbl_gold, _lbl_food, _lbl_status, _lbl_wave]:
		top_hb.add_child(l)

	var pause_btn := Button.new()
	pause_btn.text = "||"
	pause_btn.custom_minimum_size = Vector2(20, 14)
	UIThemeHelper.style_button(pause_btn, Color("#1d3557"), Color("#a8dadc"), 7)
	pause_btn.pressed.connect(_toggle_pause)
	top_hb.add_child(pause_btn)

	# === MINIMAP (Bottom-Left) ===
	var mm_panel := PanelContainer.new()
	mm_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mm_panel.offset_left = 4
	mm_panel.offset_top = -86
	mm_panel.offset_right = 66
	mm_panel.offset_bottom = -42
	UIThemeHelper.style_panel(mm_panel, Color(0.06, 0.08, 0.12, 0.92), Color("#457b9d"))
	root.add_child(mm_panel)

	_minimap_img = Image.create(GameConfig.MAP_W, GameConfig.MAP_H, false, Image.FORMAT_RGB8)
	_minimap_tex = ImageTexture.create_from_image(_minimap_img)
	_minimap_rect = TextureRect.new()
	_minimap_rect.texture = _minimap_tex
	_minimap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_minimap_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_minimap_rect.gui_input.connect(_on_minimap_input)
	mm_panel.add_child(_minimap_rect)

	# === CONTEXT SELECTION PANEL (Bottom-Right above dock) ===
	_sel_panel = PanelContainer.new()
	_sel_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sel_panel.offset_left = -168
	_sel_panel.offset_top = -78
	_sel_panel.offset_right = -4
	_sel_panel.offset_bottom = -42
	_sel_panel.visible = false
	UIThemeHelper.style_panel(_sel_panel, Color(0.09, 0.12, 0.18, 0.94), Color("#ffd166"))
	root.add_child(_sel_panel)

	var sel_vb := HBoxContainer.new()
	sel_vb.add_theme_constant_override("separation", 4)
	_sel_panel.add_child(sel_vb)

	_sel_label = Label.new()
	_sel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_label.add_theme_font_size_override("font_size", 7)
	_sel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sel_vb.add_child(_sel_label)

	_sel_action_btn = Button.new()
	_sel_action_btn.custom_minimum_size = Vector2(56, 22)
	UIThemeHelper.style_button(_sel_action_btn, Color("#2a9d8f"), Color("#e9c46a"), 7)
	_sel_action_btn.pressed.connect(_on_sel_action_pressed)
	sel_vb.add_child(_sel_action_btn)

	# === BUILD PLACEMENT BANNER ===
	_build_cancel_btn = Button.new()
	_build_cancel_btn.text = "Tap Peta u/ Bangun [Batal]"
	_build_cancel_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_build_cancel_btn.offset_left = -78
	_build_cancel_btn.offset_top = 26
	_build_cancel_btn.offset_right = 78
	_build_cancel_btn.offset_bottom = 42
	_build_cancel_btn.visible = false
	UIThemeHelper.style_button(_build_cancel_btn, Color("#9b2226"), Color("#ffd166"), 7)
	_build_cancel_btn.pressed.connect(func():
		_world.pending_build_type = ""
		refresh_hud()
	)
	root.add_child(_build_cancel_btn)

	# === BOTTOM ACTION DOCK ===
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -40
	UIThemeHelper.style_panel(dock, Color(0.08, 0.10, 0.15, 0.94), Color("#e9c46a"))
	root.add_child(dock)

	var dock_hb := HBoxContainer.new()
	dock_hb.add_theme_constant_override("separation", 4)
	dock.add_child(dock_hb)

	var tabs_vb := VBoxContainer.new()
	tabs_vb.add_theme_constant_override("separation", 2)
	dock_hb.add_child(tabs_vb)

	for t_info in [
		{"id": "deck", "txt": "Deck"},
		{"id": "build", "txt": "Bangun"},
		{"id": "king", "txt": "Raja"},
	]:
		var tb := Button.new()
		tb.text = t_info["txt"]
		tb.custom_minimum_size = Vector2(40, 10)
		UIThemeHelper.style_button(tb, Color("#1d3557"), Color("#4cc9f0"), 6)
		tb.pressed.connect(_switch_tab.bind(t_info["id"]))
		tabs_vb.add_child(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_hb.add_child(scroll)

	_dock_content = HBoxContainer.new()
	_dock_content.add_theme_constant_override("separation", 4)
	scroll.add_child(_dock_content)

	_rebuild_dock()
	_build_overlays(root)


func _make_res_label(col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", col)
	return l


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	AudioManager.play_sfx("tap")
	_rebuild_dock()


func _rebuild_dock() -> void:
	for c in _dock_content.get_children():
		c.queue_free()

	if _active_tab == "deck":
		for sp_id in GameState.get_full_deck():
			var sp := PokemonDB.get_species(sp_id)
			if sp.is_empty():
				continue
			var b := Button.new()
			b.custom_minimum_size = Vector2(52, 28)
			var cost: Dictionary = sp.get("cost", {})
			b.text = "%s\nW%d G%d F%d" % [sp["name"].substr(0, 6), int(cost.get("wood", 0)), int(cost.get("gold", 0)), int(cost.get("food", 0))]
			b.icon = PokemonDB.get_portrait(sp_id)
			b.expand_icon = true
			var role_col: Color = GameConfig.ROLE_COLORS.get(sp["role"], Color("#457b9d"))
			UIThemeHelper.style_button(b, role_col.darkened(0.55), role_col, 6)
			b.pressed.connect(func(): _world.try_summon_from_deck(sp_id))
			_dock_content.add_child(b)

	elif _active_tab == "build":
		for b_type in ["gym", "health_center", "farm", "mine", "lumberjack", "aula", "base"]:
			var def: Dictionary = GameConfig.BUILDING_DEFS[b_type]
			var cost: Dictionary = def["cost"]
			var b := Button.new()
			b.custom_minimum_size = Vector2(56, 28)
			b.text = "%s\nW%d S%d G%d" % [def["short"], int(cost.get("wood", 0)), int(cost.get("stone", 0)), int(cost.get("gold", 0))]
			UIThemeHelper.style_button(b, Color("#264653"), Color("#e9c46a"), 6)
			b.pressed.connect(func():
				_world.pending_build_type = b_type
				AudioManager.play_sfx("tap")
				refresh_hud()
			)
			_dock_content.add_child(b)

	elif _active_tab == "king":
		var acts := [
			{"txt": "Pilih Raja", "col": Color("#e9c46a"), "fn": func(): _world.select_unit_only(_world.king); _world.camera.focus_on(_world.king.global_position)},
			{"txt": "Singgasana\n(+15% Kerja)", "col": Color("#06d6a0"), "fn": func(): _world.try_king_sit_throne()},
			{"txt": "Mundur\nCepat", "col": Color("#f4a261"), "fn": func(): _world.try_king_retreat()},
			{"txt": "Kemah\nDarurat", "col": Color("#ef476f"), "fn": func(): _world.try_king_build_emergency_camp()},
			{"txt": "Pilih\nPasukan", "col": Color("#4cc9f0"), "fn": func(): _world.select_all_combat_units()},
			{"txt": "Kumpul\nke Raja", "col": Color("#a8dadc"), "fn": func(): _world.rally_all_to_king()},
		]
		for a in acts:
			var b := Button.new()
			b.custom_minimum_size = Vector2(58, 28)
			b.text = a["txt"]
			UIThemeHelper.style_button(b, Color("#1d3557"), a["col"], 6)
			b.pressed.connect(a["fn"])
			_dock_content.add_child(b)


func refresh_hud() -> void:
	if _world == null or _world.economy == null:
		return
	var ec := _world.economy
	_lbl_wood.text = "Kayu:%d/%d" % [int(ec.res["wood"]), int(ec.get_cap("wood"))]
	_lbl_stone.text = "Batu:%d/%d" % [int(ec.res["stone"]), int(ec.get_cap("stone"))]
	_lbl_gold.text = "Emas:%d/%d" % [int(ec.res["gold"]), int(ec.get_cap("gold"))]
	_lbl_food.text = "Food:%d/%d" % [int(ec.res["food"]), int(ec.get_cap("food"))]

	if ec.recovery_timer > 0.0:
		_lbl_status.text = "HANCUR %ds (-50%Kap/-30%Krj)" % int(ceilf(ec.recovery_timer))
		_lbl_status.add_theme_color_override("font_color", Color("#ef476f"))
	elif ec.king_on_throne:
		_lbl_status.text = "Singgasana +15%"
		_lbl_status.add_theme_color_override("font_color", Color("#06d6a0"))
	elif ec.is_starving:
		_lbl_status.text = "Food Habis! (-20%)"
		_lbl_status.add_theme_color_override("font_color", Color("#f4a261"))
	else:
		_lbl_status.text = "Kerja %d%%" % int(roundf(ec.get_work_speed_multiplier() * 100.0))
		_lbl_status.add_theme_color_override("font_color", Color("#4cc9f0"))

	var wnum := _world.enemy_cmd.wave_count if _world.enemy_cmd != null else 0
	_lbl_wave.text = "Wv:%d" % wnum
	_build_cancel_btn.visible = (_world.pending_build_type != "")

	# Update Context Panel
	if is_instance_valid(_world.selected_building):
		var b := _world.selected_building
		var def: Dictionary = GameConfig.BUILDING_DEFS.get(b.building_type, {})
		_sel_panel.visible = true
		if b.can_upgrade():
			var uc := b.get_upgrade_cost()
			_sel_label.text = "%s Lv.%d\nHP %d/%d | Up: W%d S%d G%d" % [def.get("short", b.building_type), b.level, int(b.hp), int(b.max_hp), int(uc.get("wood", 0)), int(uc.get("stone", 0)), int(uc.get("gold", 0))]
			_sel_action_btn.visible = true
			_sel_action_btn.text = "Upgrade"
			_sel_action_btn.disabled = not ec.can_afford(uc)
		else:
			_sel_label.text = "%s Lv.%d (MAX)\nHP %d/%d" % [def.get("short", b.building_type), b.level, int(b.hp), int(b.max_hp)]
			_sel_action_btn.visible = false
	elif _world.selected_units.size() == 1 and is_instance_valid(_world.selected_units[0]) and _world.selected_units[0] is PokemonUnit:
		var u := _world.selected_units[0] as PokemonUnit
		var evo_id: String = str(u.species_data.get("evolves_to", ""))
		var evo_gold := int(u.species_data.get("evo_gold", 0))
		_sel_panel.visible = true
		_sel_label.text = "%s (%s)\nHP %d/%d | ATK %d" % [u.species_data.get("name", u.species_id), GameConfig.ROLE_LABELS.get(u.role, u.role), int(u.hp), int(u.max_hp), int(u.atk)]
		if evo_id != "" and _world.has_building("gym", 0):
			_sel_action_btn.visible = true
			_sel_action_btn.text = "Evo %dG" % evo_gold
			_sel_action_btn.disabled = ec.res["gold"] < evo_gold
		else:
			_sel_action_btn.visible = false
	else:
		_sel_panel.visible = false


func _on_sel_action_pressed() -> void:
	if is_instance_valid(_world.selected_building):
		var b := _world.selected_building
		if b.can_upgrade() and _world.economy.spend(b.get_upgrade_cost()):
			b.upgrade_building()
	elif _world.selected_units.size() == 1 and is_instance_valid(_world.selected_units[0]) and _world.selected_units[0] is PokemonUnit:
		var u := _world.selected_units[0] as PokemonUnit
		var evo_gold := int(u.species_data.get("evo_gold", 0))
		if _world.has_building("gym", 0) and _world.economy.spend({"gold": evo_gold}):
			u.evolve_now()
	refresh_hud()


func _update_minimap() -> void:
	if _world == null or _world.pmap == null or _world.fog == null:
		return
	var mw := _world.pmap.width
	var mh := _world.pmap.height
	for y in mh:
		for x in mw:
			var st := _world.fog.states[y * mw + x]
			if st == FogOfWar.STATE_UNSEEN:
				_minimap_img.set_pixel(x, y, Color("#0a0e14"))
			else:
				var t := _world.pmap.tiles[y * mw + x]
				var col := Color("#2a6f97") if t == ProceduralMap.TILE_WATER else Color("#4f9a3e")
				if st == FogOfWar.STATE_EXPLORED:
					col = col.darkened(0.45)
				_minimap_img.set_pixel(x, y, col)

	for b in _world.buildings:
		if is_instance_valid(b) and b.hp > 0.0 and (b.team == 0 or b.visible):
			var tile := _world.pmap.world_to_tile(b.global_position)
			var col := Color("#4cc9f0") if b.team == 0 else Color("#ef476f")
			_minimap_img.set_pixel(tile.x, tile.y, col)
	for u in _world.units:
		if is_instance_valid(u) and u.hp > 0.0 and (u.team == 0 or u.visible):
			var tile := _world.pmap.world_to_tile(u.global_position)
			var col := Color("#a8dadc") if u.team == 0 else Color("#ff758f")
			_minimap_img.set_pixel(tile.x, tile.y, col)
	if is_instance_valid(_world.king) and _world.king.hp > 0.0:
		var kt := _world.pmap.world_to_tile(_world.king.global_position)
		_minimap_img.set_pixel(kt.x, kt.y, Color("#ffd166"))
	_minimap_tex.update(_minimap_img)


func _on_minimap_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = true
	if pressed and _minimap_rect.size.x > 0 and _minimap_rect.size.y > 0:
		var uv := pos / _minimap_rect.size
		var world_pos := Vector2(
			clampf(uv.x, 0.0, 1.0) * float(GameConfig.MAP_W * GameConfig.TILE_SIZE),
			clampf(uv.y, 0.0, 1.0) * float(GameConfig.MAP_H * GameConfig.TILE_SIZE)
		)
		_world.camera.focus_on(world_pos)


func _build_overlays(root: Control) -> void:
	# Pause Overlay
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.03, 0.05, 0.08, 0.78)
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)

	var p_card := PanelContainer.new()
	p_card.set_anchors_preset(Control.PRESET_CENTER)
	p_card.offset_left = -90; p_card.offset_top = -55; p_card.offset_right = 90; p_card.offset_bottom = 55
	UIThemeHelper.style_panel(p_card)
	_pause_overlay.add_child(p_card)

	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 6)
	p_card.add_child(p_vb)

	var pt := Label.new()
	pt.text = "JEDA PERMAINAN"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 10)
	p_vb.add_child(pt)

	var btn_res := Button.new()
	btn_res.text = "Lanjutkan"
	UIThemeHelper.style_button(btn_res, Color("#2a9d8f"), Color("#e9c46a"), 8)
	btn_res.pressed.connect(_toggle_pause)
	p_vb.add_child(btn_res)

	var btn_sfx := Button.new()
	btn_sfx.text = "Audio: Aktif"
	UIThemeHelper.style_button(btn_sfx, Color("#264653"), Color("#4cc9f0"), 8)
	btn_sfx.pressed.connect(func():
		var nxt := not AudioManager.bgm_enabled
		AudioManager.set_bgm_enabled(nxt)
		AudioManager.set_sfx_enabled(nxt)
		btn_sfx.text = "Audio: %s" % ("Aktif" if nxt else "Mati")
	)
	p_vb.add_child(btn_sfx)

	var btn_menu := Button.new()
	btn_menu.text = "Keluar ke Menu"
	UIThemeHelper.style_button(btn_menu, Color("#9b2226"), Color("#e9c46a"), 8)
	btn_menu.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	p_vb.add_child(btn_menu)

	# End Game Overlay
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.03, 0.04, 0.07, 0.85)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var e_card := PanelContainer.new()
	e_card.set_anchors_preset(Control.PRESET_CENTER)
	e_card.offset_left = -125; e_card.offset_top = -70; e_card.offset_right = 125; e_card.offset_bottom = 70
	UIThemeHelper.style_panel(e_card)
	_end_overlay.add_child(e_card)

	var e_vb := VBoxContainer.new()
	e_vb.add_theme_constant_override("separation", 6)
	e_card.add_child(e_vb)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 12)
	e_vb.add_child(_end_title)

	_end_body = Label.new()
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_body.add_theme_font_size_override("font_size", 8)
	e_vb.add_child(_end_body)

	var e_hb := HBoxContainer.new()
	e_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	e_hb.add_theme_constant_override("separation", 8)
	e_vb.add_child(e_hb)

	var btn_again := Button.new()
	btn_again.text = "Main Lagi"
	UIThemeHelper.style_button(btn_again, Color("#2a9d8f"), Color("#ffd166"), 8)
	btn_again.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/GameWorld.tscn"))
	e_hb.add_child(btn_again)

	var btn_home := Button.new()
	btn_home.text = "Menu Utama"
	UIThemeHelper.style_button(btn_home, Color("#264653"), Color("#4cc9f0"), 8)
	btn_home.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	e_hb.add_child(btn_home)


func _toggle_pause() -> void:
	_pause_overlay.visible = not _pause_overlay.visible
	get_tree().paused = _pause_overlay.visible
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS


func _on_match_finished(won: bool, reason: String) -> void:
	_end_overlay.visible = true
	_end_title.text = "KEMENANGAN!" if won else "GAME OVER"
	_end_title.add_theme_color_override("font_color", Color("#06d6a0") if won else Color("#ef476f"))
	var st := GameState.last_match_stats
	_end_body.text = "%s\nDurasi: %d detik | Gelombang: %d | Musuh Kalah: %d" % [
		reason, int(st["duration_sec"]), int(st["waves_survived"]), int(st["enemies_defeated"])
	]
