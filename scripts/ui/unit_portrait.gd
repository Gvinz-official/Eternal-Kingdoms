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
	PlaceholderArt.draw_shadow(self, feet, PlaceholderArt.shadow_radius(unit.placeholder_style) * 0.85 * figure_scale)
	PlaceholderArt.draw_figure(self, unit.placeholder_style, feet, figure_scale,
		unit.placeholder_tint, unit.placeholder_accent)
