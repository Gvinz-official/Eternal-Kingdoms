@tool
class_name CooldownShade
extends Control
## Dark curtain over a card that shrinks from the bottom up while the card
## recharges (1.0 = fully covered, 0.0 = ready), with a bright edge line.

@export_range(0.0, 1.0) var ratio: float = 0.0:
	set(value):
		if is_equal_approx(value, ratio):
			return
		ratio = value
		queue_redraw()
@export var color: Color = Color(0.02, 0.02, 0.04, 0.62)


func _draw() -> void:
	if ratio <= 0.0:
		return
	var height := size.y * ratio
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, height)), color)
	draw_line(Vector2(2, height), Vector2(size.x - 2, height), Color(0.95, 0.85, 0.55, 0.85), 2.0)
