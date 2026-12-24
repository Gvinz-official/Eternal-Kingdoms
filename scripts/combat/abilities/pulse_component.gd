class_name PulseComponent
extends CombatantComponent
## Base for abilities that act every few seconds while their owner lives.

var _timer: float = 0.0
var _interval: float = 1.0
var _active := true


func setup_pulse(first_delay: float, interval: float) -> void:
	_timer = first_delay
	_interval = interval


func stop() -> void:  # override
	_active = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if not _active or unit == null or unit.combat == null or not unit.is_alive():
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _interval
		_pulse(unit)


## One activation. Implemented by subclasses.
func _pulse(_unit: Combatant) -> void:
	pass
