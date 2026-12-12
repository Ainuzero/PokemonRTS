extends Node2D
class_name FogOfWar
## FogOfWar: Sistem Fog of War ringan berbasis ImageTexture (3 status:
## 0 = Belum terlihat, 1 = Pernah terlihat/abu-abu, 2 = Terlihat aktif).

const STATE_UNSEEN := 0
const STATE_EXPLORED := 1
const STATE_VISIBLE := 2

var map_w := GameConfig.MAP_W
var map_h := GameConfig.MAP_H
var tile_size := GameConfig.TILE_SIZE

var states: PackedByteArray = PackedByteArray()
var _img: Image
var _tex: ImageTexture
var _sprite: Sprite2D


func configure(map_width: int, map_height: int, map_tile_size: int) -> void:
	map_w = map_width
	map_h = map_height
	tile_size = map_tile_size


func _ready() -> void:
	states.resize(map_w * map_h)
	states.fill(STATE_UNSEEN)

	_img = Image.create(map_w, map_h, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0.04, 0.06, 0.09, 0.74))
	_tex = ImageTexture.create_from_image(_img)

	_sprite = Sprite2D.new()
	_sprite.texture = _tex
	_sprite.centered = false
	_sprite.scale = Vector2(float(tile_size), float(tile_size))
	_sprite.z_index = 45
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func update_vision(revealers: Array) -> void:
	# Turunkan tile visible sebelumnya menjadi explored (abu-abu)
	for i in states.size():
		if states[i] == STATE_VISIBLE:
			states[i] = STATE_EXPLORED

	for rev in revealers:
		var world_pos: Vector2 = rev["pos"]
		var radius_tiles: float = rev["radius"]
		var cx := int(world_pos.x / float(tile_size))
		var cy := int(world_pos.y / float(tile_size))
		var r_ceil := int(ceilf(radius_tiles))
		var r_sq := radius_tiles * radius_tiles

		var y0 := maxi(0, cy - r_ceil)
		var y1 := mini(map_h - 1, cy + r_ceil)
		var x0 := maxi(0, cx - r_ceil)
		var x1 := mini(map_w - 1, cx + r_ceil)

		for y in range(y0, y1 + 1):
			var dy := float(y - cy)
			for x in range(x0, x1 + 1):
				var dx := float(x - cx)
				if dx * dx + dy * dy <= r_sq:
					states[y * map_w + x] = STATE_VISIBLE

	for y in map_h:
		for x in map_w:
			var st := states[y * map_w + x]
			if st == STATE_VISIBLE:
				_img.set_pixel(x, y, Color(0, 0, 0, 0.0))
			elif st == STATE_EXPLORED:
				_img.set_pixel(x, y, Color(0.06, 0.08, 0.12, 0.32))
			else:
				_img.set_pixel(x, y, Color(0.03, 0.05, 0.08, 0.74))
	_tex.update(_img)


func get_state_at_world(world_pos: Vector2) -> int:
	var tx := clampi(int(world_pos.x / float(tile_size)), 0, map_w - 1)
	var ty := clampi(int(world_pos.y / float(tile_size)), 0, map_h - 1)
	return states[ty * map_w + tx]


func is_visible_world(world_pos: Vector2) -> bool:
	return get_state_at_world(world_pos) == STATE_VISIBLE


func is_explored_world(world_pos: Vector2) -> bool:
	return get_state_at_world(world_pos) != STATE_UNSEEN
