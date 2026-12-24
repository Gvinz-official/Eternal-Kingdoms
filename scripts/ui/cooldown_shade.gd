@tool
class_name CooldownShade
extends Control
## Dark curtain over a card that shrinks from the bottom up while the card
## recharges (1.0 = fully covered, 0.0 = ready).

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
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * ratio)), color)
