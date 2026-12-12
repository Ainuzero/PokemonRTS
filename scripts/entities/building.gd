extends Node2D
class_name RTSBuilding
## RTSBuilding: Bangunan desa (Base, Aula, Gym, Health Center, Farm, Mine, Lumberjack, Kemah Darurat)
## mendukung level 1-5, sprite Tiny Swords, seleksi tap, dan aura Health Center.

signal destroyed(building: RTSBuilding)
signal upgraded(building: RTSBuilding)

var building_type := "base"
var team := 0 # 0 = Pemain, 1 = AI Musuh
var level := 1
var max_level := 5
var hp := 500.0
var max_hp := 500.0
var selected := false
var vision_tiles := 7.0
var king_seated := false

var _sprite: Sprite2D
var _label: Label
var _heal_timer := 0.0
var _world: Node = null


func setup(b_type: String, b_team: int, world_ref: Node, start_level: int = 1) -> void:
	building_type = b_type
	team = b_team
	_world = world_ref
	level = start_level
	var def: Dictionary = GameConfig.BUILDING_DEFS.get(b_type, GameConfig.BUILDING_DEFS["base"])
	max_level = int(def.get("max_level", 5))
	max_hp = float(def.get("hp", 400.0)) * (1.0 + 0.30 * float(level - 1))
	hp = max_hp
	vision_tiles = 8.0 if b_type == "base" else 6.0

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.z_index = 5
		add_child(_sprite)
	if _label == null:
		_label = Label.new()
		_label.position = Vector2(-22, -32)
		_label.size = Vector2(44, 12)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.add_theme_font_size_override("font_size", 7)
		_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_label.add_theme_constant_override("outline_size", 2)
		_label.z_index = 20
		add_child(_label)

	var tex_key := "tex_blue" if team == 0 else "tex_red"
	var tex_path: String = def.get(tex_key, "")
	if tex_path != "" and ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path)
		var target_w := float(def.get("size", Vector2(32, 32)).x)
		var tw := maxf(1.0, float(_sprite.texture.get_width()))
		var sc := target_w / tw
		_sprite.scale = Vector2(sc, sc)
		_sprite.offset = Vector2(0, -_sprite.texture.get_height() * 0.25)
	else:
		var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
		img.fill(Color("#3a86ff") if team == 0 else Color("#e63946"))
		_sprite.texture = ImageTexture.create_from_image(img)

	_refresh_label()
	queue_redraw()


func _process(delta: float) -> void:
	if hp <= 0.0:
		return
	if building_type == "health_center" and _world != null:
		_heal_timer += delta
		if _heal_timer >= 1.2:
			_heal_timer = 0.0
			_pulse_health_center()


func _pulse_health_center() -> void:
	var radius := 82.0 + 12.0 * float(level - 1)
	var heal_amt := 8.0 + 3.0 * float(level - 1)
	var healed_any := false
	for u in _world.get_units_for_team(team):
		if is_instance_valid(u) and u.hp > 0.0 and u.hp < u.max_hp:
			if u.global_position.distance_to(global_position) <= radius:
				u.heal(heal_amt)
				healed_any = true
	if team == 0 and is_instance_valid(_world.king):
		var k = _world.king
		if k.hp > 0.0 and k.hp < k.max_hp and k.global_position.distance_to(global_position) <= radius:
			k.heal(heal_amt)
			healed_any = true
	if healed_any and _world.vfx != null:
		_world.vfx.spawn_vfx("heal", global_position + Vector2(0, -10), 0.45)


func get_upgrade_cost() -> Dictionary:
	var def: Dictionary = GameConfig.BUILDING_DEFS.get(building_type, {})
	var base_c: Dictionary = def.get("cost", {"wood": 50, "stone": 30, "gold": 20, "food": 0})
	var mult := 0.8 + 0.55 * float(level)
	var out := {}
	for k in base_c.keys():
		out[k] = int(roundf(float(base_c[k]) * mult))
	return out


func can_upgrade() -> bool:
	return level < max_level


func upgrade_building() -> void:
	if not can_upgrade():
		return
	level += 1
	var def: Dictionary = GameConfig.BUILDING_DEFS.get(building_type, {})
	var old_max := max_hp
	max_hp = float(def.get("hp", 400.0)) * (1.0 + 0.30 * float(level - 1))
	hp = minf(max_hp, hp + (max_hp - old_max) + 50.0)
	_refresh_label()
	upgraded.emit(self)
	queue_redraw()


func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_sprite.modulate = Color(1.5, 0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	queue_redraw()
	if hp <= 0.0:
		destroyed.emit(self)


func repair(amount: float) -> void:
	if hp <= 0.0 or hp >= max_hp:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()


func set_selected(val: bool) -> void:
	selected = val
	queue_redraw()


func set_king_seated(val: bool) -> void:
	king_seated = val
	_refresh_label()
	queue_redraw()


func _refresh_label() -> void:
	if _label == null:
		return
	var def: Dictionary = GameConfig.BUILDING_DEFS.get(building_type, {})
	var sname: String = def.get("short", building_type)
	var crown := " [Raja]" if king_seated else ""
	_label.text = "%s Lv.%d%s" % [sname, level, crown]
	_label.modulate = Color("#ffd166") if king_seated else (Color("#a8dadc") if team == 0 else Color("#ffadad"))


func _draw() -> void:
	if selected:
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color("#ffd166"), 1.5)
	if king_seated:
		draw_arc(Vector2(0, -6), 24.0, 0.0, TAU, 20, Color("#06d6a0"), 1.2)
	# Bar HP mini
	var bw := 32.0
	var bh := 3.5
	var pct := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var bar_pos := Vector2(-bw * 0.5, -22.0)
	draw_rect(Rect2(bar_pos, Vector2(bw, bh)), Color(0.08, 0.08, 0.1, 0.85))
	var col := Color("#2ec4b6") if team == 0 else Color("#e63946")
	if pct < 0.35:
		col = Color("#ff9f1c")
	draw_rect(Rect2(bar_pos + Vector2(0.5, 0.5), Vector2((bw - 1.0) * pct, bh - 1.0)), col)
