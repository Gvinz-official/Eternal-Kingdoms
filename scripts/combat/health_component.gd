class_name HealthComponent
extends Node
## Health pool shared by defenders, enemies and bosses.
##
## Receives already-mitigated damage: armour, magic resistance and critical
## hits are resolved by the CombatManager before take_damage() is called.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal healed(amount: float)
signal died

@export var max_health: float = 100.0

var current_health: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	if current_health <= 0.0 and not is_dead:
		current_health = max_health


## Restores the pool to full, optionally with a new maximum.
func reset(new_max_health: float = -1.0) -> void:
	if new_max_health > 0.0:
		max_health = new_max_health
	current_health = max_health
	is_dead = false
	health_changed.emit(current_health, max_health)


## Applies damage and returns how much was actually removed.
func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var applied := minf(amount, current_health)
	current_health -= applied
	damaged.emit(applied)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		current_health = 0.0
		is_dead = true
		died.emit()
	return applied


## Heals and returns how much was actually restored. Dead units cannot heal.
func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var applied := minf(amount, max_health - current_health)
	if applied <= 0.0:
		return 0.0
	current_health += applied
	healed.emit(applied)
	health_changed.emit(current_health, max_health)
	return applied


func get_ratio() -> float:
	return current_health / max_health if max_health > 0.0 else 0.0
