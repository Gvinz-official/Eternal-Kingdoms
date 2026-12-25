class_name StatusEffects
extends CombatantComponent
## Holds the active [StatusEffect]s of a combatant, ticks their durations,
## ends them when their source dies, combines their stat modifiers and
## deals their damage over time (once a second, through CombatManager).
## Every combatant gets one automatically.

signal effect_applied(effect_id: StringName)
signal effect_removed(effect_id: StringName)

var _effects: Dictionary = {}  # StringName -> StatusEffect
var _active := true


## Applies or refreshes an effect. Returns false if the owner cannot be affected.
func apply(effect_data: StatusEffectData, source: Node = null) -> bool:
	if not _active or effect_data == null:
		return false
	var fresh := not _effects.has(effect_data.effect_id)
	var effect := StatusEffect.new(effect_data, source)
	if not fresh:
		# Refresh: keep whichever lasts longer.
		var current: StatusEffect = _effects[effect_data.effect_id]
		effect.remaining = maxf(effect.remaining, current.remaining)
	_effects[effect_data.effect_id] = effect
	if fresh:
		effect_applied.emit(effect_data.effect_id)
		_update_tint()
	return true


func remove(effect_id: StringName) -> void:
	if _effects.erase(effect_id):
		effect_removed.emit(effect_id)
		_update_tint()


func has(effect_id: StringName) -> bool:
	return _effects.has(effect_id)


func get_effect(effect_id: StringName) -> StatusEffect:
	return _effects.get(effect_id) as StatusEffect


func get_effect_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _effects:
		ids.append(id)
	return ids


## Product of every active effect's multiplier for a stat.
func get_multiplier(stat: StringName) -> float:
	var result := 1.0
	for effect: StatusEffect in _effects.values():
		result *= effect.data.get_multiplier(stat)
	return result


func get_armor_bonus() -> float:
	var result := 0.0
	for effect: StatusEffect in _effects.values():
		result += effect.data.armor_bonus
	return result


func clear() -> void:
	for id in get_effect_ids():
		remove(id)


func stop() -> void:  # override
	clear()
	_active = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _effects.is_empty():
		return
	for id in get_effect_ids():
		if not _effects.has(id):
			continue  # removed while an earlier tick killed the owner
		var effect: StatusEffect = _effects[id]
		var step := minf(delta, effect.remaining)
		effect.remaining -= delta
		if effect.data.damage_per_second > 0.0:
			effect.dot_timer += step
			while effect.dot_timer >= 1.0 and _active:
				effect.dot_timer -= 1.0
				_burn(effect)
		if not _active:
			return
		if effect.remaining <= 0.0 or effect.is_source_lost():
			remove(id)


func _burn(effect: StatusEffect) -> void:
	var unit := get_combatant()
	if unit == null or unit.combat == null or not unit.is_alive():
		return
	var payload := AttackPayload.new()
	payload.damage = effect.data.damage_per_second
	payload.damage_type = effect.data.dot_damage_type
	var source := effect.get_source()
	if source != null:
		payload._source = weakref(source)
	unit.combat.deal_damage(unit, payload)


func _update_tint() -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_node_ready():
		return
	var best: StatusEffect = null
	for effect: StatusEffect in _effects.values():
		if effect.data.tint != Color.WHITE and (best == null
				or effect.data.tint_priority > best.data.tint_priority):
			best = effect
	unit.visual.self_modulate = best.data.tint if best != null else Color.WHITE
