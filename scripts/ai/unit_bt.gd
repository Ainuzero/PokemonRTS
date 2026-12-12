extends Node
class_name UnitBTFactory
## Lightweight per-unit decision loop for combat, scouting, healing, and gathering.


class UnitBrain extends Node:
	var unit: PokemonUnit
	var _think_timer: float = 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(unit) or unit.hp <= 0.0:
			return
		_think_timer += delta
		if _think_timer < 0.35:
			return
		_think_timer = 0.0
		_tick_ai()

	func _tick_ai() -> void:
		if not is_instance_valid(unit) or unit.manual_order:
			return
		var world: Node = unit.get_ai_world()
		if world == null:
			return

		if unit.role == "worker":
			var nearby_threat: Node2D = _find_nearby_threat(world)
			if nearby_threat != null:
				unit.set_auto_target(nearby_threat)
			else:
				unit.manual_target_enemy = null
				unit.ai_worker_step()
			return

		if unit.team != 0 and float(world.match_time) < GameConfig.RIVAL_OPENING_SECONDS:
			var opening_threat: Node2D = _find_nearby_threat(world)
			if opening_threat != null:
				unit.set_auto_target(opening_threat)
			return

		var best_target: Node2D = null
		var best_dist: float = unit.vision_tiles * GameConfig.TILE_SIZE
		for target: Node2D in world.get_hostile_targets(unit.team):
			if not is_instance_valid(target) or float(target.get("hp")) <= 0.0:
				continue
			var distance: float = unit.global_position.distance_to(target.global_position)
			if distance < best_dist:
				best_dist = distance
				best_target = target

		if best_target != null:
			unit.set_auto_target(best_target)
			return

		if unit.role == "healer":
			if unit.manual_target_enemy == null:
				unit.ai_healer_step()
		elif unit.role == "scout":
			if unit.manual_target_enemy == null:
				unit.ai_scout_step()

	func _find_nearby_threat(world: Node) -> Node2D:
		var closest: Node2D = null
		var closest_distance: float = unit.atk_range + 12.0
		for target: Node2D in world.get_hostile_targets(unit.team):
			if not is_instance_valid(target) or float(target.get("hp")) <= 0.0:
				continue
			var distance: float = unit.global_position.distance_to(target.global_position)
			if distance < closest_distance:
				closest = target
				closest_distance = distance
		return closest


static func create_tree_for_unit(unit: PokemonUnit) -> UnitBrain:
	var brain := UnitBrain.new()
	brain.name = "UnitBrain"
	brain.unit = unit
	unit.add_child(brain)
	return brain
