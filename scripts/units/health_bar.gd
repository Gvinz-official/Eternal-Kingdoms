class_name HealthBar
extends Node2D
## Small health bar above a combatant; visible only while damaged.

@export var width: float = 44.0
@export var height: float = 6.0
@export var fill_color: Color = Color(0.4, 0.9, 0.45)

var _ratio: float = 1.0


func bind(health: HealthComponent) -> void:
	health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.current_health, health.max_health)


func _on_health_changed(current: float, maximum: float) -> void:
	_ratio = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	visible = _ratio > 0.0 and _ratio < 1.0
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-width * 0.5, 0.0, width, height)
	draw_rect(rect.grow(1.5), Color(0.05, 0.03, 0.06, 0.85))
	draw_rect(Rect2(rect.position, Vector2(width * _ratio, height)), fill_color)
