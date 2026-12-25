class_name Thorns
extends CombatantComponent
## Sends part of each close-range hit back to the attacker.

var data: ThornsData
var _active := true


func _ready() -> void:
	var unit := get_combatant()
	if unit != null:
		unit.damaged.connect(_on_damaged)


func stop() -> void:  # override
	_active = false


func _on_damaged(info: DamageInfo) -> void:
	var unit := get_combatant()
	var attacker := info.source as Combatant
	if not _active or unit == null or unit.combat == null or attacker == null or attacker == unit \
			or not is_instance_valid(attacker) or not attacker.is_alive() \
			or attacker.get_team() == unit.get_team() or attacker.lane != unit.lane:
		return
	var distance := absf(unit.combat.lane_x(attacker) - unit.combat.lane_x(unit))
	if distance > unit.combat.cells_to_pixels(data.reach_cells) or info.amount <= 0.0:
		return
	var payload := AttackPayload.new()
	payload.damage = info.amount * data.reflect_ratio
	payload.damage_type = data.damage_type
	payload._source = weakref(unit)
	unit.combat.deal_damage(attacker, payload)
