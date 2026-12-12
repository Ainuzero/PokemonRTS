extends Node2D
class_name VfxManager
## VfxManager: Memutar efek partikel pixel art dari PVFX Foundry (CC0)
## dengan fallback animasi prosedural ringan jika sheet tidak tersedia.

const EFFECT_PATHS := {
	"hit": "res://assets/pvfx/impacts/hit-spark/sheet.png",
	"crit": "res://assets/pvfx/impacts/crit-hit/sheet.png",
	"heal": "res://assets/pvfx/holy/holy-heal/sheet.png",
	"evolve": "res://assets/pvfx/holy/holy-cast/sheet.png",
	"explosion": "res://assets/pvfx/explosions/small-explosion/sheet.png",
	"fire": "res://assets/pvfx/fire/fireball-impact/sheet.png",
	"smoke": "res://assets/pvfx/impacts/death-poof/sheet.png",
}

var _frames_cache: Dictionary = {}


func spawn_vfx(effect_name: String, world_pos: Vector2, scale_val: float = 0.65) -> void:
	var sf := _get_frames(effect_name)
	if sf != null:
		var anim := AnimatedSprite2D.new()
		anim.sprite_frames = sf
		anim.position = world_pos
		anim.scale = Vector2(scale_val, scale_val)
		anim.z_index = 35
		add_child(anim)
		anim.play("fx")
		anim.animation_finished.connect(anim.queue_free)
	else:
		_spawn_fallback_burst(world_pos, effect_name)


func _get_frames(effect_name: String) -> SpriteFrames:
	if _frames_cache.has(effect_name):
		return _frames_cache[effect_name]
	var path: String = EFFECT_PATHS.get(effect_name, "")
	if path == "" or not ResourceLoader.exists(path):
		_frames_cache[effect_name] = null
		return null
	var tex: Texture2D = load(path)
	if tex == null:
		_frames_cache[effect_name] = null
		return null

	var w := tex.get_width()
	var h := tex.get_height()
	var frame_size := mini(w, h)
	if frame_size <= 0:
		return null
	var cols := maxi(1, w / frame_size)

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("fx")
	sf.set_animation_loop("fx", false)
	sf.set_animation_speed("fx", 16.0)
	for c in cols:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(c * frame_size, 0, frame_size, h)
		sf.add_frame("fx", atlas)
	_frames_cache[effect_name] = sf
	return sf


func _spawn_fallback_burst(pos: Vector2, effect_name: String) -> void:
	var col := Color("#ffd166")
	if effect_name == "heal":
		col = Color("#06d6a0")
	elif effect_name == "explosion" or effect_name == "fire":
		col = Color("#ef476f")
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(col)
	var sp := Sprite2D.new()
	sp.texture = ImageTexture.create_from_image(img)
	sp.position = pos
	sp.z_index = 35
	add_child(sp)
	var tw := create_tween()
	tw.tween_property(sp, "scale", Vector2(2.2, 2.2), 0.22)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.22)
	tw.tween_callback(sp.queue_free)
