class_name PlaceholderArt
extends RefCounted
## Original procedural placeholder art drawn with CanvasItem primitives.
##
## Used by battlefield units and card portraits until final sprites exist, so
## that every placeholder shares one consistent style and correct proportions.
## Works on both Node2D and Control canvas items.

## Height of a standard figure at scale 1.0, in pixels.
const FIGURE_HEIGHT := 84.0

const SKIN := Color(0.95, 0.86, 0.72)
const OUTLINE := Color(0.08, 0.06, 0.1)
const WOOD := Color(0.45, 0.3, 0.17)


## Soft elliptical shadow under a figure.
static func draw_shadow(ci: CanvasItem, feet: Vector2, radius: float, alpha := 0.35) -> void:
	ci.draw_set_transform(feet, 0.0, Vector2(1.0, 0.32))
	ci.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha))
	ci.draw_set_transform(Vector2.ZERO)


## Draws a hooded caster figure standing with its feet at [param feet].
## [param tint] is the robe colour, [param accent] the trim and staff gem.
static func draw_defender(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var robe := _a(tint, alpha)
	var robe_dark := _a(tint.darkened(0.35), alpha)
	var trim := _a(accent, alpha)
	var skin := _a(SKIN, alpha)
	var outline := _a(OUTLINE, alpha)

	# Staff behind the body.
	var staff_bottom := feet + Vector2(21, 2) * s
	var staff_top := feet + Vector2(27, -80) * s
	ci.draw_line(staff_bottom, staff_top, _a(WOOD, alpha), 4.0 * s, true)
	# Leaf-shaped gem with a glow.
	ci.draw_circle(staff_top, 11.0 * s, _a(Color(accent, 0.28), alpha))
	ci.draw_colored_polygon(PackedVector2Array([
		staff_top + Vector2(0, -9) * s, staff_top + Vector2(6, 0) * s,
		staff_top + Vector2(0, 8) * s, staff_top + Vector2(-6, 0) * s,
	]), trim)

	# Robe (trapezoid) with darker back fold and trim.
	var hem_left := feet + Vector2(-23, 0) * s
	var hem_right := feet + Vector2(23, 0) * s
	var shoulder_left := feet + Vector2(-12, -50) * s
	var shoulder_right := feet + Vector2(12, -50) * s
	var robe_shape := PackedVector2Array([hem_left, hem_right, shoulder_right, shoulder_left])
	ci.draw_colored_polygon(robe_shape, robe)
	ci.draw_colored_polygon(PackedVector2Array([
		feet + Vector2(2, 0) * s, hem_right, shoulder_right, feet + Vector2(4, -50) * s,
	]), robe_dark)
	ci.draw_line(hem_left + Vector2(2, -3) * s, hem_right + Vector2(-2, -3) * s,
		trim, 4.0 * s, true)
	_draw_outline(ci, robe_shape, outline, s)
	# Belt.
	ci.draw_line(feet + Vector2(-15, -27) * s, feet + Vector2(15, -27) * s,
		trim, 3.0 * s, true)
	# Hand holding the staff.
	ci.draw_circle(feet + Vector2(23, -34) * s, 4.5 * s, skin)

	# Head: pointed ears, face, hood.
	var head := feet + Vector2(0, -62) * s
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-8, -2) * s, head + Vector2(-21, -9) * s, head + Vector2(-9, 4) * s,
	]), skin)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(8, -2) * s, head + Vector2(21, -9) * s, head + Vector2(9, 4) * s,
	]), skin)
	ci.draw_circle(head, 11.0 * s, skin)
	ci.draw_arc(head, 11.0 * s, 0.0, TAU, 24, outline, 1.5 * s, true)
	var hood := PackedVector2Array([
		head + Vector2(-13, 4) * s, head + Vector2(-12, -8) * s,
		head + Vector2(0, -21) * s, head + Vector2(12, -8) * s,
		head + Vector2(13, 4) * s, head + Vector2(8, -6) * s,
		head + Vector2(-8, -6) * s,
	])
	ci.draw_colored_polygon(hood, robe_dark)
	_draw_outline(ci, hood, outline, s)
	# Eyes.
	ci.draw_circle(head + Vector2(-4, 1) * s, 1.8 * s, outline)
	ci.draw_circle(head + Vector2(4, 1) * s, 1.8 * s, outline)


## Closed dark outline that keeps silhouettes readable on any terrain.
static func _draw_outline(ci: CanvasItem, shape: PackedVector2Array, color: Color, s: float) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	ci.draw_polyline(closed, color, 1.5 * s, true)


static func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)
