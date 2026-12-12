extends Node


func _ready() -> void:
	AudioManager.bgm_enabled = false
	AudioManager.sfx_enabled = false
	var failures: Array[String] = []
	for size_id in ["small", "large", "massive"]:
		var map_check := ProceduralMap.new()
		map_check.configure(size_id)
		add_child(map_check)
		var map_data: Dictionary = map_check.generate(42)
		var expected_size: Vector2i = GameConfig.get_map_dimensions(size_id)
		if map_check.width != expected_size.x or map_check.height != expected_size.y:
			failures.append("%s map dimensions were not applied" % size_id)
		var positions: Array = map_data.get("enemy_spawns", [])
		if positions.size() != GameConfig.MAX_RIVALS:
			failures.append("%s map did not generate ten rival locations" % size_id)
		for position: Vector2 in positions:
			var tile: Vector2i = map_check.world_to_tile(position)
			if not map_check.is_walkable_tile(tile.x, tile.y):
				failures.append("%s map generated a rival spawn in water" % size_id)
				break
		map_check.queue_free()
		await get_tree().process_frame

	GameState.map_size = "small"
	GameState.difficulty = "easy"
	var world := GameWorld.new()
	add_child(world)
	await get_tree().create_timer(1.0).timeout

	if world.pmap.width != 96 or world.pmap.height != 72:
		failures.append("small map dimensions were not applied")
	if world.enemy_cmd.get_remaining_rival_count() != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rivals")
	if world.enemy_kings.size() != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rival rulers")

	var rival_bases := 0
	for building in world.buildings:
		if is_instance_valid(building) and building.team != 0 and building.building_type == "base":
			rival_bases += 1
	if rival_bases != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rival bases")

	var rival_started_attack := false
	for unit in world.get_units_for_team(1):
		if unit.is_moving():
			rival_started_attack = true
			break
	if not rival_started_attack:
		failures.append("rival AI did not send units toward a hostile base")

	var rival := world.get_team_base(1)
	var rival_king: KingUnit = null
	for candidate in world.enemy_kings:
		if is_instance_valid(candidate) and candidate.team == 1:
			rival_king = candidate
			break
	if rival == null or rival_king == null or rival.global_position.distance_to(rival_king.global_position) > 80.0:
		failures.append("a rival ruler did not spawn near its base")

	if rival != null:
		var attacker: PokemonUnit = world.get_units_for_team(0)[0]
		attacker.global_position = rival.global_position + Vector2(-10.0, 0.0)
		attacker.order_attack(rival)
		var original_hp: float = rival.hp
		await get_tree().create_timer(0.25).timeout
		if rival.hp >= original_hp:
			failures.append("manual attack order did not damage its target")

	if failures.is_empty():
		world.enemy_cmd.eliminate_rival(1)
		if world.enemy_cmd.get_remaining_rival_count() != GameConfig.MAX_RIVALS - 1:
			failures.append("rival elimination did not update the remaining count")
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	if failures.size() > 0:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
	else:
		print("Regression checks passed: map selection, ten rivals, nearby rulers, elimination.")
		get_tree().quit()
