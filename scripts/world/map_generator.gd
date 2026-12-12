extends Node2D
class_name ProceduralMap
## ProceduralMap: Generator peta 2D berbasis FastNoiseLite dengan tile pixel art GBA,
## zona desa pemain, markas musuh, tambang emas tengah, dan node sumber daya (Kayu, Batu, Berry).

const TILE_WATER := 0
const TILE_SAND := 1
const TILE_GRASS := 2
const TILE_MEADOW := 3
const TILE_HIGHLAND := 4

var width := GameConfig.MAP_W
var height := GameConfig.MAP_H
var tile_size := GameConfig.TILE_SIZE

var tiles: PackedByteArray = PackedByteArray()
var resource_nodes: Array[Dictionary] = [] # {id, type, tile, pos, amount, max_amount, sprite, has_gold}

var _terrain_sprite: Sprite2D
var _res_container: Node2D
var _rng := RandomNumberGenerator.new()
var _tex_tree: Texture2D
var _tex_rocks: Array[Texture2D] = []
var _tex_bushes: Array[Texture2D] = []


func _ready() -> void:
	_load_decor_textures()


func configure(size_id: String) -> void:
	var dimensions: Vector2i = GameConfig.get_map_dimensions(size_id)
	width = dimensions.x
	height = dimensions.y


func generate(seed_val: int = 0) -> Dictionary:
	if seed_val == 0:
		_rng.randomize()
		seed_val = _rng.randi()
	_rng.seed = seed_val

	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
	noise.frequency = 0.055

	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_val + 777
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.14

	tiles.resize(width * height)
	var player_center := Vector2i(10, height / 2)
	var mid_center := Vector2i(width / 2, height / 2)
	var enemy_centers := _make_enemy_centers()

	for y in height:
		for x in width:
			var idx := y * width + x
			# Tepi peta sedikit air/pantai agar rapi
			var edge_dist := mini(mini(x, width - 1 - x), mini(y, height - 1 - y))
			var n := noise.get_noise_2d(float(x), float(y))
			if edge_dist <= 1:
				tiles[idx] = TILE_WATER
			elif n < -0.34:
				tiles[idx] = TILE_WATER
			elif n < -0.22:
				tiles[idx] = TILE_SAND
			elif n < 0.15:
				tiles[idx] = TILE_GRASS
			elif n < 0.36:
				tiles[idx] = TILE_MEADOW
			else:
				tiles[idx] = TILE_HIGHLAND

			# Pastikan zona desa pemain, musuh, dan jalur tengah layak bangun
			var dp := Vector2(x - player_center.x, y - player_center.y).length()
			var dm := Vector2(x - mid_center.x, y - mid_center.y).length()
			var in_spawn_zone := dp < 9.5
			for enemy_center: Vector2i in enemy_centers:
				if Vector2(x - enemy_center.x, y - enemy_center.y).length() < 9.5:
					in_spawn_zone = true
					break
			if in_spawn_zone:
				tiles[idx] = TILE_GRASS
			elif dm < 6.0:
				tiles[idx] = TILE_MEADOW

	# Ensure every faction has a land route to the shared map interior.
	_carve_corridor(player_center, mid_center)
	for enemy_center: Vector2i in enemy_centers:
		_carve_corridor(mid_center, enemy_center)

	_render_terrain_texture(detail_noise)
	_spawn_resource_nodes(player_center, enemy_centers, mid_center, detail_noise)

	var enemy_spawns: Array[Vector2] = []
	for center: Vector2i in enemy_centers:
		enemy_spawns.append(Vector2(center) * float(tile_size) + Vector2(8, 8))

	return {
		"seed": seed_val,
		"player_spawn": Vector2(player_center) * float(tile_size) + Vector2(8, 8),
		"enemy_spawns": enemy_spawns,
		"mid_point": Vector2(mid_center) * float(tile_size) + Vector2(8, 8),
	}


func _make_enemy_centers() -> Array[Vector2i]:
	var xs: Array[float] = [0.23, 0.47, 0.71, 0.89]
	var ys: Array[float] = [0.16, 0.50, 0.84]
	var slots: Array[Vector2i] = []
	for y_ratio: float in ys:
		for x_ratio: float in xs:
			slots.append(Vector2i(roundi(width * x_ratio), roundi(height * y_ratio)))
	for i in range(slots.size() - 1, 0, -1):
		var swap_index := _rng.randi_range(0, i)
		var tmp := slots[i]
		slots[i] = slots[swap_index]
		slots[swap_index] = tmp

	var centers: Array[Vector2i] = []
	for i in GameConfig.MAX_RIVALS:
		var slot: Vector2i = slots[i]
		var jitter := Vector2i(_rng.randi_range(-3, 3), _rng.randi_range(-3, 3))
		centers.append(Vector2i(
			clampi(slot.x + jitter.x, 12, width - 12),
			clampi(slot.y + jitter.y, 10, height - 10)
		))
	return centers


func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in steps + 1:
		var t := float(i) / float(maxi(1, steps))
		var cx := int(roundf(lerpf(float(a.x), float(b.x), t)))
		var cy := int(roundf(lerpf(float(a.y), float(b.y), t)))
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				var tx := clampi(cx + ox, 2, width - 3)
				var ty := clampi(cy + oy, 2, height - 3)
				var idx := ty * width + tx
				if tiles[idx] == TILE_WATER:
					tiles[idx] = TILE_SAND if (absi(ox) == 2 or absi(oy) == 2) else TILE_GRASS


func get_tile_at(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= width or ty >= height:
		return TILE_WATER
	return tiles[ty * width + tx]


func is_walkable_tile(tx: int, ty: int) -> bool:
	return get_tile_at(tx, ty) != TILE_WATER


func world_to_tile(pos: Vector2) -> Vector2i:
	return Vector2i(
		clampi(int(pos.x / float(tile_size)), 0, width - 1),
		clampi(int(pos.y / float(tile_size)), 0, height - 1)
	)


func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * tile_size + tile_size * 0.5, tile.y * tile_size + tile_size * 0.5)


func find_nearest_resource(world_pos: Vector2, res_type: String = "") -> Dictionary:
	var best: Dictionary = {}
	var best_d := 1e18
	for rn in resource_nodes:
		if rn["amount"] <= 0:
			continue
		if res_type != "" and rn["type"] != res_type:
			continue
		var d := world_pos.distance_squared_to(rn["pos"])
		if d < best_d:
			best_d = d
			best = rn
	return best


func harvest_node(node_id: int, amount: int) -> Dictionary:
	for rn in resource_nodes:
		if rn["id"] == node_id and rn["amount"] > 0:
			var taken := mini(amount, rn["amount"])
			rn["amount"] -= taken
			var res_type: String = rn["type"]
			var bonus_gold := 0
			if res_type == "stone" and rn["has_gold"] and _rng.randf() < 0.25:
				bonus_gold = maxi(1, taken / 2)
			if rn["amount"] <= 0 and is_instance_valid(rn["sprite"]):
				rn["sprite"].modulate = Color(0.45, 0.45, 0.45, 0.35)
			return {"type": res_type, "amount": taken, "bonus_gold": bonus_gold}
	return {"type": "", "amount": 0, "bonus_gold": 0}


func _render_terrain_texture(detail_noise: FastNoiseLite) -> void:
	if _terrain_sprite == null:
		_terrain_sprite = Sprite2D.new()
		_terrain_sprite.centered = false
		_terrain_sprite.z_index = -10
		add_child(_terrain_sprite)

	var img_w := width * tile_size
	var img_h := height * tile_size
	var img := Image.create(img_w, img_h, false, Image.FORMAT_RGB8)

	var col_water_a := Color("#2a6f97")
	var col_water_b := Color("#3a86b3")
	var col_sand := Color("#e9d8a6")
	var col_grass_a := Color("#58a846")
	var col_grass_b := Color("#4f9a3e")
	var col_meadow_a := Color("#448a37")
	var col_meadow_b := Color("#3c7b30")
	var col_high := Color("#6a994e")

	for ty in height:
		for tx in width:
			var t := tiles[ty * width + tx]
			var v := detail_noise.get_noise_2d(float(tx), float(ty))
			var base_col := col_grass_a
			match t:
				TILE_WATER:
					base_col = col_water_b if ((tx + ty) % 2 == 0 and v > 0.0) else col_water_a
				TILE_SAND:
					base_col = col_sand.darkened(0.06 if v < 0.0 else 0.0)
				TILE_GRASS:
					base_col = col_grass_b if v < 0.0 else col_grass_a
				TILE_MEADOW:
					base_col = col_meadow_b if v < 0.0 else col_meadow_a
				TILE_HIGHLAND:
					base_col = col_high

			var px0 := tx * tile_size
			var py0 := ty * tile_size
			img.fill_rect(Rect2i(px0, py0, tile_size, tile_size), base_col)

			# Aksentuasi pixel art GBA (rumput / tepi air)
			if t == TILE_GRASS or t == TILE_MEADOW:
				if ((tx * 17 + ty * 31) % 7) == 0:
					img.set_pixel(px0 + 4, py0 + 6, base_col.lightened(0.18))
					img.set_pixel(px0 + 5, py0 + 5, base_col.lightened(0.18))
					img.set_pixel(px0 + 10, py0 + 11, base_col.darkened(0.15))
			elif t == TILE_WATER:
				if ((tx * 13 + ty * 29) % 5) == 0:
					for k in range(4, 9):
						img.set_pixel(px0 + k, py0 + 7, Color("#7ec8e3"))
				# Garis buih pantai jika bersebelahan daratan
				if get_tile_at(tx, ty - 1) != TILE_WATER:
					img.fill_rect(Rect2i(px0, py0, tile_size, 2), Color("#9ee4f5"))

	_terrain_sprite.texture = ImageTexture.create_from_image(img)


func _spawn_resource_nodes(p_center: Vector2i, enemy_centers: Array[Vector2i], m_center: Vector2i, detail_noise: FastNoiseLite) -> void:
	if _res_container == null:
		_res_container = Node2D.new()
		_res_container.z_index = 2
		add_child(_res_container)
	for c in _res_container.get_children():
		c.queue_free()
	resource_nodes.clear()

	var next_id := 1
	# Tambah sumber daya di sekitar markas pemain & musuh agar awal game lancar
	var starter_offsets := [
		{"off": Vector2i(-5, -3), "type": "wood"},
		{"off": Vector2i(-6, 1), "type": "wood"},
		{"off": Vector2i(-4, 5), "type": "food"},
		{"off": Vector2i(5, -5), "type": "food"},
		{"off": Vector2i(6, 2), "type": "stone"},
		{"off": Vector2i(3, 6), "type": "stone"},
	]
	var spawn_centers: Array[Vector2i] = [p_center]
	spawn_centers.append_array(enemy_centers)
	for center: Vector2i in spawn_centers:
		for s in starter_offsets:
			var tile: Vector2i = center + s["off"]
			if is_walkable_tile(tile.x, tile.y):
				_add_res_node(next_id, s["type"], tile, s["type"] == "stone")
				next_id += 1

	# Tambang batu emas di tengah peta
	for off in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]:
		var tile: Vector2i = m_center + off
		if is_walkable_tile(tile.x, tile.y):
			_add_res_node(next_id, "stone", tile, true, 320)
			next_id += 1

	# Sebaran prosedural di seluruh peta
	for y in range(3, height - 3, 3):
		for x in range(3, width - 3, 3):
			var tile := Vector2i(x + _rng.randi_range(-1, 1), y + _rng.randi_range(-1, 1))
			if not is_walkable_tile(tile.x, tile.y):
				continue
			var near_spawn := Vector2(tile - p_center).length() < 7.5
			for enemy_center: Vector2i in enemy_centers:
				if Vector2(tile - enemy_center).length() < 7.5:
					near_spawn = true
					break
			if near_spawn:
				continue
			if Vector2(tile - m_center).length() < 3.5:
				continue
			var n := detail_noise.get_noise_2d(float(tile.x) * 1.3, float(tile.y) * 1.3)
			var t := get_tile_at(tile.x, tile.y)
			if t == TILE_HIGHLAND and n > -0.1:
				_add_res_node(next_id, "stone", tile, n > 0.15)
				next_id += 1
			elif t == TILE_MEADOW and n > 0.05:
				_add_res_node(next_id, "wood", tile, false)
				next_id += 1
			elif t == TILE_GRASS and n > 0.25:
				_add_res_node(next_id, "food", tile, false)
				next_id += 1


func _add_res_node(id: int, res_type: String, tile: Vector2i, has_gold: bool, amount: int = 180) -> void:
	# Pastikan tidak bertumpuk di tile yang sama
	for rn in resource_nodes:
		if rn["tile"] == tile:
			return
	var pos := tile_to_world(tile)
	var sp := Sprite2D.new()
	sp.position = pos
	if res_type == "wood":
		if _tex_tree != null:
			sp.texture = _tex_tree
			sp.scale = Vector2(0.14, 0.14)
			sp.offset = Vector2(0, -32)
		else:
			sp.texture = _make_fallback_res_tex(Color("#2d6a4f"))
	elif res_type == "stone":
		if not _tex_rocks.is_empty():
			sp.texture = _tex_rocks[_rng.randi() % _tex_rocks.size()]
			sp.scale = Vector2(0.30, 0.30)
		else:
			sp.texture = _make_fallback_res_tex(Color("#6c757d"))
		if has_gold:
			sp.modulate = Color("#ffe082")
	else:
		if not _tex_bushes.is_empty():
			sp.texture = _tex_bushes[_rng.randi() % _tex_bushes.size()]
			sp.scale = Vector2(0.16, 0.16)
		else:
			sp.texture = _make_fallback_res_tex(Color("#d90429"))
	_res_container.add_child(sp)
	resource_nodes.append({
		"id": id,
		"type": res_type,
		"tile": tile,
		"pos": pos,
		"amount": amount,
		"max_amount": amount,
		"sprite": sp,
		"has_gold": has_gold,
	})


func _load_decor_textures() -> void:
	var tree_p := "res://assets/tinyswords/Art/Terrain/Decorations/Trees/Tree1.png"
	if ResourceLoader.exists(tree_p):
		var full: Texture2D = load(tree_p)
		if full != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = full
			atlas.region = Rect2(0, 0, 192, 256)
			_tex_tree = atlas

	for i in range(1, 5):
		var rp := "res://assets/tinyswords/Art/Terrain/Decorations/Rocks/Rock%d.png" % i
		if ResourceLoader.exists(rp):
			var rt: Texture2D = load(rp)
			if rt != null:
				_tex_rocks.append(rt)

	for i in range(1, 5):
		var bp := "res://assets/tinyswords/Art/Terrain/Decorations/Bushes/Bushe%d.png" % i
		if ResourceLoader.exists(bp):
			var bt: Texture2D = load(bp)
			if bt != null:
				var ba := AtlasTexture.new()
				ba.atlas = bt
				ba.region = Rect2(0, 0, 128, 128)
				_tex_bushes.append(ba)


func _make_fallback_res_tex(col: Color) -> ImageTexture:
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)
