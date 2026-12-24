class_name PlaceholderArt
extends RefCounted
## Original procedural placeholder art drawn with CanvasItem primitives.
##
## Used by battlefield units, card portraits and placement previews until
## final sprites exist, so every placeholder shares one consistent style and
## correct proportions. Works on both Node2D and Control canvas items.
## Defenders face right, enemies face left. Every style has its own
## silhouette so roles can be told apart at a glance.

## Height of a standard figure at scale 1.0, in pixels.
const FIGURE_HEIGHT := 84.0

const SKIN := Color(0.95, 0.86, 0.72)
const ORC_SKIN := Color(0.42, 0.56, 0.28)
const OUTLINE := Color(0.08, 0.06, 0.1)
const WOOD := Color(0.45, 0.3, 0.17)
const STEEL := Color(0.62, 0.64, 0.68)
const LEATHER := Color(0.12, 0.1, 0.1)
const BONE := Color(0.96, 0.93, 0.82)
const GOLD := Color(0.95, 0.78, 0.3)
const FUR := Color(0.32, 0.3, 0.33)

const ELF_VARIANTS := {
	&"elf_caster": &"caster", &"elf_rune_mage": &"rune_mage", &"elf_frost_seer": &"frost",
	&"elf_sun_priestess": &"sun", &"elf_summoner": &"summoner", &"elf_moon_seer": &"moon",
	&"elf_archmage": &"archmage",
}
const ORC_VARIANTS := {
	&"orc_warrior": &"warrior", &"orc_shieldbearer": &"shieldbearer", &"orc_berserker": &"berserker",
	&"orc_shaman": &"shaman", &"orc_axe_thrower": &"axe_thrower", &"orc_drummer": &"drummer",
	&"orc_brute": &"brute", &"orc_chieftain": &"chieftain",
}


## Draws a figure of the given [param style] with its feet at [param feet].
## [param broken] hides breakable gear (a shield that was destroyed).
static func draw_figure(ci: CanvasItem, style: StringName, feet: Vector2, s: float,
		tint: Color, accent: Color, alpha := 1.0, broken := false) -> void:
	if ELF_VARIANTS.has(style):
		draw_elf(ci, feet, s, tint, accent, alpha, ELF_VARIANTS[style])
	elif ORC_VARIANTS.has(style):
		draw_orc(ci, feet, s, tint, accent, alpha, ORC_VARIANTS[style], broken)
	else:
		match style:
			&"elf_grove_guardian":
				draw_grove_guardian(ci, feet, s, tint, accent, alpha)
			&"spirit_wolf":
				draw_spirit_wolf(ci, feet, s, tint, accent, alpha)
			&"orc_wolf_rider":
				draw_wolf_rider(ci, feet, s, tint, accent, alpha)
			_:
				draw_elf(ci, feet, s, tint, accent, alpha, &"caster")


## Shadow radius matching [method draw_figure] for a style (at scale 1).
static func shadow_radius(style: StringName) -> float:
	match style:
		&"orc_wolf_rider":
			return 44.0
		&"elf_grove_guardian", &"orc_brute", &"orc_chieftain":
			return 38.0
		&"spirit_wolf":
			return 30.0
	return 34.0 if ORC_VARIANTS.has(style) else 26.0


## Soft elliptical shadow under a figure.
static func draw_shadow(ci: CanvasItem, feet: Vector2, radius: float, alpha := 0.35) -> void:
	ci.draw_set_transform(feet, 0.0, Vector2(1.0, 0.32))
	ci.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha))
	ci.draw_set_transform(Vector2.ZERO)


# --- Elves -------------------------------------------------------------------

## Elven caster: robe, pointed ears and a staff. The [param variant] picks the
## headwear and the staff ornament (and extras such as a halo or antlers).
static func draw_elf(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0, variant: StringName = &"caster") -> void:
	var robe := _a(tint, alpha)
	var robe_dark := _a(tint.darkened(0.35), alpha)
	var trim := _a(accent, alpha)
	var skin := _a(SKIN, alpha)
	var outline := _a(OUTLINE, alpha)
	var head := feet + Vector2(0, -62) * s

	# Behind the body: halo, hair, archmage runes.
	if variant == &"sun":
		ci.draw_circle(head, 20.0 * s, _a(Color(accent, 0.25), alpha))
		ci.draw_arc(head, 19.0 * s, 0.0, TAU, 28, _a(Color(accent, 0.9), alpha), 2.5 * s, true)
		ci.draw_colored_polygon(PackedVector2Array([
			head + Vector2(-11, -4) * s, head + Vector2(11, -4) * s,
			head + Vector2(13, 26) * s, head + Vector2(-13, 26) * s,
		]), _a(Color(0.98, 0.9, 0.62), alpha))
	elif variant == &"archmage":
		for i in 3:
			var p := feet + Vector2(-30 + i * 6, -30 - i * 16) * s
			ci.draw_circle(p, 4.5 * s, _a(Color(accent, 0.35), alpha))
			ci.draw_circle(p, 2.2 * s, trim)

	_draw_staff(ci, feet, s, accent, alpha, variant)

	# Robe (trapezoid) with darker back fold and trim.
	var wide := 27.0 if variant == &"archmage" else 23.0
	var hem_left := feet + Vector2(-wide, 0) * s
	var hem_right := feet + Vector2(wide, 0) * s
	var shoulder_left := feet + Vector2(-12, -50) * s
	var shoulder_right := feet + Vector2(12, -50) * s
	var robe_shape := PackedVector2Array([hem_left, hem_right, shoulder_right, shoulder_left])
	ci.draw_colored_polygon(robe_shape, robe)
	ci.draw_colored_polygon(PackedVector2Array([
		feet + Vector2(2, 0) * s, hem_right, shoulder_right, feet + Vector2(4, -50) * s,
	]), robe_dark)
	ci.draw_line(hem_left + Vector2(2, -3) * s, hem_right + Vector2(-2, -3) * s, trim, 4.0 * s, true)
	if variant == &"archmage" or variant == &"sun":
		# Long front stole.
		ci.draw_line(feet + Vector2(-4, -48) * s, feet + Vector2(-6, -4) * s, trim, 4.0 * s, true)
	_draw_outline(ci, robe_shape, outline, s)
	if variant == &"archmage":
		ci.draw_colored_polygon(PackedVector2Array([
			feet + Vector2(-17, -54) * s, feet + Vector2(17, -54) * s,
			feet + Vector2(10, -44) * s, feet + Vector2(-10, -44) * s,
		]), _a(GOLD, alpha))
	# Belt and hand holding the staff.
	ci.draw_line(feet + Vector2(-15, -27) * s, feet + Vector2(15, -27) * s, trim, 3.0 * s, true)
	ci.draw_circle(feet + Vector2(23, -34) * s, 4.5 * s, skin)

	# Head: pointed ears, face, headwear.
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-8, -2) * s, head + Vector2(-21, -9) * s, head + Vector2(-9, 4) * s,
	]), skin)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(8, -2) * s, head + Vector2(21, -9) * s, head + Vector2(9, 4) * s,
	]), skin)
	ci.draw_circle(head, 11.0 * s, skin)
	ci.draw_arc(head, 11.0 * s, 0.0, TAU, 24, outline, 1.5 * s, true)
	_draw_elf_headwear(ci, head, s, robe_dark, trim, outline, alpha, variant)
	# Eyes.
	ci.draw_circle(head + Vector2(-4, 1) * s, 1.8 * s, outline)
	ci.draw_circle(head + Vector2(4, 1) * s, 1.8 * s, outline)


static func _draw_staff(ci: CanvasItem, feet: Vector2, s: float, accent: Color, alpha: float,
		variant: StringName) -> void:
	var trim := _a(accent, alpha)
	var staff_bottom := feet + Vector2(21, 2) * s
	var staff_top := feet + Vector2(27, -80) * s
	ci.draw_line(staff_bottom, staff_top, _a(WOOD, alpha), 4.0 * s, true)
	ci.draw_circle(staff_top, 11.0 * s, _a(Color(accent, 0.28), alpha))
	match variant:
		&"frost":
			for shard in [Vector2(0, -16), Vector2(-9, -8), Vector2(9, -9)]:
				var tip: Vector2 = staff_top + shard * s
				ci.draw_colored_polygon(PackedVector2Array([
					staff_top + Vector2(-3, 2) * s, tip, staff_top + Vector2(3, 2) * s,
				]), trim)
			ci.draw_circle(staff_top, 3.5 * s, _a(Color.WHITE, alpha))
		&"sun":
			for i in 8:
				var dir := Vector2.from_angle(i * TAU / 8.0)
				ci.draw_line(staff_top + dir * 8.0 * s, staff_top + dir * 14.0 * s, trim, 2.0 * s, true)
			ci.draw_circle(staff_top, 7.0 * s, trim)
		&"summoner":
			ci.draw_circle(staff_top, 7.0 * s, trim)
			ci.draw_arc(staff_top, 11.0 * s, 0.5, 4.2, 16, _a(Color.WHITE, 0.8 * alpha), 2.0 * s, true)
			var wisp := staff_top + Vector2(14, 12) * s
			ci.draw_circle(wisp, 4.0 * s, _a(Color(accent, 0.7), alpha))
		&"moon":
			ci.draw_circle(staff_top, 9.0 * s, trim)
			ci.draw_circle(staff_top + Vector2(4, -3) * s, 8.0 * s, _a(Color(0.08, 0.08, 0.2), alpha))
			ci.draw_circle(staff_top + Vector2(-12, -10) * s, 1.6 * s, trim)
			ci.draw_circle(staff_top + Vector2(10, 8) * s, 1.3 * s, trim)
		&"archmage":
			ci.draw_circle(staff_top, 9.0 * s, trim)
			ci.draw_circle(staff_top, 4.0 * s, _a(Color.WHITE, alpha))
			for i in 3:
				var mark := staff_top + Vector2.from_angle(i * TAU / 3.0 - 0.5) * 16.0 * s
				ci.draw_circle(mark, 2.6 * s, trim)
		_:
			if variant == &"rune_mage":
				ci.draw_arc(staff_top, 15.0 * s, 0.0, TAU, 28, _a(Color(accent, 0.8), alpha), 2.0 * s, true)
				for i in 4:
					var mark := staff_top + Vector2.from_angle(i * TAU / 4.0 + 0.4) * 15.0 * s
					ci.draw_circle(mark, 2.2 * s, trim)
			ci.draw_colored_polygon(PackedVector2Array([
				staff_top + Vector2(0, -9) * s, staff_top + Vector2(6, 0) * s,
				staff_top + Vector2(0, 8) * s, staff_top + Vector2(-6, 0) * s,
			]), trim)


static func _draw_elf_headwear(ci: CanvasItem, head: Vector2, s: float, robe_dark: Color,
		trim: Color, outline: Color, alpha: float, variant: StringName) -> void:
	var hood := PackedVector2Array([
		head + Vector2(-13, 4) * s, head + Vector2(-12, -8) * s,
		head + Vector2(0, -21) * s, head + Vector2(12, -8) * s,
		head + Vector2(13, 4) * s, head + Vector2(8, -6) * s,
		head + Vector2(-8, -6) * s,
	])
	match variant:
		&"rune_mage":
			var hat := PackedVector2Array([
				head + Vector2(-19, -5) * s, head + Vector2(19, -5) * s,
				head + Vector2(9, -10) * s, head + Vector2(4, -34) * s,
				head + Vector2(-6, -27) * s, head + Vector2(-9, -10) * s,
			])
			ci.draw_colored_polygon(hat, robe_dark)
			_draw_outline(ci, hat, outline, s)
			ci.draw_line(head + Vector2(-9, -8) * s, head + Vector2(9, -8) * s, trim, 2.5 * s, true)
		&"archmage":
			var hat := PackedVector2Array([
				head + Vector2(-21, -5) * s, head + Vector2(21, -5) * s,
				head + Vector2(8, -12) * s, head + Vector2(-2, -46) * s, head + Vector2(-8, -12) * s,
			])
			ci.draw_colored_polygon(hat, robe_dark)
			_draw_outline(ci, hat, outline, s)
			ci.draw_line(head + Vector2(-8, -10) * s, head + Vector2(8, -10) * s, _a(GOLD, alpha), 3.0 * s, true)
			ci.draw_circle(head + Vector2(-1, -24) * s, 2.5 * s, trim)
			ci.draw_circle(head + Vector2(2, -34) * s, 1.8 * s, trim)
		&"sun":
			ci.draw_arc(head, 11.5 * s, PI * 1.1, PI * 1.9, 14, trim, 3.0 * s, true)
			ci.draw_circle(head + Vector2(0, -11) * s, 2.8 * s, trim)
		_:
			ci.draw_colored_polygon(hood, robe_dark)
			_draw_outline(ci, hood, outline, s)
			match variant:
				&"frost":
					for x in [-7.0, 0.0, 7.0]:
						ci.draw_colored_polygon(PackedVector2Array([
							head + Vector2(x - 3, -12 + absf(x) * 0.5) * s,
							head + Vector2(x, -24 + absf(x)) * s,
							head + Vector2(x + 3, -12 + absf(x) * 0.5) * s,
						]), trim)
				&"summoner":
					for side in [-1.0, 1.0]:
						var root := head + Vector2(side * 9, -12) * s
						var tip := root + Vector2(side * 10, -16) * s
						ci.draw_line(root, tip, _a(BONE, alpha), 2.5 * s, true)
						ci.draw_line(root + Vector2(side * 5, -8) * s, root + Vector2(side * 13, -6) * s,
							_a(BONE, alpha), 2.0 * s, true)
				&"moon":
					ci.draw_circle(head + Vector2(0, -9) * s, 3.5 * s, trim)
					ci.draw_circle(head + Vector2(1.5, -10) * s, 3.0 * s, robe_dark)


## Ancient grove guardian (tank): a living tree trunk with a leafy crown,
## glowing eyes and branch arms. [param tint] is the bark colour.
static func draw_grove_guardian(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var bark := _a(tint, alpha)
	var bark_dark := _a(tint.darkened(0.35), alpha)
	var leaves := _a(Color(0.25, 0.58, 0.28), alpha)
	var leaves_light := _a(Color(0.4, 0.72, 0.35), alpha)
	var outline := _a(OUTLINE, alpha)
	var glow := _a(accent, alpha)
	# Roots.
	for x in [-26.0, -12.0, 14.0, 28.0]:
		ci.draw_line(feet + Vector2(x * 0.6, -6) * s, feet + Vector2(x, 2) * s, bark_dark, 6.0 * s, true)
	# Trunk.
	var trunk := PackedVector2Array([
		feet + Vector2(-24, 0) * s, feet + Vector2(24, 0) * s, feet + Vector2(21, -58) * s,
		feet + Vector2(-21, -58) * s,
	])
	ci.draw_colored_polygon(trunk, bark)
	ci.draw_colored_polygon(PackedVector2Array([
		feet + Vector2(6, 0) * s, feet + Vector2(24, 0) * s, feet + Vector2(21, -58) * s,
		feet + Vector2(8, -58) * s,
	]), bark_dark)
	for x in [-12.0, 2.0, 14.0]:
		ci.draw_line(feet + Vector2(x, -4) * s, feet + Vector2(x + 2, -40) * s, bark_dark, 2.0 * s, true)
	_draw_outline(ci, trunk, outline, s)
	# Branch arms.
	ci.draw_line(feet + Vector2(-20, -40) * s, feet + Vector2(-36, -54) * s, bark, 7.0 * s, true)
	ci.draw_line(feet + Vector2(20, -38) * s, feet + Vector2(36, -30) * s, bark, 7.0 * s, true)
	ci.draw_circle(feet + Vector2(-38, -58) * s, 7.0 * s, leaves)
	# Leafy crown.
	for c in [Vector2(-18, -66), Vector2(18, -66), Vector2(0, -78), Vector2(-8, -64), Vector2(10, -72)]:
		ci.draw_circle(feet + c * s, 14.0 * s, leaves)
	ci.draw_circle(feet + Vector2(-6, -80) * s, 7.0 * s, leaves_light)
	ci.draw_circle(feet + Vector2(14, -70) * s, 6.0 * s, leaves_light)
	# Face.
	ci.draw_circle(feet + Vector2(-7, -42) * s, 4.0 * s, _a(Color(0, 0, 0, 0.6), alpha))
	ci.draw_circle(feet + Vector2(9, -42) * s, 4.0 * s, _a(Color(0, 0, 0, 0.6), alpha))
	ci.draw_circle(feet + Vector2(-7, -42) * s, 2.4 * s, glow)
	ci.draw_circle(feet + Vector2(9, -42) * s, 2.4 * s, glow)
	ci.draw_line(feet + Vector2(-5, -28) * s, feet + Vector2(8, -29) * s, bark_dark, 3.0 * s, true)


## Translucent spirit wolf facing right (summoned creature).
static func draw_spirit_wolf(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var body := _a(Color(tint, 0.8), alpha)
	var light := _a(Color(1, 1, 1, 0.45), alpha)
	var glow := _a(accent, alpha)
	# Legs.
	for x in [-16.0, -8.0, 10.0, 18.0]:
		ci.draw_line(feet + Vector2(x, -18) * s, feet + Vector2(x, 0) * s, body, 5.0 * s, true)
	# Tail.
	ci.draw_colored_polygon(PackedVector2Array([
		feet + Vector2(-20, -30) * s, feet + Vector2(-38, -40) * s,
		feet + Vector2(-34, -30) * s, feet + Vector2(-20, -24) * s,
	]), body)
	# Body.
	ci.draw_set_transform(feet + Vector2(0, -27) * s, 0.0, Vector2(1.0, 0.55))
	ci.draw_circle(Vector2.ZERO, 22.0 * s, body)
	ci.draw_set_transform(Vector2.ZERO)
	# Head with ears and snout.
	var head := feet + Vector2(24, -40) * s
	ci.draw_circle(head, 10.0 * s, body)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(4, -2) * s, head + Vector2(18, 3) * s, head + Vector2(4, 7) * s,
	]), body)
	for ear_x in [-5.0, 3.0]:
		ci.draw_colored_polygon(PackedVector2Array([
			head + Vector2(ear_x - 3, -6) * s, head + Vector2(ear_x, -17) * s,
			head + Vector2(ear_x + 3, -6) * s,
		]), body)
	ci.draw_line(feet + Vector2(-14, -36) * s, feet + Vector2(14, -38) * s, light, 3.0 * s, true)
	ci.draw_circle(head + Vector2(3, -2) * s, 2.2 * s, glow)


# --- Orcs --------------------------------------------------------------------

## Hulking orc facing left. Shared body (legs, loincloth in [param tint],
## torso, tusked head, war paint in [param accent]); the [param variant] adds
## its gear and weapon so each orc type has a distinct silhouette.
static func draw_orc(ci: CanvasItem, feet: Vector2, s: float, tint: Color, accent: Color,
		alpha := 1.0, variant: StringName = &"warrior", broken := false) -> void:
	var skin := _a(ORC_SKIN, alpha)
	var skin_dark := _a(ORC_SKIN.darkened(0.3), alpha)
	var cloth := _a(tint, alpha)
	var leather := _a(LEATHER, alpha)
	var outline := _a(OUTLINE, alpha)
	var paint := _a(accent, alpha)
	var hunch := 8.0 if variant == &"shaman" else 0.0
	var bulk := 6.0 if variant == &"brute" or variant == &"chieftain" else 0.0

	if variant == &"chieftain":
		# Cape behind the body.
		ci.draw_colored_polygon(PackedVector2Array([
			feet + Vector2(-18, -62) * s, feet + Vector2(26, -60) * s,
			feet + Vector2(38, -4) * s, feet + Vector2(10, 0) * s,
		]), _a(tint.darkened(0.25), alpha))
	# Legs.
	ci.draw_rect(Rect2(feet + Vector2(-16 - bulk * 0.5, -22) * s, Vector2(12 + bulk * 0.5, 22) * s), leather)
	ci.draw_rect(Rect2(feet + Vector2(4, -22) * s, Vector2(12 + bulk * 0.5, 22) * s), leather)
	# Loincloth (a long robe for the shaman).
	var cloth_bottom := -2.0 if variant == &"shaman" else -10.0
	var cloth_shape := PackedVector2Array([
		feet + Vector2(-20 - bulk, -30) * s, feet + Vector2(20 + bulk, -30) * s,
		feet + Vector2(14, cloth_bottom) * s, feet + Vector2(-14, cloth_bottom) * s,
	])
	ci.draw_colored_polygon(cloth_shape, cloth)
	# Back arm.
	ci.draw_line(feet + Vector2(16, -56 + hunch) * s, feet + Vector2(22, -32) * s, skin_dark, 9.0 * s, true)
	if variant == &"berserker":
		_draw_axe(ci, feet + Vector2(24, -30) * s, s, alpha, true)
	# Torso: broad shoulders, narrow waist.
	var torso := PackedVector2Array([
		feet + Vector2(-20 - bulk, -28) * s, feet + Vector2(20 + bulk, -28) * s,
		feet + Vector2(28 + bulk, -62 + hunch) * s, feet + Vector2(-26 - bulk, -64 + hunch) * s,
	])
	ci.draw_colored_polygon(torso, skin)
	if variant == &"berserker":
		for y in [-50.0, -42.0]:
			ci.draw_line(feet + Vector2(-14, y) * s, feet + Vector2(12, y + 4) * s, paint, 3.0 * s, true)
	elif variant == &"shaman":
		for i in 4:
			ci.draw_circle(feet + Vector2(-14 + i * 8, -52 + hunch + i * 1.5) * s, 2.6 * s, _a(BONE, alpha))
	elif variant == &"chieftain":
		ci.draw_line(feet + Vector2(-20, -58) * s, feet + Vector2(20, -56) * s, _a(GOLD, alpha), 4.0 * s, true)
	else:
		ci.draw_line(feet + Vector2(22, -60) * s, feet + Vector2(-16, -30) * s, leather, 6.0 * s, true)
	_draw_outline(ci, torso, outline, s)
	if variant == &"drummer":
		var drum := feet + Vector2(-6, -36) * s
		ci.draw_circle(drum, 15.0 * s, cloth)
		ci.draw_circle(drum, 11.0 * s, _a(BONE, alpha))
		ci.draw_arc(drum, 15.0 * s, 0.0, TAU, 24, outline, 1.5 * s, true)
	# Pauldron (warriors, shieldbearers, throwers, chieftain).
	if variant in [&"warrior", &"shieldbearer", &"axe_thrower", &"chieftain", &"brute"]:
		var pauldron := feet + Vector2(-22 - bulk, -62) * s
		ci.draw_circle(pauldron, (10.0 + bulk * 0.5) * s, leather if variant != &"chieftain" else _a(STEEL, alpha))
		ci.draw_colored_polygon(PackedVector2Array([
			pauldron + Vector2(-5, -6) * s, pauldron + Vector2(-2, -18) * s, pauldron + Vector2(3, -7) * s,
		]), _a(STEEL, alpha))

	# Head pushed forward (left), heavy jaw, tusks, war paint.
	var head := feet + Vector2(-8 - hunch * 0.6, -74 + hunch * 1.4) * s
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
		]), _a(BONE, alpha))
	_draw_orc_headgear(ci, head, s, tint, accent, alpha, variant)

	# Front arm and weapon.
	var hand := feet + Vector2(-30 - bulk, -40) * s
	match variant:
		&"shieldbearer":
			ci.draw_line(feet + Vector2(-20, -58) * s, hand, skin, 9.0 * s, true)
			if broken:
				ci.draw_line(hand + Vector2(0, 4) * s, hand + Vector2(-14, -16) * s, _a(STEEL, alpha), 4.0 * s, true)
			else:
				var center := feet + Vector2(-34, -40) * s
				ci.draw_circle(center, 22.0 * s, _a(WOOD, alpha))
				ci.draw_arc(center, 22.0 * s, 0.0, TAU, 28, _a(STEEL, alpha), 4.0 * s, true)
				ci.draw_circle(center, 6.0 * s, _a(STEEL, alpha))
				ci.draw_line(center + Vector2(0, -18) * s, center + Vector2(0, 18) * s, _a(WOOD.darkened(0.3), alpha), 2.0 * s, true)
				ci.draw_arc(center, 23.0 * s, 0.0, TAU, 28, outline, 1.5 * s, true)
		&"axe_thrower":
			var raised := feet + Vector2(-22, -84) * s
			ci.draw_line(feet + Vector2(-20, -58) * s, raised, skin, 9.0 * s, true)
			_draw_axe(ci, raised, s * 0.75, alpha, false)
			ci.draw_circle(raised, 5.0 * s, skin)
			for x in [-12.0, 6.0]:
				_draw_axe(ci, feet + Vector2(x, -24) * s, s * 0.45, alpha, false)
		&"drummer":
			for stick in [Vector2(-28, -64), Vector2(8, -66)]:
				var grip: Vector2 = feet + stick * s
				ci.draw_line(feet + Vector2(-18, -56) * s, grip, skin, 8.0 * s, true)
				ci.draw_line(grip, grip + Vector2(10, 18) * s, _a(WOOD, alpha), 3.0 * s, true)
				ci.draw_circle(grip + Vector2(10, 18) * s, 3.0 * s, _a(BONE, alpha))
		&"shaman":
			ci.draw_line(feet + Vector2(-20, -50) * s, hand, skin, 9.0 * s, true)
			ci.draw_line(hand + Vector2(2, 40) * s, hand + Vector2(-2, -46) * s, _a(WOOD, alpha), 3.5 * s, true)
			var skull := hand + Vector2(-2, -50) * s
			ci.draw_circle(skull, 9.0 * s, _a(Color(accent, 0.3), alpha))
			ci.draw_circle(skull, 6.0 * s, _a(BONE, alpha))
			ci.draw_circle(skull + Vector2(-2, -1) * s, 1.6 * s, paint)
			ci.draw_circle(skull + Vector2(2, -1) * s, 1.6 * s, paint)
			ci.draw_circle(hand, 5.0 * s, skin)
		&"brute":
			ci.draw_line(feet + Vector2(-20, -58) * s, hand, skin, 11.0 * s, true)
			var club_top := hand + Vector2(-12, -40) * s
			ci.draw_line(hand + Vector2(4, 12) * s, club_top, _a(WOOD, alpha), 9.0 * s, true)
			ci.draw_circle(club_top, 10.0 * s, _a(WOOD.darkened(0.15), alpha))
			for i in 5:
				var dir := Vector2.from_angle(i * TAU / 5.0 - 0.6)
				ci.draw_line(club_top + dir * 8.0 * s, club_top + dir * 15.0 * s, _a(STEEL, alpha), 2.5 * s, true)
			ci.draw_circle(hand, 6.0 * s, skin)
		&"chieftain":
			ci.draw_line(feet + Vector2(-20, -58) * s, hand, skin, 10.0 * s, true)
			var blade := PackedVector2Array([
				hand + Vector2(-2, -4) * s, hand + Vector2(-12, -58) * s,
				hand + Vector2(-26, -62) * s, hand + Vector2(-20, -6) * s,
			])
			ci.draw_colored_polygon(blade, _a(STEEL, alpha))
			ci.draw_line(hand + Vector2(-8, -8) * s, hand + Vector2(-16, -56) * s, _a(Color.WHITE, 0.6 * alpha), 1.5 * s, true)
			_draw_outline(ci, blade, outline, s)
			ci.draw_line(hand + Vector2(-26, -4) * s, hand + Vector2(4, -6) * s, _a(GOLD, alpha), 4.0 * s, true)
			ci.draw_circle(hand, 5.5 * s, skin)
		_:
			ci.draw_line(feet + Vector2(-20, -58) * s, hand, skin, 9.0 * s, true)
			_draw_axe(ci, hand, s, alpha, false)
			ci.draw_circle(hand, 5.0 * s, skin)


static func _draw_orc_headgear(ci: CanvasItem, head: Vector2, s: float, tint: Color,
		accent: Color, alpha: float, variant: StringName) -> void:
	var outline := _a(OUTLINE, alpha)
	match variant:
		&"shieldbearer":
			var helm := PackedVector2Array([
				head + Vector2(-13, -3) * s, head + Vector2(-10, -13) * s, head + Vector2(0, -16) * s,
				head + Vector2(11, -12) * s, head + Vector2(13, -2) * s,
			])
			ci.draw_colored_polygon(helm, _a(STEEL, alpha))
			_draw_outline(ci, helm, outline, s)
		&"berserker":
			for i in 5:
				var base := head + Vector2(-8 + i * 4, -11 + absf(i - 2) * 0.8) * s
				ci.draw_colored_polygon(PackedVector2Array([
					base + Vector2(-2, 0) * s, base + Vector2(0, -9) * s, base + Vector2(2, 0) * s,
				]), _a(accent, alpha))
		&"shaman":
			for i in 3:
				var base := head + Vector2(-4 + i * 5, -11) * s
				var tip := base + Vector2(-3 + i * 3, -16) * s
				ci.draw_line(base, tip, _a([accent, BONE, tint][i], alpha), 4.0 * s, true)
		&"axe_thrower":
			ci.draw_line(head + Vector2(-12, -6) * s, head + Vector2(12, -7) * s, _a(tint, alpha), 4.0 * s, true)
			ci.draw_line(head + Vector2(12, -7) * s, head + Vector2(20, -2) * s, _a(tint, alpha), 3.0 * s, true)
		&"drummer":
			ci.draw_circle(head + Vector2(2, -12) * s, 4.0 * s, _a(tint, alpha))
		&"chieftain":
			var helm := PackedVector2Array([
				head + Vector2(-13, -2) * s, head + Vector2(-11, -13) * s, head + Vector2(0, -17) * s,
				head + Vector2(11, -13) * s, head + Vector2(13, -2) * s,
			])
			ci.draw_colored_polygon(helm, _a(STEEL.darkened(0.2), alpha))
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([
					head + Vector2(side * 10, -10) * s, head + Vector2(side * 24, -26) * s,
					head + Vector2(side * 13, -6) * s,
				]), _a(BONE, alpha))
			ci.draw_circle(head + Vector2(0, -14) * s, 2.5 * s, _a(GOLD, alpha))
			_draw_outline(ci, helm, outline, s)


static func _draw_axe(ci: CanvasItem, hand: Vector2, s: float, alpha: float, backward: bool) -> void:
	var flip := -1.0 if backward else 1.0
	ci.draw_line(hand + Vector2(4 * flip, 22) * s, hand + Vector2(-4 * flip, -36) * s, _a(WOOD, alpha), 4.0 * s, true)
	var blade_root := hand + Vector2(-3 * flip, -28) * s
	var blade := PackedVector2Array([
		blade_root + Vector2(0, -8) * s, blade_root + Vector2(-16 * flip, -16) * s,
		blade_root + Vector2(-20 * flip, 0) * s, blade_root + Vector2(-16 * flip, 14) * s,
		blade_root + Vector2(0, 6) * s,
	])
	ci.draw_colored_polygon(blade, _a(STEEL, alpha))
	_draw_outline(ci, blade, _a(OUTLINE, alpha), s)


## Orc rider on a big grey wolf, both facing left, with a short spear.
static func draw_wolf_rider(ci: CanvasItem, feet: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var fur := _a(FUR, alpha)
	var fur_dark := _a(FUR.darkened(0.35), alpha)
	var outline := _a(OUTLINE, alpha)
	var skin := _a(ORC_SKIN, alpha)
	# Wolf legs.
	for x in [-24.0, -14.0, 14.0, 24.0]:
		ci.draw_line(feet + Vector2(x, -20) * s, feet + Vector2(x - 3, 0) * s, fur_dark, 6.0 * s, true)
	# Tail.
	ci.draw_colored_polygon(PackedVector2Array([
		feet + Vector2(28, -32) * s, feet + Vector2(48, -44) * s,
		feet + Vector2(44, -32) * s, feet + Vector2(28, -26) * s,
	]), fur)
	# Wolf body.
	ci.draw_set_transform(feet + Vector2(0, -30) * s, 0.0, Vector2(1.0, 0.5))
	ci.draw_circle(Vector2.ZERO, 30.0 * s, fur)
	ci.draw_arc(Vector2.ZERO, 30.0 * s, 0.0, TAU, 32, outline, 2.5 * s, true)
	ci.draw_set_transform(Vector2.ZERO)
	# Wolf head with open jaws and ears.
	var head := feet + Vector2(-32, -40) * s
	ci.draw_circle(head, 11.0 * s, fur)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-4, -4) * s, head + Vector2(-20, 0) * s, head + Vector2(-4, 4) * s,
	]), fur)
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-4, 5) * s, head + Vector2(-17, 9) * s, head + Vector2(-2, 9) * s,
	]), fur_dark)
	for ear_x in [-2.0, 6.0]:
		ci.draw_colored_polygon(PackedVector2Array([
			head + Vector2(ear_x - 3, -7) * s, head + Vector2(ear_x, -18) * s,
			head + Vector2(ear_x + 3, -7) * s,
		]), fur_dark)
	ci.draw_circle(head + Vector2(-4, -3) * s, 2.0 * s, _a(accent, alpha))
	# Saddle cloth.
	ci.draw_rect(Rect2(feet + Vector2(-10, -46) * s, Vector2(22, 10) * s), _a(tint, alpha))
	# Rider torso and head.
	var torso := PackedVector2Array([
		feet + Vector2(-10, -44) * s, feet + Vector2(10, -44) * s,
		feet + Vector2(12, -70) * s, feet + Vector2(-12, -72) * s,
	])
	ci.draw_colored_polygon(torso, skin)
	_draw_outline(ci, torso, outline, s)
	var rider_head := feet + Vector2(-4, -80) * s
	ci.draw_circle(rider_head, 9.0 * s, skin)
	ci.draw_arc(rider_head, 9.0 * s, PI, TAU, 14, outline, 1.5 * s, true)
	ci.draw_circle(rider_head + Vector2(-4, -1) * s, 1.6 * s, _a(Color(1.0, 0.25, 0.15), alpha))
	ci.draw_colored_polygon(PackedVector2Array([
		rider_head + Vector2(-8, 6) * s, rider_head + Vector2(-6, 1) * s, rider_head + Vector2(-4, 6) * s,
	]), _a(BONE, alpha))
	# Spear held forward.
	var hand := feet + Vector2(-16, -60) * s
	ci.draw_line(feet + Vector2(-6, -66) * s, hand, skin, 7.0 * s, true)
	ci.draw_line(hand + Vector2(22, 4) * s, hand + Vector2(-34, -6) * s, _a(WOOD, alpha), 3.5 * s, true)
	ci.draw_colored_polygon(PackedVector2Array([
		hand + Vector2(-34, -10) * s, hand + Vector2(-46, -8) * s, hand + Vector2(-34, -2) * s,
	]), _a(STEEL, alpha))


## Closed dark outline that keeps silhouettes readable on any terrain.
static func _draw_outline(ci: CanvasItem, shape: PackedVector2Array, color: Color, s: float) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	ci.draw_polyline(closed, color, 1.5 * s, true)


static func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)
