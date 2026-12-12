extends Node
class_name FlowAStarNav
## FlowAStarNav: Navigasi ringan berbasis AStarGrid2D bawaan Godot 4 + Flow Field cache
## untuk pergerakan pasukan RTS di Android agar tetap 60 FPS.

var astar := AStarGrid2D.new()
var map_w: int = GameConfig.MAP_W
var map_h: int = GameConfig.MAP_H
var tile_size: int = GameConfig.TILE_SIZE

var _flow_target := Vector2i(-1, -1)
var _flow_dirs: Array[Vector2] = []


func setup_from_map(pmap: ProceduralMap) -> void:
	map_w = pmap.width
	map_h = pmap.height
	tile_size = pmap.tile_size

	astar.region = Rect2i(0, 0, map_w, map_h)
	astar.cell_size = Vector2(float(tile_size), float(tile_size))
	astar.offset = Vector2(float(tile_size) * 0.5, float(tile_size) * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()

	for y in range(map_h):
		for x in range(map_w):
			if not pmap.is_walkable_tile(x, y):
				astar.set_point_solid(Vector2i(x, y), true)


func set_building_obstacle(world_pos: Vector2, footprint_tiles: Vector2i, blocked: bool) -> void:
	var center := Vector2i(int(world_pos.x / float(tile_size)), int(world_pos.y / float(tile_size)))
	var half: Vector2i = footprint_tiles / 2
	for oy in range(-half.y, half.y + 1):
		for ox in range(-half.x, half.x + 1):
			var tx: int = clampi(center.x + ox, 0, map_w - 1)
			var ty: int = clampi(center.y + oy, 0, map_h - 1)
			astar.set_point_solid(Vector2i(tx, ty), blocked)


func get_path_world(from_pos: Vector2, to_pos: Vector2, is_flying: bool = false) -> PackedVector2Array:
	if is_flying:
		return PackedVector2Array([to_pos])

	var start: Vector2i = _world_to_valid_tile(from_pos)
	var goal: Vector2i = _world_to_valid_tile(to_pos)
	if start == goal:
		return PackedVector2Array([to_pos])

	var pts: PackedVector2Array = astar.get_point_path(start, goal)
	if pts.is_empty():
		return PackedVector2Array([to_pos])
	return pts


func build_flow_field(goal_world: Vector2) -> void:
	var goal: Vector2i = _world_to_valid_tile(goal_world)
	if goal == _flow_target and not _flow_dirs.is_empty():
		return
	_flow_target = goal

	var dist := PackedInt32Array()
	dist.resize(map_w * map_h)
	dist.fill(999999)
	_flow_dirs.resize(map_w * map_h)
	_flow_dirs.fill(Vector2.ZERO)

	var queue: Array[Vector2i] = [goal]
	dist[goal.y * map_w + goal.x] = 0
	var head: int = 0
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1),
	]

	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cur_d: int = dist[cur.y * map_w + cur.x]
		for d: Vector2i in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if nx < 0 or ny < 0 or nx >= map_w or ny >= map_h:
				continue
			var ntile := Vector2i(nx, ny)
			if astar.is_point_solid(ntile):
				continue
			var nidx: int = ny * map_w + nx
			if dist[nidx] > cur_d + 1:
				dist[nidx] = cur_d + 1
				queue.append(ntile)

	for y in range(map_h):
		for x in range(map_w):
			var idx: int = y * map_w + x
			if dist[idx] >= 999999:
				continue
			var best_d: int = dist[idx]
			var best_v := Vector2.ZERO
			for d: Vector2i in dirs:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < map_w and ny < map_h:
					var nd: int = dist[ny * map_w + nx]
					if nd < best_d:
						best_d = nd
						best_v = Vector2(float(d.x), float(d.y))
			_flow_dirs[idx] = best_v


func sample_flow_dir(world_pos: Vector2) -> Vector2:
	if _flow_dirs.is_empty():
		return Vector2.ZERO
	var tx: int = clampi(int(world_pos.x / float(tile_size)), 0, map_w - 1)
	var ty: int = clampi(int(world_pos.y / float(tile_size)), 0, map_h - 1)
	return _flow_dirs[ty * map_w + tx]


func _world_to_valid_tile(pos: Vector2) -> Vector2i:
	var tx: int = clampi(int(pos.x / float(tile_size)), 0, map_w - 1)
	var ty: int = clampi(int(pos.y / float(tile_size)), 0, map_h - 1)
	var t := Vector2i(tx, ty)
	if not astar.is_point_solid(t):
		return t
	for r in range(1, 5):
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				var cx: int = clampi(tx + ox, 0, map_w - 1)
				var cy: int = clampi(ty + oy, 0, map_h - 1)
				var ct := Vector2i(cx, cy)
				if not astar.is_point_solid(ct):
					return ct
	return t