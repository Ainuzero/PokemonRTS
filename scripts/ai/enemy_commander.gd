extends Node
class_name EnemyCommander
## EnemyCommander: Komandan AI lawan yang menggunakan Beehave Behavior Tree
## untuk mengatur gelombang serangan (wave), peninjauan, dan peningkatan pasukan.

var _world: Node = null
var _bt: BeehaveTree
var _wave_timer: float = 0.0
var _wave_interval: float = 32.0
var wave_count: int = 0

const WAVE_POOLS := [
	["caterpie", "pidgey", "bulbasaur"],
	["charmander", "squirtle", "zubat", "pikachu"],
	["growlithe", "machoke", "ivysaur", "gastly", "clefairy"],
	["arcanine", "graveler", "kadabra", "haunter", "golbat"],
	["charizard", "blastoise", "venusaur", "dragonair", "gengar", "scizor"],
	["dragonite", "piloswine", "alakazam", "machamp", "golem"],
]


func setup(world_ref: Node) -> void:
	_world = world_ref
	match GameState.difficulty:
		"easy":
			_wave_interval = 42.0
		"hard":
			_wave_interval = 24.0
		_:
			_wave_interval = 32.0
	_wave_timer = 14.0

	_bt = BeehaveTree.new()
	_bt.actor = self
	_bt.tick_rate = 15
	var sel := SelectorComposite.new()
	var seq := SequenceComposite.new()
	seq.add_child(CondReadyForWave.new())
	seq.add_child(ActLaunchWave.new())
	sel.add_child(seq)
	_bt.add_child(sel)
	add_child(_bt)


func _process(delta: float) -> void:
	if _world == null or _world.match_ended:
		return
	_wave_timer -= delta


func launch_wave() -> void:
	if _world == null:
		return
	var enemy_base: Variant = _world.get_team_base(1)
	if enemy_base == null or not is_instance_valid(enemy_base) or float(enemy_base.hp) <= 0.0:
		return

	wave_count += 1
	_wave_timer = maxf(16.0, _wave_interval - float(wave_count) * 0.8)

	var tier: int = mini(WAVE_POOLS.size() - 1, (wave_count - 1) / 2)
	var pool: Array = WAVE_POOLS[tier]
	var count: int = mini(6, 2 + wave_count / 2)
	if GameState.difficulty == "easy":
		count = maxi(1, count - 1)
	elif GameState.difficulty == "hard":
		count += 1

	for i in range(count):
		var sp_id: String = str(pool[i % pool.size()])
		var off := Vector2(randf_range(-34.0, 34.0), randf_range(-34.0, 34.0))
		_world.spawn_pokemon_unit(sp_id, 1, enemy_base.global_position + off)

	_world.notify_wave(wave_count)


class CondReadyForWave extends ConditionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var cmd := actor as EnemyCommander
		if cmd != null and cmd._wave_timer <= 0.0 and cmd._world != null and not cmd._world.match_ended:
			if cmd._world.get_units_for_team(1).size() < 16:
				return SUCCESS
		return FAILURE


class ActLaunchWave extends ActionLeaf:
	func tick(actor: Node, _bb: Blackboard) -> int:
		var cmd := actor as EnemyCommander
		if cmd != null:
			cmd.launch_wave()
			return SUCCESS
		return FAILURE