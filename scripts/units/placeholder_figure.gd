@tool
class_name PlaceholderFigure
extends Node2D
## Node that renders a unit with [PlaceholderArt]. The node origin is the
## figure's feet. Replaced by AnimatedSprite2D once final art exists.

@export var tint: Color = Color(0.3, 0.65, 0.4):
	set(value):
		tint = value
		queue_redraw()
@export var accent: Color = Color(0.95, 0.8, 0.35):
	set(value):
		accent = value
		queue_redraw()
@export var figure_scale: float = 1.0:
	set(value):
		figure_scale = value
		queue_redraw()
## Opacity of the whole figure (used for placement previews).
@export_range(0.0, 1.0) var opacity: float = 1.0:
	set(value):
		opacity = value
		queue_redraw()
@export var idle_animation: bool = true

var _idle_tween: Tween


func _ready() -> void:
	if idle_animation and not Engine.is_editor_hint():
		_start_idle()


func _draw() -> void:
	PlaceholderArt.draw_shadow(self, Vector2.ZERO, 26.0 * figure_scale, 0.35 * opacity)
	PlaceholderArt.draw_defender(self, Vector2.ZERO, figure_scale, tint, accent, opacity)


## Short "pop" played when the unit appears on the field.
func play_spawn() -> void:
	scale = Vector2(0.6, 1.3)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Gentle breathing animation; the tween only touches the transform, so the
# figure is not redrawn every frame.
func _start_idle() -> void:
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(self, "skew", 0.035, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(self, "skew", -0.035, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
