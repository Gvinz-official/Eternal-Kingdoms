class_name Fireflies
extends Control
## Drifting, pulsing fireflies for menu backgrounds. Positions are computed
## from time (no per-particle state to update), so it is cheap and needs no
## physics. Ignores the mouse. Hidden with the "low" graphics quality.

@export var count: int = 36
@export var color: Color = Color(0.7, 1.0, 0.75)

var _seeds: PackedFloat32Array = []
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in count * 4:
		_seeds.append(rng.randf())
	if not Engine.is_editor_hint():
		ProgressionManager.settings_changed.connect(_apply_quality)
		_apply_quality()


func _apply_quality() -> void:
	visible = not ProgressionManager.is_low_quality()
	set_process(visible)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in count:
		var sx := _seeds[i * 4]
		var sy := _seeds[i * 4 + 1]
		var speed := 0.15 + _seeds[i * 4 + 2] * 0.35
		var phase := _seeds[i * 4 + 3] * TAU
		var p := Vector2(
			fposmod(sx * size.x + sin(_time * speed + phase) * 40.0 + _time * 6.0 * (speed - 0.3), size.x),
			size.y * (0.45 + sy * 0.55) + cos(_time * speed * 1.3 + phase) * 24.0)
		var pulse := 0.5 + 0.5 * sin(_time * (1.5 + speed * 3.0) + phase)
		draw_circle(p, 7.0, Color(color, 0.08 * pulse))
		draw_circle(p, 3.5, Color(color, 0.25 * pulse))
		draw_circle(p, 1.6, Color(1, 1, 1, 0.6 + 0.4 * pulse))
