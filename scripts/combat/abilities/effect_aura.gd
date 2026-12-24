class_name EffectAura
extends PulseComponent
## Refreshes a status effect on the combatants around its owner.

var data: EffectAuraData


func configure(_stats: CombatantData) -> void:  # override
	setup_pulse(data.first_delay, data.interval)


func _pulse(unit: Combatant) -> void:
	var team := unit.get_team()
	if not data.affects_allies:
		team = Combatant.Team.ENEMIES if team == Combatant.Team.DEFENDERS else Combatant.Team.DEFENDERS
	for target in unit.combat.find_in_area(team, unit.lane, data.lane_radius,
			unit.combat.lane_x(unit), unit.combat.cells_to_pixels(data.cell_radius)):
		if target == unit and not data.include_self:
			continue
		unit.combat.apply_effect(target, data.effect, unit)
