class_name PlaceholderArt
extends RefCounted
## Original procedural placeholder art drawn with CanvasItem primitives.
##
## Used by battlefield units, card portraits and placement previews until
## final sprites exist, so every placeholder shares one consistent style and
## correct proportions. Works on both Node2D and Control canvas items.
## Defenders face right, enemies face left.

## Height of a standard figure at scale 1.0, in pixels.
const FIGURE_HEIGHT := 84.0

const SKIN := Color(0.95, 0.86, 0.72)
const ORC_SKIN := Color(0.42, 0.56, 0.28)
const OUTLINE := Color(0.08, 0.06, 0.1)
const WOOD := Color(0.45, 0.3, 0.17)
const STEEL := Color(0.62, 0.64, 0.68)
const LEATHER := Color(0.12, 0.1, 0.1)


## Draws a figure of the given [param style] with its feet at [param feet].
static func draw_figure(ci: CanvasItem, style: StringName, feet: Vector2, s: float,
		tint: Color, accent: Color, alpha := 1.0) -> void:
	match style:
		&"orc_warrior":
			draw_orc_warrior(ci, feet, s, tint, accent, alpha)
		&"elf_rune_mage":
			draw_defender(ci, feet, s, tint, accent, alpha, true)
		_:
			draw_defender(ci, feet, s, tint, accent, alpha, false)


## Shadow radius matching [method draw_figure] for a style.
static func shadow_radius(style: StringName) -> float:
	return 34.0 if style == &"orc_warrior" else 26.0


## Soft elliptical shadow under a figure.
static func draw_shadow(ci: CanvasItem, feet: Vector2, radius: float, alpha := 0.35) -> void:
	ci.draw_set_transform(feet, 0.0, Vector2(1.0, 0.32))
	ci.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha))
	ci.draw_set_transform(Vector2.ZERO)


## Elven caster: robe, pointed ears and a staff. [param rune_mage] swaps the
## hood for a tall brimmed hat and adds a rune circle around the staff gem.
static func draw_defender(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0, rune_mage := false) -> void:
	var robe := _a(tint, alpha)
	var robe_dark := _a(tint.darkened(0.35), alpha)
	var trim := _a(accent, alpha)
	var skin := _a(SKIN, alpha)
	var outline := _a(OUTLINE, alpha)

	# Staff behind the body.
	var staff_bottom := feet + Vector2(21, 2) * s
	var staff_top := feet + Vector2(27, -80) * s
	ci.draw_line(staff_bottom, staff_top, _a(WOOD, alpha), 4.0 * s, true)
	ci.draw_circle(staff_top, 11.0 * s, _a(Color(accent, 0.28), alpha))
	if rune_mage:
		ci.draw_arc(staff_top, 15.0 * s, 0.0, TAU, 28, _a(Color(accent, 0.8), alpha), 2.0 * s, true)
		for i in 4:
			var mark := staff_top + Vector2.from_angle(i * TAU / 4.0 + 0.4) * 15.0 * s
			ci.draw_circle(mark, 2.2 * s, trim)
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
	# Belt and hand holding the staff.
	ci.draw_line(feet + Vector2(-15, -27) * s, feet + Vector2(15, -27) * s,
		trim, 3.0 * s, true)
	ci.draw_circle(feet + Vector2(23, -34) * s, 4.5 * s, skin)

	# Head: pointed ears, face, headwear.
	var head := feet + Vector2(0, -62) * s
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-8, -2) * s, head + Vector2(-21, -9) * s, head + Vector2(-9, 4) * s,
	]), skin)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(8, -2) * s, head + Vector2(21, -9) * s, head + Vector2(9, 4) * s,
	]), skin)
	ci.draw_circle(head, 11.0 * s, skin)
	ci.draw_arc(head, 11.0 * s, 0.0, TAU, 24, outline, 1.5 * s, true)
	var headwear: PackedVector2Array
	if rune_mage:
		headwear = PackedVector2Array([
			head + Vector2(-19, -5) * s, head + Vector2(19, -5) * s,
			head + Vector2(9, -10) * s, head + Vector2(4, -34) * s,
			head + Vector2(-6, -27) * s, head + Vector2(-9, -10) * s,
		])
	else:
		headwear = PackedVector2Array([
			head + Vector2(-13, 4) * s, head + Vector2(-12, -8) * s,
			head + Vector2(0, -21) * s, head + Vector2(12, -8) * s,
			head + Vector2(13, 4) * s, head + Vector2(8, -6) * s,
			head + Vector2(-8, -6) * s,
		])
	ci.draw_colored_polygon(headwear, robe_dark)
	_draw_outline(ci, headwear, outline, s)
	if rune_mage:
		ci.draw_line(head + Vector2(-9, -8) * s, head + Vector2(9, -8) * s, trim, 2.5 * s, true)
	# Eyes.
	ci.draw_circle(head + Vector2(-4, 1) * s, 1.8 * s, outline)
	ci.draw_circle(head + Vector2(4, 1) * s, 1.8 * s, outline)


## Hulking orc warrior facing left: dark armour, war paint colour as
## [param accent], heavy axe. [param tint] is the cloth colour.
static func draw_orc_warrior(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var skin := _a(ORC_SKIN, alpha)
	var skin_dark := _a(ORC_SKIN.darkened(0.3), alpha)
	var cloth := _a(tint, alpha)
	var leather := _a(LEATHER, alpha)
	var outline := _a(OUTLINE, alpha)
	var paint := _a(accent, alpha)

	# Legs.
	ci.draw_rect(Rect2(feet + Vector2(-16, -22) * s, Vector2(12, 22) * s), leather)
	ci.draw_rect(Rect2(feet + Vector2(4, -22) * s, Vector2(12, 22) * s), leather)
	# Loincloth.
	var cloth_shape := PackedVector2Array([
		feet + Vector2(-20, -30) * s, feet + Vector2(20, -30) * s,
		feet + Vector2(12, -10) * s, feet + Vector2(-12, -10) * s,
	])
	ci.draw_colored_polygon(cloth_shape, cloth)
	# Back arm.
	ci.draw_line(feet + Vector2(16, -56) * s, feet + Vector2(22, -32) * s, skin_dark, 9.0 * s, true)
	# Torso: broad shoulders, narrow waist.
	var torso := PackedVector2Array([
		feet + Vector2(-20, -28) * s, feet + Vector2(20, -28) * s,
		feet + Vector2(28, -62) * s, feet + Vector2(-26, -64) * s,
	])
	ci.draw_colored_polygon(torso, skin)
	ci.draw_line(feet + Vector2(22, -60) * s, feet + Vector2(-16, -30) * s, leather, 6.0 * s, true)
	_draw_outline(ci, torso, outline, s)
	# Spiked pauldron.
	var pauldron := feet + Vector2(-22, -62) * s
	ci.draw_circle(pauldron, 10.0 * s, leather)
	ci.draw_colored_polygon(PackedVector2Array([
		pauldron + Vector2(-5, -6) * s, pauldron + Vector2(-2, -18) * s, pauldron + Vector2(3, -7) * s,
	]), _a(STEEL, alpha))

	# Head pushed forward (left), heavy jaw, tusks, war paint.
	var head := feet + Vector2(-8, -74) * s
	ci.draw_circle(head, 12.0 * s, skin)
	ci.draw_rect(Rect2(head + Vector2(-13, 0) * s, Vector2(20, 9) * s), skin)
	ci.draw_arc(head, 12.0 * s, PI * 0.95, TAU + PI * 0.05, 20, outline, 1.5 * s, true)
	ci.draw_line(head + Vector2(-10, -4) * s, head + Vector2(2, -6) * s, outline, 3.0 * s, true)
	ci.draw_circle(head + Vector2(-6, -1) * s, 2.0 * s, _a(Color(1.0, 0.25, 0.15), alpha))
	ci.draw_line(head + Vector2(-2, -12) * s, head + Vector2(-4, 4) * s, paint, 2.5 * s, true)
	for tusk_x in [-11.0, -2.0]:
		ci.draw_colored_polygon(PackedVector2Array([
			head + Vector2(tusk_x, 8) * s, head + Vector2(tusk_x + 2.5, 1) * s,
			head + Vector2(tusk_x + 4, 8) * s,
		]), _a(Color(0.96, 0.93, 0.82), alpha))

	# Front arm holding the axe forward.
	var hand := feet + Vector2(-30, -40) * s
	ci.draw_line(feet + Vector2(-20, -58) * s, hand, skin, 9.0 * s, true)
	ci.draw_line(hand + Vector2(4, 22) * s, hand + Vector2(-4, -36) * s, _a(WOOD, alpha), 4.0 * s, true)
	var blade_root := hand + Vector2(-3, -28) * s
	var blade := PackedVector2Array([
		blade_root + Vector2(0, -8) * s, blade_root + Vector2(-16, -16) * s,
		blade_root + Vector2(-20, 0) * s, blade_root + Vector2(-16, 14) * s,
		blade_root + Vector2(0, 6) * s,
	])
	ci.draw_colored_polygon(blade, _a(STEEL, alpha))
	_draw_outline(ci, blade, outline, s)
	ci.draw_circle(hand, 5.0 * s, skin)


## Closed dark outline that keeps silhouettes readable on any terrain.
static func _draw_outline(ci: CanvasItem, shape: PackedVector2Array, color: Color, s: float) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	ci.draw_polyline(closed, color, 1.5 * s, true)


static func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)
