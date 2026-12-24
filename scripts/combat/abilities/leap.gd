class_name Leap
extends CombatantComponent
## Jumps over the first blocking defender once. While jumping the enemy
## neither walks nor attacks.

signal leapt(over: Combatant)

var data: LeapData
var used := false
var _active := true


func stop() -> void:  # override
	_active = false
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var enemy := get_combatant() as Enemy
	if used or not _active or enemy == null or enemy.combat == null or not enemy.can_act():
		return
	var blocker := enemy.combat.find_blocking_defender(enemy, enemy.data.attack_range)
	if blocker == null:
		return
	used = true
	var combat := enemy.combat
	var target_x := combat.lane_x(blocker) - CombatManager.BODY_RADIUS * 2.0 \
		- combat.cells_to_pixels(data.landing_cells)
	var shift := target_x - combat.lane_x(enemy)
	enemy.movement_locked = true
	var tween := enemy.create_tween()
	tween.tween_property(enemy, "position:x", enemy.position.x + shift, data.duration)
	var visual := enemy.visual
	var rest_y := visual.position.y
	var arc := enemy.create_tween()
	arc.tween_property(visual, "position:y", rest_y - 48.0, data.duration * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc.tween_property(visual, "position:y", rest_y, data.duration * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_land.bind(enemy))
	leapt.emit(blocker)


func _land(enemy: Enemy) -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive():
		return
	enemy.movement_locked = false
	if data.after_effect != null:
		enemy.status.apply(data.after_effect, enemy)
