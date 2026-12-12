extends Camera2D
class_name TouchCamera
## TouchCamera: Kamera RTS 480x270 yang mendukung tap-to-move, drag pan (1 jari / mouse),
## dan pinch zoom (2 jari / scroll wheel) dengan batas peta tanpa double-trigger di Android.

signal world_tapped(world_pos: Vector2)

var min_zoom: float = 0.75
var max_zoom: float = 2.40
var world_bounds: Rect2 = Rect2(0.0, 0.0, float(GameConfig.MAP_W * GameConfig.TILE_SIZE), float(GameConfig.MAP_H * GameConfig.TILE_SIZE))

var _touches: Dictionary = {} # finger_index -> screen_pos
var _tap_candidate: bool = false
var _tap_start_pos: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
var _pinch_prev_dist: float = 0.0
var _mouse_dragging: bool = false


func _ready() -> void:
	zoom = Vector2(1.15, 1.15)
	position_smoothing_enabled = false
	get_viewport().size_changed.connect(_clamp_pos)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			_touches[ev.index] = ev.position
			if _touches.size() == 1:
				_tap_candidate = true
				_tap_start_pos = ev.position
				_drag_moved = false
			else:
				_tap_candidate = false
				if _touches.size() == 2:
					_pinch_prev_dist = _get_two_finger_dist()
		else:
			var was_tap: bool = _tap_candidate and not _drag_moved and _touches.size() == 1
			_touches.erase(ev.index)
			_pinch_prev_dist = 0.0
			if was_tap:
				world_tapped.emit(_screen_to_world(ev.position))
			_tap_candidate = false

	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		_touches[ev.index] = ev.position
		if _touches.size() == 1:
			if ev.position.distance_to(_tap_start_pos) > 8.0:
				_drag_moved = true
			if _drag_moved:
				position -= ev.relative / zoom.x
				_clamp_pos()
		elif _touches.size() >= 2:
			_tap_candidate = false
			var new_dist: float = _get_two_finger_dist()
			if _pinch_prev_dist > 4.0 and new_dist > 4.0:
				var factor: float = new_dist / _pinch_prev_dist
				_apply_zoom(zoom.x * factor)
			_pinch_prev_dist = new_dist

	elif event is InputEventMouseButton:
		# Abaikan mouse emulasi dari sentuhan layar agar tidak double-tap di Android
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_apply_zoom(zoom.x * 1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_apply_zoom(zoom.x / 1.12)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_dragging = true
				_tap_candidate = true
				_tap_start_pos = mb.position
				_drag_moved = false
			else:
				var was_tap: bool = _tap_candidate and not _drag_moved
				_mouse_dragging = false
				_tap_candidate = false
				if was_tap:
					world_tapped.emit(_screen_to_world(mb.position))
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			world_tapped.emit(_screen_to_world(mb.position))

	elif event is InputEventMouseMotion and _mouse_dragging:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_tap_start_pos) > 7.0:
			_drag_moved = true
		if _drag_moved:
			position -= mm.relative / zoom.x
			_clamp_pos()


func focus_on(world_pos: Vector2) -> void:
	position = world_pos
	_clamp_pos()


func zoom_by(factor: float) -> void:
	_apply_zoom(zoom.x * factor)


func configure_bounds(map_width: int, map_height: int, map_tile_size: int) -> void:
	world_bounds = Rect2(0.0, 0.0, float(map_width * map_tile_size), float(map_height * map_tile_size))
	_clamp_pos()


func _apply_zoom(target_zoom: float) -> void:
	var z: float = clampf(target_zoom, min_zoom, max_zoom)
	zoom = Vector2(z, z)
	_clamp_pos()


func _clamp_pos() -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var half_view := viewport_size * 0.5 / zoom
	var min_x := world_bounds.position.x + half_view.x
	var max_x := world_bounds.end.x - half_view.x
	var min_y := world_bounds.position.y + half_view.y
	var max_y := world_bounds.end.y - half_view.y
	position.x = (min_x + max_x) * 0.5 if min_x > max_x else clampf(position.x, min_x, max_x)
	position.y = (min_y + max_y) * 0.5 if min_y > max_y else clampf(position.y, min_y, max_y)


func _get_two_finger_dist() -> float:
	var keys: Array = _touches.keys()
	if keys.size() < 2:
		return 0.0
	var p0: Vector2 = _touches[keys[0]]
	var p1: Vector2 = _touches[keys[1]]
	return p0.distance_to(p1)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos
