@tool
class_name WaveProgressBar
extends Control
## Level progress bar with a banner at the end of every wave (red = big
## wave). The enemy advances from the right, so it fills right to left;
## an orc-head marker rides the front of the advance.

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
	var bar := Rect2(Vector2(4, size.y * 0.5), Vector2(size.x - 8, size.y * 0.36))
	draw_rect(bar.grow(2.0), Color(0.05, 0.03, 0.06, 0.95))
	draw_polygon(PackedVector2Array([bar.position, Vector2(bar.end.x, bar.position.y), bar.end,
		Vector2(bar.position.x, bar.end.y)]), PackedColorArray([Color(0.16, 0.14, 0.13), Color(0.16, 0.14, 0.13),
		Color(0.28, 0.25, 0.22), Color(0.28, 0.25, 0.22)]))
	var filled := bar.size.x * progress
	if filled > 0.5:
		var f := Rect2(bar.end.x - filled, bar.position.y, filled, bar.size.y)
		draw_polygon(PackedVector2Array([f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)]),
			PackedColorArray([fill_color.lightened(0.3), fill_color.lightened(0.3), fill_color.darkened(0.25),
				fill_color.darkened(0.25)]))
		draw_line(f.position + Vector2(0, 1.5), Vector2(f.end.x, f.position.y + 1.5), Color(1, 1, 1, 0.3), 1.5)
	var count := _big_waves.size()
	for i in count:
		var x := bar.end.x - bar.size.x * float(i + 1) / count
		var reached := progress >= float(i + 1) / count - 0.001
		var flag := Color(0.92, 0.22, 0.16) if _big_waves[i] else Color(0.9, 0.84, 0.72)
		if reached:
			flag = flag.darkened(0.5)
		var top := Vector2(x, 0.0)
		draw_line(top, Vector2(x, bar.end.y), Color(0.12, 0.08, 0.05), 2.2)
		var cloth := PackedVector2Array([top + Vector2(1, 0), top + Vector2(13, 2), top + Vector2(10, 5.5),
			top + Vector2(13, 9), top + Vector2(1, 9)])
		draw_colored_polygon(cloth, flag)
		draw_polyline(cloth + PackedVector2Array([cloth[0]]), Color(0.1, 0.06, 0.05), 1.0, true)
	# Marker at the front of the advance.
	var marker := Vector2(bar.end.x - filled, bar.get_center().y)
	draw_circle(marker, 6.5, Color(0.1, 0.06, 0.05))
	draw_circle(marker, 5.2, Color(0.45, 0.6, 0.3))
	draw_line(marker + Vector2(-3, 1), marker + Vector2(-3.5, -2), Color.WHITE, 1.2)
	draw_line(marker + Vector2(2, 1), marker + Vector2(2.5, -2), Color.WHITE, 1.2)
