extends Node
## GameConfig: Konstanta global RTS, konfigurasi bangunan lv 1-5, tabel tipe Pokémon,
## serta loader Sunnyside World + generator sprite prosedural King Cowok / Queen Cewek.

const TILE_SIZE := 16
const MAP_W := 72
const MAP_H := 52
const MAP_SIZES := {
	"small": Vector2i(96, 72),
	"large": Vector2i(128, 96),
	"massive": Vector2i(160, 120),
	"huge": Vector2i(192, 144),
	"colossal": Vector2i(224, 168),
}
const MAX_RIVALS := 10
const PLAYER_UNIT_LIMIT := 24
const RIVAL_UNIT_LIMIT := 7
const RIVAL_OPENING_SECONDS := 150.0


func get_map_dimensions(size_id: String) -> Vector2i:
	return MAP_SIZES.get(size_id, MAP_SIZES["large"])

const RECOVERY_DURATION_SEC := 180.0
const DESTROYED_STORAGE_MULT := 0.50
const DESTROYED_WORK_SPEED_MULT := 0.70
const THRONE_WORK_BONUS := 0.15

const HAIR_STYLES := [
	{"id": "classic", "name": "Klasik Rapi", "color": Color("#4a2f1d")},
	{"id": "spiky", "name": "Spiky Emas", "color": Color("#d49b27")},
	{"id": "ponytail", "name": "Kuncir Crimson", "color": Color("#9c2a3a")},
	{"id": "long", "name": "Panjang Perak", "color": Color("#cbd5e1")},
]

const ROLE_COLORS := {
	"worker": Color("#e9c46a"),
	"scout": Color("#4cc9f0"),
	"fighter": Color("#ef476f"),
	"tank": Color("#577590"),
	"stealth": Color("#9b5de5"),
	"healer": Color("#06d6a0"),
}

const ROLE_LABELS := {
	"worker": "Worker",
	"scout": "Scout",
	"fighter": "Fighter",
	"tank": "Tank",
	"stealth": "Stealth",
	"healer": "Healer",
}

const BUILDING_DEFS := {
	"base": {
		"name": "Base Utama",
		"short": "Base",
		"max_level": 5,
		"hp": 800.0,
		"size": Vector2(44, 40),
		"cost": {"wood": 120, "stone": 80, "gold": 40, "food": 0},
		"cap_bonus": {"wood": 250, "stone": 250, "gold": 200, "food": 250},
		"income": {"wood": 1.0, "stone": 0.5, "gold": 0.4, "food": 1.0},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/Castle.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/Castle.png",
		"desc": "Pusat desa. Melatih Worker/Scout & menambah kapasitas semua sumber daya.",
	},
	"aula": {
		"name": "Aula Singgasana",
		"short": "Aula",
		"max_level": 5,
		"hp": 520.0,
		"size": Vector2(32, 40),
		"cost": {"wood": 90, "stone": 70, "gold": 35, "food": 0},
		"cap_bonus": {"wood": 80, "stone": 80, "gold": 120, "food": 80},
		"income": {"wood": 0.0, "stone": 0.0, "gold": 0.8, "food": 0.0},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/Tower.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/Tower.png",
		"desc": "Singgasana Raja/Ratu. Duduk di sini memberi +15% kecepatan kerja desa.",
	},
	"gym": {
		"name": "Gym Pokémon",
		"short": "Gym",
		"max_level": 5,
		"hp": 500.0,
		"size": Vector2(38, 38),
		"cost": {"wood": 100, "stone": 65, "gold": 45, "food": 20},
		"cap_bonus": {"wood": 40, "stone": 40, "gold": 40, "food": 60},
		"income": {"wood": 0.0, "stone": 0.0, "gold": 0.0, "food": 0.0},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/Barracks.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/Barracks.png",
		"desc": "Melatih Fighter/Tank/Stealth/Healer & membuka evolusi Pokémon.",
	},
	"health_center": {
		"name": "Health Center",
		"short": "Center",
		"max_level": 5,
		"hp": 440.0,
		"size": Vector2(36, 40),
		"cost": {"wood": 80, "stone": 55, "gold": 40, "food": 15},
		"cap_bonus": {"wood": 30, "stone": 30, "gold": 30, "food": 100},
		"income": {"wood": 0.0, "stone": 0.0, "gold": 0.0, "food": 0.5},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/Monastery.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/Monastery.png",
		"desc": "Memulihkan HP King dan pasukan di sekitar secara pasif.",
	},
	"farm": {
		"name": "Farm Berry",
		"short": "Farm",
		"max_level": 5,
		"hp": 320.0,
		"size": Vector2(28, 32),
		"cost": {"wood": 55, "stone": 20, "gold": 15, "food": 0},
		"cap_bonus": {"wood": 0, "stone": 0, "gold": 0, "food": 180},
		"income": {"wood": 0.0, "stone": 0.0, "gold": 0.0, "food": 3.4},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/House1.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/House1.png",
		"desc": "Menghasilkan Food & meningkatkan batas simpan Food untuk upkeep pasukan.",
	},
	"mine": {
		"name": "Tambang Batu",
		"short": "Mine",
		"max_level": 5,
		"hp": 380.0,
		"size": Vector2(28, 32),
		"cost": {"wood": 65, "stone": 25, "gold": 20, "food": 0},
		"cap_bonus": {"wood": 0, "stone": 160, "gold": 100, "food": 0},
		"income": {"wood": 0.0, "stone": 2.6, "gold": 0.8, "food": 0.0},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/House2.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/House2.png",
		"desc": "Menambang Batu dengan peluang bonus Emas setiap siklus.",
	},
	"lumberjack": {
		"name": "Lumberjack",
		"short": "Lumber",
		"max_level": 5,
		"hp": 340.0,
		"size": Vector2(28, 32),
		"cost": {"wood": 45, "stone": 25, "gold": 15, "food": 0},
		"cap_bonus": {"wood": 180, "stone": 0, "gold": 0, "food": 0},
		"income": {"wood": 3.2, "stone": 0.0, "gold": 0.0, "food": 0.0},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/House3.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/House3.png",
		"desc": "Memanen Kayu secara pasif & menaikkan batas penyimpanan Kayu.",
	},
	"emergency_camp": {
		"name": "Kemah Darurat",
		"short": "Kemah",
		"max_level": 1,
		"hp": 360.0,
		"size": Vector2(30, 30),
		"cost": {"wood": 30, "stone": 15, "gold": 0, "food": 0},
		"cap_bonus": {"wood": 100, "stone": 100, "gold": 80, "food": 100},
		"income": {"wood": 0.8, "stone": 0.4, "gold": 0.3, "food": 0.8},
		"tex_blue": "res://assets/tinyswords/Art/Buildings/Blue Buildings/House1.png",
		"tex_red": "res://assets/tinyswords/Art/Buildings/Red Buildings/House1.png",
		"desc": "Markas darurat yang didirikan King saat desa hancur.",
	},
}

const TYPE_ADVANTAGES := {
	"Fire": ["Grass", "Bug", "Ice", "Steel"],
	"Water": ["Fire", "Ground", "Rock"],
	"Grass": ["Water", "Ground", "Rock"],
	"Electric": ["Water", "Flying"],
	"Ice": ["Grass", "Ground", "Flying", "Dragon"],
	"Fighting": ["Normal", "Ice", "Rock", "Dark", "Steel"],
	"Poison": ["Grass", "Fairy"],
	"Ground": ["Fire", "Electric", "Poison", "Rock", "Steel"],
	"Flying": ["Grass", "Fighting", "Bug"],
	"Psychic": ["Fighting", "Poison"],
	"Bug": ["Grass", "Psychic", "Dark"],
	"Rock": ["Fire", "Ice", "Flying", "Bug"],
	"Ghost": ["Psychic", "Ghost"],
	"Dragon": ["Dragon"],
	"Dark": ["Psychic", "Ghost"],
	"Steel": ["Ice", "Rock", "Fairy"],
	"Fairy": ["Fighting", "Dragon", "Dark"],
}

var _king_tex_cache: Dictionary = {}


func get_type_multiplier(atk_types: Array, def_types: Array) -> float:
	var best := 1.0
	for at in atk_types:
		var strong: Array = TYPE_ADVANTAGES.get(at, [])
		for dt in def_types:
			if dt in strong:
				best = maxf(best, 1.25)
	return best


func get_ruler_texture(gender: String, hair_id: String, frame_idx: int = 0) -> Texture2D:
	var key := "%s_%s_%d" % [gender, hair_id, frame_idx % 4]
	if _king_tex_cache.has(key):
		return _king_tex_cache[key]

	# Cek apakah pemain menaruh aset Sunnyside World di assets/sunnyside/
	var sunnyside_body := "res://assets/sunnyside/base_idle_strip9.png"
	if ResourceLoader.exists(sunnyside_body):
		var tex := _compose_sunnyside_ruler(gender, hair_id, frame_idx)
		if tex != null:
			_king_tex_cache[key] = tex
			return tex

	# Fallback prosedural pixel-art GBA berkualitas tinggi (24x24)
	var proc := _generate_procedural_ruler(gender, hair_id, frame_idx % 4)
	_king_tex_cache[key] = proc
	return proc


func _compose_sunnyside_ruler(_gender: String, hair_id: String, frame_idx: int) -> Texture2D:
	var body_tex: Texture2D = load("res://assets/sunnyside/base_idle_strip9.png")
	if body_tex == null:
		return null
	var body_img := body_tex.get_image()
	if body_img == null:
		return null
	var fw := mini(96, body_img.get_width() / 9)
	var fh := body_img.get_height()
	var fx := (frame_idx % 9) * fw
	var out := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
	out.blit_rect(body_img, Rect2i(fx, 0, fw, fh), Vector2i.ZERO)

	var hair_path := "res://assets/sunnyside/%s_idle_strip9.png" % hair_id
	if ResourceLoader.exists(hair_path):
		var h_tex: Texture2D = load(hair_path)
		if h_tex != null:
			var h_img := h_tex.get_image()
			if h_img != null:
				out.blend_rect(h_img, Rect2i(fx, 0, mini(fw, h_img.get_width() - fx), mini(fh, h_img.get_height())), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)


func _generate_procedural_ruler(gender: String, hair_id: String, frame: int) -> ImageTexture:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var skin := Color("#f5cba7")
	var skin_sh := Color("#d9a27b")
	var outline := Color("#1c1926")
	var outfit := Color("#2a5bd7") if gender == "king" else Color("#c23b75")
	var outfit_sh := Color("#1b3a94") if gender == "king" else Color("#8a214f")
	var cape := Color("#c92a2a") if gender == "king" else Color("#7048e8")
	var gold := Color("#ffd43b")
	var hair_col := Color("#4a2f1d")
	for h in HAIR_STYLES:
		if h["id"] == hair_id:
			hair_col = h["color"]
			break

	var bob := 1 if (frame == 1 or frame == 3) else 0
	var leg_l := 1 if frame == 1 else (0 if frame != 3 else -1)
	var leg_r := -leg_l

	# Bayangan tanah
	for x in range(7, 17):
		img.set_pixel(x, 22, Color(0, 0, 0, 0.35))

	# Jubah belakang
	for y in range(11 + bob, 20 + bob):
		for x in range(6, 18):
			if y >= 22:
				continue
			if x == 6 or x == 17:
				img.set_pixel(x, y, outline)
			else:
				img.set_pixel(x, y, cape)

	# Kepala
	for y in range(5 + bob, 12 + bob):
		for x in range(8, 16):
			if x == 8 or x == 15 or y == 5 + bob or y == 11 + bob:
				img.set_pixel(x, y, outline)
			else:
				img.set_pixel(x, y, skin_sh if y > 9 + bob else skin)

	# Mata
	img.set_pixel(10, 8 + bob, outline)
	img.set_pixel(13, 8 + bob, outline)

	# Gaya rambut (4 varian)
	for x in range(8, 16):
		img.set_pixel(x, 5 + bob, hair_col)
		img.set_pixel(x, 6 + bob, hair_col)
	if hair_id == "spiky":
		img.set_pixel(9, 4 + bob, hair_col)
		img.set_pixel(12, 4 + bob, hair_col)
		img.set_pixel(14, 4 + bob, hair_col)
	elif hair_id == "ponytail":
		for y in range(6 + bob, 12 + bob):
			img.set_pixel(16, y, hair_col)
			img.set_pixel(17, y + 1, hair_col)
	elif hair_id == "long":
		for y in range(6 + bob, 15 + bob):
			img.set_pixel(7, y, hair_col)
			img.set_pixel(16, y, hair_col)

	# Mahkota / Tiara
	img.set_pixel(9, 4 + bob, gold)
	img.set_pixel(11, 3 + bob, gold)
	img.set_pixel(12, 3 + bob, gold)
	img.set_pixel(14, 4 + bob, gold)
	for x in range(9, 15):
		img.set_pixel(x, 4 + bob, gold)

	# Badan / Jubah Kerajaan
	var body_w := 6 if gender == "king" else 7
	var x0 := 12 - body_w / 2
	for y in range(12 + bob, 19 + bob):
		for x in range(x0, x0 + body_w):
			if x == x0 or x == x0 + body_w - 1:
				img.set_pixel(x, y, outline)
			elif y == 15 + bob:
				img.set_pixel(x, y, gold)
			else:
				img.set_pixel(x, y, outfit_sh if x > 12 else outfit)

	# Kaki
	img.set_pixel(10, clampi(19 + bob + leg_l, 0, 22), outline)
	img.set_pixel(10, clampi(20 + bob + leg_l, 0, 22), outfit_sh)
	img.set_pixel(13, clampi(19 + bob + leg_r, 0, 22), outline)
	img.set_pixel(13, clampi(20 + bob + leg_r, 0, 22), outfit_sh)

	# Tongkat / Pedang Komando
	for y in range(10 + bob, 17 + bob):
		img.set_pixel(18, y, Color("#8b5a2b"))
	img.set_pixel(18, 9 + bob, gold)

	return ImageTexture.create_from_image(img)
