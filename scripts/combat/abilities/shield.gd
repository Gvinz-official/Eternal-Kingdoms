class_name Shield
extends CombatantComponent
## Absorbs damage before health; the bearer's gear breaks with it.

signal broken

var data: ShieldData
var shield_health: float = 0.0


func configure(_stats: CombatantData) -> void:  # override
	shield_health = data.shield_health


func is_up() -> bool:
	return shield_health > 0.0


func absorb_damage(amount: float) -> float:  # override
	if shield_health <= 0.0:
		return amount
	var absorbed := minf(amount, shield_health)
	shield_health -= absorbed
	if shield_health <= 0.0:
		_break()
	return amount - absorbed


func _break() -> void:
	var unit := get_combatant()
	unit.visual.gear_broken = true
	if data.broken_effect != null:
		unit.status.apply(data.broken_effect, unit)
	if unit.combat != null:
		unit.combat.spawn_effect(VisualEffect.Kind.BURST, unit.global_position + Vector2(-20, -10),
			Color(0.75, 0.55, 0.3))
	broken.emit()
