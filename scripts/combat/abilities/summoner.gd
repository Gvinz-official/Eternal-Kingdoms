class_name Summoner
extends PulseComponent
## Calls temporary defenders next to its owner; dismisses them on death.

signal summoned(summon: Defender)

var data: SummonData
var _summons: Array[Defender] = []


func configure(_stats: CombatantData) -> void:  # override
	setup_pulse(data.first_delay, data.interval)


func get_summons() -> Array[Defender]:
	var alive: Array[Defender] = []
	for summon in _summons:
		if is_instance_valid(summon) and summon.is_alive():
			alive.append(summon)
	_summons = alive
	return alive.duplicate()


## The summoner died: its spirits leave with it.
func stop() -> void:  # override
	super()
	for summon in get_summons():
		summon.kill()
	_summons.clear()


func _pulse(unit: Combatant) -> void:
	var defender := unit as Defender
	if defender == null or get_summons().size() >= data.max_active:
		return
	for step in range(1, data.search_cells + 1):
		var cell := defender.cell + Vector2i(step, 0)
		var summon := unit.combat.summon_defender(data.unit, cell)
		if summon == null:
			continue
		if data.lifetime > 0.0:
			summon.add_child(Lifetime.create(data.lifetime))
		_summons.append(summon)
		unit.combat.spawn_effect(VisualEffect.Kind.SUMMON, summon.global_position,
			data.unit.placeholder_accent)
		unit.visual.play_attack()
		summoned.emit(summon)
		return
