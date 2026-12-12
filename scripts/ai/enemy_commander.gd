extends Node
class_name EnemyCommander
## Coordinates ten local rival factions using a lightweight Beehave decision loop.

var _world: GameWorld
var _bt: BeehaveTree
var _rivals: Array[Dictionary] = []
var wave_count: int = 0
var _train_interval: float = 28.0
var _unit_limit: int = GameConfig.RIVAL_UNIT_LIMIT

const RIVAL_POOLS := [
	["growlithe", "machop", "pidgey", "squirtle"],
	["bulbasaur", "geodude", "gastly", "pikachu"],
	["machoke", "arcanine", "golbat", "clefairy"],
]


func setup(world_ref: GameWorld, enemy_spawns: Array[Vector2]) -> void:
	_world = world_ref
	match GameState.difficulty:
		"easy":
			_train_interval = 42.0
			_unit_limit = 5
		"hard":
			_train_interval = 18.0
			_unit_limit = 7
		_:
			_train_interval = 28.0
			_unit_limit = 6

	for i in mini(enemy_spawns.size(), GameConfig.MAX_RIVALS):
		_create_rival(i + 1, enemy_spawns[i])

	_bt = BeehaveTree.new()
	_bt.actor = self
	_bt.tick_rate = 15
	var selector := SelectorComposite.new()
	selector.add_child(ActThinkRivals.new())
	_bt.add_child(selector)
	add_child(_bt)


func _create_rival(team_id: int, base_pos: Vector2) -> void:
	var base := _world.spawn_building("base", team_id, base_pos, 1)
	var gym_pos := base_pos + Vector2(48.0, 24.0)
	var gym := _world.spawn_building("gym", team_id, gym_pos, 1)
	var farm := _world.spawn_building("farm", team_id, base_pos + Vector2(54.0, -30.0), 1)

	var rival_king := KingUnit.new()
	_world.add_child(rival_king)
	rival_king.global_position = base_pos + Vector2(-18.0, 34.0)
	var gender := "queen" if randf() < 0.5 else "king"
	rival_king.setup(_world, gender, "classic", team_id, "Rival %02d" % team_id)
	rival_king.king_died.connect(_world._on_enemy_king_died.bind(rival_king))
	_world.enemy_kings.append(rival_king)

	var wood_worker := _world.spawn_pokemon_unit("caterpie", team_id, base_pos + Vector2(-42.0, 14.0))
	wood_worker.assigned_res_type = "wood"
	var stone_worker := _world.spawn_pokemon_unit("geodude", team_id, base_pos + Vector2(42.0, 16.0))
	stone_worker.assigned_res_type = "stone"
	var pool: Array = RIVAL_POOLS[(team_id - 1) % RIVAL_POOLS.size()]
	var first_id: String = str(pool[(team_id + 1) % pool.size()])
	var second_id: String = str(pool[(team_id + 2) % pool.size()])
	_world.spawn_pokemon_unit(first_id, team_id, base_pos + Vector2(-24.0, 48.0))
	_world.spawn_pokemon_unit(second_id, team_id, base_pos + Vector2(28.0, 50.0))

	_rivals.append({
		"team": team_id,
		"base": base,
		"gym": gym,
		"farm": farm,
		"king": rival_king,
		"train_timer": _train_interval * randf_range(0.35, 0.8),
		"opening_build_timer": randf_range(16.0, 24.0),
		"opening_buildings": ["mine", "lumberjack", "aula"],
		"resources": {"wood": 180.0, "stone": 140.0, "gold": 100.0, "food": 160.0},
	})


func _process(delta: float) -> void:
	if _world == null or _world.match_ended:
		return
	for rival in _rivals:
		rival["train_timer"] = maxf(0.0, float(rival["train_timer"]) - delta)
		rival["opening_build_timer"] = maxf(0.0, float(rival["opening_build_timer"]) - delta)


func record_harvest(team_id: int, resource_type: String, amount: int) -> void:
	for rival in _rivals:
		if int(rival["team"]) == team_id:
			var resources: Dictionary = rival["resources"]
			resources[resource_type] = float(resources.get(resource_type, 0.0)) + float(amount)
			return


func _think_rivals() -> void:
	if _world == null or _world.match_ended:
		return
	for rival in _rivals:
		var team_id: int = int(rival["team"])
		var base: RTSBuilding = rival["base"]
		var rival_king: KingUnit = rival["king"]
		if not is_instance_valid(base) or base.hp <= 0.0:
			continue

		var is_opening: bool = _world.match_time < GameConfig.RIVAL_OPENING_SECONDS
		if is_opening and float(rival["opening_build_timer"]) <= 0.0 and not rival["opening_buildings"].is_empty():
			_try_build_opening_structure(rival, base)

		var nearby_hostiles: Array[Node2D] = []
		for target: Node2D in _world.get_hostile_targets(team_id):
			if is_instance_valid(target) and float(target.get("hp")) > 0.0 and base.global_position.distance_to(target.global_position) <= 120.0:
				nearby_hostiles.append(target)
		var attack_target: Node2D = null
		if not nearby_hostiles.is_empty():
			nearby_hostiles.sort_custom(func(a: Node2D, b: Node2D) -> bool:
				return base.global_position.distance_squared_to(a.global_position) < base.global_position.distance_squared_to(b.global_position)
			)
			attack_target = nearby_hostiles[0]
		elif not is_opening:
			attack_target = _nearest_hostile_base(team_id, base.global_position)

		if attack_target != null:
			for unit in _world.get_units_for_team(team_id):
				if is_instance_valid(unit) and unit.role != "worker":
					unit.set_auto_target(attack_target)

		if is_instance_valid(rival_king) and rival_king.hp > 0.0:
			if not nearby_hostiles.is_empty():
				rival_king.order_attack(attack_target)

		if not is_opening and float(rival["train_timer"]) <= 0.0 and _world.get_units_for_team(team_id).size() < _unit_limit:
			_train_rival(team_id, base)
			rival["train_timer"] = _train_interval * randf_range(0.8, 1.2)


func _try_build_opening_structure(rival: Dictionary, base: RTSBuilding) -> void:
	var build_queue: Array = rival["opening_buildings"]
	var building_type: String = str(build_queue[0])
	var definition: Dictionary = GameConfig.BUILDING_DEFS.get(building_type, {})
	var cost: Dictionary = definition.get("cost", {})
	var resources: Dictionary = rival["resources"]
	for resource_type: String in cost:
		if float(resources.get(resource_type, 0.0)) < float(cost[resource_type]):
			rival["opening_build_timer"] = 6.0
			return

	var position := _find_opening_building_position(base, building_type)
	if position == Vector2.ZERO:
		rival["opening_build_timer"] = 10.0
		return

	for resource_type: String in cost:
		resources[resource_type] = float(resources.get(resource_type, 0.0)) - float(cost[resource_type])
	_world.spawn_building(building_type, int(rival["team"]), position, 1)
	build_queue.pop_front()
	rival["opening_build_timer"] = 26.0


func _find_opening_building_position(base: RTSBuilding, building_type: String) -> Vector2:
	var offsets: Array[Vector2] = []
	match building_type:
		"mine":
			offsets = [Vector2(-58, 28), Vector2(0, 78), Vector2(-64, -36)]
		"lumberjack":
			offsets = [Vector2(-58, -34), Vector2(66, 42), Vector2(0, -78)]
		"aula":
			offsets = [Vector2(0, 82), Vector2(76, -48), Vector2(-72, 78)]
		_:
			offsets = [Vector2(64, 54), Vector2(-72, 50)]

	for offset: Vector2 in offsets:
		var candidate: Vector2 = base.global_position + offset
		var tile: Vector2i = _world.pmap.world_to_tile(candidate)
		if candidate.x < 32.0 or candidate.y < 32.0 or candidate.x >= _world.pmap.width * _world.pmap.tile_size - 32.0 or candidate.y >= _world.pmap.height * _world.pmap.tile_size - 32.0:
			continue
		if not _world.pmap.is_walkable_tile(tile.x, tile.y):
			continue
		var occupied := false
		for building in _world.buildings:
			if is_instance_valid(building) and building.hp > 0.0 and building.global_position.distance_to(candidate) < 52.0:
				occupied = true
				break
		if not occupied:
			return _world.pmap.tile_to_world(tile)
	return Vector2.ZERO


func _nearest_hostile_base(team_id: int, from_pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for target: Node2D in _world.get_hostile_targets(team_id):
		if target is RTSBuilding:
			var building := target as RTSBuilding
			if building.building_type != "base" and building.building_type != "emergency_camp":
				continue
		else:
			continue
		var distance := from_pos.distance_squared_to(target.global_position)
		if distance < best_distance:
			best_distance = distance
			best = target
	return best


func _train_rival(team_id: int, base: RTSBuilding) -> void:
	if not is_instance_valid(base) or base.hp <= 0.0:
		return
	var pool: Array = RIVAL_POOLS[(team_id + wave_count) % RIVAL_POOLS.size()]
	var species_id: String = str(pool[randi() % pool.size()])
	var offset := Vector2(randf_range(-32.0, 32.0), randf_range(28.0, 44.0))
	_world.spawn_pokemon_unit(species_id, team_id, base.global_position + offset)
	wave_count += 1


func eliminate_rival(team_id: int) -> void:
	for i in range(_rivals.size() - 1, -1, -1):
		if int(_rivals[i]["team"]) != team_id:
			continue
		for unit in _world.units.duplicate():
			if is_instance_valid(unit) and unit.team == team_id:
				_world.units.erase(unit)
				unit.queue_free()
		for building in _world.buildings.duplicate():
			if is_instance_valid(building) and building.team == team_id:
				_world.nav.set_building_obstacle(building.global_position, Vector2i(2, 2), false)
				_world.buildings.erase(building)
				building.queue_free()
		for rival_king in _world.enemy_kings.duplicate():
			if is_instance_valid(rival_king) and rival_king.team == team_id:
				_world.enemy_kings.erase(rival_king)
				if not rival_king.is_queued_for_deletion():
					rival_king.queue_free()
		_rivals.remove_at(i)
		break


func get_remaining_rival_count() -> int:
	return _rivals.size()


class ActThinkRivals extends ActionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var commander := actor as EnemyCommander
		if commander == null:
			return FAILURE
		commander._think_rivals()
		return SUCCESS
