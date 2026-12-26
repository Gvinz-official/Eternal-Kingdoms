class_name Lifesteal
extends CombatantComponent
## Runtime of LifestealData: listens to the battle's damage events and heals
## its owner when the owner was the source.

var data: LifestealData
var _combat: CombatManager


func configure(_stats: CombatantData) -> void:  # override
	var unit := get_combatant()
	if unit != null and unit.combat != null:
		_combat = unit.combat
		_combat.damage_dealt.connect(_on_damage_dealt)


func stop() -> void:  # override
	if _combat != null and _combat.damage_dealt.is_connected(_on_damage_dealt):
		_combat.damage_dealt.disconnect(_on_damage_dealt)


func _on_damage_dealt(_target: Combatant, info: DamageInfo) -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_alive() or info.source != unit or info.applied <= 0.0:
		return
	_combat.heal(unit, info.applied * data.ratio, unit)
