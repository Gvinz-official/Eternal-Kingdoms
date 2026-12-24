class_name Enrage
extends CombatantComponent
## Applies the rage effect once when health drops below the threshold.

signal enraged

var data: EnrageData
var is_enraged := false


func configure(_stats: CombatantData) -> void:  # override
	get_combatant().health.health_changed.connect(_on_health_changed)


func _on_health_changed(current: float, maximum: float) -> void:
	var unit := get_combatant()
	if is_enraged or maximum <= 0.0 or current <= 0.0 or current / maximum > data.health_threshold:
		return
	is_enraged = true
	unit.status.apply(data.effect, unit)
	if unit.combat != null:
		unit.combat.spawn_effect(VisualEffect.Kind.BURST, unit.global_position + Vector2(0, -20),
			data.effect.tint)
	enraged.emit()
