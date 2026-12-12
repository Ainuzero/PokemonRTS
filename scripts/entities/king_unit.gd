extends Node2D
class_name KingUnit
## KingUnit: Karakter utama King Cowok / Queen Cewek (Sunnyside World + fallback prosedural).
## Bisa bergerak tap-to-move, duduk di singgasana Aula (+15% kecepatan kerja),
## mundur cepat saat desa diserang, dan membangun Kemah Darurat saat desa hancur.
## Jika King gugur -> Game Over!

signal king_died()
signal throne_state_changed(on_throne: bool)

var team := 0
var hp := 360.0
var max_hp := 360.0
var speed := 56.0
var vision_tiles := 7.0
var selected := false

var gender := "king"
var hair_id := "classic"
var ruler_name := ""

var is_on_throne := false
var throne_target: RTSBuilding = null
var is_retreating := false
var _attack_target: Node2D = null

var _path: PackedVector2Array = PackedVector2Array()
var _path_idx := 0
var _attack_cooldown := 0.0
var _target_path_timer := 0.0
var _sprite: Sprite2D
var _anim_timer := 0.0
var _anim_frame := 0
var _world: Node = null
var _aura_label: Label


func setup(world_ref: Node, r_gender: String, r_hair: String, r_team: int = 0, r_name: String = "") -> void:
	_world = world_ref
	gender = r_gender
	hair_id = r_hair
	team = r_team
	ruler_name = r_name
	max_hp = 360.0
	hp = max_hp

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.z_index = 12
		add_child(_sprite)
	if _aura_label == null:
		_aura_label = Label.new()
		_aura_label.position = Vector2(-45, -28)
		_aura_label.size = Vector2(90, 12)
		_aura_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_aura_label.add_theme_font_size_override("font_size", 7)
		_aura_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_aura_label.add_theme_constant_override("outline_size", 2)
		_aura_label.z_index = 22
		add_child(_aura_label)

	_update_sprite_frame(0)
	_refresh_title()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if hp <= 0.0:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_target_path_timer -= delta

	var moving := false
	if is_instance_valid(_attack_target) and float(_attack_target.get("hp")) <= 0.0:
		_attack_target = null
	if is_instance_valid(_attack_target):
		var target_distance: float = global_position.distance_to(_attack_target.global_position)
		if target_distance <= 24.0:
			_path = PackedVector2Array()
			_path_idx = 0
			if _attack_cooldown <= 0.0 and _attack_target.has_method("take_damage"):
				_attack_target.take_damage(18.0)
				_attack_cooldown = 1.0
		elif _target_path_timer <= 0.0:
			_navigate_to(_attack_target.global_position)
			_target_path_timer = 0.5

	if _path_idx < _path.size():
		var target := _path[_path_idx]
		var diff := target - global_position
		var dist := diff.length()
		var move_spd := speed * (1.28 if is_retreating else 1.0)
		if dist <= 3.0:
			global_position = target
			_path_idx += 1
		else:
			var dir := diff / dist
			global_position += dir * move_spd * delta
			_sprite.flip_h = dir.x < -0.1
			moving = true

	if moving:
		_anim_timer += delta * 8.0
		if _anim_timer >= 1.0:
			_anim_timer = 0.0
			_anim_frame = (_anim_frame + 1) % 4
			_update_sprite_frame(_anim_frame)
	else:
		is_retreating = false
		if _anim_frame != 0:
			_anim_frame = 0
			_update_sprite_frame(0)

		# Cek apakah sudah sampai di Aula untuk duduk di singgasana
		if throne_target != null and is_instance_valid(throne_target) and throne_target.hp > 0.0:
			if global_position.distance_to(throne_target.global_position) <= 26.0 and not is_on_throne:
				_set_throne(true)
		elif is_on_throne and (throne_target == null or not is_instance_valid(throne_target) or throne_target.hp <= 0.0):
			_set_throne(false)

	if is_on_throne:
		hp = minf(max_hp, hp + 4.0 * delta)
		queue_redraw()
	if team != 0 and _world != null and _world.fog != null:
		visible = bool(_world.fog.is_visible_world(global_position))


func move_to(world_pos: Vector2, is_retreat_order: bool = false) -> void:
	if hp <= 0.0:
		return
	_attack_target = null
	throne_target = null
	_set_throne(false)
	is_retreating = is_retreat_order
	if _world != null and _world.nav != null:
		_path = _world.nav.get_path_world(global_position, world_pos, false)
	else:
		_path = PackedVector2Array([world_pos])
	_path_idx = 0


func order_sit_throne(aula: RTSBuilding) -> void:
	if aula == null or not is_instance_valid(aula) or aula.hp <= 0.0:
		return
	is_retreating = false
	throne_target = aula
	if _world != null and _world.nav != null:
		_path = _world.nav.get_path_world(global_position, aula.global_position + Vector2(0, 14), false)
	else:
		_path = PackedVector2Array([aula.global_position + Vector2(0, 14)])
	_path_idx = 0


func order_attack(target: Node2D) -> void:
	if not is_instance_valid(target) or hp <= 0.0:
		return
	if _attack_target == target:
		return
	_attack_target = target
	is_retreating = false
	throne_target = null
	_set_throne(false)
	_target_path_timer = 0.0


func _navigate_to(world_pos: Vector2) -> void:
	if _world != null and _world.nav != null:
		_path = _world.nav.get_path_world(global_position, world_pos, false)
	else:
		_path = PackedVector2Array([world_pos])
	_path_idx = 0


func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	if is_on_throne:
		_set_throne(false)
	_sprite.modulate = Color(1.6, 0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.14)
	queue_redraw()
	if hp <= 0.0:
		AudioManager.play_sfx("victory" if team != 0 else "gameover")
		king_died.emit()


func heal(amount: float) -> void:
	if hp <= 0.0 or hp >= max_hp:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()


func set_selected(val: bool) -> void:
	selected = val
	queue_redraw()


func _set_throne(val: bool) -> void:
	if is_on_throne == val:
		return
	is_on_throne = val
	if throne_target != null and is_instance_valid(throne_target):
		throne_target.set_king_seated(val)
	if val:
		AudioManager.play_sfx("throne")
	throne_state_changed.emit(val)
	_refresh_title()
	queue_redraw()


func _update_sprite_frame(frame_idx: int) -> void:
	if _sprite == null:
		return
	var tex := GameConfig.get_ruler_texture(gender, hair_id, frame_idx)
	_sprite.texture = tex
	if tex != null and tex.get_width() > 32:
		var sc := 24.0 / float(tex.get_width())
		_sprite.scale = Vector2(sc, sc)
	else:
		_sprite.scale = Vector2(1.0, 1.0)


func _refresh_title() -> void:
	if _aura_label == null:
		return
	var prefix := "Raja" if gender == "king" else "Ratu"
	var st := " [Singgasana]" if is_on_throne else ""
	var display_name := ruler_name if ruler_name != "" else GameState.ruler_name
	_aura_label.text = "%s %s%s" % [prefix, display_name, st]
	_aura_label.modulate = Color("#ffd166")


func _draw() -> void:
	if selected:
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 20, Color("#ffd166"), 1.5)
	if is_on_throne:
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 20, Color("#06d6a0"), 1.0)
	# Aura komando ringan
	draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.3, 0.14), 1.0)
	var bw := 24.0
	var pct := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	draw_rect(Rect2(Vector2(-12, -16), Vector2(bw, 3.0)), Color(0.08, 0.08, 0.1, 0.85))
	draw_rect(Rect2(Vector2(-11.5, -15.5), Vector2((bw - 1.0) * pct, 2.0)), Color("#ffd166"))
