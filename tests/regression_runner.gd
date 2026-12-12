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
		print("Regression checks passed: map sizes, rival AI/combat, camera bounds, HUD layout, and minimap input.")
		get_tree().quit()
