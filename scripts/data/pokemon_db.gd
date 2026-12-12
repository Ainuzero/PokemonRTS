extends Node
## PokemonDB: Database 50 spesies Pokémon (Bulbasaur #0001 s/d Piloswine #0221)
## dengan peran RTS, statistik, konsumsi food_upkeep, jalur evolusi, dan loader aset PMD SpriteCollab.

const SPECIES_LIST := [
	# --- 1..3: Bulbasaur line ---
	{"dex": 1, "id": "bulbasaur", "name": "Bulbasaur", "types": ["Grass", "Poison"], "role": "fighter", "hp": 115, "atk": 15, "def": 6, "spd": 46, "range": 26, "vision": 5, "upkeep": 1.0, "cost": {"wood": 25, "stone": 10, "gold": 15, "food": 20}, "evolves_to": "ivysaur", "evo_gold": 45, "ability": "Vine Lash: Serangan jarak menengah"},
	{"dex": 2, "id": "ivysaur", "name": "Ivysaur", "types": ["Grass", "Poison"], "role": "fighter", "hp": 165, "atk": 22, "def": 9, "spd": 48, "range": 30, "vision": 5, "upkeep": 1.4, "cost": {"wood": 40, "stone": 20, "gold": 35, "food": 30}, "evolves_to": "venusaur", "evo_gold": 75, "ability": "Razor Leaf: Menembus armor ringan"},
	{"dex": 3, "id": "venusaur", "name": "Venusaur", "types": ["Grass", "Poison"], "role": "tank", "hp": 290, "atk": 28, "def": 15, "spd": 40, "range": 32, "vision": 6, "upkeep": 2.1, "cost": {"wood": 65, "stone": 45, "gold": 65, "food": 45}, "evolves_to": "", "evo_gold": 0, "ability": "Solar Bastion: Tank tahan banting + aura alam"},
	# --- 4..6: Charmander line ---
	{"dex": 4, "id": "charmander", "name": "Charmander", "types": ["Fire"], "role": "fighter", "hp": 105, "atk": 18, "def": 5, "spd": 50, "range": 28, "vision": 5, "upkeep": 1.0, "cost": {"wood": 25, "stone": 10, "gold": 18, "food": 20}, "evolves_to": "charmeleon", "evo_gold": 45, "ability": "Ember: Damage tinggi ke tipe Grass/Bug"},
	{"dex": 5, "id": "charmeleon", "name": "Charmeleon", "types": ["Fire"], "role": "fighter", "hp": 155, "atk": 26, "def": 8, "spd": 52, "range": 30, "vision": 5, "upkeep": 1.4, "cost": {"wood": 40, "stone": 20, "gold": 38, "food": 30}, "evolves_to": "charizard", "evo_gold": 80, "ability": "Flame Burst: Serangan cepat bertubi"},
	{"dex": 6, "id": "charizard", "name": "Charizard", "types": ["Fire", "Flying"], "role": "fighter", "hp": 250, "atk": 38, "def": 12, "spd": 58, "range": 42, "vision": 9, "upkeep": 2.2, "cost": {"wood": 60, "stone": 35, "gold": 80, "food": 50}, "evolves_to": "", "evo_gold": 0, "ability": "Sky Inferno: Terbang + bonus jarak pandang jauh"},
	# --- 7..9: Squirtle line ---
	{"dex": 7, "id": "squirtle", "name": "Squirtle", "types": ["Water"], "role": "tank", "hp": 140, "atk": 13, "def": 9, "spd": 42, "range": 24, "vision": 5, "upkeep": 1.0, "cost": {"wood": 20, "stone": 20, "gold": 15, "food": 20}, "evolves_to": "wartortle", "evo_gold": 45, "ability": "Shell Guard: Mengurangi damage masuk"},
	{"dex": 8, "id": "wartortle", "name": "Wartortle", "types": ["Water"], "role": "tank", "hp": 205, "atk": 19, "def": 13, "spd": 44, "range": 26, "vision": 5, "upkeep": 1.4, "cost": {"wood": 35, "stone": 35, "gold": 35, "food": 30}, "evolves_to": "blastoise", "evo_gold": 75, "ability": "Aqua Shield: Pelindung garis depan"},
	{"dex": 9, "id": "blastoise", "name": "Blastoise", "types": ["Water"], "role": "tank", "hp": 325, "atk": 29, "def": 18, "spd": 38, "range": 38, "vision": 6, "upkeep": 2.2, "cost": {"wood": 55, "stone": 65, "gold": 70, "food": 45}, "evolves_to": "", "evo_gold": 0, "ability": "Hydro Cannon: Meriam jarak jauh berarmor tebal"},
	# --- 10..12: Caterpie line ---
	{"dex": 10, "id": "caterpie", "name": "Caterpie", "types": ["Bug"], "role": "worker", "hp": 85, "atk": 7, "def": 4, "spd": 50, "range": 18, "vision": 4, "upkeep": 0.6, "cost": {"wood": 15, "stone": 5, "gold": 5, "food": 15}, "evolves_to": "metapod", "evo_gold": 30, "ability": "Silk Gather: Pekerja cepat & hemat Food"},
	{"dex": 11, "id": "metapod", "name": "Metapod", "types": ["Bug"], "role": "tank", "hp": 190, "atk": 8, "def": 18, "spd": 26, "range": 18, "vision": 4, "upkeep": 0.7, "cost": {"wood": 20, "stone": 25, "gold": 15, "food": 15}, "evolves_to": "butterfree", "evo_gold": 45, "ability": "Harden Wall: Pertahanan ekstra murah"},
	{"dex": 12, "id": "butterfree", "name": "Butterfree", "types": ["Bug", "Flying"], "role": "scout", "hp": 125, "atk": 17, "def": 7, "spd": 64, "range": 34, "vision": 9, "upkeep": 1.1, "cost": {"wood": 30, "stone": 10, "gold": 30, "food": 25}, "evolves_to": "", "evo_gold": 0, "ability": "Air Recon: Unit Flying membuka Fog of War luas"},
	# --- 13..15: Pidgey line ---
	{"dex": 16, "id": "pidgey", "name": "Pidgey", "types": ["Normal", "Flying"], "role": "scout", "hp": 85, "atk": 11, "def": 5, "spd": 68, "range": 24, "vision": 8, "upkeep": 0.7, "cost": {"wood": 20, "stone": 5, "gold": 15, "food": 15}, "evolves_to": "pidgeotto", "evo_gold": 38, "ability": "Eagle Eye: Scout Flying pembuka peta"},
	{"dex": 17, "id": "pidgeotto", "name": "Pidgeotto", "types": ["Normal", "Flying"], "role": "scout", "hp": 140, "atk": 19, "def": 8, "spd": 72, "range": 28, "vision": 10, "upkeep": 1.1, "cost": {"wood": 35, "stone": 15, "gold": 35, "food": 25}, "evolves_to": "pidgeot", "evo_gold": 70, "ability": "Gust Wing: Pengintai udara super gesit"},
	{"dex": 18, "id": "pidgeot", "name": "Pidgeot", "types": ["Normal", "Flying"], "role": "scout", "hp": 210, "atk": 28, "def": 11, "spd": 78, "range": 32, "vision": 12, "upkeep": 1.6, "cost": {"wood": 50, "stone": 20, "gold": 65, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Sky Sovereign: Jarak pandang terluas di game"},
	# --- 16..18: Pichu/Pikachu/Raichu ---
	{"dex": 172, "id": "pichu", "name": "Pichu", "types": ["Electric"], "role": "worker", "hp": 80, "atk": 9, "def": 4, "spd": 54, "range": 22, "vision": 5, "upkeep": 0.6, "cost": {"wood": 15, "stone": 5, "gold": 10, "food": 15}, "evolves_to": "pikachu", "evo_gold": 35, "ability": "Spark Worker: Pekerja lincah bertenaga listrik"},
	{"dex": 25, "id": "pikachu", "name": "Pikachu", "types": ["Electric"], "role": "fighter", "hp": 115, "atk": 22, "def": 6, "spd": 62, "range": 34, "vision": 6, "upkeep": 1.1, "cost": {"wood": 25, "stone": 10, "gold": 30, "food": 22}, "evolves_to": "raichu", "evo_gold": 60, "ability": "Thunderbolt: Efektif melawan unit Flying"},
	{"dex": 26, "id": "raichu", "name": "Raichu", "types": ["Electric"], "role": "fighter", "hp": 185, "atk": 33, "def": 9, "spd": 64, "range": 38, "vision": 7, "upkeep": 1.6, "cost": {"wood": 40, "stone": 20, "gold": 60, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Volt Strike: Burst listrik berkecepatan tinggi"},
	# --- 19..20: Sandshrew line ---
	{"dex": 27, "id": "sandshrew", "name": "Sandshrew", "types": ["Ground"], "role": "worker", "hp": 110, "atk": 11, "def": 9, "spd": 48, "range": 18, "vision": 4, "upkeep": 0.8, "cost": {"wood": 18, "stone": 12, "gold": 10, "food": 18}, "evolves_to": "sandslash", "evo_gold": 45, "ability": "Quarry Claw: Pekerja tahan pukul, mahir tambang"},
	{"dex": 28, "id": "sandslash", "name": "Sandslash", "types": ["Ground"], "role": "fighter", "hp": 185, "atk": 27, "def": 14, "spd": 52, "range": 22, "vision": 5, "upkeep": 1.3, "cost": {"wood": 35, "stone": 30, "gold": 40, "food": 30}, "evolves_to": "", "evo_gold": 0, "ability": "Slash Spin: Petarung melee berarmor tebal"},
	# --- 21..22: Clefairy line ---
	{"dex": 35, "id": "clefairy", "name": "Clefairy", "types": ["Fairy"], "role": "healer", "hp": 125, "atk": 10, "def": 7, "spd": 45, "range": 36, "vision": 5, "upkeep": 1.0, "cost": {"wood": 25, "stone": 15, "gold": 30, "food": 25}, "evolves_to": "clefable", "evo_gold": 55, "ability": "Moonlight Heal: Menyembuhkan sekutu terdekat"},
	{"dex": 36, "id": "clefable", "name": "Clefable", "types": ["Fairy"], "role": "healer", "hp": 195, "atk": 15, "def": 11, "spd": 47, "range": 42, "vision": 6, "upkeep": 1.5, "cost": {"wood": 40, "stone": 25, "gold": 55, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Wish Aura: Pemulihan HP besar untuk pasukan & King"},
	# --- 23..24: Zubat line ---
	{"dex": 41, "id": "zubat", "name": "Zubat", "types": ["Poison", "Flying"], "role": "scout", "hp": 80, "atk": 13, "def": 5, "spd": 66, "range": 24, "vision": 8, "upkeep": 0.7, "cost": {"wood": 15, "stone": 10, "gold": 15, "food": 15}, "evolves_to": "golbat", "evo_gold": 40, "ability": "Sonar Flight: Pengintai malam cepat"},
	{"dex": 42, "id": "golbat", "name": "Golbat", "types": ["Poison", "Flying"], "role": "scout", "hp": 155, "atk": 23, "def": 9, "spd": 70, "range": 26, "vision": 10, "upkeep": 1.3, "cost": {"wood": 30, "stone": 20, "gold": 40, "food": 28}, "evolves_to": "", "evo_gold": 0, "ability": "Leech Fang: Scout agresif pengisap HP"},
	# --- 25..26: Diglett line ---
	{"dex": 50, "id": "diglett", "name": "Diglett", "types": ["Ground"], "role": "worker", "hp": 75, "atk": 10, "def": 4, "spd": 58, "range": 18, "vision": 5, "upkeep": 0.6, "cost": {"wood": 15, "stone": 10, "gold": 12, "food": 15}, "evolves_to": "dugtrio", "evo_gold": 45, "ability": "Tunnel Miner: Pekerja tambang super cepat"},
	{"dex": 51, "id": "dugtrio", "name": "Dugtrio", "types": ["Ground"], "role": "stealth", "hp": 135, "atk": 28, "def": 8, "spd": 68, "range": 22, "vision": 6, "upkeep": 1.3, "cost": {"wood": 30, "stone": 25, "gold": 45, "food": 25}, "evolves_to": "", "evo_gold": 0, "ability": "Ambush Dig: Unit stealth penyergap berkecepatan tinggi"},
	# --- 27..28: Growlithe line ---
	{"dex": 58, "id": "growlithe", "name": "Growlithe", "types": ["Fire"], "role": "fighter", "hp": 120, "atk": 19, "def": 6, "spd": 56, "range": 26, "vision": 6, "upkeep": 1.1, "cost": {"wood": 25, "stone": 15, "gold": 25, "food": 25}, "evolves_to": "arcanine", "evo_gold": 65, "ability": "Flame Fang: Penyerbu cepat"},
	{"dex": 59, "id": "arcanine", "name": "Arcanine", "types": ["Fire"], "role": "fighter", "hp": 235, "atk": 35, "def": 12, "spd": 64, "range": 28, "vision": 7, "upkeep": 1.9, "cost": {"wood": 50, "stone": 30, "gold": 65, "food": 40}, "evolves_to": "", "evo_gold": 0, "ability": "Extreme Speed: Kavaleri api penembus formasi"},
	# --- 29..31: Abra line ---
	{"dex": 63, "id": "abra", "name": "Abra", "types": ["Psychic"], "role": "stealth", "hp": 80, "atk": 18, "def": 4, "spd": 60, "range": 38, "vision": 7, "upkeep": 0.9, "cost": {"wood": 20, "stone": 15, "gold": 30, "food": 18}, "evolves_to": "kadabra", "evo_gold": 45, "ability": "Shadow Blink: Stealth jarak jauh"},
	{"dex": 64, "id": "kadabra", "name": "Kadabra", "types": ["Psychic"], "role": "fighter", "hp": 125, "atk": 29, "def": 6, "spd": 56, "range": 44, "vision": 7, "upkeep": 1.3, "cost": {"wood": 30, "stone": 25, "gold": 50, "food": 25}, "evolves_to": "alakazam", "evo_gold": 75, "ability": "Psybeam: Penembak psikis jarak jauh"},
	{"dex": 65, "id": "alakazam", "name": "Alakazam", "types": ["Psychic"], "role": "fighter", "hp": 170, "atk": 42, "def": 8, "spd": 60, "range": 48, "vision": 8, "upkeep": 1.8, "cost": {"wood": 45, "stone": 35, "gold": 80, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Psychic Nova: DPS tertinggi jarak jauh"},
	# --- 32..34: Machop line ---
	{"dex": 66, "id": "machop", "name": "Machop", "types": ["Fighting"], "role": "worker", "hp": 125, "atk": 14, "def": 7, "spd": 48, "range": 20, "vision": 5, "upkeep": 1.0, "cost": {"wood": 22, "stone": 15, "gold": 12, "food": 20}, "evolves_to": "machoke", "evo_gold": 45, "ability": "Heavy Lifter: Pekerja kuat bisa bantu bertarung"},
	{"dex": 67, "id": "machoke", "name": "Machoke", "types": ["Fighting"], "role": "tank", "hp": 220, "atk": 25, "def": 12, "spd": 45, "range": 22, "vision": 5, "upkeep": 1.5, "cost": {"wood": 40, "stone": 35, "gold": 40, "food": 35}, "evolves_to": "machamp", "evo_gold": 75, "ability": "Bulk Up: Bruiser tangguh"},
	{"dex": 68, "id": "machamp", "name": "Machamp", "types": ["Fighting"], "role": "tank", "hp": 310, "atk": 36, "def": 15, "spd": 46, "range": 24, "vision": 6, "upkeep": 2.1, "cost": {"wood": 60, "stone": 50, "gold": 70, "food": 45}, "evolves_to": "", "evo_gold": 0, "ability": "Dynamic Punch: Tank penghancur bangunan"},
	# --- 35..37: Geodude line ---
	{"dex": 74, "id": "geodude", "name": "Geodude", "types": ["Rock", "Ground"], "role": "worker", "hp": 120, "atk": 12, "def": 11, "spd": 42, "range": 18, "vision": 4, "upkeep": 0.8, "cost": {"wood": 15, "stone": 20, "gold": 10, "food": 16}, "evolves_to": "graveler", "evo_gold": 45, "ability": "Rock Breaker: Pekerja tambang batu & emas"},
	{"dex": 75, "id": "graveler", "name": "Graveler", "types": ["Rock", "Ground"], "role": "tank", "hp": 230, "atk": 21, "def": 17, "spd": 38, "range": 20, "vision": 5, "upkeep": 1.4, "cost": {"wood": 30, "stone": 45, "gold": 35, "food": 28}, "evolves_to": "golem", "evo_gold": 75, "ability": "Stone Armor: Tahan serangan fisik"},
	{"dex": 76, "id": "golem", "name": "Golem", "types": ["Rock", "Ground"], "role": "tank", "hp": 340, "atk": 30, "def": 22, "spd": 34, "range": 22, "vision": 5, "upkeep": 2.0, "cost": {"wood": 45, "stone": 75, "gold": 65, "food": 40}, "evolves_to": "", "evo_gold": 0, "ability": "Boulder Guard: Benteng berjalan berarmor maksimal"},
	# --- 38..40: Gastly line ---
	{"dex": 92, "id": "gastly", "name": "Gastly", "types": ["Ghost", "Poison"], "role": "stealth", "hp": 90, "atk": 20, "def": 4, "spd": 60, "range": 34, "vision": 7, "upkeep": 0.9, "cost": {"wood": 20, "stone": 10, "gold": 25, "food": 18}, "evolves_to": "haunter", "evo_gold": 45, "ability": "Phantom Cloak: Tak terlihat musuh sebelum menyerang"},
	{"dex": 93, "id": "haunter", "name": "Haunter", "types": ["Ghost", "Poison"], "role": "stealth", "hp": 130, "atk": 30, "def": 6, "spd": 64, "range": 38, "vision": 7, "upkeep": 1.3, "cost": {"wood": 30, "stone": 20, "gold": 48, "food": 25}, "evolves_to": "gengar", "evo_gold": 75, "ability": "Shadow Sneak: Crit tinggi dari mode stealth"},
	{"dex": 94, "id": "gengar", "name": "Gengar", "types": ["Ghost", "Poison"], "role": "stealth", "hp": 185, "atk": 41, "def": 9, "spd": 66, "range": 40, "vision": 8, "upkeep": 1.8, "cost": {"wood": 45, "stone": 30, "gold": 75, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Nightmare: Pembunuh bayangan elit"},
	# --- 41..44: Spesial Kanto/Johto ---
	{"dex": 113, "id": "chansey", "name": "Chansey", "types": ["Normal"], "role": "healer", "hp": 280, "atk": 9, "def": 10, "spd": 42, "range": 40, "vision": 6, "upkeep": 1.6, "cost": {"wood": 40, "stone": 25, "gold": 60, "food": 45}, "evolves_to": "", "evo_gold": 0, "ability": "Soft-Boiled: Healer ber-HP tebal"},
	{"dex": 123, "id": "scyther", "name": "Scyther", "types": ["Bug", "Flying"], "role": "stealth", "hp": 165, "atk": 32, "def": 9, "spd": 70, "range": 24, "vision": 9, "upkeep": 1.5, "cost": {"wood": 45, "stone": 20, "gold": 55, "food": 30}, "evolves_to": "scizor", "evo_gold": 70, "ability": "Mantis Ambush: Stealth + Flying vision"},
	{"dex": 133, "id": "eevee", "name": "Eevee", "types": ["Normal"], "role": "scout", "hp": 100, "atk": 14, "def": 6, "spd": 62, "range": 22, "vision": 7, "upkeep": 0.8, "cost": {"wood": 20, "stone": 10, "gold": 20, "food": 18}, "evolves_to": "", "evo_gold": 0, "ability": "Adaptable: Scout lincah serbaguna"},
	{"dex": 212, "id": "scizor", "name": "Scizor", "types": ["Bug", "Steel"], "role": "fighter", "hp": 225, "atk": 37, "def": 16, "spd": 62, "range": 24, "vision": 7, "upkeep": 1.8, "cost": {"wood": 50, "stone": 45, "gold": 75, "food": 35}, "evolves_to": "", "evo_gold": 0, "ability": "Bullet Punch: Duellist baja cepat"},
	# --- 45..47: Dratini Dragon line ---
	{"dex": 147, "id": "dratini", "name": "Dratini", "types": ["Dragon"], "role": "scout", "hp": 110, "atk": 16, "def": 6, "spd": 60, "range": 30, "vision": 8, "upkeep": 1.0, "cost": {"wood": 25, "stone": 15, "gold": 32, "food": 22}, "evolves_to": "dragonair", "evo_gold": 55, "ability": "Dragon Sight: Tipe Dragon memberi bonus jarak pandang"},
	{"dex": 148, "id": "dragonair", "name": "Dragonair", "types": ["Dragon"], "role": "healer", "hp": 185, "atk": 24, "def": 10, "spd": 58, "range": 38, "vision": 9, "upkeep": 1.5, "cost": {"wood": 40, "stone": 25, "gold": 58, "food": 35}, "evolves_to": "dragonite", "evo_gold": 85, "ability": "Mystic Mist: Support Dragon penyembuh & pengintai"},
	{"dex": 149, "id": "dragonite", "name": "Dragonite", "types": ["Dragon", "Flying"], "role": "tank", "hp": 350, "atk": 40, "def": 17, "spd": 58, "range": 32, "vision": 11, "upkeep": 2.4, "cost": {"wood": 70, "stone": 55, "gold": 95, "food": 55}, "evolves_to": "", "evo_gold": 0, "ability": "Draco Skyguard: Boss unit Flying+Dragon dengan vision super luas"},
	# --- 48..50: Johto end (Sneasel, Swinub -> Piloswine) ---
	{"dex": 215, "id": "sneasel", "name": "Sneasel", "types": ["Dark", "Ice"], "role": "stealth", "hp": 145, "atk": 31, "def": 7, "spd": 72, "range": 22, "vision": 7, "upkeep": 1.3, "cost": {"wood": 35, "stone": 20, "gold": 50, "food": 28}, "evolves_to": "", "evo_gold": 0, "ability": "Ice Ambush: Penyerbu malam anti-Flying/Dragon"},
	{"dex": 220, "id": "swinub", "name": "Swinub", "types": ["Ice", "Ground"], "role": "worker", "hp": 115, "atk": 11, "def": 8, "spd": 46, "range": 18, "vision": 4, "upkeep": 0.8, "cost": {"wood": 18, "stone": 12, "gold": 12, "food": 18}, "evolves_to": "piloswine", "evo_gold": 50, "ability": "Forager: Pekerja tangguh pencari Berry & Batu"},
	{"dex": 221, "id": "piloswine", "name": "Piloswine", "types": ["Ice", "Ground"], "role": "tank", "hp": 295, "atk": 31, "def": 16, "spd": 40, "range": 22, "vision": 5, "upkeep": 1.9, "cost": {"wood": 50, "stone": 55, "gold": 60, "food": 40}, "evolves_to": "", "evo_gold": 0, "ability": "Mammoth Charge: Tank es & tanah tahan gempuran"},
]

var _by_id: Dictionary = {}
var _by_dex: Dictionary = {}
var _anim_meta: Dictionary = {}
var _portrait_cache: Dictionary = {}
var _spriteframes_cache: Dictionary = {}


func _ready() -> void:
	for s in SPECIES_LIST:
		var d: Dictionary = s.duplicate(true)
		d["dex_str"] = "%04d" % int(d["dex"])
		_by_id[d["id"]] = d
		_by_dex[int(d["dex"])] = d
	_load_anim_meta()


func _load_anim_meta() -> void:
	var meta_path := "res://assets/pokemon/anim_meta.json"
	if FileAccess.file_exists(meta_path):
		var f := FileAccess.open(meta_path, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_anim_meta = parsed


func get_all_species() -> Array:
	var out: Array = []
	for s in SPECIES_LIST:
		out.append(_by_id[s["id"]])
	out.sort_custom(func(a, b): return int(a["dex"]) < int(b["dex"]))
	return out


func get_species(species_id: String) -> Dictionary:
	return _by_id.get(species_id, {})


func get_species_by_role(role: String) -> Array:
	var out: Array = []
	for s in get_all_species():
		if s["role"] == role:
			out.append(s)
	return out


func has_vision_bonus(species: Dictionary) -> bool:
	var types: Array = species.get("types", [])
	return ("Flying" in types) or ("Dragon" in types)


func get_effective_vision_tiles(species: Dictionary) -> float:
	var v := float(species.get("vision", 5))
	if has_vision_bonus(species):
		v += 2.5
	return v


func get_portrait(species_id: String) -> Texture2D:
	if _portrait_cache.has(species_id):
		return _portrait_cache[species_id]
	var sp := get_species(species_id)
	var dex_str: String = sp.get("dex_str", "0001")
	var path := "res://assets/pokemon/%s/Normal.png" % dex_str
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	if tex == null:
		tex = _build_procedural_icon(sp)
	_portrait_cache[species_id] = tex
	return tex


func get_walk_spriteframes(species_id: String) -> SpriteFrames:
	if _spriteframes_cache.has(species_id):
		return _spriteframes_cache[species_id]

	var sp := get_species(species_id)
	var dex_str: String = sp.get("dex_str", "0001")
	var walk_path := "res://assets/pokemon/%s/Walk-Anim.png" % dex_str
	var sf := SpriteFrames.new()
	sf.remove_animation("default")

	var tex: Texture2D = null
	if ResourceLoader.exists(walk_path):
		tex = load(walk_path)

	if tex == null:
		var fb := _build_procedural_icon(sp)
		for dir_name in ["down", "down_right", "right", "up_right", "up", "up_left", "left", "down_left"]:
			sf.add_animation(dir_name)
			sf.set_animation_loop(dir_name, true)
			sf.set_animation_speed(dir_name, 6.0)
			sf.add_frame(dir_name, fb)
		_spriteframes_cache[species_id] = sf
		return sf

	var meta: Dictionary = _anim_meta.get(dex_str, {"fw": 32, "fh": 32, "frames": 4})
	var fw: int = int(meta.get("fw", 32))
	var fh: int = int(meta.get("fh", 32))
	var tw := tex.get_width()
	var th := tex.get_height()
	var cols := maxi(1, tw / maxi(1, fw))
	var rows := maxi(1, th / maxi(1, fh))

	var dir_names := ["down", "down_right", "right", "up_right", "up", "up_left", "left", "down_left"]
	for r in 8:
		var anim_name: String = dir_names[r]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, true)
		sf.set_animation_speed(anim_name, 8.0)
		var row_idx := mini(r, rows - 1)
		for c in cols:
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(c * fw, row_idx * fh, fw, fh)
			sf.add_frame(anim_name, atlas)

	_spriteframes_cache[species_id] = sf
	return sf


func _build_procedural_icon(sp: Dictionary) -> ImageTexture:
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var role: String = sp.get("role", "fighter")
	var col: Color = GameConfig.ROLE_COLORS.get(role, Color("#ef476f"))
	for y in range(4, 16):
		for x in range(4, 16):
			var dx := x - 10
			var dy := y - 10
			var d := dx * dx + dy * dy
			if d <= 36:
				if d >= 25:
					img.set_pixel(x, y, Color("#1b1b2f"))
				else:
					img.set_pixel(x, y, col)
	img.set_pixel(8, 9, Color.WHITE)
	img.set_pixel(12, 9, Color.WHITE)
	return ImageTexture.create_from_image(img)
