class_name CardDeck
extends Node
## Tracks the recharge of unit cards during a battle.

signal card_ready(unit: UnitData)

var _remaining: Dictionary = {}  # UnitData -> seconds left


func is_ready(unit: UnitData) -> bool:
	return not _remaining.has(unit)


## Starts the card's recharge (after a successful deployment).
func start_cooldown(unit: UnitData) -> void:
	if unit.cooldown > 0.0:
		_remaining[unit] = unit.cooldown


func get_remaining(unit: UnitData) -> float:
	return _remaining.get(unit, 0.0)


## 1.0 right after deployment, falling to 0.0 when the card is ready.
func get_cooldown_ratio(unit: UnitData) -> float:
	if not _remaining.has(unit) or unit.cooldown <= 0.0:
		return 0.0
	return clampf(_remaining[unit] / unit.cooldown, 0.0, 1.0)


func reset() -> void:
	_remaining.clear()


func _physics_process(delta: float) -> void:
	for unit: UnitData in _remaining.keys():
		_remaining[unit] -= delta
		if _remaining[unit] <= 0.0:
			_remaining.erase(unit)
			card_ready.emit(unit)
