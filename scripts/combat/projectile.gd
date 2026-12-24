class_name Projectile
extends Node2D
## A pooled projectile flying right along a lane. Hit detection is a swept
## lane test through CombatManager, so fast projectiles never tunnel through
## enemies and no physics bodies are needed.

signal finished(projectile: Projectile)

@export var color: Color = Color(0.45, 1.0, 0.88)
@export var radius: float = 7.0

var _combat: CombatManager
var _payload: AttackPayload
var _lane: int = -1
var _speed: float = 0.0
var _active := false


func launch(combat: CombatManager, payload: AttackPayload, lane: int,
		start_global: Vector2, speed: float) -> void:
	_combat = combat
	_payload = payload
	_lane = lane
	_speed = speed
	global_position = start_global
	_active = true
	set_physics_process(true)


func is_active() -> bool:
	return _active


func _physics_process(delta: float) -> void:
	if not _active:
		return
	var from_x := _combat.lane_x(self)
	position.x += _speed * delta
	var to_x := _combat.lane_x(self)
	var hit := _combat.find_projectile_hit(_lane, from_x, to_x)
	if hit != null:
		_combat.deal_damage(hit, _payload)
		_finish()
	elif to_x > _combat.get_projectile_limit_x():
		_finish()


func _finish() -> void:
	_active = false
	set_physics_process(false)
	finished.emit(self)


func _draw() -> void:
	draw_circle(Vector2(-14, 0), radius * 0.55, Color(color, 0.25))
	draw_circle(Vector2(-7, 0), radius * 0.8, Color(color, 0.45))
	draw_circle(Vector2.ZERO, radius * 1.7, Color(color, 0.25))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(-2, -2), radius * 0.4, Color(1, 1, 1, 0.9))
