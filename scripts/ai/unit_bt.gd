extends RefCounted
class_name UnitBTFactory
## UnitBTFactory: Membangun Behavior Tree berbasis Beehave (BeehaveTree, SelectorComposite,
## SequenceComposite, ConditionLeaf, ActionLeaf) untuk unit RTS Pokémon & Komandan AI.


static func create_tree_for_unit(unit: PokemonUnit) -> BeehaveTree:
	var tree := BeehaveTree.new()
	tree.actor = unit
	tree.tick_rate = 6 # ~10 tick/detik pada 60 FPS -> sangat ringan di HP Android

	var root := SelectorComposite.new()
	tree.add_child(root)

	# 1. Perintah manual tap-to-move dari pemain selalu diprioritaskan
	var seq_manual := SequenceComposite.new()
	seq_manual.add_child(CondHasManualMove.new())
	seq_manual.add_child(ActFollowManualMove.new())
	root.add_child(seq_manual)

	# 2. Peran Healer: sembuhkan sekutu atau King yang terluka
	if unit.role == "healer":
		var seq_heal := SequenceComposite.new()
		seq_heal.add_child(CondHasInjuredAlly.new())
		seq_heal.add_child(ActHealAlly.new())
		root.add_child(seq_heal)

	# 3. Peran Worker: kumpulkan Wood/Stone/Food otomatis atau perbaiki Base
	if unit.role == "worker":
		var seq_gather := SequenceComposite.new()
		seq_gather.add_child(CondFindResource.new())
		seq_gather.add_child(ActGatherResource.new())
		root.add_child(seq_gather)

	# 4. Pertempuran otomatis (Fighter/Tank/Stealth/Scout, atau bela diri)
	var seq_combat := SequenceComposite.new()
	seq_combat.add_child(CondFindEnemyTarget.new())
	seq_combat.add_child(ActEngageEnemy.new())
	root.add_child(seq_combat)

	# 5. Scout / Patroli jika tidak ada musuh di dekatnya
	var seq_patrol := SequenceComposite.new()
	seq_patrol.add_child(CondShouldPatrol.new())
	seq_patrol.add_child(ActPatrol.new())
	root.add_child(seq_patrol)

	return tree


# === CONDITIONS ===

class CondHasManualMove extends ConditionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u != null and u.has_manual_move:
			return SUCCESS
		return FAILURE


class CondHasInjuredAlly extends ConditionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null or u._world == null:
			return FAILURE
		var best: Node2D = null
		var best_ratio := 0.96
		var scan_r := 150.0
		for ally in u._world.get_units_for_team(u.team):
			if is_instance_valid(ally) and ally.hp > 0.0:
				var r: float = ally.hp / maxf(1.0, ally.max_hp)
				if r < best_ratio and u.global_position.distance_to(ally.global_position) <= scan_r:
					best_ratio = r
					best = ally
		if u.team == 0 and is_instance_valid(u._world.king):
			var k = u._world.king
			var kr: float = k.hp / maxf(1.0, k.max_hp)
			if kr < best_ratio and u.global_position.distance_to(k.global_position) <= scan_r:
				best = k
		if best != null:
			bb.set_value("heal_target", best)
			return SUCCESS
		return FAILURE


class CondFindResource extends ConditionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null or u._world == null or u._world.pmap == null:
			return FAILURE
		if u.team == 1:
			return FAILURE
		var rn: Dictionary = u._world.pmap.find_nearest_resource(u.global_position, u.assigned_res_type)
		if rn.is_empty():
			return FAILURE
		bb.set_value("res_node", rn)
		return SUCCESS


class CondFindEnemyTarget extends ConditionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null or u._world == null:
			return FAILURE
		if is_instance_valid(u.manual_target_enemy) and u.manual_target_enemy.hp > 0.0:
			bb.set_value("enemy_target", u.manual_target_enemy)
			return SUCCESS

		var enemy_team := 1 - u.team
		var aggro_range := u.vision_tiles * float(GameConfig.TILE_SIZE) * 1.35
		if u.team == 1:
			aggro_range = maxf(aggro_range, 190.0)

		var best: Node2D = null
		var best_d := aggro_range * aggro_range

		for eu in u._world.get_units_for_team(enemy_team):
			if not is_instance_valid(eu) or eu.hp <= 0.0:
				continue
			if eu is PokemonUnit and eu.cloaked:
				continue
			var d := u.global_position.distance_squared_to(eu.global_position)
			if d < best_d:
				best_d = d
				best = eu

		if best == null and u.team == 1 and is_instance_valid(u._world.king) and u._world.king.hp > 0.0:
			var kd := u.global_position.distance_squared_to(u._world.king.global_position)
			if kd < best_d:
				best_d = kd
				best = u._world.king

		if best == null:
			for eb in u._world.get_buildings_for_team(enemy_team):
				if not is_instance_valid(eb) or eb.hp <= 0.0:
					continue
				var bd := u.global_position.distance_squared_to(eb.global_position)
				if bd < best_d or (u.team == 1 and u.role != "scout" and bd < 420.0 * 420.0):
					best_d = bd
					best = eb

		if best != null:
			bb.set_value("enemy_target", best)
			return SUCCESS
		return FAILURE


class CondShouldPatrol extends ConditionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null:
			return FAILURE
		if u.role == "scout" or u.team == 1:
			return SUCCESS
		return FAILURE


# === ACTIONS ===

class ActFollowManualMove extends ActionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null or not u.has_manual_move:
			return SUCCESS
		if u.global_position.distance_to(u.manual_target_pos) <= 10.0:
			u.has_manual_move = false
			return SUCCESS
		if not u.is_moving():
			u._navigate_to(u.manual_target_pos)
		return RUNNING


class ActHealAlly extends ActionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		var ally: Node2D = bb.get_value("heal_target", null)
		if u == null or not is_instance_valid(ally) or ally.hp <= 0.0 or ally.hp >= ally.max_hp:
			return FAILURE
		var d := u.global_position.distance_to(ally.global_position)
		if d <= u.atk_range + 10.0:
			u.stop_moving()
			u.perform_heal(ally)
			return RUNNING
		if not u.is_moving():
			u._navigate_to(ally.global_position)
		return RUNNING


class ActGatherResource extends ActionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		var rn: Dictionary = bb.get_value("res_node", {})
		if u == null or rn.is_empty() or int(rn.get("amount", 0)) <= 0:
			return FAILURE
		var pos: Vector2 = rn["pos"]
		var d := u.global_position.distance_to(pos)
		if d <= 20.0:
			u.stop_moving()
			u.perform_gather(rn)
			return RUNNING
		if not u.is_moving():
			u._navigate_to(pos)
		return RUNNING


class ActEngageEnemy extends ActionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		var target: Node2D = bb.get_value("enemy_target", null)
		if u == null or not is_instance_valid(target) or target.hp <= 0.0:
			return FAILURE
		if target is PokemonUnit and target.cloaked:
			return FAILURE
		var reach := u.atk_range + (18.0 if target is RTSBuilding else 4.0)
		var d := u.global_position.distance_to(target.global_position)
		if d <= reach:
			u.stop_moving()
			u.perform_attack(target)
			return RUNNING
		if not u.is_moving() or randf() < 0.15:
			u._navigate_to(target.global_position)
		return RUNNING


class ActPatrol extends ActionLeaf:
	func tick(actor: Node, bb: Blackboard) -> int:
		var u := actor as PokemonUnit
		if u == null or u._world == null:
			return FAILURE
		if not u.is_moving():
			var target := u.home_pos
			if u.team == 1:
				# Pasukan AI bergerak menuju desa pemain secara bertahap
				if is_instance_valid(u._world.king) and u._world.king.hp > 0.0:
					target = u._world.king.global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			else:
				# Scout pemain menyisir sekitar batas peta / tengah
				var wp := Vector2(randf_range(96, float(GameConfig.MAP_W * GameConfig.TILE_SIZE - 96)), randf_range(96, float(GameConfig.MAP_H * GameConfig.TILE_SIZE - 96)))
				if u._world.pmap.is_walkable_tile(int(wp.x / 16.0), int(wp.y / 16.0)):
					target = wp
			bb.set_value("patrol_target", target)
			u._navigate_to(target)
		return SUCCESS
