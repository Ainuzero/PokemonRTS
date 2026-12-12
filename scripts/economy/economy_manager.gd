extends Node
class_name EconomyManager
## EconomyManager: Mengelola sumber daya (Kayu, Batu, Emas, Food), batas penyimpanan per level bangunan,
## bonus singgasana Aula (+15%), peluang Emas tambang batu, serta penalti desa hancur (180 detik).

signal resources_changed()
signal penalty_changed(active: bool, remaining_sec: float)
signal bonus_gold_found(amount: int)

var res := {
	"wood": 150.0,
	"stone": 100.0,
	"gold": 80.0,
	"food": 130.0,
}

var base_caps := {
	"wood": 300.0,
	"stone": 300.0,
	"gold": 250.0,
	"food": 300.0,
}

var king_on_throne := false
var recovery_timer := 0.0
var is_starving := false
var total_upkeep_per_sec := 0.0

var _passive_accum := 0.0
var _upkeep_accum := 0.0


func trigger_village_destroyed_penalty() -> void:
	recovery_timer = GameConfig.RECOVERY_DURATION_SEC
	_clamp_to_caps()
	penalty_changed.emit(true, recovery_timer)
	resources_changed.emit()


func get_storage_multiplier() -> float:
	return GameConfig.DESTROYED_STORAGE_MULT if recovery_timer > 0.0 else 1.0


func get_work_speed_multiplier() -> float:
	var mult := 1.0
	if king_on_throne:
		mult += GameConfig.THRONE_WORK_BONUS
	if recovery_timer > 0.0:
		mult *= GameConfig.DESTROYED_WORK_SPEED_MULT
	if is_starving:
		mult *= 0.80
	return mult


func get_cap(key: String) -> float:
	return floorf(float(base_caps.get(key, 300.0)) * get_storage_multiplier())


func recalculate_caps(buildings: Array) -> void:
	var caps := {"wood": 150.0, "stone": 150.0, "gold": 120.0, "food": 150.0}
	for b in buildings:
		if not is_instance_valid(b) or b.hp <= 0.0 or b.team != 0:
			continue
		var def: Dictionary = GameConfig.BUILDING_DEFS.get(b.building_type, {})
		var cb: Dictionary = def.get("cap_bonus", {})
		var lv := int(b.level)
		for k in caps.keys():
			caps[k] += float(cb.get(k, 0)) * (1.0 + 0.35 * float(lv - 1))
	base_caps = caps
	_clamp_to_caps()
	resources_changed.emit()


func can_afford(cost: Dictionary) -> bool:
	for k in cost.keys():
		if float(res.get(k, 0.0)) < float(cost[k]):
			return false
	return true


func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for k in cost.keys():
		res[k] = maxf(0.0, float(res[k]) - float(cost[k]))
	resources_changed.emit()
	return true


func add_resource(key: String, amount: float, allow_gold_chance: bool = false, mine_level: int = 1) -> void:
	if amount <= 0.0:
		return
	var cap := get_cap(key)
	res[key] = minf(cap, float(res.get(key, 0.0)) + amount)
	if allow_gold_chance and key == "stone":
		var chance := 0.18 + 0.04 * float(mine_level - 1)
		if randf() < chance:
			var g := maxf(1.0, roundf(amount * 0.45))
			res["gold"] = minf(get_cap("gold"), float(res["gold"]) + g)
			bonus_gold_found.emit(int(g))
			AudioManager.play_sfx("gold_bonus")
	resources_changed.emit()


func tick(delta: float, buildings: Array, units: Array) -> void:
	if recovery_timer > 0.0:
		recovery_timer = maxf(0.0, recovery_timer - delta)
		if recovery_timer <= 0.0:
			penalty_changed.emit(false, 0.0)

	_passive_accum += delta
	if _passive_accum >= 1.0:
		var dt := _passive_accum
		_passive_accum = 0.0
		var work_mult := get_work_speed_multiplier()
		for b in buildings:
			if not is_instance_valid(b) or b.hp <= 0.0 or b.team != 0:
				continue
			var def: Dictionary = GameConfig.BUILDING_DEFS.get(b.building_type, {})
			var inc: Dictionary = def.get("income", {})
			var lv_scale := 1.0 + 0.35 * float(b.level - 1)
			for k in inc.keys():
				var amt := float(inc[k]) * lv_scale * work_mult * dt
				if amt > 0.0:
					add_resource(k, amt, b.building_type == "mine", b.level)

	# Konsumsi food_upkeep tiap 2 detik agar ringan & mudah dibaca
	_upkeep_accum += delta
	if _upkeep_accum >= 2.0:
		var udt := _upkeep_accum
		_upkeep_accum = 0.0
		var upkeep := 0.0
		for u in units:
			if is_instance_valid(u) and u.hp > 0.0 and u.team == 0:
				upkeep += float(u.food_upkeep) * 0.18
		total_upkeep_per_sec = upkeep
		if upkeep > 0.0:
			res["food"] = maxf(0.0, float(res["food"]) - upkeep * udt)
			is_starving = float(res["food"]) <= 0.5
		else:
			is_starving = false
		resources_changed.emit()


func _clamp_to_caps() -> void:
	for k in res.keys():
		res[k] = minf(float(res[k]), get_cap(k))
