class_name HealAura
extends PulseComponent
## Heals the most wounded allies around its owner (Sun Priestess, Shaman).

signal healed(target: Combatant, amount: float)

var data: HealAuraData


func configure(_stats: CombatantData) -> void:  # override
	setup_pulse(data.first_delay, data.interval)


func _pulse(unit: Combatant) -> void:
	var wounded: Array[Combatant] = []
	for ally in unit.combat.find_in_area(unit.get_team(), unit.lane, data.lane_radius,
			unit.combat.lane_x(unit), unit.combat.cells_to_pixels(data.cell_radius)):
		if ally.health.current_health < ally.health.max_health:
			wounded.append(ally)
	wounded.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		return a.health.get_ratio() < b.health.get_ratio())
	for i in mini(data.max_targets, wounded.size()):
		var amount := unit.combat.heal(wounded[i], data.heal_amount, unit)
		if amount > 0.0:
			healed.emit(wounded[i], amount)
	if not wounded.is_empty():
		unit.visual.play_attack()
