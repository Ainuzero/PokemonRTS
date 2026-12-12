extends Node2D
class_name GameWorld
## GameWorld: Scene inti gameplay PokemonRTS yang mengoordinasikan peta prosedural,
## Fog of War, navigasi AStarGrid2D/Flow Field, ekonomi, bangunan, King/Queen, dan unit Pokémon.

signal hud_dirty()
signal match_finished(won: bool, reason: String)

var pmap: ProceduralMap
var fog: FogOfWar
var nav: FlowAStarNav
var economy: EconomyManager
var vfx: VfxManager
var camera: TouchCamera
var enemy_cmd: EnemyCommander

var king: KingUnit
var enemy_kings: Array[KingUnit] = []
var units: Array[PokemonUnit] = []
var buildings: Array[RTSBuilding] = []

var selected_units: Array[Node2D] = []
var selected_building: RTSBuilding = null
var pending_build_type: String = ""
var village_destroyed: bool = false
var match_ended: bool = false
var match_time: float = 0.0
var enemies_defeated: int = 0
var map_seed: int = 0

var _player_spawn: Vector2 = Vector2.ZERO
var _enemy_spawns: Array[Vector2] = []
var _fog_timer: float = 0.0
var _hud: CanvasLayer = null
var _ui_container: Node2D


func _ready() -> void:
	AudioManager.play_bgm("village")

	pmap = ProceduralMap.new()
	pmap.configure(GameState.map_size)
	add_child(pmap)
	var gen_info: Dictionary = pmap.generate(map_seed)

	var map_px_h: float = float(pmap.height * pmap.tile_size)
	var fallback_player := Vector2(float(GameConfig.TILE_SIZE * 10), map_px_h * 0.5)

	_player_spawn = gen_info.get("player_spawn", fallback_player)
	_enemy_spawns = gen_info.get("enemy_spawns", [])
	if _player_spawn.length_squared() < 10.0:
		_player_spawn = fallback_player

	nav = FlowAStarNav.new()
	add_child(nav)
	nav.setup_from_map(pmap)

	economy = EconomyManager.new()
	add_child(economy)
	economy.bonus_gold_found.connect(func(_g: Variant) -> void: hud_dirty.emit())

	vfx = VfxManager.new()
	add_child(vfx)

	fog = FogOfWar.new()
	fog.configure(pmap.width, pmap.height, pmap.tile_size)
	add_child(fog)

	_ui_container = Node2D.new()
	_ui_container.z_index = 40
	add_child(_ui_container)

	# 1. Pasang & pusatkan kamera ke titik spawn pemain lebih awal
	camera = TouchCamera.new()
	add_child(camera)
	camera.configure_bounds(pmap.width, pmap.height, pmap.tile_size)
	camera.make_current()
	camera.focus_on(_player_spawn)
	camera.world_tapped.connect(_on_world_tapped)

	# 2. Pasang HUD lebih awal agar tombol kontrol dan minimap langsung tampil
	_hud = GameHUD.new()
	add_child(_hud)
	_hud.setup(self)

	# 3. Buka area pandang awal di sekitar spawn pemain sebelum entitas selesai dipasang
	fog.update_vision([{"pos": _player_spawn, "radius": 12}])

	# 4. Pasang bangunan, Raja/Ratu, dan pasukan awal
	_setup_starting_entities()

	enemy_cmd = EnemyCommander.new()
	add_child(enemy_cmd)
	enemy_cmd.setup(self, _enemy_spawns)

	_update_fog_now()
	hud_dirty.emit()


func _process(delta: float) -> void:
	if match_ended:
		return
	match_time += delta
	economy.tick(delta, buildings, units)

	_fog_timer += delta
	if _fog_timer >= 0.12:
		_fog_timer = 0.0
		_update_fog_now()
		hud_dirty.emit()


func _setup_starting_entities() -> void:
	# Desa Pemain
	spawn_building("base", 0, _player_spawn, 1)
	spawn_building("aula", 0, _player_spawn + Vector2(-56, -24), 1)
	spawn_building("farm", 0, _player_spawn + Vector2(56, 20), 1)

	king = KingUnit.new()
	add_child(king)
	king.setup(self, GameState.ruler_gender, GameState.ruler_hair)
	king.global_position = _player_spawn + Vector2(0, 34)
	king.king_died.connect(_on_king_died)
	king.throne_state_changed.connect(_on_king_throne_changed)

	# Always seed actual workers so the opening economy does not depend on deck choices.
	var worker_id: String = GameState.deck_worker_id if GameState.deck_worker_id != "" else "caterpie"
	if str(PokemonDB.get_species(worker_id).get("role", "")) != "worker":
		worker_id = "caterpie"
	var worker_a := spawn_pokemon_unit(worker_id, 0, _player_spawn + Vector2(-34, 34))
	var worker_b := spawn_pokemon_unit(worker_id, 0, _player_spawn + Vector2(34, 34))
	if worker_a.role == "worker":
		worker_a.assigned_res_type = "wood"
	if worker_b.role == "worker":
		worker_b.assigned_res_type = "stone"
	select_unit_only(king)

	economy.recalculate_caps(buildings)


func spawn_building(b_type: String, b_team: int, world_pos: Vector2, lv: int = 1) -> RTSBuilding:
	var b := RTSBuilding.new()
	add_child(b)
	b.global_position = world_pos
	b.setup(b_type, b_team, self, lv)
	b.destroyed.connect(_on_building_destroyed)
	b.upgraded.connect(_on_building_upgraded)
	buildings.append(b)
	nav.set_building_obstacle(world_pos, Vector2i(2, 2), true)
	if b_team == 0:
		economy.recalculate_caps(buildings)
		if b_type == "base" or b_type == "emergency_camp":
			village_destroyed = false
	return b


func spawn_pokemon_unit(sp_id: String, u_team: int, world_pos: Vector2) -> PokemonUnit:
	var u := PokemonUnit.new()
	add_child(u)
	u.global_position = world_pos
	var home: Vector2 = _player_spawn
	for i in range(_enemy_spawns.size()):
		if i + 1 == u_team:
			home = _enemy_spawns[i]
			break
	u.setup(sp_id, u_team, self, home)
	u.unit_died.connect(_on_unit_died)
	units.append(u)
	return u


func try_summon_from_deck(sp_id: String) -> bool:
	var sp: Dictionary = PokemonDB.get_species(sp_id)
	if sp.is_empty():
		return false
	if get_units_for_team(0).size() >= GameConfig.PLAYER_UNIT_LIMIT:
		show_floating_text("Batas pasukan tercapai!", king.global_position + Vector2(0, -24), Color("#ffadad"))
		return false
	var role: String = str(sp.get("role", "fighter"))
	var spawn_b: RTSBuilding = null
	if role == "worker" or role == "scout":
		spawn_b = get_team_base(0)
	else:
		spawn_b = get_team_building("gym", 0)
		if spawn_b == null:
			if is_instance_valid(king):
				show_floating_text("Butuh Gym untuk melatih unit tempur!", king.global_position + Vector2(0, -24), Color("#ffadad"))
			AudioManager.play_sfx("alert")
			return false

	if spawn_b == null or spawn_b.hp <= 0.0:
		if is_instance_valid(king):
			show_floating_text("Tidak ada Base/Kemah Darurat!", king.global_position + Vector2(0, -24), Color("#ffadad"))
		AudioManager.play_sfx("alert")
		return false

	var cost: Dictionary = sp.get("cost", {})
	if not bool(economy.spend(cost)):
		show_floating_text("Sumber daya tidak cukup!", spawn_b.global_position + Vector2(0, -28), Color("#ffd166"))
		AudioManager.play_sfx("alert")
		return false

	var off := Vector2(randf_range(-28.0, 28.0), randf_range(24.0, 40.0))
	var u: PokemonUnit = spawn_pokemon_unit(sp_id, 0, spawn_b.global_position + off)
	vfx.spawn_vfx("evolve", u.global_position, 0.5)
	AudioManager.play_sfx("select")
	hud_dirty.emit()
	return true


func try_place_building(b_type: String, world_pos: Vector2) -> bool:
	var tile: Vector2i = pmap.world_to_tile(world_pos)
	if not bool(pmap.is_walkable_tile(tile.x, tile.y)):
		show_floating_text("Tidak bisa membangun di air!", world_pos, Color("#ffadad"))
		return false
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.global_position.distance_to(world_pos) < 42.0:
			show_floating_text("Terlalu dekat bangunan lain!", world_pos, Color("#ffadad"))
			return false
	var def: Dictionary = GameConfig.BUILDING_DEFS.get(b_type, {})
	var cost: Dictionary = def.get("cost", {})
	if not bool(economy.spend(cost)):
		show_floating_text("Sumber daya kurang!", world_pos, Color("#ffd166"))
		AudioManager.play_sfx("alert")
		return false

	var nb: RTSBuilding = spawn_building(b_type, 0, pmap.tile_to_world(tile), 1)
	vfx.spawn_vfx("smoke", nb.global_position, 0.7)
	AudioManager.play_sfx("build")
	pending_build_type = ""
	hud_dirty.emit()
	return true


func try_king_sit_throne() -> void:
	if not is_instance_valid(king) or king.hp <= 0.0:
		return
	var aula: RTSBuilding = get_team_building("aula", 0)
	if aula == null:
		show_floating_text("Bangun Aula terlebih dahulu!", king.global_position + Vector2(0, -24), Color("#ffd166"))
		return
	king.order_sit_throne(aula)
	show_floating_text("Menuju Singgasana (+15% kerja)", aula.global_position + Vector2(0, -26), Color("#06d6a0"))
	AudioManager.play_sfx("command")


func try_king_retreat() -> void:
	if not is_instance_valid(king) or king.hp <= 0.0:
		return
	var safe := Vector2(48.0, float(pmap.height * pmap.tile_size - 48))
	var b: RTSBuilding = get_team_base(0)
	if b != null:
		safe = b.global_position + Vector2(-28.0, 28.0)
	king.order_retreat(safe)
	show_floating_text("Raja Mundur!", king.global_position + Vector2(0, -22), Color("#ffd166"))
	AudioManager.play_sfx("command")


func try_king_build_emergency_camp() -> void:
	if not is_instance_valid(king) or king.hp <= 0.0:
		return
	if not village_destroyed and get_team_base(0) != null:
		show_floating_text("Desa masih berdiri!", king.global_position + Vector2(0, -22), Color("#ffd166"))
		return
	var tile: Vector2i = pmap.world_to_tile(king.global_position)
	if not bool(pmap.is_walkable_tile(tile.x, tile.y)):
		return
	var camp_def: Dictionary = GameConfig.BUILDING_DEFS.get("emergency_camp", {})
	var cost: Dictionary = camp_def.get("cost", {})
	if not bool(economy.spend(cost)):
		show_floating_text("Butuh 30 Kayu & 15 Batu!", king.global_position + Vector2(0, -22), Color("#ffadad"))
		return
	var camp: RTSBuilding = spawn_building("emergency_camp", 0, king.global_position + Vector2(0, -20), 1)
	vfx.spawn_vfx("evolve", camp.global_position, 0.7)
	AudioManager.play_sfx("build")
	show_floating_text("Kemah Darurat Berdiri!", camp.global_position + Vector2(0, -24), Color("#06d6a0"))
	hud_dirty.emit()


func select_all_combat_units() -> void:
	_clear_selection()
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team == 0 and u.role != "worker":
			u.set_selected(true)
			selected_units.append(u)
	AudioManager.play_sfx("select")
	hud_dirty.emit()


func select_unit_only(node: Node2D) -> void:
	_clear_selection()
	if is_instance_valid(node):
		node.set_selected(true)
		selected_units.append(node)
	hud_dirty.emit()


func rally_all_to_king() -> void:
	if not is_instance_valid(king):
		return
	nav.build_flow_field(king.global_position)
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team == 0 and u.role != "worker":
			var off := Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))
			u.order_move(king.global_position + off)
	show_floating_text("Pasukan Berkumpul!", king.global_position + Vector2(0, -24), Color("#4cc9f0"))
	AudioManager.play_sfx("battle_horn")


func _on_world_tapped(world_pos: Vector2) -> void:
	if match_ended:
		return

	if pending_build_type != "":
		try_place_building(pending_build_type, world_pos)
		return

	if is_instance_valid(king) and king.hp > 0.0 and king.global_position.distance_to(world_pos) <= 18.0:
		select_unit_only(king)
		AudioManager.play_sfx("select")
		return

	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team == 0:
			if u.global_position.distance_to(world_pos) <= 16.0:
				select_unit_only(u)
				AudioManager.play_sfx("select")
				return

	var tapped_enemy: Node2D = null
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team != 0 and u.visible:
			if u.global_position.distance_to(world_pos) <= 18.0:
				tapped_enemy = u
				break
	if tapped_enemy == null:
		for b in buildings:
			if is_instance_valid(b) and b.hp > 0.0 and b.team != 0 and bool(fog.is_explored_world(b.global_position)):
				if b.global_position.distance_to(world_pos) <= 26.0:
					tapped_enemy = b
					break
	if tapped_enemy == null:
		for rival_king in enemy_kings:
			if is_instance_valid(rival_king) and rival_king.hp > 0.0 and rival_king.visible:
				if rival_king.global_position.distance_to(world_pos) <= 18.0:
					tapped_enemy = rival_king
					break

	if tapped_enemy != null and not selected_units.is_empty():
		for su in selected_units:
			if is_instance_valid(su) and su is PokemonUnit:
				var pu := su as PokemonUnit
				pu.order_attack(tapped_enemy)
			elif is_instance_valid(su) and su is KingUnit:
				var ku := su as KingUnit
				ku.order_attack(tapped_enemy)
		_spawn_tap_marker(tapped_enemy.global_position, Color("#ef476f"))
		AudioManager.play_sfx("command")
		return

	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == 0:
			if b.global_position.distance_to(world_pos) <= 24.0:
				if b.building_type == "aula" and (king in selected_units):
					king.order_sit_throne(b)
					_spawn_tap_marker(b.global_position, Color("#06d6a0"))
					return
				_clear_selection()
				selected_building = b
				b.set_selected(true)
				AudioManager.play_sfx("select")
				hud_dirty.emit()
				return

	if not selected_units.is_empty():
		var count: int = selected_units.size()
		for i in range(count):
			var su: Node2D = selected_units[i]
			if not is_instance_valid(su):
				continue
			var spread: Vector2 = Vector2.ZERO if count == 1 else Vector2(cos(float(i) * 2.1) * 16.0, sin(float(i) * 2.1) * 16.0)
			if su is KingUnit:
				var ku := su as KingUnit
				ku.move_to(world_pos)
			elif su is PokemonUnit:
				var pu := su as PokemonUnit
				pu.order_move(world_pos + spread)
		_spawn_tap_marker(world_pos, Color("#4cc9f0"))
		AudioManager.play_sfx("command")


func _clear_selection() -> void:
	for su in selected_units:
		if is_instance_valid(su):
			su.set_selected(false)
	selected_units.clear()
	if is_instance_valid(selected_building):
		selected_building.set_selected(false)
	selected_building = null


func _update_fog_now() -> void:
	var revealers: Array = []
	if is_instance_valid(king) and king.hp > 0.0:
		revealers.append({"pos": king.global_position, "radius": king.vision_tiles})
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team == 0:
			revealers.append({"pos": u.global_position, "radius": u.vision_tiles})
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == 0:
			revealers.append({"pos": b.global_position, "radius": b.vision_tiles})
	if revealers.is_empty():
		revealers.append({"pos": _player_spawn, "radius": 8})
	fog.update_vision(revealers)

	for b in buildings:
		if is_instance_valid(b) and b.team != 0:
			b.visible = bool(fog.is_explored_world(b.global_position))


func get_units_for_team(u_team: int) -> Array:
	var out: Array = []
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team == u_team:
			out.append(u)
	return out


func get_hostile_targets(team_id: int) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for u in units:
		if is_instance_valid(u) and u.hp > 0.0 and u.team != team_id:
			out.append(u)
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team != team_id:
			out.append(b)
	if is_instance_valid(king) and king.hp > 0.0 and king.team != team_id:
		out.append(king)
	for rival_king in enemy_kings:
		if is_instance_valid(rival_king) and rival_king.hp > 0.0 and rival_king.team != team_id:
			out.append(rival_king)
	return out


func get_buildings_for_team(b_team: int) -> Array:
	var out: Array = []
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == b_team:
			out.append(b)
	return out


func get_team_base(b_team: int) -> RTSBuilding:
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == b_team:
			if b.building_type == "base" or b.building_type == "emergency_camp":
				return b
	return null


func get_team_building(b_type: String, b_team: int) -> RTSBuilding:
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == b_team and b.building_type == b_type:
			return b
	return null


func has_building(b_type: String, b_team: int) -> bool:
	return get_team_building(b_type, b_team) != null


func get_highest_building_level(b_type: String) -> int:
	var mx: int = 1
	for b in buildings:
		if is_instance_valid(b) and b.hp > 0.0 and b.team == 0 and b.building_type == b_type:
			mx = maxi(mx, b.level)
	return mx


func notify_wave(w_num: int) -> void:
	if is_instance_valid(king):
		show_floating_text("Gelombang Musuh #%d!" % w_num, king.global_position + Vector2(0, -30), Color("#ef476f"))
	AudioManager.play_sfx("battle_horn")
	if w_num >= 2:
		AudioManager.play_bgm("battle")


func show_floating_text(msg: String, world_pos: Vector2, col: Color = Color.WHITE) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = world_pos - Vector2(55, 8)
	lbl.size = Vector2(110, 14)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 2)
	_ui_container.add_child(lbl)
	var tw: Tween = create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 16.0, 1.1)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.1)
	tw.tween_callback(lbl.queue_free)


func _spawn_tap_marker(pos: Vector2, col: Color) -> void:
	var ring := Node2D.new()
	ring.position = pos
	ring.z_index = 38
	_ui_container.add_child(ring)
	var sp := Sprite2D.new()
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for a in range(0, 360, 15):
		var rad: float = deg_to_rad(float(a))
		var px: int = clampi(int(6.0 + cos(rad) * 4.5), 0, 11)
		var py: int = clampi(int(6.0 + sin(rad) * 4.5), 0, 11)
		img.set_pixel(px, py, col)
	sp.texture = ImageTexture.create_from_image(img)
	ring.add_child(sp)
	var tw: Tween = create_tween()
	tw.tween_property(sp, "scale", Vector2(1.8, 1.8), 0.30)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.30)
	tw.tween_callback(ring.queue_free)


func _on_king_throne_changed(on_throne: bool) -> void:
	economy.king_on_throne = on_throne
	hud_dirty.emit()


func _on_king_died() -> void:
	if match_ended:
		return
	_finish_match(false, "Raja/Ratu gugur di medan perang!")


func _on_enemy_king_died(rival_king: KingUnit) -> void:
	if is_instance_valid(rival_king) and enemy_cmd != null:
		enemy_cmd.eliminate_rival(rival_king.team)


func _on_unit_died(u: PokemonUnit) -> void:
	if u in selected_units:
		selected_units.erase(u)
	if u.team != 0:
		enemies_defeated += 1
	units.erase(u)
	u.queue_free()
	hud_dirty.emit()


func _on_building_upgraded(b: RTSBuilding) -> void:
	if b.team == 0:
		economy.recalculate_caps(buildings)
		vfx.spawn_vfx("evolve", b.global_position, 0.65)
		AudioManager.play_sfx("upgrade")
	hud_dirty.emit()


func _on_building_destroyed(b: RTSBuilding) -> void:
	vfx.spawn_vfx("explosion", b.global_position, 0.85)
	nav.set_building_obstacle(b.global_position, Vector2i(2, 2), false)
	if selected_building == b:
		selected_building = null
	buildings.erase(b)
	b.queue_free()

	if b.team == 0:
		economy.recalculate_caps(buildings)
		if (b.building_type == "base" or b.building_type == "emergency_camp") and get_team_base(0) == null:
			village_destroyed = true
			economy.trigger_village_destroyed_penalty()
			AudioManager.play_sfx("alert")
			if is_instance_valid(king):
				show_floating_text("Desa Hancur! -50% Simpan / -30% Kerja (180d)", king.global_position + Vector2(0, -34), Color("#ef476f"))
	else:
		if b.building_type == "base" and enemy_cmd != null:
			enemy_cmd.eliminate_rival(b.team)
		if enemy_cmd == null or enemy_cmd.get_remaining_rival_count() == 0:
			_finish_match(true, "Seluruh 10 rival berhasil dikalahkan!")
	hud_dirty.emit()


func _finish_match(won: bool, reason: String) -> void:
	match_ended = true
	AudioManager.play_bgm("victory" if won else "gameover")
	GameState.last_match_stats = {
		"won": won,
		"duration_sec": match_time,
		"enemy_units_spawned": enemy_cmd.wave_count if enemy_cmd != null else 0,
		"rivals_remaining": enemy_cmd.get_remaining_rival_count() if enemy_cmd != null else 0,
		"enemies_defeated": enemies_defeated,
		"reason": reason,
	}
	match_finished.emit(won, reason)
