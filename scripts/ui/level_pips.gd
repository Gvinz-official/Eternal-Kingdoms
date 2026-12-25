@tool
class_name LevelPips
extends Control
## A row of diamond pips showing an upgrade's level (filled) out of its maximum.

@export var max_level: int = 3:
	set(value):
		max_level = maxi(value, 0)
		queue_redraw()
@export var level: int = 0:
	set(value):
		level = value
		queue_redraw()
@export var fill_color: Color = Color(0.98, 0.82, 0.38)


func _draw() -> void:
	var r := minf(size.y * 0.42, 8.0)
	for i in max_level:
		var c := Vector2(r + 2.0 + i * (r * 2.0 + 6.0), size.y * 0.5)
		var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		if i < level:
			ArtKit.glow(self, c, r * 1.8, fill_color, 0.5)
			ArtKit.gradient(self, diamond, fill_color.lightened(0.35), fill_color.darkened(0.2))
		else:
			draw_colored_polygon(diamond, Color(0.1, 0.08, 0.12, 0.9))
		diamond.append(diamond[0])
		draw_polyline(diamond, Color(0.85, 0.65, 0.25, 0.9), 1.5, true)
