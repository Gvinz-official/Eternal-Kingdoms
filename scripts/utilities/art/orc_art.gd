class_name OrcArt
extends RefCounted
## Procedural cartoon orcs (face left): a barrel torso on short legs, a big
## underbite with tusks, angry brows and war paint. The variant adds gear
## and a weapon so each orc type reads at a glance.
## Variants: warrior, shieldbearer, berserker, shaman, axe_thrower, drummer,
## brute, chieftain; plus the wolf rider.

const K := preload("res://scripts/utilities/art/art_kit.gd")
const BEASTS := preload("res://scripts/utilities/art/beast_art.gd")

const SKIN := Color(0.45, 0.6, 0.3)
const PANTS := Color(0.27, 0.2, 0.15)
const LEATHER := Color(0.36, 0.24, 0.15)
const BOOT := Color(0.2, 0.15, 0.12)
const STEEL := Color(0.66, 0.68, 0.73)
const WOOD := Color(0.5, 0.33, 0.18)
const BONE := Color(0.96, 0.93, 0.82)
const GOLD := Color(0.98, 0.78, 0.28)
const FUR := Color(0.5, 0.42, 0.34)
const EYE := Color(1.0, 0.86, 0.25)


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName, broken := false) -> void:
	# The Frost Chieftain and the Overlord share the chieftain's frame and
	# add their own gear on top (see _draw_warlord_gear).
	var warlord := StringName()
	if variant in [&"frost_chieftain", &"overlord"]:
		warlord = variant
		variant = &"chieftain"
	if warlord == &"overlord":
		# Great spiked banner pole on the back.
		ci.draw_line(o + Vector2(20, -20) * s, o + Vector2(30, -118) * s, K.a(Color(0.2, 0.15, 0.12), alpha), 4.0 * s, true)
		var flag := K.pts(o, s, [Vector2(30, -116), Vector2(62, -110), Vector2(54, -96), Vector2(62, -82), Vector2(29, -86)])
		K.part(ci, flag, accent.darkened(0.25), alpha, s, o.x + 50 * s)
		_skull(ci, o + Vector2(44, -98) * s, 6.0 * s, Color(0.1, 0.08, 0.08), alpha, s)
	elif warlord == &"frost_chieftain":
		# Icy frost aura behind him.
		K.glow(ci, o + Vector2(0, -50) * s, 60.0 * s, accent, alpha * 0.35)
	var robed := variant in [&"shaman", &"warlock", &"fume_master", &"barrow_reaver"]
	var hunch := 6.0 if robed else 0.0
	var bulk := 6.0 if variant in [&"brute", &"chieftain", &"forge_lord"] else (3.0 if variant in [&"warlock", &"barrow_reaver"] else 0.0)
	if variant == &"rockbreaker":
		bulk = 8.0
	elif variant == &"fume_master":
		bulk = 2.0
	var skin := SKIN.darkened(0.12) if variant == &"brute" else SKIN
	if variant == &"forge_lord":
		skin = Color(0.42, 0.5, 0.3)  # soot-darkened
	elif variant == &"rockbreaker":
		skin = Color(0.46, 0.53, 0.4)  # dusty grey-green
	elif variant == &"fume_master":
		skin = Color(0.56, 0.6, 0.3)  # sulphur-yellowed
	elif variant == &"barrow_reaver":
		skin = Color(0.5, 0.56, 0.46)  # grave-pale

	if variant == &"rockbreaker":
		# A boulder roped to the back, ready to hurl.
		var rock_c := o + Vector2(26, -74) * s
		var rock := PackedVector2Array()
		for i in 10:
			var a := i * TAU / 10.0
			rock.append(rock_c + Vector2(cos(a) * 24.0, sin(a) * 21.0) * (1.0 + 0.08 * sin(i * 2.3)) * s)
		K.part(ci, rock, Color(0.5, 0.48, 0.45), alpha, s, rock_c.x + 8 * s)
		ci.draw_line(rock_c + Vector2(-8, -12) * s, rock_c + Vector2(4, 6) * s, K.a(Color(0.3, 0.29, 0.28), alpha), 1.8 * s, true)
		ci.draw_line(o + Vector2(0, -64) * s, rock_c + Vector2(-14, 14) * s, K.a(LEATHER, alpha), 3.0 * s, true)
		ci.draw_line(o + Vector2(16, -30) * s, rock_c + Vector2(10, 18) * s, K.a(LEATHER, alpha), 3.0 * s, true)
	if variant == &"fume_master":
		# Brass gas tank on the back with a glowing gauge and a hose.
		var tank := K.pts(o, s, [Vector2(10, -72), Vector2(32, -72), Vector2(34, -24), Vector2(8, -24)])
		K.part(ci, tank, Color(0.72, 0.56, 0.26), alpha, s, o.x + 26 * s, 0.3, 0.2)
		for y in [-64.0, -36.0]:
			ci.draw_line(o + Vector2(9, y) * s, o + Vector2(33, y) * s, K.a(Color(0.45, 0.33, 0.15), alpha), 2.4 * s, true)
		K.glow(ci, o + Vector2(21, -50) * s, 12.0 * s, accent, alpha * 0.8)
		K.ball(ci, o + Vector2(21, -50) * s, 5.0 * s, accent, alpha, s)
		for k in 3:
			ci.draw_circle(o + Vector2(24 + k * 3, -80 - k * 8) * s, (3.0 + k * 1.6) * s, K.a(accent, (0.45 - k * 0.12) * alpha))
	if variant == &"barrow_reaver":
		# Tattered grave-shroud cloak.
		var shroud := K.pts(o, s, [Vector2(-18, -64), Vector2(26, -62), Vector2(36, -24), Vector2(40, 1),
			Vector2(30, -6), Vector2(22, 2), Vector2(12, -5), Vector2(2, 1)])
		K.part(ci, shroud, tint.darkened(0.2), alpha, s, o.x + 24 * s)

	if variant == &"chieftain":
		var cape := K.pts(o, s, [Vector2(-14, -62), Vector2(24, -60), Vector2(40, -4), Vector2(28, 1),
			Vector2(16, -3), Vector2(4, 1)])
		K.part(ci, cape, tint.darkened(0.2), alpha, s, o.x + 22 * s)
	if variant == &"shaman":
		var mantle := K.pts(o, s, [Vector2(-22, -60), Vector2(26, -58), Vector2(30, -24), Vector2(-4, -20)])
		K.part(ci, mantle, FUR, alpha, s)
	if variant == &"forge_lord":
		# Chimney-like furnace on the back, glowing through its grate.
		var furnace := K.pts(o, s, [Vector2(10, -68), Vector2(34, -68), Vector2(36, -26), Vector2(8, -26)])
		K.part(ci, furnace, Color(0.28, 0.25, 0.26), alpha, s, o.x + 28 * s)
		for y in [-60.0, -52.0, -44.0]:
			ci.draw_line(o + Vector2(14, y) * s, o + Vector2(30, y) * s, K.a(accent, alpha), 2.6 * s, true)
		K.glow(ci, o + Vector2(22, -52) * s, 16.0 * s, accent, alpha * 0.8)
		var stack := K.pts(o, s, [Vector2(16, -68), Vector2(26, -68), Vector2(27, -86), Vector2(15, -86)])
		K.part(ci, stack, Color(0.22, 0.2, 0.21), alpha, s)
		for k in 3:
			ci.draw_circle(o + Vector2(22 + k * 4, -92 - k * 9) * s, (4.0 + k * 2.0) * s, K.a(Color(0.45, 0.42, 0.42), (0.6 - k * 0.15) * alpha))
	if variant == &"warlock":
		# Ragged blood-red cloak reaching the ground, with a dark lining.
		var cloak := K.pts(o, s, [Vector2(-18, -64), Vector2(26, -62), Vector2(38, -26), Vector2(42, 1),
			Vector2(32, -4), Vector2(24, 2), Vector2(14, -3), Vector2(2, 1)])
		K.part(ci, cloak, tint.darkened(0.15), alpha, s, o.x + 24 * s)
		ci.draw_polyline(K.pts(o, s, [Vector2(42, 1), Vector2(32, -4), Vector2(24, 2), Vector2(14, -3)]),
			K.a(tint.darkened(0.5), alpha), 2.0 * s, true)

	_draw_legs(ci, o, s, bulk, alpha)
	# Back arm.
	var back_shoulder := o + Vector2(18 + bulk, -54 + hunch) * s
	var back_hand := o + Vector2(26 + bulk, -32) * s
	K.stroke(ci, back_shoulder, back_hand, 9.0, skin.darkened(0.2), alpha, s)
	if variant == &"berserker":
		_axe(ci, back_hand, s, alpha, true)
	K.ball(ci, back_hand, 5.5 * s, skin.darkened(0.2), alpha, s, false)

	# Torso.
	var torso := K.pts(o, s, [Vector2(-21 - bulk, -24), Vector2(19 + bulk, -24), Vector2(26 + bulk, -42),
		Vector2(25 + bulk, -60 + hunch), Vector2(8, -66 + hunch), Vector2(-18 - bulk, -64 + hunch),
		Vector2(-27 - bulk, -46)])
	K.part(ci, torso, skin, alpha, s, o.x + 10 * s)
	var muscle := K.a(skin.darkened(0.32), alpha)
	ci.draw_arc(o + Vector2(-10, -50 + hunch) * s, 8.0 * s, 0.3, 2.6, 10, muscle, 1.5 * s, true)
	ci.draw_arc(o + Vector2(6, -50 + hunch) * s, 8.0 * s, 0.5, 2.8, 10, muscle, 1.5 * s, true)
	for y in [-38.0, -32.0]:
		ci.draw_line(o + Vector2(-7, y) * s, o + Vector2(-1, y + 0.5) * s, muscle, 1.3 * s, true)
		ci.draw_line(o + Vector2(3, y + 0.5) * s, o + Vector2(9, y) * s, muscle, 1.3 * s, true)
	_draw_chest_gear(ci, o, s, tint, accent, alpha, variant, hunch, bulk)

	# Belt with a skull buckle, and the loincloth (a long robe for the shaman).
	var belt := K.pts(o, s, [Vector2(-22 - bulk, -29), Vector2(20 + bulk, -29), Vector2(19 + bulk, -22),
		Vector2(-21 - bulk, -22)])
	K.part(ci, belt, LEATHER, alpha, s)
	var cloth_bottom := -1.0 if robed else -8.0
	var cloth := K.pts(o, s, [Vector2(-13, -23), Vector2(9, -23), Vector2(11, cloth_bottom),
		Vector2(1, cloth_bottom + 2), Vector2(-15, cloth_bottom)])
	K.part(ci, cloth, tint, alpha, s, o.x + 2 * s)
	ci.draw_polyline(K.pts(o, s, [Vector2(-12, cloth_bottom - 3), Vector2(-8, cloth_bottom - 6),
		Vector2(-4, cloth_bottom - 3), Vector2(0, cloth_bottom - 6), Vector2(4, cloth_bottom - 3),
		Vector2(8, cloth_bottom - 6)]), K.a(accent, alpha), 1.6 * s, true)
	_skull(ci, o + Vector2(-2, -25.5) * s, 4.2 * s, accent, alpha, s)
	if variant == &"warlock":
		# Robe front panel with glowing runes.
		var panel := K.pts(o, s, [Vector2(-16, -22), Vector2(12, -22), Vector2(15, 0), Vector2(-19, 0)])
		K.part(ci, panel, tint.darkened(0.35), alpha, s, o.x + 4 * s)
		for i in 3:
			var c := o + Vector2(-3, -17 + i * 6) * s
			K.glow(ci, c, 5.0 * s, accent, alpha * 0.6)
			ci.draw_line(c + Vector2(-2.5, -1.5) * s, c + Vector2(2.5, 1.5) * s, K.a(accent, alpha), 1.4 * s, true)
			ci.draw_line(c + Vector2(-2.5, 1.5) * s, c + Vector2(2.5, -1.5) * s, K.a(accent, alpha), 1.4 * s, true)

	if variant in [&"warrior", &"shieldbearer", &"axe_thrower", &"chieftain", &"brute", &"forge_lord", &"rockbreaker"]:
		var plate_color := LEATHER
		if variant == &"forge_lord":
			plate_color = STEEL.darkened(0.35)
		elif variant == &"chieftain":
			plate_color = STEEL
		elif variant == &"rockbreaker":
			plate_color = Color(0.52, 0.5, 0.47)
		_pauldron(ci, o + Vector2(-22 - bulk, -60 + hunch) * s, s * (1.0 + bulk * 0.05), plate_color, alpha)

	var head := o + Vector2(-8 - hunch * 0.6, -71 + hunch * 1.4) * s
	K.occlusion(ci, head + Vector2(4, 16) * s, Vector2(16 + bulk, 5) * s, alpha)
	_draw_head(ci, head, s, skin, tint, accent, alpha, variant)
	_draw_front_arm(ci, o, s, skin, tint, accent, alpha, variant, broken, bulk, hunch)
	if warlord != StringName():
		_draw_warlord_gear(ci, o, s, head, tint, accent, alpha, warlord, bulk)


## Gear over the chieftain frame: a wolf-fur mantle, an icicle crown and a
## frost-rimed blade for the Frost Chieftain; spiked black plate, a horned
## great helm and burning eyes for the Overlord.
static func _draw_warlord_gear(ci: CanvasItem, o: Vector2, s: float, head: Vector2, tint: Color,
		accent: Color, alpha: float, warlord: StringName, bulk: float) -> void:
	if warlord == &"frost_chieftain":
		var mantle := K.pts(o, s, [Vector2(-32 - bulk, -60), Vector2(-20, -70), Vector2(4, -72), Vector2(28 + bulk, -64),
			Vector2(30 + bulk, -52), Vector2(18, -56), Vector2(6, -50), Vector2(-8, -56), Vector2(-22, -50), Vector2(-34 - bulk, -52)])
		K.part(ci, mantle, Color(0.88, 0.9, 0.94), alpha, s, o.x + 14 * s)
		for x in [-24.0, -12.0, 0.0, 12.0, 22.0]:
			ci.draw_line(o + Vector2(x, -66) * s, o + Vector2(x + 2, -58) * s, K.a(Color(0.62, 0.66, 0.74), alpha), 1.4 * s, true)
		# Wolf head on the shoulder.
		var wolf := K.pts(o, s, [Vector2(-38 - bulk, -64), Vector2(-30 - bulk, -76), Vector2(-24 - bulk, -70),
			Vector2(-18 - bulk, -78), Vector2(-14 - bulk, -64)])
		K.part(ci, wolf, Color(0.78, 0.8, 0.86), alpha, s)
		ci.draw_circle(o + Vector2(-26 - bulk, -68) * s, 1.8 * s, K.a(accent, alpha))
		# Icicle crown.
		var band := K.pts(head, s, [Vector2(-14, -10), Vector2(12, -12), Vector2(12, -7), Vector2(-14, -5)])
		K.part(ci, band, Color(0.55, 0.6, 0.7), alpha, s)
		for i in 5:
			var x := -12.0 + i * 6.0
			var h := 12.0 + (6.0 if i == 2 else 0.0) - absf(i - 2) * 2.0
			var spike := K.pts(head, s, [Vector2(x - 2.5, -10), Vector2(x, -10 - h), Vector2(x + 2.5, -10)])
			K.part(ci, spike, Color(0.75, 0.92, 1.0, 0.95), alpha, s)
		K.glow(ci, head + Vector2(0, -24) * s, 10.0 * s, accent, alpha * 0.7)
		# Frost on the weapon hand.
		var hand := o + Vector2(-31 - bulk, -38) * s
		K.glow(ci, hand, 16.0 * s, accent, alpha * 0.6)
		for k in 4:
			K.sparkle(ci, hand + Vector2(-10 + k * 6, -20 - (k % 2) * 10) * s, 3.0 * s, Color(0.9, 1.0, 1.0), alpha)
	else:
		var plate := Color(0.16, 0.14, 0.16)
		var breast := K.pts(o, s, [Vector2(-22 - bulk, -60), Vector2(20 + bulk, -60), Vector2(22 + bulk, -30),
			Vector2(-24 - bulk, -30)])
		K.part(ci, breast, plate, alpha, s, o.x + 10 * s, 0.25, 0.2)
		ci.draw_line(o + Vector2(-1, -60) * s, o + Vector2(-1, -30) * s, K.a(accent.darkened(0.2), alpha), 2.0 * s, true)
		_skull(ci, o + Vector2(-1, -46) * s, 6.0 * s, accent, alpha, s)
		for p in [Vector2(-30 - bulk, -66), Vector2(-20 - bulk, -70), Vector2(18 + bulk, -66)]:
			var spike := K.pts(o, s, [(p as Vector2) + Vector2(-3, 4), (p as Vector2) + Vector2(0, -10), (p as Vector2) + Vector2(3, 4)])
			K.part(ci, spike, Color(0.55, 0.55, 0.58), alpha, s)
		# Horned great helm with a slit visor and burning eyes.
		var helm := K.pts(head, s, [Vector2(-16, 6), Vector2(-16, -12), Vector2(-6, -20), Vector2(8, -19),
			Vector2(15, -10), Vector2(15, 6), Vector2(0, 10)])
		K.part(ci, helm, plate.lightened(0.05), alpha, s, head.x + 5 * s, 0.25, 0.2)
		for side in [-1.0, 1.0]:
			var root := head + Vector2(10.0 * side - 1.0, -14) * s
			var horn := PackedVector2Array([root + Vector2(-3, 2) * s, root + Vector2(16 * side, -10) * s,
				root + Vector2(22 * side, -26) * s, root + Vector2(10 * side, -8) * s, root + Vector2(3, -2) * s])
			K.part(ci, horn, Color(0.85, 0.8, 0.68), alpha, s)
		ci.draw_rect(Rect2(head + Vector2(-12, -6) * s, Vector2(24, 4) * s), K.a(Color(0.02, 0.01, 0.01), alpha))
		for x in [-6.0, 4.0]:
			K.glow(ci, head + Vector2(x, -4) * s, 6.0 * s, accent, alpha)
			ci.draw_circle(head + Vector2(x, -4) * s, 1.8 * s, K.a(Color(1.0, 0.9, 0.6), alpha))


static func _draw_legs(ci: CanvasItem, o: Vector2, s: float, bulk: float, alpha: float) -> void:
	for x in [-10.0 - bulk * 0.4, 8.0 + bulk * 0.4]:
		# Orcs face left, so the right leg is the far one, in shadow.
		var far: bool = x > 0.0
		var leg := K.pts(o, s, [Vector2(x - 7, -26), Vector2(x + 7, -26), Vector2(x + 6, -6), Vector2(x - 6, -6)])
		K.part(ci, leg, PANTS.darkened(0.25) if far else PANTS, alpha, s, o.x + (x + 2) * s)
		var boot := K.pts(o, s, [Vector2(x - 8, -8), Vector2(x + 7, -8), Vector2(x + 8, 1), Vector2(x - 12, 1),
			Vector2(x - 12, -2)])
		K.part(ci, boot, BOOT.darkened(0.2) if far else BOOT, alpha, s)
		var cuff := K.ellipse(o + Vector2(x - 0.5, -8.5) * s, Vector2(8.5, 3) * s, 14)
		K.part(ci, cuff, FUR, alpha, s)


static func _draw_chest_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName, hunch: float, bulk: float) -> void:
	match variant:
		&"berserker":
			for y in [-52.0, -44.0, -36.0]:
				ci.draw_line(o + Vector2(-16, y) * s, o + Vector2(14, y + 5) * s, K.a(accent, alpha), 3.0 * s, true)
			ci.draw_line(o + Vector2(10, -58) * s, o + Vector2(18, -46) * s, K.a(Color(0.95, 0.8, 0.75), alpha), 1.4 * s, true)
		&"shaman":
			for i in 5:
				var p := o + Vector2(-16 + i * 7, -55 + hunch + absf(i - 2) * -1.6 + 3) * s
				var tooth := K.pts(p, s, [Vector2(-2, -1), Vector2(2, -1), Vector2(0, 5)])
				K.part(ci, tooth, BONE, alpha, s)
			ci.draw_polyline(K.pts(o, s, [Vector2(-18, -56 + hunch), Vector2(0, -51 + hunch), Vector2(18, -55 + hunch)]),
				K.a(LEATHER, alpha), 1.4 * s, true)
		&"chieftain":
			var plate := K.pts(o, s, [Vector2(-20 - bulk, -62), Vector2(22 + bulk, -60), Vector2(20 + bulk, -36),
				Vector2(0, -30), Vector2(-22 - bulk, -38)])
			K.part(ci, plate, STEEL.darkened(0.15), alpha, s, o.x + 8 * s, 0.25, 0.2)
			ci.draw_polyline(K.pts(o, s, [Vector2(-20 - bulk, -60), Vector2(0, -56), Vector2(22 + bulk, -58)]),
				K.a(GOLD, alpha), 3.0 * s, true)
			_skull(ci, o + Vector2(0, -46) * s, 6.5 * s, accent, alpha, s)
		&"forge_lord":
			# Riveted black-iron breastplate with a molten seam.
			var plate := K.pts(o, s, [Vector2(-22 - bulk, -62), Vector2(22 + bulk, -60), Vector2(21 + bulk, -32),
				Vector2(0, -27), Vector2(-23 - bulk, -34)])
			K.part(ci, plate, Color(0.26, 0.25, 0.27), alpha, s, o.x + 8 * s, 0.2, 0.2)
			ci.draw_polyline(K.pts(o, s, [Vector2(-14, -58), Vector2(-4, -48), Vector2(-9, -40), Vector2(2, -32)]),
				K.a(accent, alpha), 2.8 * s, true)
			for p in [Vector2(-18, -56), Vector2(16, -55), Vector2(-18, -38), Vector2(16, -37)]:
				ci.draw_circle(o + (p as Vector2) * s, 1.8 * s, K.a(STEEL, alpha))
		&"warlock":
			# Necklace of fangs around a blood crystal.
			ci.draw_polyline(K.pts(o, s, [Vector2(-18, -56 + hunch), Vector2(0, -48 + hunch), Vector2(18, -55 + hunch)]),
				K.a(LEATHER, alpha), 1.6 * s, true)
			for i in 6:
				var p := o + Vector2(-15 + i * 6, -54 + hunch + 4.0 - absf(i - 2.5) * 1.2) * s
				var tooth := K.pts(p, s, [Vector2(-1.8, -1), Vector2(1.8, -1), Vector2(0, 5)])
				K.part(ci, tooth, BONE, alpha, s)
			var gem := o + Vector2(0, -45 + hunch) * s
			K.glow(ci, gem, 9.0 * s, accent, alpha)
			var crystal := K.pts(gem, s, [Vector2(0, -5), Vector2(4, 0), Vector2(0, 6), Vector2(-4, 0)])
			K.part(ci, crystal, accent, alpha, s)
		&"rockbreaker":
			# Slabs of stone strapped on as armour.
			for slab in [[Vector2(-24 - bulk, -62), Vector2(-2, -60), Vector2(-4, -40), Vector2(-26 - bulk, -42)],
					[Vector2(2, -60), Vector2(24 + bulk, -58), Vector2(22 + bulk, -36), Vector2(0, -38)]]:
				K.part(ci, K.pts(o, s, slab), Color(0.55, 0.53, 0.5), alpha, s, o.x + 8 * s, 0.2, 0.2)
			ci.draw_line(o + Vector2(-26 - bulk, -50) * s, o + Vector2(24 + bulk, -47) * s, K.a(LEATHER, alpha), 3.0 * s, true)
			ci.draw_line(o + Vector2(-14, -56) * s, o + Vector2(-10, -46) * s, K.a(Color(0.32, 0.31, 0.3), alpha), 1.6 * s, true)
		&"fume_master":
			# Stained leather apron with a row of bubbling vials.
			var apron := K.pts(o, s, [Vector2(-18, -58 + hunch), Vector2(16, -58 + hunch), Vector2(18, -26), Vector2(-20, -26)])
			K.part(ci, apron, LEATHER.darkened(0.1), alpha, s, o.x + 6 * s)
			for i in 3:
				var vial := o + Vector2(-11 + i * 9, -46 + hunch) * s
				var glass := K.pts(vial, s, [Vector2(-2.5, -5), Vector2(2.5, -5), Vector2(3.5, 5), Vector2(-3.5, 5)])
				K.part(ci, glass, accent.lerp(Color.WHITE, 0.2 * i), alpha, s)
				ci.draw_rect(Rect2(vial + Vector2(-2, -8) * s, Vector2(4, 3) * s), K.a(WOOD, alpha))
		&"barrow_reaver":
			# Armour of ribs and bone plates looted from the barrows.
			for i in 4:
				var y := -58.0 + hunch + i * 7.0
				ci.draw_arc(o + Vector2(-2, y) * s, (16.0 - i * 1.5) * s, 0.25, PI - 0.25, 12, K.a(BONE, alpha), 3.0 * s, true)
			ci.draw_line(o + Vector2(-2, -62 + hunch) * s, o + Vector2(-2, -30) * s, K.a(BONE.darkened(0.15), alpha), 3.4 * s, true)
			_skull(ci, o + Vector2(-2, -40) * s, 5.5 * s, accent, alpha, s)
		&"drummer":
			var drum := o + Vector2(-6, -38) * s
			var shell := K.pts(drum, s, [Vector2(-16, -10), Vector2(16, -10), Vector2(14, 12), Vector2(-14, 12)])
			K.part(ci, shell, tint, alpha, s, drum.x + 5 * s)
			for x in [-10.0, -3.0, 4.0, 11.0]:
				ci.draw_line(drum + Vector2(x, -9) * s, drum + Vector2(x * 0.9 + 2, 11) * s, K.a(BONE.darkened(0.2), alpha), 1.3 * s, true)
			var top := K.ellipse(drum + Vector2(0, -10) * s, Vector2(16, 5) * s, 20)
			K.part(ci, top, BONE, alpha, s)
		_:
			# Leather bandolier with rivets.
			var strap := K.pts(o, s, [Vector2(16 + bulk, -62), Vector2(24 + bulk, -58), Vector2(-14 - bulk, -26),
				Vector2(-22 - bulk, -30)])
			K.part(ci, strap, LEATHER, alpha, s)
			for t in [0.25, 0.5, 0.75]:
				var p: Vector2 = (o + Vector2(20 + bulk, -60) * s).lerp(o + Vector2(-18 - bulk, -28) * s, float(t))
				ci.draw_circle(p, 1.7 * s, K.a(STEEL, alpha))


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, skin: Color, tint: Color,
		accent: Color, alpha: float, variant: StringName) -> void:
	# Ear swept back.
	var ear := K.pts(head, s, [Vector2(8, -4), Vector2(22, -10), Vector2(10, 5)])
	K.part(ci, ear, skin, alpha, s)
	# Skull and heavy jaw.
	var skull := K.ellipse(head, Vector2(13.5, 13) * s, 24)
	K.part(ci, skull, skin, alpha, s, head.x + 6 * s)
	var jaw := K.pts(head, s, [Vector2(-16, 0), Vector2(-17, 9), Vector2(-11, 14), Vector2(5, 14),
		Vector2(10, 8), Vector2(9, -1)])
	K.part(ci, jaw, skin, alpha, s, head.x + 5 * s, 0.05, 0.22)
	# Mouth line, tusks.
	ci.draw_polyline(K.pts(head, s, [Vector2(-15, 8), Vector2(-8, 9.5), Vector2(0, 8.5)]), K.a(K.INK, alpha), 1.6 * s, true)
	for x in [-13.0, -4.0]:
		var tusk := K.pts(head, s, [Vector2(x - 2, 9), Vector2(x - 0.5, -1), Vector2(x + 2.2, 9)])
		K.part(ci, tusk, BONE, alpha, s, INF, 0.1, 0.1)
	# Nose.
	K.ball(ci, head + Vector2(-14, 1) * s, 3.2 * s, skin.darkened(0.1), alpha, s, false)
	# War paint across the eyes.
	ci.draw_line(head + Vector2(-4, -10) * s, head + Vector2(-6, 4) * s, K.a(accent, alpha), 2.6 * s, true)
	ci.draw_line(head + Vector2(2, -9) * s, head + Vector2(0, 3) * s, K.a(accent, alpha), 2.2 * s, true)
	# Angry eyes under a heavy brow.
	var eye_color := EYE
	if variant == &"shaman":
		eye_color = Color(0.7, 1.0, 0.45)
	elif variant == &"warlock":
		eye_color = Color(1.0, 0.45, 0.35)
	elif variant == &"barrow_reaver":
		eye_color = accent.lightened(0.3)
	K.eye(ci, head + Vector2(-9, -2.5) * s, 3.4 * s, Color(0.85, 0.12, 0.08), Vector2(-0.8, 0.2), alpha, s, 0.45, eye_color)
	K.eye(ci, head + Vector2(0.5, -2.5) * s, 3.0 * s, Color(0.85, 0.12, 0.08), Vector2(-0.8, 0.2), alpha, s, 0.45, eye_color)
	var brow := K.pts(head, s, [Vector2(-16, -9), Vector2(-4, -5), Vector2(5, -8), Vector2(5, -5.5),
		Vector2(-4, -2.5), Vector2(-15, -6)])
	K.part(ci, brow, skin.darkened(0.4), alpha, s)
	_draw_headgear(ci, head, s, tint, accent, alpha, variant)


static func _draw_headgear(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	match variant:
		&"warrior":
			# Black top-knot.
			var knot := K.pts(head, s, [Vector2(-3, -12), Vector2(3, -13), Vector2(6, -22), Vector2(1, -27),
				Vector2(-2, -20)])
			K.part(ci, knot, Color(0.12, 0.1, 0.1), alpha, s)
			ci.draw_line(head + Vector2(-1, -14) * s, head + Vector2(5, -15) * s, K.a(accent, alpha), 2.2 * s, true)
		&"shieldbearer", &"chieftain":
			var helm := K.pts(head, s, [Vector2(-15, -2), Vector2(-13, -12), Vector2(-4, -17), Vector2(6, -16),
				Vector2(13, -9), Vector2(14, 0), Vector2(5, -5), Vector2(-6, -6)])
			var steel := STEEL.darkened(0.2) if variant == &"chieftain" else STEEL
			K.part(ci, helm, steel, alpha, s, head.x + 4 * s, 0.25, 0.2)
			for x in [-8.0, 0.0, 8.0]:
				ci.draw_circle(head + Vector2(x, -8 - absf(x) * -0.1) * s, 1.2 * s, K.a(steel.darkened(0.4), alpha))
			if variant == &"chieftain":
				for side in [-1.0, 1.0]:
					var horn := K.pts(head, s, [Vector2(side * 10, -10), Vector2(side * 18, -18),
						Vector2(side * 22, -30), Vector2(side * 15, -16), Vector2(side * 12, -6)])
					K.part(ci, horn, BONE, alpha, s, INF, 0.1, 0.15)
				K.ball(ci, head + Vector2(-2, -14) * s, 2.8 * s, GOLD, alpha, s)
		&"berserker":
			for i in 5:
				var base := head + Vector2(-9 + i * 4.5, -11 + absf(i - 2) * 0.9) * s
				var spike := K.pts(base, s, [Vector2(-2.5, 1), Vector2(0.5, -11 + absf(i - 2) * 2.0), Vector2(2.5, 1)])
				K.part(ci, spike, accent, alpha, s)
		&"shaman":
			var colors := [accent, BONE, tint.lightened(0.3)]
			for i in 3:
				var base := head + Vector2(-5 + i * 5, -11) * s
				var tip := base + Vector2(-4 + i * 4, -17) * s
				var feather := PackedVector2Array([base + Vector2(-2, 0) * s, tip, base + Vector2(2, 0) * s])
				K.part(ci, feather, colors[i], alpha, s)
			var band := K.pts(head, s, [Vector2(-13, -8), Vector2(12, -9), Vector2(11, -12), Vector2(-12, -11.5)])
			K.part(ci, band, LEATHER, alpha, s)
		&"forge_lord":
			# Smith's iron mask-helm with a glowing visor slit and a crest of spikes.
			var helm := K.pts(head, s, [Vector2(-17, 4), Vector2(-15, -12), Vector2(-4, -18), Vector2(8, -17),
				Vector2(15, -8), Vector2(15, 6), Vector2(6, 2), Vector2(-8, 2)])
			K.part(ci, helm, Color(0.24, 0.23, 0.25), alpha, s, head.x + 5 * s, 0.2, 0.2)
			var slit := K.pts(head, s, [Vector2(-15, -5), Vector2(4, -6), Vector2(4, -2), Vector2(-15, -1.5)])
			K.glow(ci, head + Vector2(-6, -4) * s, 9.0 * s, accent, alpha * 0.7)
			K.part(ci, slit, accent.lightened(0.2), alpha, s)
			for i in 4:
				var base := head + Vector2(-9 + i * 6, -16 + absf(i - 1.5) * 1.2) * s
				var spike := K.pts(base, s, [Vector2(-2.5, 1), Vector2(0, -10 + absf(i - 1.5) * 2.0), Vector2(2.5, 1)])
				K.part(ci, spike, STEEL.darkened(0.3), alpha, s)
		&"warlock":
			# Deep hood with curved horns and a crescent of bone over the brow.
			var hood := K.pts(head, s, [Vector2(-17, 2), Vector2(-15, -12), Vector2(-4, -19), Vector2(9, -17),
				Vector2(17, -6), Vector2(19, 10), Vector2(10, 4), Vector2(9, -6), Vector2(-6, -9), Vector2(-14, -2)])
			K.part(ci, hood, tint.darkened(0.25), alpha, s, head.x + 6 * s)
			for side in [-1.0, 1.0]:
				var horn := K.pts(head, s, [Vector2(side * 6 + 1, -15), Vector2(side * 14 + 1, -24),
					Vector2(side * 12 + 1, -36), Vector2(side * 18 + 1, -26), Vector2(side * 11 + 1, -12)])
				K.part(ci, horn, Color(0.22, 0.16, 0.14), alpha, s, INF, 0.15, 0.1)
			var crescent := PackedVector2Array()
			for i in 9:
				crescent.append(head + Vector2.from_angle(PI + i * PI / 8.0) * Vector2(6, 5) * s + Vector2(-2, -15) * s)
			for i in 9:
				crescent.append(head + Vector2.from_angle(TAU - i * PI / 8.0) * Vector2(4.5, 2.6) * s + Vector2(-2, -15) * s)
			K.part(ci, crescent, BONE, alpha, s)
		&"rockbreaker":
			# Crude helmet chipped from a single stone, with a jutting ridge.
			var helm := K.pts(head, s, [Vector2(-16, -2), Vector2(-14, -13), Vector2(-3, -19), Vector2(8, -18),
				Vector2(15, -9), Vector2(15, 1), Vector2(6, -5), Vector2(-7, -6)])
			K.part(ci, helm, Color(0.55, 0.53, 0.5), alpha, s, head.x + 4 * s, 0.2, 0.2)
			var ridge := K.pts(head, s, [Vector2(-6, -18), Vector2(2, -27), Vector2(9, -17)])
			K.part(ci, ridge, Color(0.48, 0.46, 0.43), alpha, s)
			ci.draw_line(head + Vector2(-8, -12) * s, head + Vector2(-2, -7) * s, K.a(Color(0.32, 0.31, 0.3), alpha), 1.4 * s, true)
		&"fume_master":
			# Leather cap and big round goggles glowing with gas.
			var cap := K.pts(head, s, [Vector2(-14, -6), Vector2(-11, -14), Vector2(0, -17), Vector2(11, -13),
				Vector2(14, -4), Vector2(4, -8), Vector2(-6, -8)])
			K.part(ci, cap, LEATHER, alpha, s, head.x + 4 * s)
			for c in [Vector2(-9, -3), Vector2(1, -3)]:
				var lens: Vector2 = head + (c as Vector2) * s
				ci.draw_circle(lens, 5.4 * s, K.a(Color(0.72, 0.56, 0.26), alpha))
				K.glow(ci, lens, 6.0 * s, accent, alpha * 0.6)
				ci.draw_circle(lens, 3.8 * s, K.a(accent.lerp(Color.WHITE, 0.25), alpha))
			ci.draw_line(head + Vector2(-4, -3) * s, head + Vector2(-3, -3) * s, K.a(Color(0.72, 0.56, 0.26), alpha), 2.0 * s, true)
			ci.draw_line(head + Vector2(6, -3) * s, head + Vector2(13, -5) * s, K.a(LEATHER.darkened(0.2), alpha), 2.0 * s, true)
		&"barrow_reaver":
			# A stag skull worn as a mask, with branching antlers.
			var mask := K.pts(head, s, [Vector2(-16, -2), Vector2(-14, -12), Vector2(-4, -17), Vector2(7, -15),
				Vector2(12, -6), Vector2(4, -2), Vector2(-8, -1)])
			K.part(ci, mask, BONE, alpha, s, head.x + 4 * s, 0.1, 0.15)
			for c in [Vector2(-9, -8), Vector2(0, -8)]:
				ci.draw_circle(head + (c as Vector2) * s, 2.6 * s, K.a(K.INK, alpha))
				ci.draw_circle(head + (c as Vector2) * s, 1.3 * s, K.a(accent, alpha))
			for side in [-1.0, 1.0]:
				var root := head + Vector2(side * 6 - 1, -15) * s
				var tip := root + Vector2(side * 10, -22) * s
				ci.draw_line(root, tip, K.a(BONE.darkened(0.1), alpha), 3.0 * s, true)
				ci.draw_line(root.lerp(tip, 0.45), root.lerp(tip, 0.45) + Vector2(side * 9, -4) * s, K.a(BONE.darkened(0.1), alpha), 2.4 * s, true)
				ci.draw_line(root.lerp(tip, 0.75), root.lerp(tip, 0.75) + Vector2(-side * 5, -7) * s, K.a(BONE.darkened(0.1), alpha), 2.0 * s, true)
		&"axe_thrower":
			var bandana := K.pts(head, s, [Vector2(-14, -5), Vector2(-10, -13), Vector2(6, -14), Vector2(13, -6),
				Vector2(12, -2), Vector2(0, -6), Vector2(-12, -2)])
			K.part(ci, bandana, tint, alpha, s)
			var tail := K.pts(head, s, [Vector2(12, -5), Vector2(22, -4), Vector2(19, 1), Vector2(11, -1)])
			K.part(ci, tail, tint, alpha, s)
		&"drummer":
			K.ball(ci, head + Vector2(2, -13) * s, 4.5 * s, tint, alpha, s)
			ci.draw_line(head + Vector2(2, -17) * s, head + Vector2(6, -25) * s, K.a(BONE, alpha), 2.0 * s, true)
		&"brute":
			for x in [-6.0, 0.0, 6.0]:
				ci.draw_line(head + Vector2(x - 2, -12) * s, head + Vector2(x + 2, -6) * s, K.a(Color(0.9, 0.75, 0.7), alpha), 1.4 * s, true)


static func _draw_front_arm(ci: CanvasItem, o: Vector2, s: float, skin: Color, tint: Color,
		accent: Color, alpha: float, variant: StringName, broken: bool, bulk: float, hunch: float) -> void:
	var shoulder := o + Vector2(-20 - bulk, -56 + hunch) * s
	var hand := o + Vector2(-31 - bulk, -38) * s
	match variant:
		&"shieldbearer":
			K.stroke(ci, shoulder, hand, 9.0, skin, alpha, s)
			if broken:
				K.stroke(ci, hand + Vector2(0, 4) * s, hand + Vector2(-12, -14) * s, 3.0, WOOD, alpha, s)
				var shard := K.pts(hand, s, [Vector2(-12, -14), Vector2(-20, -18), Vector2(-16, -8)])
				K.part(ci, shard, WOOD, alpha, s)
			else:
				var center := o + Vector2(-35, -40) * s
				var shield := K.ellipse(center, Vector2(22, 23) * s, 28)
				K.part(ci, shield, WOOD, alpha, s, center.x + 6 * s)
				for x in [-8.0, 0.0, 8.0]:
					ci.draw_line(center + Vector2(x, -21 + absf(x) * 0.3) * s, center + Vector2(x, 21 - absf(x) * 0.3) * s,
						K.a(WOOD.darkened(0.35), alpha), 1.4 * s, true)
				ci.draw_arc(center, 20.0 * s, 0.0, TAU, 32, K.a(STEEL, alpha), 3.6 * s, true)
				K.ball(ci, center, 6.0 * s, STEEL, alpha, s)
				ci.draw_line(center + Vector2(-14, -8) * s, center + Vector2(14, 6) * s, K.a(accent, 0.85 * alpha), 3.0 * s, true)
				K.outline(ci, shield, s, alpha)
		&"axe_thrower":
			var raised := o + Vector2(-22, -84) * s
			K.stroke(ci, shoulder, raised, 9.0, skin, alpha, s)
			_axe(ci, raised, s * 0.75, alpha, false)
			K.ball(ci, raised, 5.0 * s, skin, alpha, s, false)
			for x in [-14.0, 5.0]:
				_axe(ci, o + Vector2(x, -22) * s, s * 0.42, alpha, false)
		&"drummer":
			for stick in [Vector2(-28, -64), Vector2(8, -66)]:
				var grip: Vector2 = o + (stick as Vector2) * s
				K.stroke(ci, o + Vector2(-16, -56) * s, grip, 8.0, skin, alpha, s)
				K.stroke(ci, grip, grip + Vector2(10, 18) * s, 2.6, WOOD, alpha, s)
				K.ball(ci, grip + Vector2(10, 18) * s, 3.2 * s, BONE, alpha, s, false)
				K.ball(ci, grip, 4.5 * s, skin, alpha, s, false)
		&"shaman":
			K.stroke(ci, shoulder, hand, 8.0, skin, alpha, s)
			K.stroke(ci, hand + Vector2(2, 40) * s, hand + Vector2(-2, -44) * s, 3.2, WOOD, alpha, s)
			var skull_c := hand + Vector2(-2, -50) * s
			K.glow(ci, skull_c, 14.0 * s, accent, alpha)
			_skull(ci, skull_c, 7.0 * s, accent, alpha, s)
			for f in [Vector2(-6, -40), Vector2(5, -41)]:
				ci.draw_line(hand + (f as Vector2) * s, hand + (f as Vector2) * s + Vector2(0, 9) * s, K.a(tint.lightened(0.3), alpha), 2.0 * s, true)
			K.ball(ci, hand, 5.0 * s, skin, alpha, s, false)
		&"forge_lord":
			# Huge smithing hammer with a red-hot head.
			K.stroke(ci, shoulder, hand, 11.0, skin, alpha, s)
			var top := hand + Vector2(-6, -58) * s
			K.stroke(ci, hand + Vector2(3, 14) * s, top, 4.5, WOOD.darkened(0.3), alpha, s)
			var head_c := top + Vector2(-2, -6) * s
			var hammer := K.pts(head_c, s, [Vector2(-22, -11), Vector2(16, -11), Vector2(18, 11), Vector2(-24, 11)])
			K.glow(ci, head_c + Vector2(-14, 0) * s, 18.0 * s, accent, alpha * 0.8)
			K.part(ci, hammer, Color(0.3, 0.29, 0.31), alpha, s, head_c.x + 6 * s, 0.25, 0.2)
			var hot := K.pts(head_c, s, [Vector2(-24, -11), Vector2(-14, -11), Vector2(-14, 11), Vector2(-24, 11)])
			K.part(ci, hot, accent, alpha, s, INF, 0.3, 0.1)
			K.ball(ci, hand, 7.0 * s, skin, alpha, s, false)
		&"warlock":
			# Raised gnarled staff crowned by a blood moon in a ring of bone.
			var raised := o + Vector2(-30, -64) * s
			K.stroke(ci, shoulder, raised, 8.5, skin, alpha, s)
			var foot := raised + Vector2(4, 64) * s
			var top := raised + Vector2(-4, -46) * s
			K.stroke(ci, foot, top, 3.8, WOOD.darkened(0.2), alpha, s)
			for k in [0.35, 0.7]:
				var knot: Vector2 = foot.lerp(top, float(k))
				K.ball(ci, knot, 2.6 * s, WOOD.darkened(0.35), alpha, s, false)
			var moon := top + Vector2(0, -12) * s
			K.glow(ci, moon, 24.0 * s, accent, alpha)
			ci.draw_arc(moon, 13.0 * s, PI * 0.6, PI * 2.4, 20, K.a(BONE, alpha), 3.0 * s, true)
			K.ball(ci, moon, 8.5 * s, accent, alpha, s)
			ci.draw_circle(moon + Vector2(-2.5, -2.5) * s, 2.4 * s, K.a(Color(1, 0.85, 0.8), 0.8 * alpha))
			for side in [-1.0, 1.0]:
				var spike := K.pts(moon, s, [Vector2(side * 10, -6), Vector2(side * 18, -16), Vector2(side * 13, -2)])
				K.part(ci, spike, BONE, alpha, s)
			K.ball(ci, raised, 5.5 * s, skin, alpha, s, false)
		&"rockbreaker":
			# A maul: a log handle with a lashed boulder head.
			K.stroke(ci, shoulder, hand, 12.0, skin, alpha, s)
			var top := hand + Vector2(-8, -54) * s
			K.stroke(ci, hand + Vector2(3, 12) * s, top, 5.0, WOOD.darkened(0.15), alpha, s)
			var head_c := top + Vector2(-2, -8) * s
			var maul := PackedVector2Array()
			for i in 9:
				var a := i * TAU / 9.0
				maul.append(head_c + Vector2(cos(a) * 20.0, sin(a) * 15.0) * (1.0 + 0.1 * sin(i * 3.1)) * s)
			K.part(ci, maul, Color(0.52, 0.5, 0.47), alpha, s, head_c.x + 6 * s)
			ci.draw_line(head_c + Vector2(-6, -15) * s, head_c + Vector2(-2, 15) * s, K.a(LEATHER, alpha), 3.0 * s, true)
			K.ball(ci, hand, 7.5 * s, skin, alpha, s, false)
		&"fume_master":
			# A brass nozzle on a hose, puffing acid gas.
			K.stroke(ci, shoulder, hand, 8.5, skin, alpha, s)
			var nozzle := hand + Vector2(-14, -6) * s
			K.stroke(ci, hand, nozzle, 5.0, Color(0.72, 0.56, 0.26), alpha, s)
			ci.draw_polyline(PackedVector2Array([hand, hand + Vector2(16, 10) * s, o + Vector2(10, -28) * s]),
				K.a(Color(0.25, 0.22, 0.2), alpha), 3.0 * s, true)
			for k in 4:
				var puff := nozzle + Vector2(-8 - k * 8, -2 - k * 3) * s
				ci.draw_circle(puff, (3.5 + k * 2.2) * s, K.a(accent, (0.55 - k * 0.12) * alpha))
			K.ball(ci, hand, 5.5 * s, skin, alpha, s, false)
		&"barrow_reaver":
			# A crooked staff hung with a lantern of grave-fire.
			var raised := o + Vector2(-30, -62) * s
			K.stroke(ci, shoulder, raised, 8.5, skin, alpha, s)
			var foot := raised + Vector2(4, 62) * s
			var top := raised + Vector2(-4, -40) * s
			K.stroke(ci, foot, top, 3.6, WOOD.darkened(0.35), alpha, s)
			ci.draw_line(top, top + Vector2(-12, -6) * s, K.a(WOOD.darkened(0.35), alpha), 3.0 * s, true)
			var lamp := top + Vector2(-12, 6) * s
			ci.draw_line(top + Vector2(-12, -6) * s, lamp + Vector2(0, -6) * s, K.a(Color(0.3, 0.3, 0.3), alpha), 1.4 * s, true)
			K.glow(ci, lamp, 18.0 * s, accent, alpha)
			var cage := K.pts(lamp, s, [Vector2(-5, -6), Vector2(5, -6), Vector2(6, 6), Vector2(-6, 6)])
			K.part(ci, cage, accent, alpha, s, INF, 0.3, 0.1)
			for x in [-3.0, 0.0, 3.0]:
				ci.draw_line(lamp + Vector2(x, -6) * s, lamp + Vector2(x * 1.2, 6) * s, K.a(Color(0.25, 0.25, 0.28), alpha), 1.2 * s, true)
			K.ball(ci, raised, 5.5 * s, skin, alpha, s, false)
		&"brute":
			K.stroke(ci, shoulder, hand, 11.0, skin, alpha, s)
			var club_top := hand + Vector2(-12, -42) * s
			var club := K.pts(hand, s, [Vector2(2, 12), Vector2(6, 10), Vector2(-6, -36), Vector2(-20, -50),
				Vector2(-24, -38), Vector2(-4, 12)])
			K.part(ci, club, WOOD, alpha, s, hand.x - 4 * s)
			for i in 6:
				var dir := Vector2.from_angle(i * TAU / 6.0 - 0.4)
				var spike := PackedVector2Array([club_top + dir.rotated(0.35) * 7.0 * s, club_top + dir * 15.0 * s,
					club_top + dir.rotated(-0.35) * 7.0 * s])
				K.part(ci, spike, STEEL, alpha, s)
			K.ball(ci, hand, 6.5 * s, skin, alpha, s, false)
		&"chieftain":
			K.stroke(ci, shoulder, hand, 10.0, skin, alpha, s)
			var blade := K.pts(hand, s, [Vector2(-3, -5), Vector2(-10, -56), Vector2(-20, -66), Vector2(-26, -58),
				Vector2(-20, -6)])
			K.part(ci, blade, STEEL, alpha, s, hand.x - 14 * s, 0.3, 0.15)
			ci.draw_line(hand + Vector2(-8, -10) * s, hand + Vector2(-14, -56) * s, K.a(Color.WHITE, 0.7 * alpha), 1.6 * s, true)
			var guard := K.pts(hand, s, [Vector2(-30, -8), Vector2(6, -9), Vector2(5, -3), Vector2(-29, -2)])
			K.part(ci, guard, GOLD, alpha, s)
			K.ball(ci, hand, 6.0 * s, skin, alpha, s, false)
		_:
			K.stroke(ci, shoulder, hand, 9.0, skin, alpha, s)
			var bracer := K.pts(hand, s, [Vector2(4, -10), Vector2(10, -14), Vector2(6, -2), Vector2(1, 1)])
			K.part(ci, bracer, LEATHER, alpha, s)
			_axe(ci, hand, s, alpha, false)
			K.ball(ci, hand, 5.5 * s, skin, alpha, s, false)


static func _pauldron(ci: CanvasItem, center: Vector2, s: float, color: Color, alpha: float) -> void:
	var plate := K.pts(center, s, [Vector2(-11, 6), Vector2(-12, -3), Vector2(-5, -10), Vector2(6, -9),
		Vector2(11, -2), Vector2(9, 7)])
	K.part(ci, plate, color, alpha, s, center.x + 3 * s, 0.25, 0.2)
	for spike_base in [Vector2(-6, -8), Vector2(2, -9)]:
		var spike := K.pts(center + (spike_base as Vector2) * s, s, [Vector2(-2.5, 1), Vector2(-1, -9), Vector2(2.5, 1)])
		K.part(ci, spike, STEEL, alpha, s, INF, 0.3, 0.1)
	ci.draw_circle(center + Vector2(-4, 1) * s, 1.4 * s, K.a(STEEL.lightened(0.2), alpha))
	ci.draw_circle(center + Vector2(4, 1) * s, 1.4 * s, K.a(STEEL.lightened(0.2), alpha))


static func _skull(ci: CanvasItem, center: Vector2, r: float, accent: Color, alpha: float, s: float) -> void:
	var shape := K.ellipse(center, Vector2(r, r * 0.95), 16)
	K.part(ci, shape, BONE, alpha, s, center.x + r * 0.4, 0.1, 0.12)
	ci.draw_circle(center + Vector2(-r * 0.38, -r * 0.05), r * 0.27, K.a(accent.darkened(0.3) if accent.v < 0.6 else K.INK, alpha))
	ci.draw_circle(center + Vector2(r * 0.38, -r * 0.05), r * 0.27, K.a(accent.darkened(0.3) if accent.v < 0.6 else K.INK, alpha))
	ci.draw_line(center + Vector2(-r * 0.3, r * 0.55), center + Vector2(r * 0.3, r * 0.55), K.a(K.INK, alpha), 0.9 * s, true)


static func _axe(ci: CanvasItem, hand: Vector2, s: float, alpha: float, backward: bool) -> void:
	var flip := -1.0 if backward else 1.0
	K.stroke(ci, hand + Vector2(4 * flip, 22) * s, hand + Vector2(-4 * flip, -36) * s, 3.6, WOOD, alpha, s)
	var root := hand + Vector2(-3 * flip, -28) * s
	var blade := K.pts(root, s, [Vector2(0, -9), Vector2(-14 * flip, -17), Vector2(-21 * flip, -2),
		Vector2(-15 * flip, 14), Vector2(0, 6)])
	K.part(ci, blade, STEEL, alpha, s, INF, 0.3, 0.15)
	ci.draw_polyline(K.pts(root, s, [Vector2(-14 * flip, -15), Vector2(-19.5 * flip, -2), Vector2(-14 * flip, 12)]),
		K.a(Color.WHITE, 0.75 * alpha), 1.4 * s, true)
	K.outline(ci, blade, s, alpha)


## Orc rider on a war wolf, both facing left, with a short spear.
static func draw_wolf_rider(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha := 1.0) -> void:
	BEASTS.draw_war_wolf(ci, o, s, accent, alpha)
	# Saddle and blanket.
	var blanket := K.pts(o, s, [Vector2(-12, -46), Vector2(14, -46), Vector2(16, -32), Vector2(-14, -32)])
	K.part(ci, blanket, tint, alpha, s)
	ci.draw_line(o + Vector2(-12, -35) * s, o + Vector2(15, -35) * s, K.a(accent, alpha), 1.8 * s, true)
	# Rider.
	var torso := K.pts(o, s, [Vector2(-11, -44), Vector2(11, -44), Vector2(13, -60), Vector2(8, -72),
		Vector2(-10, -73), Vector2(-14, -60)])
	K.part(ci, torso, SKIN, alpha, s, o.x + 4 * s)
	var strap := K.pts(o, s, [Vector2(8, -72), Vector2(13, -69), Vector2(-9, -44), Vector2(-13, -47)])
	K.part(ci, strap, LEATHER, alpha, s)
	_pauldron(ci, o + Vector2(-12, -68) * s, s * 0.75, LEATHER, alpha)
	var head := o + Vector2(-6, -82) * s
	var skull := K.ellipse(head, Vector2(10, 9.5) * s, 20)
	K.part(ci, skull, SKIN, alpha, s, head.x + 4 * s)
	var jaw := K.pts(head, s, [Vector2(-12, 0), Vector2(-12, 7), Vector2(-7, 10), Vector2(4, 10), Vector2(7, 3)])
	K.part(ci, jaw, SKIN, alpha, s, head.x + 3 * s)
	for x in [-10.0, -3.0]:
		var tusk := K.pts(head, s, [Vector2(x - 1.5, 7), Vector2(x, -0.5), Vector2(x + 1.6, 7)])
		K.part(ci, tusk, BONE, alpha, s)
	K.eye(ci, head + Vector2(-5, -2) * s, 2.8 * s, Color(0.85, 0.12, 0.08), Vector2(-0.8, 0.1), alpha, s, 0.45, EYE)
	var helm := K.pts(head, s, [Vector2(-11, -3), Vector2(-8, -10), Vector2(2, -12), Vector2(10, -6),
		Vector2(10, 0), Vector2(0, -5)])
	K.part(ci, helm, STEEL, alpha, s, head.x + 3 * s, 0.25, 0.2)
	var plume := K.pts(head, s, [Vector2(2, -11), Vector2(14, -18), Vector2(18, -10), Vector2(8, -7)])
	K.part(ci, plume, accent, alpha, s)
	# Spear held forward.
	var hand := o + Vector2(-16, -58) * s
	K.stroke(ci, o + Vector2(-6, -66) * s, hand, 7.0, SKIN, alpha, s)
	K.stroke(ci, hand + Vector2(24, 4) * s, hand + Vector2(-34, -6) * s, 3.0, WOOD, alpha, s)
	var tip := K.pts(hand, s, [Vector2(-33, -11), Vector2(-48, -8), Vector2(-33, -2)])
	K.part(ci, tip, STEEL, alpha, s, INF, 0.3, 0.1)
	K.ball(ci, hand, 4.5 * s, SKIN, alpha, s, false)


## The Wolf Pack Warlord: a great war wolf in iron barding, ridden by an orc
## in a wolf-pelt hood with a broad cleaver and a trophy banner of fangs.
static func draw_pack_warlord(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha := 1.0) -> void:
	# Trophy banner behind the rider.
	K.stroke(ci, o + Vector2(14, -40) * s, o + Vector2(20, -122) * s, 3.0, WOOD, alpha, s)
	var cloth := K.pts(o, s, [Vector2(20, -120), Vector2(42, -114), Vector2(38, -96), Vector2(44, -84),
		Vector2(21, -90)])
	K.part(ci, cloth, accent.darkened(0.2), alpha, s)
	for i in 3:
		var fang := K.pts(o, s, [Vector2(24 + i * 6, -92 + i), Vector2(27 + i * 6, -83 + i), Vector2(30 + i * 6, -92 + i)])
		K.part(ci, fang, BONE, alpha, s)
	BEASTS.draw_war_wolf(ci, o, s, tint.darkened(0.25), alpha)
	# Iron barding on the wolf's neck and a spiked collar.
	var plate := K.pts(o, s, [Vector2(-34, -40), Vector2(-18, -48), Vector2(-10, -36), Vector2(-26, -26)])
	K.part(ci, plate, STEEL.darkened(0.15), alpha, s, o.x - 18 * s, 0.25, 0.2)
	for i in 3:
		var spike := K.pts(o, s, [Vector2(-31 + i * 7, -42 + i * 2.5), Vector2(-28 + i * 7, -52 + i * 2.5),
			Vector2(-25 + i * 7, -42 + i * 2.5)])
		K.part(ci, spike, STEEL, alpha, s)
	# Saddle blanket in the warlord's colours.
	var blanket := K.pts(o, s, [Vector2(-13, -47), Vector2(16, -47), Vector2(18, -31), Vector2(-15, -31)])
	K.part(ci, blanket, accent, alpha, s)
	ci.draw_line(o + Vector2(-13, -35) * s, o + Vector2(17, -35) * s, K.a(BONE, alpha), 2.0 * s, true)
	# Rider: broad armoured torso.
	var torso := K.pts(o, s, [Vector2(-13, -44), Vector2(13, -44), Vector2(15, -62), Vector2(9, -76),
		Vector2(-12, -77), Vector2(-16, -62)])
	K.part(ci, torso, SKIN, alpha, s, o.x + 4 * s)
	var mail := K.pts(o, s, [Vector2(-13, -44), Vector2(13, -44), Vector2(14, -58), Vector2(-15, -58)])
	K.part(ci, mail, STEEL.darkened(0.3), alpha, s, o.x + 4 * s)
	_pauldron(ci, o + Vector2(-13, -71) * s, s * 0.95, STEEL.darkened(0.1), alpha)
	var head := o + Vector2(-6, -87) * s
	var skull := K.ellipse(head, Vector2(10.5, 10) * s, 20)
	K.part(ci, skull, SKIN, alpha, s, head.x + 4 * s)
	var jaw := K.pts(head, s, [Vector2(-13, 0), Vector2(-13, 8), Vector2(-7, 11), Vector2(5, 11), Vector2(8, 3)])
	K.part(ci, jaw, SKIN, alpha, s, head.x + 3 * s)
	for x in [-11.0, -3.0]:
		var tusk := K.pts(head, s, [Vector2(x - 1.8, 8), Vector2(x, -1.5), Vector2(x + 1.8, 8)])
		K.part(ci, tusk, BONE, alpha, s)
	K.eye(ci, head + Vector2(-5, -1) * s, 3.0 * s, Color(1.0, 0.75, 0.2), Vector2(-0.8, 0.1), alpha, s, 0.45, EYE)
	# Wolf-pelt hood: the wolf's head over the helm, ears up, pelt down the back.
	var pelt := K.pts(head, s, [Vector2(-12, -2), Vector2(-14, -10), Vector2(-6, -16), Vector2(6, -15),
		Vector2(14, -6), Vector2(18, 12), Vector2(12, 22), Vector2(8, 4), Vector2(0, -5)])
	K.part(ci, pelt, tint.darkened(0.1), alpha, s, head.x + 5 * s)
	for ear in [Vector2(-8, -14), Vector2(3, -15)]:
		var e := K.pts(head + ear * s, s, [Vector2(-4, 1), Vector2(0, -9), Vector2(4, 1)])
		K.part(ci, e, tint.darkened(0.2), alpha, s)
	var snout := K.pts(head, s, [Vector2(-12, -3), Vector2(-22, -1), Vector2(-21, 3), Vector2(-11, 3)])
	K.part(ci, snout, tint.darkened(0.15), alpha, s)
	K.eye(ci, head + Vector2(-12, -6) * s, 1.6 * s, Color(0.9, 0.15, 0.1), Vector2.ZERO, alpha, s, 0.3, EYE)
	# Broad cleaver raised in the forward hand.
	var hand := o + Vector2(-18, -66) * s
	K.stroke(ci, o + Vector2(-8, -72) * s, hand, 8.0, SKIN, alpha, s)
	K.stroke(ci, hand + Vector2(4, 16) * s, hand + Vector2(-6, -30) * s, 3.5, WOOD, alpha, s)
	var blade := K.pts(hand, s, [Vector2(-6, -30), Vector2(-26, -36), Vector2(-30, -16), Vector2(-8, -12)])
	K.part(ci, blade, STEEL, alpha, s, hand.x - 16 * s, 0.3, 0.15)
	ci.draw_line(hand + Vector2(-27, -30) * s, hand + Vector2(-29, -18) * s, K.a(Color(1, 1, 1, 0.6), alpha), 1.4 * s, true)
	K.ball(ci, hand, 5.0 * s, SKIN, alpha, s, false)
