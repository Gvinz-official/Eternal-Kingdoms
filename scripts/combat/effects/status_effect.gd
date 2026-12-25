class_name StatusEffect
extends RefCounted
## One active effect on one combatant (runtime state of a [StatusEffectData]).

var data: StatusEffectData
## Seconds left; INF for effects without a duration.
var remaining: float = INF
## Seconds accumulated towards the next damage-over-time tick.
var dot_timer: float = 0.0
var _source: WeakRef


func _init(effect_data: StatusEffectData, source: Node) -> void:
	data = effect_data
	remaining = effect_data.duration if effect_data.duration > 0.0 else INF
	_source = weakref(source) if source != null else null


func get_source() -> Node:
	return _source.get_ref() as Node if _source != null else null


## True when the effect must end because its source is gone.
func is_source_lost() -> bool:
	if not data.ends_with_source or _source == null:
		return false
	var source := get_source()
	if source == null:
		return true
	return source is Combatant and not (source as Combatant).is_alive()
