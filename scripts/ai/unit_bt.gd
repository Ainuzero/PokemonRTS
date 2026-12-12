extends Node
class_name UnitBTFactory
## UnitBTFactory: Pengendali perilaku otonom unit Pokémon (Worker mengumpulkan sumber daya /
## Scout patroli & mendeteksi musuh / Pasukan mengejar & menyerang target terdekat)
## secara mandiri tanpa bergantung pada addon beehave eksternal.


class UnitBrain extends Node:
	var unit: Node2D
	var _think_timer: float = 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(unit):
			return
		if "hp" in unit and float(unit.hp) <= 0.0:
			return
		_think_timer += delta
		if _think_timer < 0.25:
			return
		_think_timer = 0.0
		_tick_ai()

	func _tick_ai() -> void:
		if not ("world" in unit) or unit.world == null:
			return
		var w: Node = unit.world
		var role: String = str(unit.role) if "role" in unit else "fighter"

		# Jika sedang menjalankan perintah manual pemain, biarkan bergerak
		if "manual_order" in unit and bool(unit.manual_order):
			return

		if role == "worker":
			if unit.has_method("ai_worker_step"):
				unit.ai_worker_step()
			return

		# Cari musuh terdekat dalam jangkauan pandang
		var enemy_team: int = 1 if int(unit.team) == 0 else 0
		var vision_px: float = float(unit.vision_tiles * GameConfig.TILE_SIZE) if "vision_tiles" in unit else 96.0
		var best_target: Node2D = null
		var best_dist: float = vision_px

		if w.has_method("get_units_for_team"):
			for eu in w.get_units_for_team(enemy_team):
				if is_instance_valid(eu) and float(eu.hp) > 0.0:
					var d: float = unit.global_position.distance_to(eu.global_position)
					if d < best_dist:
						best_dist = d
						best_target = eu

		if best_target == null and w.has_method("get_buildings_for_team"):
			for eb in w.get_buildings_for_team(enemy_team):
				if is_instance_valid(eb) and float(eb.hp) > 0.0:
					var d: float = unit.global_position.distance_to(eb.global_position)
					if d < best_dist:
						best_dist = d
						best_target = eb

		if best_target != null and unit.has_method("order_attack"):
			unit.order_attack(best_target)
		elif role == "scout" and unit.has_method("ai_scout_step"):
			unit.ai_scout_step()


static func create_tree_for_unit(unit: Node2D) -> Node:
	var brain := UnitBrain.new()
	brain.name = "UnitBrain"
	brain.unit = unit
	unit.add_child(brain)
	return brain
