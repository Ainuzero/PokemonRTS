extends Node


func _ready() -> void:
	AudioManager.bgm_enabled = false
	AudioManager.sfx_enabled = false
	var failures: Array[String] = []
	for size_id in ["small", "large", "massive", "huge", "colossal"]:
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
	world.map_seed = 42
	add_child(world)
	var rival := world.get_team_base(1)
	var rival_king: KingUnit = null
	for candidate in world.enemy_kings:
		if is_instance_valid(candidate) and candidate.team == 1:
			rival_king = candidate
			break
	if rival == null or rival_king == null or rival.global_position.distance_to(rival_king.global_position) > 80.0:
		failures.append("a rival ruler did not spawn near its base")
	await get_tree().create_timer(1.0).timeout

	if world.pmap.width != 96 or world.pmap.height != 72:
		failures.append("small map dimensions were not applied")
	var visible_half := get_viewport().get_visible_rect().size * 0.5 / world.camera.zoom
	if world.camera.position.x < visible_half.x - 1.0 or world.camera.position.y < visible_half.y - 1.0:
		failures.append("camera exposed the area outside the map at the screen edge")
	var wide_viewport := SubViewport.new()
	wide_viewport.size = Vector2i(600, 270)
	add_child(wide_viewport)
	var wide_camera := TouchCamera.new()
	wide_viewport.add_child(wide_camera)
	wide_camera.configure_bounds(96, 72, GameConfig.TILE_SIZE)
	wide_camera.focus_on(Vector2(168.0, 576.0))
	var wide_half := wide_viewport.get_visible_rect().size * 0.5 / wide_camera.zoom
	if wide_camera.position.x < wide_half.x - 1.0:
		failures.append("camera exposed the map edge on a wide mobile aspect ratio")
	wide_viewport.queue_free()

	var hud := world._hud as GameHUD
	var hud_root := hud.get_node("HUDRoot") as Control
	var top_bar := hud_root.get_node("TopBar") as Control
	var minimap_panel := hud_root.get_node("MiniMapPanel") as Control
	var action_dock := hud_root.get_node("ActionDock") as Control
	if action_dock.position.y < top_bar.size.y:
		failures.append("top bar and action dock overlap")
	if minimap_panel.position.y + minimap_panel.size.y > action_dock.position.y:
		failures.append("minimap is obscured by the action dock")
	if not hud._lbl_food.text.begins_with("Berry:") or hud._lbl_status.text.begins_with("Berry:"):
		failures.append("resource bar displays a duplicate food label")

	var minimap_center := hud._minimap_rect.size * 0.5
	var minimap_screen_center := hud._minimap_rect.get_global_transform_with_canvas() * minimap_center
	var minimap_tap := InputEventMouseButton.new()
	minimap_tap.button_index = MOUSE_BUTTON_LEFT
	minimap_tap.pressed = true
	minimap_tap.position = minimap_screen_center
	hud._on_minimap_input(minimap_tap)
	var map_center := Vector2(world.pmap.width * world.pmap.tile_size, world.pmap.height * world.pmap.tile_size) * 0.5
	if world.camera.position.distance_to(map_center) > 1.0:
		failures.append("minimap tap did not focus the camera on its selected map position")
	if world.enemy_cmd.get_remaining_rival_count() != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rivals")
	if world.enemy_kings.size() != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rival rulers")

	var rival_bases := 0
	var rival_farms := 0
	for building in world.buildings:
		if is_instance_valid(building) and building.team != 0 and building.building_type == "base":
			rival_bases += 1
		if is_instance_valid(building) and building.team != 0 and building.building_type == "farm":
			rival_farms += 1
	if rival_bases != GameConfig.MAX_RIVALS:
		failures.append("match did not create ten rival bases")
	if rival_farms != GameConfig.MAX_RIVALS:
		failures.append("rivals did not start with economy buildings")

	var player_workers: Array = []
	for unit in world.get_units_for_team(0):
		if unit.role == "worker":
			player_workers.append(unit)
	if player_workers.size() < 2:
		failures.append("starting deck did not create two actual worker units")
	else:
		var worker_resources_before: Dictionary = {
			"wood": _resource_total(world.pmap, "wood"),
			"stone": _resource_total(world.pmap, "stone"),
		}
		var player_wood_before := float(world.economy.res["wood"])
		var player_stone_before := float(world.economy.res["stone"])
		await get_tree().create_timer(4.0).timeout
		if _resource_total(world.pmap, "wood") >= int(worker_resources_before["wood"]) and _resource_total(world.pmap, "stone") >= int(worker_resources_before["stone"]):
			failures.append("starting workers did not automatically gather any resources")
		if float(world.economy.res["wood"]) <= player_wood_before + 4.0 and float(world.economy.res["stone"]) <= player_stone_before + 2.0:
			failures.append("starting workers did not add gathered resources to the player economy")

	world.match_time = 0.0
	for unit in world.get_units_for_team(1):
		unit.stop_moving()
	for rival_state: Dictionary in world.enemy_cmd._rivals:
		rival_state["opening_build_timer"] = 0.0
	world.enemy_cmd._think_rivals()
	var rival_mines := 0
	var rival_opening_attacked := false
	for building in world.buildings:
		if is_instance_valid(building) and building.team != 0 and building.building_type == "mine":
			rival_mines += 1
	for unit in world.get_units_for_team(1):
		if unit.role == "worker" or not is_instance_valid(unit.manual_target_enemy):
			continue
		var unit_base := world.get_team_base(unit.team)
		if unit_base != null and unit_base.global_position.distance_to(unit.manual_target_enemy.global_position) > 120.0:
			rival_opening_attacked = true
			break
	if rival_mines == 0:
		failures.append("rival opening AI did not build its economy")
	if rival_opening_attacked:
		failures.append("rival AI attacked before completing its opening")

	world.match_time = GameConfig.RIVAL_OPENING_SECONDS
	world.enemy_cmd._think_rivals()
	await get_tree().create_timer(0.2).timeout
	var rival_started_attack := false
	for unit in world.get_units_for_team(1):
		if unit.role != "worker" and unit.is_moving():
			rival_started_attack = true
			break
	if not rival_started_attack:
		failures.append("rival AI did not transition from its opening into an attack")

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

	var king_select_scene := load("res://scenes/KingSelectScreen.tscn") as PackedScene
	var king_select := king_select_scene.instantiate() as Control
	add_child(king_select)
	await get_tree().process_frame
	await get_tree().process_frame
	var select_layout := king_select.get_node("Layout") as Control
	var select_footer := select_layout.get_node("Footer") as Control
	var map_picker := select_layout.find_child("MapSizePicker", true, false) as OptionButton
	if select_footer.get_global_rect().end.y > get_viewport().get_visible_rect().end.y + 1.0:
		failures.append("King/Queen selection footer is clipped off-screen")
	if map_picker == null or map_picker.item_count != GameConfig.MAP_SIZES.size():
		failures.append("map-size selection does not list all map presets")
	king_select.queue_free()
	await get_tree().process_frame

	GameState.map_size = "colossal"
	var colossal_world := GameWorld.new()
	colossal_world.map_seed = 84
	add_child(colossal_world)
	await get_tree().create_timer(0.5).timeout
	if colossal_world.pmap.width != 224 or colossal_world.pmap.height != 168:
		failures.append("colossal map does not initialize in a live match")
	if colossal_world.enemy_cmd.get_remaining_rival_count() != GameConfig.MAX_RIVALS:
		failures.append("colossal map does not initialize all rival factions")
	colossal_world.queue_free()
	await get_tree().process_frame

	if failures.size() > 0:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
	else:
		print("Regression checks passed: worker economy, rival openings, large map runtime, selection layout, camera and HUD.")
		get_tree().quit()


func _resource_total(pmap: ProceduralMap, resource_type: String) -> int:
	var total := 0
	for resource_node: Dictionary in pmap.resource_nodes:
		if str(resource_node["type"]) == resource_type:
			total += int(resource_node["amount"])
	return total
