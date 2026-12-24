@tool
class_name WaveProgressBar
extends Control
## Level progress bar with a flag at the end of every wave (red = big wave).

@export_range(0.0, 1.0) var progress: float = 0.0:
	set(value):
		if is_equal_approx(value, progress):
			return
		progress = value
		queue_redraw()
@export var fill_color: Color = Color(0.85, 0.3, 0.22)

var _big_waves: Array[bool] = []


## One entry per wave: true for big waves.
func set_waves(big_waves: Array[bool]) -> void:
	_big_waves = big_waves
	queue_redraw()


func _draw() -> void:
	var bar := Rect2(Vector2(0, size.y * 0.45), Vector2(size.x, size.y * 0.4))
	draw_rect(bar.grow(2.0), Color(0.05, 0.03, 0.06, 0.9))
	draw_rect(bar, Color(0.22, 0.2, 0.18))
	# The enemy advances from the right, so the bar fills right to left.
	var filled := bar.size.x * progress
	draw_rect(Rect2(bar.end.x - filled, bar.position.y, filled, bar.size.y), fill_color)
	var count := _big_waves.size()
	for i in count:
		var x := bar.end.x - bar.size.x * float(i + 1) / count
		var reached := progress >= float(i + 1) / count - 0.001
		var flag_color := Color(0.9, 0.2, 0.15) if _big_waves[i] else Color(0.85, 0.8, 0.7)
		if reached:
			flag_color = flag_color.darkened(0.5)
		var top := Vector2(x, 0.0)
		draw_line(top, Vector2(x, bar.end.y), Color(0.1, 0.08, 0.06), 2.0)
		draw_colored_polygon(PackedVector2Array([
			top, top + Vector2(12, 4), top + Vector2(0, 9)]), flag_color)
