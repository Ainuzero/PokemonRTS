extends CanvasLayer
class_name GameHUD
## GameHUD: Antarmuka layar sentuh 480x270 (bar sumber daya, status penalti/singgasana,
## minimap interaktif, deck 10 kartu, bangun/upgrade lv 1-5, perintah Raja, dan modal akhir).

var _world: GameWorld
var _active_tab: String = "deck" # "deck", "build", "king"

var _lbl_wood: Label
var _lbl_stone: Label
var _lbl_gold: Label
var _lbl_food: Label
var _lbl_status: Label
var _lbl_wave: Label

var _dock_content: HBoxContainer
var _tab_buttons: Dictionary = {}
var _sel_panel: PanelContainer
var _sel_label: Label
var _sel_action_btn: Button
var _build_cancel_btn: Button

var _minimap_rect: TextureRect
var _minimap_img: Image
var _minimap_tex: ImageTexture
var _minimap_timer: float = 0.0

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
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# === TOP BAR ===
	var top_panel := PanelContainer.new()
	top_panel.name = "TopBar"
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_bottom = 34
	UIThemeHelper.style_panel(top_panel, Color("#f7f1de"), Color("#2a75bb"))
	root.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 5)
	top_panel.add_child(top_hb)

	_lbl_wood = _make_res_label(Color("#397a3a"))
	_lbl_stone = _make_res_label(Color("#53687a"))
	_lbl_gold = _make_res_label(Color("#a66d00"))
	_lbl_food = _make_res_label(Color("#c73535"))
	_lbl_status = _make_res_label(Color("#2a75bb"))
	_lbl_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_wave = _make_res_label(Color("#183b66"))

	var res_labels: Array[Label] = [_lbl_wood, _lbl_stone, _lbl_gold, _lbl_food, _lbl_status, _lbl_wave]
	for l: Label in res_labels:
		top_hb.add_child(l)

	var zoom_out_btn := Button.new()
	zoom_out_btn.text = "-"
	zoom_out_btn.custom_minimum_size = Vector2(18, 20)
	UIThemeHelper.style_button(zoom_out_btn, Color("#dceeff"), Color("#2a75bb"), 10)
	zoom_out_btn.pressed.connect(func() -> void: _world.camera.zoom_by(0.85))
	top_hb.add_child(zoom_out_btn)

	var zoom_in_btn := Button.new()
	zoom_in_btn.text = "+"
	zoom_in_btn.custom_minimum_size = Vector2(18, 20)
	UIThemeHelper.style_button(zoom_in_btn, Color("#dceeff"), Color("#2a75bb"), 10)
	zoom_in_btn.pressed.connect(func() -> void: _world.camera.zoom_by(1.18))
	top_hb.add_child(zoom_in_btn)

	var pause_btn := Button.new()
	pause_btn.text = "Jeda"
	pause_btn.custom_minimum_size = Vector2(38, 22)
	UIThemeHelper.style_button(pause_btn, Color("#2a75bb"), Color("#ffcc00"), 8)
	pause_btn.pressed.connect(_toggle_pause)
	top_hb.add_child(pause_btn)

	# === MINIMAP (Bottom-Left) ===
	var mm_panel := PanelContainer.new()
	mm_panel.name = "MiniMapPanel"
	mm_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mm_panel.offset_left = 6
	mm_panel.offset_top = -122
	mm_panel.offset_right = 96
	mm_panel.offset_bottom = -74
	mm_panel.custom_minimum_size = Vector2(90, 48)
	UIThemeHelper.style_panel(mm_panel, Color("#f7f1de"), Color("#2a75bb"))
	root.add_child(mm_panel)

	_minimap_img = Image.create(_world.pmap.width, _world.pmap.height, false, Image.FORMAT_RGB8)
	_minimap_tex = ImageTexture.create_from_image(_minimap_img)
	_minimap_rect = TextureRect.new()
	_minimap_rect.texture = _minimap_tex
	_minimap_rect.custom_minimum_size = Vector2(80, 38)
	_minimap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_minimap_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_minimap_rect.gui_input.connect(_on_minimap_input)
	mm_panel.add_child(_minimap_rect)

	# === CONTEXT SELECTION PANEL (Bottom-Right above dock) ===
	_sel_panel = PanelContainer.new()
	_sel_panel.name = "SelectionPanel"
	_sel_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sel_panel.offset_left = -206
	_sel_panel.offset_top = -124
	_sel_panel.offset_right = -6
	_sel_panel.offset_bottom = -72
	_sel_panel.visible = false
	UIThemeHelper.style_panel(_sel_panel, Color("#f7f1de"), Color("#ffcc00"))
	root.add_child(_sel_panel)

	var sel_vb := HBoxContainer.new()
	sel_vb.add_theme_constant_override("separation", 4)
	_sel_panel.add_child(sel_vb)

	_sel_label = Label.new()
	_sel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_label.add_theme_font_size_override("font_size", 7)
	_sel_label.add_theme_color_override("font_color", Color("#183b66"))
	_sel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sel_vb.add_child(_sel_label)

	_sel_action_btn = Button.new()
	_sel_action_btn.custom_minimum_size = Vector2(58, 24)
	UIThemeHelper.style_button(_sel_action_btn, Color("#dceeff"), Color("#2a75bb"), 7)
	_sel_action_btn.pressed.connect(_on_sel_action_pressed)
	sel_vb.add_child(_sel_action_btn)

	# === BUILD PLACEMENT BANNER ===
	_build_cancel_btn = Button.new()
	_build_cancel_btn.name = "BuildCancel"
	_build_cancel_btn.text = "Tap Peta u/ Bangun [Batal]"
	_build_cancel_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_build_cancel_btn.offset_left = -96
	_build_cancel_btn.offset_top = 38
	_build_cancel_btn.offset_right = 96
	_build_cancel_btn.offset_bottom = 56
	_build_cancel_btn.visible = false
	UIThemeHelper.style_button(_build_cancel_btn, Color("#ee1515"), Color("#ffcc00"), 7)
	_build_cancel_btn.pressed.connect(func() -> void:
		_world.pending_build_type = ""
		refresh_hud()
	)
	root.add_child(_build_cancel_btn)

	# === BOTTOM ACTION DOCK ===
	var dock := PanelContainer.new()
	dock.name = "ActionDock"
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -66
	UIThemeHelper.style_panel(dock, Color("#eaf3fb"), Color("#2a75bb"))
	root.add_child(dock)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 2)
	dock.add_child(dock_vb)

	var tabs_hb := HBoxContainer.new()
	tabs_hb.add_theme_constant_override("separation", 4)
	dock_vb.add_child(tabs_hb)

	var tab_defs: Array[Dictionary] = [
		{"id": "deck", "txt": "Deck"},
		{"id": "build", "txt": "Bangun"},
		{"id": "king", "txt": "Raja"},
	]
	for t_info: Dictionary in tab_defs:
		var tab_id: String = str(t_info["id"])
		var tb := Button.new()
		tb.text = str(t_info["txt"])
		tb.custom_minimum_size = Vector2(54, 16)
		tb.pressed.connect(_switch_tab.bind(tab_id))
		tabs_hb.add_child(tb)
		_tab_buttons[tab_id] = tb

	var swipe_hint := Label.new()
	swipe_hint.text = "Geser kartu untuk melihat lainnya  >"
	swipe_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swipe_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	swipe_hint.add_theme_font_size_override("font_size", 6)
	swipe_hint.add_theme_color_override("font_color", Color("#53687a"))
	tabs_hb.add_child(swipe_hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 30)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	dock_vb.add_child(scroll)

	_dock_content = HBoxContainer.new()
	_dock_content.add_theme_constant_override("separation", 5)
	scroll.add_child(_dock_content)

	_rebuild_dock()
	_update_tab_buttons()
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
	_update_tab_buttons()


func _update_tab_buttons() -> void:
	for tab_id: String in _tab_buttons:
		var button: Button = _tab_buttons[tab_id]
		if tab_id == _active_tab:
			UIThemeHelper.style_button(button, Color("#2a75bb"), Color("#ffcc00"), 7)
		else:
			UIThemeHelper.style_button(button, Color("#f7f1de"), Color("#8ab6dc"), 7)


func _rebuild_dock() -> void:
	for c in _dock_content.get_children():
		c.queue_free()

	if _active_tab == "deck":
		var full_deck: Array = GameState.get_full_deck()
		for sp_item in full_deck:
			var sp_id: String = str(sp_item)
			var sp: Dictionary = PokemonDB.get_species(sp_id)
			if sp.is_empty():
				continue
			var b := Button.new()
			b.custom_minimum_size = Vector2(86, 30)
			var cost: Dictionary = sp.get("cost", {})
			var sp_name: String = str(sp.get("name", sp_id))
			b.text = "%s\nW%d G%d F%d" % [sp_name, int(cost.get("wood", 0)), int(cost.get("gold", 0)), int(cost.get("food", 0))]
			b.icon = PokemonDB.get_portrait(sp_id)
			b.expand_icon = true
			var role_str: String = str(sp.get("role", "fighter"))
			var role_col: Color = GameConfig.ROLE_COLORS.get(role_str, Color("#457b9d"))
			UIThemeHelper.style_button(b, Color("#fff9e8"), role_col, 7)
			b.pressed.connect(func() -> void: _world.try_summon_from_deck(sp_id))
			_dock_content.add_child(b)

	elif _active_tab == "build":
		var build_types: Array[String] = ["gym", "health_center", "farm", "mine", "lumberjack", "aula", "base"]
		for b_type: String in build_types:
			var def: Dictionary = GameConfig.BUILDING_DEFS.get(b_type, {})
			var cost: Dictionary = def.get("cost", {})
			var b := Button.new()
			b.custom_minimum_size = Vector2(82, 30)
			b.text = "%s\nW%d S%d G%d" % [str(def.get("short", b_type)), int(cost.get("wood", 0)), int(cost.get("stone", 0)), int(cost.get("gold", 0))]
			UIThemeHelper.style_button(b, Color("#dceeff"), Color("#2a75bb"), 7)
			b.pressed.connect(func() -> void:
				_world.pending_build_type = b_type
				AudioManager.play_sfx("tap")
				refresh_hud()
			)
			_dock_content.add_child(b)

	elif _active_tab == "king":
		var acts: Array[Dictionary] = [
			{"txt": "Pilih Raja", "col": Color("#e9c46a"), "fn": func() -> void: _world.select_unit_only(_world.king); _world.camera.focus_on(_world.king.global_position)},
			{"txt": "Singgasana\n(+15% Kerja)", "col": Color("#06d6a0"), "fn": func() -> void: _world.try_king_sit_throne()},
			{"txt": "Mundur\nCepat", "col": Color("#f4a261"), "fn": func() -> void: _world.try_king_retreat()},
			{"txt": "Kemah\nDarurat", "col": Color("#ef476f"), "fn": func() -> void: _world.try_king_build_emergency_camp()},
			{"txt": "Pilih\nPasukan", "col": Color("#4cc9f0"), "fn": func() -> void: _world.select_all_combat_units()},
			{"txt": "Kumpul\nke Raja", "col": Color("#a8dadc"), "fn": func() -> void: _world.rally_all_to_king()},
		]
		for a: Dictionary in acts:
			var b := Button.new()
			b.custom_minimum_size = Vector2(82, 30)
			b.text = str(a["txt"])
			var btn_col: Color = a["col"]
			var cb: Callable = a["fn"]
			UIThemeHelper.style_button(b, Color("#fff9e8"), btn_col, 7)
			b.pressed.connect(cb)
			_dock_content.add_child(b)


func refresh_hud() -> void:
	if _world == null or _world.economy == null:
		return
	var ec: EconomyManager = _world.economy
	_lbl_wood.text = "Kayu:%d/%d" % [int(ec.res.get("wood", 0)), int(ec.get_cap("wood"))]
	_lbl_stone.text = "Batu:%d/%d" % [int(ec.res.get("stone", 0)), int(ec.get_cap("stone"))]
	_lbl_gold.text = "Emas:%d/%d" % [int(ec.res.get("gold", 0)), int(ec.get_cap("gold"))]
	_lbl_food.text = "Berry:%d/%d" % [int(ec.res.get("food", 0)), int(ec.get_cap("food"))]

	if ec.recovery_timer > 0.0:
		_lbl_status.text = "DESA PULIH %ds" % int(ceilf(ec.recovery_timer))
		_lbl_status.add_theme_color_override("font_color", Color("#ef476f"))
	elif ec.king_on_throne:
		_lbl_status.text = "Aula +15%"
		_lbl_status.add_theme_color_override("font_color", Color("#397a3a"))
	elif ec.is_starving:
		_lbl_status.text = "LAPAR -20%"
		_lbl_status.add_theme_color_override("font_color", Color("#ee1515"))
	else:
		var work_pct: int = int(roundf(float(ec.get_work_speed_multiplier()) * 100.0))
		_lbl_status.text = "Kerja %d%%" % work_pct
		_lbl_status.add_theme_color_override("font_color", Color("#2a75bb"))

	var rival_count: int = _world.enemy_cmd.get_remaining_rival_count() if _world.enemy_cmd != null else GameConfig.MAX_RIVALS
	_lbl_wave.text = "Lawan:%d" % rival_count
	_build_cancel_btn.visible = (_world.pending_build_type != "")

	# Update Context Panel
	if is_instance_valid(_world.selected_building):
		var b: RTSBuilding = _world.selected_building
		var def: Dictionary = GameConfig.BUILDING_DEFS.get(b.building_type, {})
		_sel_panel.visible = true
		if bool(b.can_upgrade()):
			var uc: Dictionary = b.get_upgrade_cost()
			_sel_label.text = "%s Lv.%d\nHP %d/%d | Up: W%d S%d G%d" % [str(def.get("short", b.building_type)), b.level, int(b.hp), int(b.max_hp), int(uc.get("wood", 0)), int(uc.get("stone", 0)), int(uc.get("gold", 0))]
			_sel_action_btn.visible = true
			_sel_action_btn.text = "Upgrade"
			_sel_action_btn.disabled = not bool(ec.can_afford(uc))
		else:
			_sel_label.text = "%s Lv.%d (MAX)\nHP %d/%d" % [str(def.get("short", b.building_type)), b.level, int(b.hp), int(b.max_hp)]
			_sel_action_btn.visible = false
	elif _world.selected_units.size() == 1 and is_instance_valid(_world.selected_units[0]) and _world.selected_units[0] is PokemonUnit:
		var u := _world.selected_units[0] as PokemonUnit
		var evo_id: String = str(u.species_data.get("evolves_to", ""))
		var evo_gold: int = int(u.species_data.get("evo_gold", 0))
		_sel_panel.visible = true
		var sp_name: String = str(u.species_data.get("name", u.species_id))
		var role_lbl: String = str(GameConfig.ROLE_LABELS.get(u.role, u.role))
		_sel_label.text = "%s (%s)\nHP %d/%d | ATK %d" % [sp_name, role_lbl, int(u.hp), int(u.max_hp), int(u.atk)]
		if evo_id != "" and _world.has_building("gym", 0):
			_sel_action_btn.visible = true
			_sel_action_btn.text = "Evo %dG" % evo_gold
			_sel_action_btn.disabled = float(ec.res.get("gold", 0.0)) < float(evo_gold)
		else:
			_sel_action_btn.visible = false
	else:
		_sel_panel.visible = false


func _on_sel_action_pressed() -> void:
	if is_instance_valid(_world.selected_building):
		var b: RTSBuilding = _world.selected_building
		if bool(b.can_upgrade()) and bool(_world.economy.spend(b.get_upgrade_cost())):
			b.upgrade_building()
	elif _world.selected_units.size() == 1 and is_instance_valid(_world.selected_units[0]) and _world.selected_units[0] is PokemonUnit:
		var u := _world.selected_units[0] as PokemonUnit
		var evo_gold: int = int(u.species_data.get("evo_gold", 0))
		if _world.has_building("gym", 0) and bool(_world.economy.spend({"gold": evo_gold})):
			u.evolve_now()
	refresh_hud()


func _update_minimap() -> void:
	if _world == null or _world.pmap == null or _world.fog == null:
		return
	var mw: int = int(_world.pmap.width)
	var mh: int = int(_world.pmap.height)
	for y in range(mh):
		for x in range(mw):
			var st: int = int(_world.fog.states[y * mw + x])
			if st == FogOfWar.STATE_UNSEEN:
				_minimap_img.set_pixel(x, y, Color("#173455"))
			else:
				var t: int = int(_world.pmap.tiles[y * mw + x])
				var col: Color = Color("#55bde8") if t == ProceduralMap.TILE_WATER else Color("#8ecf69")
				if st == FogOfWar.STATE_EXPLORED:
					col = col.darkened(0.35)
				_minimap_img.set_pixel(x, y, col)

	for b in _world.buildings:
		if is_instance_valid(b) and b.hp > 0.0 and (b.team == 0 or b.visible):
			var tile: Vector2i = _world.pmap.world_to_tile(b.global_position)
			var col: Color = Color("#2a75bb") if b.team == 0 else Color("#ee1515")
			_minimap_img.set_pixel(tile.x, tile.y, col)
	for u in _world.units:
		if is_instance_valid(u) and u.hp > 0.0 and (u.team == 0 or u.visible):
			var tile: Vector2i = _world.pmap.world_to_tile(u.global_position)
			var col: Color = Color("#ffcc00") if u.team == 0 else Color("#ee1515")
			_minimap_img.set_pixel(tile.x, tile.y, col)
	if is_instance_valid(_world.king) and _world.king.hp > 0.0:
		var kt: Vector2i = _world.pmap.world_to_tile(_world.king.global_position)
		_minimap_img.set_pixel(kt.x, kt.y, Color("#ffcc00"))
	for rival_king in _world.enemy_kings:
		if is_instance_valid(rival_king) and rival_king.hp > 0.0 and rival_king.visible:
			var enemy_tile: Vector2i = _world.pmap.world_to_tile(rival_king.global_position)
			_minimap_img.set_pixel(enemy_tile.x, enemy_tile.y, Color("#ee1515"))
	_minimap_tex.update(_minimap_img)


func _on_minimap_input(event: InputEvent) -> void:
	var screen_pos := Vector2.ZERO
	var has_pointer := false
	if event is InputEventScreenTouch:
		var touch_ev := event as InputEventScreenTouch
		if touch_ev.pressed:
			screen_pos = touch_ev.position
			has_pointer = true
	elif event is InputEventScreenDrag:
		screen_pos = (event as InputEventScreenDrag).position
		has_pointer = true
	elif event is InputEventMouseButton:
		var btn_ev := event as InputEventMouseButton
		if btn_ev.pressed and btn_ev.button_index == MOUSE_BUTTON_LEFT:
			screen_pos = btn_ev.position
			has_pointer = true
	elif event is InputEventMouseMotion:
		var motion_ev := event as InputEventMouseMotion
		if (motion_ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			screen_pos = motion_ev.position
			has_pointer = true
	if not has_pointer or _minimap_rect.size.x <= 0.0 or _minimap_rect.size.y <= 0.0:
		return

	var local_pos: Vector2 = _minimap_rect.get_global_transform_with_canvas().affine_inverse() * screen_pos
	var map_size := Vector2(float(_world.pmap.width), float(_world.pmap.height))
	var map_scale: float = minf(_minimap_rect.size.x / map_size.x, _minimap_rect.size.y / map_size.y)
	var displayed_size := map_size * map_scale
	var displayed_origin := (_minimap_rect.size - displayed_size) * 0.5
	var uv: Vector2 = (local_pos - displayed_origin) / displayed_size
	var world_pos := Vector2(
		clampf(uv.x, 0.0, 1.0) * float(_world.pmap.width * _world.pmap.tile_size),
		clampf(uv.y, 0.0, 1.0) * float(_world.pmap.height * _world.pmap.tile_size)
	)
	_world.camera.focus_on(world_pos)


func _build_overlays(root: Control) -> void:
	# Pause Overlay
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.08, 0.24, 0.40, 0.72)
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)

	var p_card := PanelContainer.new()
	p_card.set_anchors_preset(Control.PRESET_CENTER)
	p_card.offset_left = -100
	p_card.offset_top = -58
	p_card.offset_right = 100
	p_card.offset_bottom = 58
	UIThemeHelper.style_panel(p_card, Color("#f7f1de"), Color("#ffcc00"))
	_pause_overlay.add_child(p_card)

	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 6)
	p_card.add_child(p_vb)

	var pt := Label.new()
	pt.text = "JEDA PERMAINAN"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 10)
	pt.add_theme_color_override("font_color", Color("#183b66"))
	p_vb.add_child(pt)

	var btn_res := Button.new()
	btn_res.text = "Lanjutkan"
	UIThemeHelper.style_button(btn_res, Color("#2a75bb"), Color("#ffcc00"), 8)
	btn_res.pressed.connect(_toggle_pause)
	p_vb.add_child(btn_res)

	var btn_sfx := Button.new()
	btn_sfx.text = "Audio: Aktif"
	UIThemeHelper.style_button(btn_sfx, Color("#dceeff"), Color("#2a75bb"), 8)
	btn_sfx.pressed.connect(func() -> void:
		var nxt: bool = not bool(AudioManager.bgm_enabled)
		AudioManager.set_bgm_enabled(nxt)
		AudioManager.set_sfx_enabled(nxt)
		btn_sfx.text = "Audio: %s" % ("Aktif" if nxt else "Mati")
	)
	p_vb.add_child(btn_sfx)

	var btn_menu := Button.new()
	btn_menu.text = "Keluar ke Menu"
	UIThemeHelper.style_button(btn_menu, Color("#ee1515"), Color("#ffcc00"), 8)
	btn_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	p_vb.add_child(btn_menu)

	# End Game Overlay
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.08, 0.24, 0.40, 0.78)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var e_card := PanelContainer.new()
	e_card.set_anchors_preset(Control.PRESET_CENTER)
	e_card.offset_left = -135
	e_card.offset_top = -74
	e_card.offset_right = 135
	e_card.offset_bottom = 74
	UIThemeHelper.style_panel(e_card, Color("#f7f1de"), Color("#ffcc00"))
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
	_end_body.add_theme_color_override("font_color", Color("#183b66"))
	e_vb.add_child(_end_body)

	var e_hb := HBoxContainer.new()
	e_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	e_hb.add_theme_constant_override("separation", 8)
	e_vb.add_child(e_hb)

	var btn_again := Button.new()
	btn_again.text = "Main Lagi"
	UIThemeHelper.style_button(btn_again, Color("#2a75bb"), Color("#ffcc00"), 8)
	btn_again.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/GameWorld.tscn"))
	e_hb.add_child(btn_again)

	var btn_home := Button.new()
	btn_home.text = "Menu Utama"
	UIThemeHelper.style_button(btn_home, Color("#dceeff"), Color("#2a75bb"), 8)
	btn_home.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	e_hb.add_child(btn_home)


func _toggle_pause() -> void:
	_pause_overlay.visible = not _pause_overlay.visible
	get_tree().paused = _pause_overlay.visible
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS


func _on_match_finished(won: bool, reason: String) -> void:
	_end_overlay.visible = true
	_end_title.text = "KEMENANGAN!" if won else "GAME OVER"
	_end_title.add_theme_color_override("font_color", Color("#397a3a") if won else Color("#ee1515"))
	var st: Dictionary = GameState.last_match_stats
	_end_body.text = "%s\nDurasi: %d detik | Pasukan lawan: %d | Unit dikalahkan: %d" % [
		reason, int(st.get("duration_sec", 0)), int(st.get("enemy_units_spawned", 0)), int(st.get("enemies_defeated", 0))
	]