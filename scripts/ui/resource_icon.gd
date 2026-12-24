@tool
class_name ResourceIcon
extends Control
## Icon of the battle resource (placeholder art matching the pickups).

@export var color: Color = Color(0.45, 0.95, 0.6):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.32
	draw_circle(center, radius * 1.5, Color(color, 0.2))
	draw_circle(center, radius, color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius * 0.6), center + Vector2(radius * 0.4, 0),
		center + Vector2(0, radius * 0.6), center + Vector2(-radius * 0.4, 0),
	]), color.lightened(0.55))
	draw_arc(center, radius, 0.0, TAU, 28, color.darkened(0.45), 2.0, true)
