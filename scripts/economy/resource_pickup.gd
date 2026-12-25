class_name ResourcePickup
extends Node2D
## A collectible orb of battle resource (pooled). It falls from the sky or
## pops out of a producing unit, waits to be tapped and fades away if ignored.
## Collection rules live in PickupManager; this node is movement and looks.

signal finished(pickup: ResourcePickup)

enum State { MOVING, RESTING, COLLECTED, EXPIRED }

const RADIUS := 15.0

var amount: int = 0
var state: State = State.EXPIRED
var lifetime: float = 9.0
var color: Color = Color(0.45, 0.95, 0.6):
	set(value):
		color = value
		queue_redraw()

var _tween: Tween
var _age: float = 0.0


func is_collectable() -> bool:
	return state == State.MOVING or state == State.RESTING


## Falls straight down from [param start] to [param rest] (global positions).
func spawn_falling(value: int, start: Vector2, rest: Vector2, fall_speed: float) -> void:
	_reset(value)
	global_position = start
	var duration := maxf(0.1, start.distance_to(rest) / fall_speed)
	_tween = create_tween()
	_tween.tween_property(self, "global_position", rest, duration)
	_tween.tween_callback(_land)


## Pops up out of a unit at [param origin] and lands at [param rest].
func spawn_popping(value: int, origin: Vector2, rest: Vector2) -> void:
	_reset(value)
	global_position = origin
	scale = Vector2(0.3, 0.3)
	var peak := origin.lerp(rest, 0.5) + Vector2(0, -40)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.2)
	_tween.parallel().tween_property(self, "global_position", peak, 0.25) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "global_position", rest, 0.25) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(_land)


## Flies to [param target] (global) and disappears. Call only via PickupManager.
func fly_to(target: Vector2) -> void:
	_kill_tween()
	state = State.COLLECTED
	_tween = create_tween()
	_tween.tween_property(self, "global_position", target, 0.45) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_tween.parallel().tween_property(self, "scale", Vector2(0.5, 0.5), 0.45)
	_tween.tween_callback(_finish)


func _physics_process(delta: float) -> void:
	if state != State.RESTING:
		return
	_age += delta
	if _age >= lifetime:
		_expire()


func _land() -> void:
	if state == State.MOVING:
		state = State.RESTING
		_age = 0.0


func _expire() -> void:
	state = State.EXPIRED
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(_finish)


func _finish() -> void:
	_kill_tween()
	finished.emit(self)


func _reset(value: int) -> void:
	_kill_tween()
	amount = value
	state = State.MOVING
	_age = 0.0
	scale = Vector2.ONE
	modulate = Color.WHITE


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _draw() -> void:
	# Glowing nature gem (same design as the resource icon), with orbiting motes.
	ArtKit.glow(self, Vector2.ZERO, RADIUS * 2.0, color, 1.0)
	var r := RADIUS * 0.95
	var gem := PackedVector2Array([Vector2(0, -r * 1.15), Vector2(r * 0.95, -r * 0.35), Vector2(r * 0.7, r * 0.8),
		Vector2(-r * 0.7, r * 0.8), Vector2(-r * 0.95, -r * 0.35)])
	ArtKit.gradient(self, gem, color.lightened(0.35), color.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([gem[4], gem[0], Vector2(0, -r * 0.1)]), Color(1, 1, 1, 0.45))
	draw_colored_polygon(PackedVector2Array([gem[2], gem[3], Vector2(0, -r * 0.1)]), Color(0, 0, 0, 0.15))
	var leaf := PackedVector2Array([Vector2(0, -r * 0.55), Vector2(r * 0.32, -r * 0.05), Vector2(0, r * 0.45),
		Vector2(-r * 0.32, -r * 0.05)])
	draw_colored_polygon(leaf, color.lightened(0.6))
	ArtKit.outline(self, gem, 1.0)
	for k in 3:
		ArtKit.sparkle(self, Vector2.from_angle(k * TAU / 3.0 - 0.6) * RADIUS * 1.45, 3.0, Color(1, 1, 1, 0.85), 1.0)
