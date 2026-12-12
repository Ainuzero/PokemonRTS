extends Node2D
class_name PokemonUnit
## PokemonUnit: Unit RTS Pokémon berbasis PMD SpriteCollab (Walk-Anim.png),
## Behavior Tree (Beehave), navigasi AStarGrid2D/Flow Field, peran RTS, stealth, heal, dan evolusi.

signal unit_died(unit: PokemonUnit)
signal unit_evolved(unit: PokemonUnit, new_id: String)

var species_id := "bulbasaur"
var species_data: Dictionary = {}
var team := 0 # 0 = Pemain, 1 = AI Musuh
var role := "fighter"
var types: Array = []

var hp := 100.0
var max_hp := 100.0
var atk := 15.0
var def_stat := 5.0
var spd := 50.0
var atk_range := 26.0
var vision_tiles := 5.0
var food_upkeep := 1.0
var is_flying := false

var selected := false
var cloaked := false
var exp := 0
var kills := 0

# Order & AI state
var manual_target_pos := Vector2.ZERO
var has_manual_move := false
var manual_order := false
var manual_target_enemy: Node2D = null
var assigned_res_type := "" # "", "wood", "stone", "food"
var home_pos := Vector2.ZERO

var _path: PackedVector2Array = PackedVector2Array()
var _path_idx := 0
var _atk_cooldown := 0.0
var _gather_cooldown := 0.0
var _cloak_timer := 0.0
var _target_path_timer := 0.0
var _worker_target_id := -1
var _last_dir := Vector2.DOWN

var _anim_sprite: AnimatedSprite2D
var _brain: Node
var _world: Node = null


func setup(sp_id: String, u_team: int, world_ref: Node, spawn_home: Vector2) -> void:
	species_id = sp_id
	team = u_team
	_world = world_ref
	home_pos = spawn_home
	_apply_species_stats(sp_id)

	if _anim_sprite == null:
		_anim_sprite = AnimatedSprite2D.new()
		_anim_sprite.z_index = 10
		add_child(_anim_sprite)
	_anim_sprite.sprite_frames = PokemonDB.get_walk_spriteframes(species_id)
	_anim_sprite.scale = Vector2(0.72, 0.72)
	_anim_sprite.modulate = Color.WHITE if team == 0 else Color(1.0, 0.72, 0.72)
	_anim_sprite.play("down")

	if _brain == null:
		_setup_behavior_tree()

	queue_redraw()


func _apply_species_stats(sp_id: String) -> void:
	species_data = PokemonDB.get_species(sp_id)
	role = str(species_data.get("role", "fighter"))
	types = species_data.get("types", ["Normal"]).duplicate()
	max_hp = float(species_data.get("hp", 100))
	hp = max_hp
	atk = float(species_data.get("atk", 15))
	def_stat = float(species_data.get("def", 5))
	spd = float(species_data.get("spd", 50))
	atk_range = float(species_data.get("range", 24))
	vision_tiles = PokemonDB.get_effective_vision_tiles(species_data)
	food_upkeep = float(species_data.get("upkeep", 1.0))
	is_flying = ("Flying" in types)
	cloaked = (role == "stealth")


func _physics_process(delta: float) -> void:
	if hp <= 0.0:
		return

	if _atk_cooldown > 0.0:
		_atk_cooldown -= delta
	if _gather_cooldown > 0.0:
		_gather_cooldown -= delta
	_target_path_timer -= delta

	if manual_target_enemy != null:
		if not is_instance_valid(manual_target_enemy) or float(manual_target_enemy.get("hp")) <= 0.0:
			manual_target_enemy = null
			if manual_order:
				manual_order = false
	if is_instance_valid(manual_target_enemy):
		var target_distance: float = global_position.distance_to(manual_target_enemy.global_position)
		if target_distance <= atk_range:
			_path = PackedVector2Array()
			_path_idx = 0
			perform_attack(manual_target_enemy)
		elif _target_path_timer <= 0.0:
			_navigate_to(manual_target_enemy.global_position)
			_target_path_timer = 0.55

	# Stealth pulih kembali jika tidak menyerang selama 4 detik
	if role == "stealth" and not cloaked:
		_cloak_timer += delta
		if _cloak_timer >= 4.0:
			cloaked = true
			_refresh_stealth_visual()

	# Pergerakan sepanjang path AStarGrid2D
	if _path_idx < _path.size():
		var target: Vector2 = _path[_path_idx]
		var diff: Vector2 = target - global_position
		var dist: float = diff.length()
		var eff_spd: float = spd
		if team == 0 and _world != null and _world.economy != null and role == "worker":
			eff_spd *= float(_world.economy.get_work_speed_multiplier())
		if dist <= 3.5:
			global_position = target
			_path_idx += 1
		else:
			var dir: Vector2 = diff / dist
			global_position += dir * eff_spd * delta
			_update_walk_anim(dir)
	else:
		if has_manual_move and global_position.distance_to(manual_target_pos) <= 10.0:
			has_manual_move = false
			manual_order = false
		if _anim_sprite != null and _anim_sprite.is_playing():
			_anim_sprite.pause()

	# Sembunyikan unit musuh jika berada di luar jarak pandang Fog of War pemain
	if team != 0 and _world != null and _world.fog != null:
		var vis: bool = bool(_world.fog.is_visible_world(global_position)) and not cloaked
		visible = vis


func order_move(world_pos: Vector2) -> void:
	manual_target_enemy = null
	manual_order = true
	manual_target_pos = world_pos
	has_manual_move = true
	_navigate_to(world_pos)


func order_attack(enemy_node: Node2D) -> void:
	if not is_instance_valid(enemy_node):
		return
	manual_order = true
	has_manual_move = false
	manual_target_enemy = enemy_node
	_target_path_timer = 0.0


func set_auto_target(enemy_node: Node2D) -> void:
	if manual_order:
		return
	if manual_target_enemy != enemy_node:
		manual_target_enemy = enemy_node
		_target_path_timer = 0.0


func _navigate_to(world_pos: Vector2) -> void:
	if _world != null and _world.nav != null:
		_path = _world.nav.get_path_world(global_position, world_pos, is_flying)
	else:
		_path = PackedVector2Array([world_pos])
	_path_idx = 0


func stop_moving() -> void:
	_path = PackedVector2Array()
	_path_idx = 0
	has_manual_move = false
	manual_order = false
	manual_target_enemy = null


func is_moving() -> bool:
	return _path_idx < _path.size()


func perform_attack(target: Node2D) -> void:
	if _atk_cooldown > 0.0 or not is_instance_valid(target):
		return
	var work_mult: float = 1.0
	if team == 0 and _world != null and _world.economy != null and _world.economy.is_starving:
		work_mult = 0.80
	_atk_cooldown = 0.85 / work_mult

	var dmg: float = atk * work_mult
	# Bonus ambush untuk unit stealth
	var was_cloaked: bool = cloaked
	if cloaked:
		dmg *= 1.45
		cloaked = false
		_cloak_timer = 0.0
		_refresh_stealth_visual()

	# Bonus morale King di dekat pasukan
	if team == 0 and _world != null and is_instance_valid(_world.king):
		if global_position.distance_to(_world.king.global_position) <= 56.0:
			dmg *= 1.12

	# Type effectiveness
	if target is PokemonUnit:
		dmg *= GameConfig.get_type_multiplier(types, target.types)
		dmg = maxf(3.0, dmg - target.def_stat * 0.28)
	elif target is RTSBuilding:
		dmg = maxf(4.0, dmg * (1.15 if role == "tank" else 0.90))

	target.take_damage(dmg)
	_update_walk_anim((target.global_position - global_position).normalized())

	if _world != null and _world.vfx != null:
		var fx: String = "crit" if was_cloaked else ("fire" if ("Fire" in types) else "hit")
		_world.vfx.spawn_vfx(fx, target.global_position, 0.55)
	if team == 0 or (_world != null and _world.fog != null and bool(_world.fog.is_visible_world(global_position))):
		AudioManager.play_sfx("crit" if was_cloaked else "attack")

	# Cek kill untuk EXP & Evolusi
	if target.hp <= 0.0:
		gain_exp(35)


func perform_heal(ally: Node2D) -> void:
	if _atk_cooldown > 0.0 or not is_instance_valid(ally):
		return
	_atk_cooldown = 1.15
	var heal_amt: float = 14.0 + atk * 0.65
	ally.heal(heal_amt)
	if _world != null and _world.vfx != null:
		_world.vfx.spawn_vfx("heal", ally.global_position + Vector2(0, -6), 0.50)
	if team == 0:
		AudioManager.play_sfx("heal")
	gain_exp(15)


func perform_gather(res_node: Dictionary) -> void:
	if _gather_cooldown > 0.0 or res_node.is_empty():
		return
	var work_mult: float = 1.0
	var mine_lv: int = 1
	if team == 0 and _world != null and _world.economy != null:
		work_mult = float(_world.economy.get_work_speed_multiplier())
		mine_lv = int(_world.get_highest_building_level("mine"))

	_gather_cooldown = maxf(0.45, 1.15 / maxf(0.3, work_mult))
	var res: Dictionary = _world.pmap.harvest_node(int(res_node["id"]), 6)
	var amt: int = int(res.get("amount", 0))
	var rtype: String = str(res.get("type", ""))
	if amt > 0 and team == 0 and _world != null and _world.economy != null:
		_world.economy.add_resource(rtype, float(amt), rtype == "stone", mine_lv)
		var g_bonus: int = int(res.get("bonus_gold", 0))
		if g_bonus > 0:
			_world.economy.add_resource("gold", float(g_bonus), false, mine_lv)
			_world.show_floating_text("+%d Emas!" % g_bonus, global_position + Vector2(0, -14), Color("#ffd166"))
		if rtype == "wood":
			AudioManager.play_sfx("chop")
		elif rtype == "stone":
			AudioManager.play_sfx("mine")
		gain_exp(8)
	elif amt > 0 and team != 0 and _world != null and _world.enemy_cmd != null:
		_world.enemy_cmd.record_harvest(team, rtype, amt)


func gain_exp(amount: int) -> void:
	exp += amount
	if exp >= 100 and species_data.get("evolves_to", "") != "":
		var can_auto: bool = (team != 0)
		if team == 0 and _world != null and bool(_world.has_building("gym", 0)):
			can_auto = true
		if can_auto:
			evolve_now()


func evolve_now() -> bool:
	var next_id: String = str(species_data.get("evolves_to", ""))
	if next_id == "":
		return false
	var prev_pct: float = clampf(hp / maxf(1.0, max_hp), 0.2, 1.0)
	species_id = next_id
	_apply_species_stats(next_id)
	hp = max_hp * prev_pct + max_hp * 0.25
	hp = minf(hp, max_hp)
	exp = 0
	if _anim_sprite != null:
		_anim_sprite.sprite_frames = PokemonDB.get_walk_spriteframes(species_id)
		_anim_sprite.play("down")
	if _world != null and _world.vfx != null:
		_world.vfx.spawn_vfx("evolve", global_position, 0.75)
	if team == 0:
		AudioManager.play_sfx("evolve")
		if _world != null:
			_world.show_floating_text("Evolusi -> %s!" % species_data.get("name", next_id), global_position + Vector2(0, -18), Color("#06d6a0"))
	unit_evolved.emit(self, next_id)
	queue_redraw()
	return true


func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	if cloaked:
		cloaked = false
		_refresh_stealth_visual()
	if _anim_sprite != null:
		_anim_sprite.modulate = Color(1.6, 0.5, 0.5)
		var tw: Tween = create_tween()
		var base_col: Color = Color.WHITE if team == 0 else Color(1.0, 0.72, 0.72)
		tw.tween_property(_anim_sprite, "modulate", base_col, 0.12)
	queue_redraw()
	if hp <= 0.0:
		if _world != null and _world.vfx != null:
			_world.vfx.spawn_vfx("smoke", global_position, 0.6)
		unit_died.emit(self)


func heal(amount: float) -> void:
	if hp <= 0.0 or hp >= max_hp:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()


func set_selected(val: bool) -> void:
	selected = val
	queue_redraw()


func _refresh_stealth_visual() -> void:
	if _anim_sprite == null:
		return
	var base: Color = Color.WHITE if team == 0 else Color(1.0, 0.72, 0.72)
	base.a = 0.45 if cloaked else 1.0
	_anim_sprite.modulate = base


func _update_walk_anim(dir: Vector2) -> void:
	if dir.length_squared() < 0.01 or _anim_sprite == null:
		return
	_last_dir = dir
	var angle: float = dir.angle() # 0 = right, PI/2 = down
	var oct: int = wrapi(int(roundf(angle / (PI / 4.0))), 0, 8)
	# oct: 0=right, 1=down_right, 2=down, 3=down_left, 4=left, 5=up_left, 6=up, 7=up_right
	var anim_map: Array[String] = ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
	var target_anim: String = anim_map[oct]
	if _anim_sprite.animation != target_anim:
		_anim_sprite.play(target_anim)
	elif not _anim_sprite.is_playing():
		_anim_sprite.play(target_anim)


func _setup_behavior_tree() -> void:
	_brain = UnitBTFactory.create_tree_for_unit(self)


func get_ai_world() -> Node:
	return _world


func ai_worker_step() -> void:
	if manual_order or _world == null or _world.pmap == null:
		return
	var resource: Dictionary = _world.pmap.find_nearest_resource(global_position, assigned_res_type)
	if resource.is_empty() and assigned_res_type != "":
		assigned_res_type = ""
		resource = _world.pmap.find_nearest_resource(global_position)
	if resource.is_empty():
		_worker_target_id = -1
		_path = PackedVector2Array()
		_path_idx = 0
		return
	var resource_id: int = int(resource["id"])
	if _worker_target_id != resource_id:
		_worker_target_id = resource_id
		_target_path_timer = 0.0
	if global_position.distance_to(resource["pos"]) > 18.0:
		if _target_path_timer <= 0.0:
			_navigate_to(resource["pos"])
			_target_path_timer = 0.65
	else:
		perform_gather(resource)


func ai_healer_step() -> void:
	if manual_order or _world == null:
		return
	var best_ally: Node2D = null
	var best_distance := INF
	for ally in _world.get_units_for_team(team):
		if is_instance_valid(ally) and ally.hp > 0.0 and ally.hp < ally.max_hp * 0.80:
			var distance := global_position.distance_to(ally.global_position)
			if distance < best_distance:
				best_distance = distance
				best_ally = ally
	if best_ally == null:
		return
	if best_distance <= atk_range:
		perform_heal(best_ally)
	elif _target_path_timer <= 0.0:
		_navigate_to(best_ally.global_position)
		_target_path_timer = 0.65


func ai_scout_step() -> void:
	if manual_order or _world == null:
		return
	var destination: Node2D = null
	var best_distance := INF
	for target: Node2D in _world.get_hostile_targets(team):
		if target is RTSBuilding and (target as RTSBuilding).building_type == "base":
			var distance := global_position.distance_to(target.global_position)
			if distance < best_distance:
				best_distance = distance
				destination = target
	if destination != null and global_position.distance_to(destination.global_position) > 24.0 and _target_path_timer <= 0.0:
		_navigate_to(destination.global_position)
		_target_path_timer = 1.0


func _draw() -> void:
	if selected:
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 18, Color("#4cc9f0"), 1.3)
	var bw: float = 18.0
	var pct: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)

	draw_rect(Rect2(Vector2(-9, -15), Vector2(bw, 2.5)), Color(0.08, 0.08, 0.1, 0.85))
	var col: Color = Color("#06d6a0") if team == 0 else Color("#ef476f")
	draw_rect(Rect2(Vector2(-8.5, -14.5), Vector2((bw - 1.0) * pct, 1.5)), col)
	if exp >= 70 and species_data.get("evolves_to", "") != "":
		draw_circle(Vector2(10, -14), 2.0, Color("#ffd166"))