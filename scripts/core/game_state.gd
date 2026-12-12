extends Node
## GameState: Menyimpan pilihan karakter Raja/Ratu, Deck 10 Kartu (1 Worker/Scout + 9 Fighter/Tank/Healer/Stealth),
## serta statistik hasil pertandingan dan pengaturan.

const SAVE_PATH := "user://pokemon_rts_save.json"

var ruler_gender := "king" # "king" atau "queen"
var ruler_hair := "classic"
var ruler_name := "Arthur"
var difficulty := "normal" # "easy", "normal", "hard"
var map_size := "large" # Map size preset ID from GameConfig.MAP_SIZES.

# Slot 0 wajib Worker/Scout utama; Slot 1..9 adalah Fighter/Tank/Healer/Stealth
var deck_worker_id := "caterpie"
var deck_combat_ids: Array[String] = [
	"bulbasaur",
	"charmander",
	"squirtle",
	"pikachu",
	"pidgey",
	"clefairy",
	"machop",
	"gastly",
	"dratini",
]

var last_match_stats := {
	"won": false,
	"duration_sec": 0.0,
	"waves_survived": 0,
	"enemies_defeated": 0,
	"reason": "",
}


func _ready() -> void:
	load_profile()


func get_full_deck() -> Array[String]:
	var full: Array[String] = [deck_worker_id]
	for id in deck_combat_ids:
		full.append(id)
	return full


func is_deck_valid() -> bool:
	var w: Dictionary = PokemonDB.get_species(deck_worker_id)
	if w.is_empty():
		return false
	var role: String = w.get("role", "")
	if role != "worker" and role != "scout":
		return false
	if deck_combat_ids.size() != 9:
		return false
	for cid in deck_combat_ids:
		if PokemonDB.get_species(cid).is_empty():
			return false
	return true


func apply_preset(preset_name: String) -> void:
	match preset_name:
		"balanced":
			deck_worker_id = "caterpie"
			deck_combat_ids = ["bulbasaur", "charmander", "squirtle", "pikachu", "pidgey", "clefairy", "machoke", "gastly", "dratini"]
		"sky_rush":
			deck_worker_id = "pidgey"
			deck_combat_ids = ["butterfree", "pidgeotto", "zubat", "golbat", "charizard", "scyther", "dragonair", "pikachu", "clefairy"]
		"iron_wall":
			deck_worker_id = "geodude"
			deck_combat_ids = ["venusaur", "blastoise", "graveler", "golem", "machamp", "piloswine", "chansey", "clefairy", "arcanine"]
		"shadow_ops":
			deck_worker_id = "diglett"
			deck_combat_ids = ["dugtrio", "abra", "gastly", "haunter", "gengar", "scyther", "sneasel", "scizor", "chansey"]
	save_profile()


func save_profile() -> void:
	var data := {
		"ruler_gender": ruler_gender,
		"ruler_hair": ruler_hair,
		"ruler_name": ruler_name,
		"difficulty": difficulty,
		"map_size": map_size,
		"deck_worker_id": deck_worker_id,
		"deck_combat_ids": deck_combat_ids,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	ruler_gender = str(parsed.get("ruler_gender", ruler_gender))
	ruler_hair = str(parsed.get("ruler_hair", ruler_hair))
	ruler_name = str(parsed.get("ruler_name", ruler_name))
	var saved_difficulty := str(parsed.get("difficulty", difficulty))
	if saved_difficulty in ["easy", "normal", "hard"]:
		difficulty = saved_difficulty
	var saved_map_size := str(parsed.get("map_size", map_size))
	if GameConfig.MAP_SIZES.has(saved_map_size):
		map_size = saved_map_size
	deck_worker_id = str(parsed.get("deck_worker_id", deck_worker_id))
	var arr = parsed.get("deck_combat_ids", [])
	if typeof(arr) == TYPE_ARRAY and arr.size() == 9:
		deck_combat_ids.clear()
		for item in arr:
			deck_combat_ids.append(str(item))
