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
			_unit_limit = 3
		"hard":
			_train_interval = 18.0
			_unit_limit = 5
		_:
			_train_interval = 28.0
			_unit_limit = 4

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

	var rival_king := KingUnit.new()
	_world.add_child(rival_king)
	rival_king.global_position = base_pos + Vector2(-18.0, 34.0)
	var gender := "queen" if randf() < 0.5 else "king"
	rival_king.setup(_world, gender, "classic", team_id, "Rival %02d" % team_id)
	rival_king.king_died.connect(_world._on_enemy_king_died.bind(rival_king))
	_world.enemy_kings.append(rival_king)

	var pool: Array = RIVAL_POOLS[(team_id - 1) % RIVAL_POOLS.size()]
	var first_id: String = str(pool[(team_id + 1) % pool.size()])
	var second_id: String = str(pool[(team_id + 2) % pool.size()])
	_world.spawn_pokemon_unit(first_id, team_id, base_pos + Vector2(-42.0, 14.0))
	_world.spawn_pokemon_unit(second_id, team_id, base_pos + Vector2(42.0, 16.0))

	_rivals.append({
		"team": team_id,
		"base": base,
		"gym": gym,
		"king": rival_king,
		"train_timer": _train_interval * randf_range(0.35, 0.8),
	})


func _process(delta: float) -> void:
	if _world == null or _world.match_ended:
		return
	for rival in _rivals:
		rival["train_timer"] = maxf(0.0, float(rival["train_timer"]) - delta)


func _think_rivals() -> void:
	if _world == null or _world.match_ended:
		return
	for rival in _rivals:
		var team_id: int = int(rival["team"])
		var base: RTSBuilding = rival["base"]
		var rival_king: KingUnit = rival["king"]
		if not is_instance_valid(base) or base.hp <= 0.0:
			continue

		var nearby_hostiles: Array[Node2D] = []
		for target: Node2D in _world.get_hostile_targets(team_id):
			if is_instance_valid(target) and float(target.get("hp")) > 0.0 and base.global_position.distance_to(target.global_position) <= 176.0:
				nearby_hostiles.append(target)
		var attack_target := _nearest_hostile_base(team_id, base.global_position)
		if not nearby_hostiles.is_empty():
			nearby_hostiles.sort_custom(func(a: Node2D, b: Node2D) -> bool:
				return base.global_position.distance_squared_to(a.global_position) < base.global_position.distance_squared_to(b.global_position)
			)
			attack_target = nearby_hostiles[0]

		if attack_target != null:
			for unit in _world.get_units_for_team(team_id):
				if is_instance_valid(unit):
					unit.set_auto_target(attack_target)

		if is_instance_valid(rival_king) and rival_king.hp > 0.0:
			if not nearby_hostiles.is_empty():
				rival_king.order_attack(attack_target)

		if float(rival["train_timer"]) <= 0.0 and _world.get_units_for_team(team_id).size() < _unit_limit:
			_train_rival(team_id, base)
			rival["train_timer"] = _train_interval * randf_range(0.8, 1.2)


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
