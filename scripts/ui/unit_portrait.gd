@tool
class_name UnitPortrait
extends Control
## Card portrait: shows the unit icon, or original placeholder art if the
## unit has no icon yet.

var unit: UnitData:
	set(value):
		unit = value
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.08, 0.1, 0.09, 0.85))
	if unit == null:
		return
	if unit.icon != null:
		draw_texture_rect(unit.icon, rect, false)
		return
	var figure_scale := size.y / (PlaceholderArt.FIGURE_HEIGHT + 14.0)
	var feet := Vector2(size.x * 0.45, size.y - 6.0)
	PlaceholderArt.draw_shadow(self, feet, 22.0 * figure_scale)
	PlaceholderArt.draw_defender(self, feet, figure_scale, unit.placeholder_tint,
		Color(0.95, 0.8, 0.35))
