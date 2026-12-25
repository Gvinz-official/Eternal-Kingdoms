@tool
class_name OrnamentFrame
extends Control
## Gold filigree corners (and an optional crest) drawn over a panel's border.
## Add as the last child of a PanelContainer/Panel: it ignores the mouse,
## takes no space, and reaches out to the parent's outer edge on its own.

@export var color: Color = Color(0.93, 0.76, 0.38):
	set(value):
		color = value
		queue_redraw()
@export var gem_color: Color = Color(0.37, 0.88, 0.78):
	set(value):
		gem_color = value
		queue_redraw()
@export var corner_size: float = 18.0:
	set(value):
		corner_size = value
		queue_redraw()
## Draws a small crest in the middle of the top edge.
@export var crest: bool = false:
	set(value):
		crest = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ZERO
	var parent := get_parent() as Control
	if parent != null and not parent.resized.is_connected(queue_redraw):
		parent.resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var parent := get_parent() as Control
	if parent == null:
		return
	# Our rect inside the parent → the parent's full rect in our coordinates.
	var outer := Rect2(-position, parent.size).grow(-2.0)
	var c := corner_size
	for corner in [[outer.position, Vector2(1, 1)], [Vector2(outer.end.x, outer.position.y), Vector2(-1, 1)],
			[outer.end, Vector2(-1, -1)], [Vector2(outer.position.x, outer.end.y), Vector2(1, -1)]]:
		_corner(corner[0], corner[1], c)
	if crest:
		var top := Vector2(outer.get_center().x, outer.position.y)
		var diamond := PackedVector2Array([top + Vector2(0, -9), top + Vector2(12, 0), top + Vector2(0, 9),
			top + Vector2(-12, 0)])
		draw_colored_polygon(diamond, color.darkened(0.25))
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0.1, 0.06, 0.04), 1.5, true)
		draw_circle(top, 4.0, gem_color)
		draw_circle(top + Vector2(-1.2, -1.2), 1.4, Color(1, 1, 1, 0.8))
		for side in [-1.0, 1.0]:
			draw_line(top + Vector2(side * 13, 0), top + Vector2(side * 38, 0), color, 2.0, true)
			draw_circle(top + Vector2(side * 40, 0), 2.2, color)


func _corner(p: Vector2, d: Vector2, c: float) -> void:
	var ink := Color(0.1, 0.06, 0.04, 0.9)
	var bracket := PackedVector2Array([p + Vector2(0, c) * d, p, p + Vector2(c, 0) * d])
	draw_polyline(bracket, ink, 6.0, true)
	draw_polyline(bracket, color, 3.2, true)
	# Curl and dot along each arm.
	draw_arc(p + Vector2(c * 0.55, c * 0.55) * d, c * 0.28, 0.0, TAU, 14, color, 1.6, true)
	draw_circle(p + Vector2(c + 3, 0) * d, 1.8, color)
	draw_circle(p + Vector2(0, c + 3) * d, 1.8, color)
	draw_circle(p + Vector2(2, 2) * d, 3.4, ink)
	draw_circle(p + Vector2(2, 2) * d, 2.4, gem_color)
