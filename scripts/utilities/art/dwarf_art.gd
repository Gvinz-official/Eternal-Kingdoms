class_name DwarfArt
extends RefCounted
## Procedural cartoon dwarves of the Mountain Kingdom (face right): short and
## broad, big braided beards, heavy boots, bronze and steel gear. Each role
## carries its own tools so the silhouettes read at a glance. Also draws the
## Engineer's iron barricade.
## Variants: prospector, miner, thunderer, ironbreaker, engineer, runesmith,
## flamethrower, cannon.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const SKIN := Color(0.96, 0.78, 0.64)
const BLUSH := Color(1.0, 0.5, 0.45, 0.4)
const WOOD := Color(0.5, 0.33, 0.18)
const LEATHER := Color(0.42, 0.27, 0.15)
const BOOTS := Color(0.26, 0.17, 0.11)
const STEEL := Color(0.68, 0.72, 0.78)
const IRON := Color(0.38, 0.4, 0.44)
const BRONZE := Color(0.8, 0.52, 0.24)
const GOLD := Color(0.98, 0.8, 0.32)
const RUNE := Color(0.45, 0.85, 1.0)
const FIRE := Color(1.0, 0.55, 0.15)

const BEARD := {
	&"prospector": Color(0.85, 0.45, 0.2), &"miner": Color(0.25, 0.18, 0.12),
	&"thunderer": Color(0.6, 0.35, 0.18), &"ironbreaker": Color(0.55, 0.55, 0.58),
	&"engineer": Color(0.9, 0.62, 0.3), &"runesmith": Color(0.92, 0.92, 0.9),
	&"flamethrower": Color(0.7, 0.2, 0.12), &"cannon": Color(0.4, 0.26, 0.16),
}
## Variants in heavy plate.
const PLATED: Array[StringName] = [&"ironbreaker", &"flamethrower"]


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	if variant == &"cannon":
		_draw_cannon(ci, o, s, tint, accent, alpha)
		return
	var head := o + Vector2(0, -44) * s
	if variant == &"runesmith":
		K.glow(ci, head + Vector2(10, 18) * s, 26.0 * s, RUNE, alpha * 0.7)
	_draw_back_gear(ci, o, s, tint, accent, alpha, variant)
	_draw_body(ci, o, s, tint, accent, alpha, variant)
	K.occlusion(ci, o + Vector2(2, -34) * s, Vector2(15, 5) * s, alpha)
	_draw_head(ci, head, s, tint, accent, alpha, variant)
	_draw_front_gear(ci, o, s, tint, accent, alpha, variant)


# --- Body ---------------------------------------------------------------------------

static func _draw_body(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var plated := PLATED.has(variant)
	# Short sturdy legs and big boots.
	for x in [-8.0, 8.0]:
		var leg := K.pts(o, s, [Vector2(x - 5, -15), Vector2(x + 5, -15), Vector2(x + 5, -4), Vector2(x - 5, -4)])
		var far: bool = x < 0.0
		var leg_color: Color = STEEL if plated else tint.darkened(0.4)
		K.part(ci, leg, leg_color.darkened(0.22) if far else leg_color, alpha, s)
		var boot := K.pts(o, s, [Vector2(x - 6, -7), Vector2(x + 5, -7), Vector2(x + 10, -2), Vector2(x + 10, 2),
			Vector2(x - 6, 2)])
		var boot_color: Color = IRON if plated else BOOTS
		K.part(ci, boot, boot_color.darkened(0.2) if far else boot_color, alpha, s)
	K.occlusion(ci, o + Vector2(0, -13) * s, Vector2(17, 3.5) * s, alpha)
	# Barrel-shaped torso.
	var torso := K.pts(o, s, [Vector2(-19, -12), Vector2(19, -12), Vector2(22, -24), Vector2(17, -36),
		Vector2(0, -38), Vector2(-17, -36), Vector2(-22, -24)])
	K.part(ci, torso, STEEL if plated else tint, alpha, s, o.x + 8 * s)
	if plated:
		for y in [-30.0, -22.0]:
			ci.draw_line(o + Vector2(-19, y) * s, o + Vector2(19, y) * s, K.a(IRON, alpha), 1.4 * s)
		K.ball(ci, o + Vector2(0, -26) * s, 4.0 * s, accent, alpha, s, false)
	elif variant == &"miner" or variant == &"prospector":
		# Leather apron.
		var apron := K.pts(o, s, [Vector2(-10, -12), Vector2(10, -12), Vector2(9, -30), Vector2(-9, -30)])
		K.part(ci, apron, LEATHER, alpha, s)
	# Broad belt with a big buckle.
	var belt := K.pts(o, s, [Vector2(-20, -19), Vector2(20, -19), Vector2(20, -14), Vector2(-20, -14)])
	K.part(ci, belt, LEATHER.darkened(0.2), alpha, s)
	var buckle := K.pts(o, s, [Vector2(-4, -20), Vector2(4, -20), Vector2(4, -13), Vector2(-4, -13)])
	K.part(ci, buckle, GOLD if variant != &"miner" else BRONZE, alpha, s)
	# Shoulders.
	for side in [-1.0, 1.0]:
		var pauldron := K.ellipse(o + Vector2(side * 17, -34) * s, Vector2(8, 6) * s, 16)
		K.part(ci, pauldron, STEEL if plated or variant == &"thunderer" else tint.darkened(0.2), alpha, s)


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var beard_color: Color = BEARD.get(variant, BEARD[&"miner"])
	var face := K.ellipse(head, Vector2(13, 12.5) * s, 24)
	K.part(ci, face, SKIN, alpha, s, head.x + 8 * s, 0.06, 0.06)
	# Big nose and eyes under bushy brows.
	K.ball(ci, head + Vector2(10, 4) * s, 4.2 * s, SKIN.darkened(0.08), alpha, s, false)
	K.eye(ci, head + Vector2(1, 0) * s, 3.6 * s, Color(0.35, 0.25, 0.15), Vector2(0.7, 0.1), alpha, s, 0.35)
	K.eye(ci, head + Vector2(8, -1) * s, 3.4 * s, Color(0.35, 0.25, 0.15), Vector2(0.7, 0.1), alpha, s, 0.35)
	ci.draw_circle(head + Vector2(-6, 6) * s, 2.4 * s, K.a(BLUSH, alpha))
	for brow in [[Vector2(-3, -5), Vector2(5, -4)], [Vector2(5, -5), Vector2(12, -4)]]:
		K.stroke(ci, head + brow[0] * s, head + brow[1] * s, 2.6, beard_color.darkened(0.1), alpha, s)
	# The beard: down to the belt, braided at the tip.
	var beard := K.pts(head, s, [Vector2(-11, 4), Vector2(-4, 8), Vector2(6, 9), Vector2(14, 6), Vector2(14, 16),
		Vector2(8, 26), Vector2(2, 30), Vector2(-6, 24), Vector2(-12, 14)])
	K.part(ci, beard, beard_color, alpha, s, head.x + 6 * s)
	ci.draw_line(head + Vector2(2, 12) * s, head + Vector2(2, 26) * s, K.a(beard_color.darkened(0.3), alpha), 1.2 * s)
	K.ball(ci, head + Vector2(2, 30) * s, 2.2 * s, GOLD, alpha, s, false)
	var stache := K.pts(head, s, [Vector2(2, 8), Vector2(8, 6), Vector2(16, 9), Vector2(9, 11)])
	K.part(ci, stache, beard_color.lightened(0.1), alpha, s)
	match variant:
		&"prospector":
			# Wide-brimmed hat.
			var crown := K.pts(head, s, [Vector2(-11, -8), Vector2(-9, -18), Vector2(9, -18), Vector2(11, -8)])
			K.part(ci, crown, tint.darkened(0.3), alpha, s)
			var brim := K.pts(head, s, [Vector2(-20, -7), Vector2(20, -7), Vector2(17, -3), Vector2(-17, -3)])
			K.part(ci, brim, tint.darkened(0.4), alpha, s)
		&"miner":
			# Helmet with a lamp.
			var helm := K.pts(head, s, [Vector2(-14, -2), Vector2(-12, -13), Vector2(0, -18), Vector2(12, -13),
				Vector2(14, -2)])
			K.part(ci, helm, BRONZE, alpha, s, head.x + 5 * s)
			K.glow(ci, head + Vector2(8, -11) * s, 10.0 * s, Color(1, 0.9, 0.5), alpha)
			K.ball(ci, head + Vector2(8, -11) * s, 3.4 * s, Color(1, 0.95, 0.7), alpha, s, false)
		&"thunderer":
			# Peaked cap with a bronze badge.
			var cap := K.pts(head, s, [Vector2(-14, -3), Vector2(-12, -12), Vector2(4, -16), Vector2(14, -10),
				Vector2(20, -6), Vector2(14, -4)])
			K.part(ci, cap, tint.darkened(0.25), alpha, s)
			K.ball(ci, head + Vector2(2, -10) * s, 2.2 * s, BRONZE, alpha, s, false)
		&"ironbreaker", &"flamethrower":
			# Horned closed helm with a face guard.
			var helm := K.pts(head, s, [Vector2(-15, 6), Vector2(-15, -10), Vector2(0, -18), Vector2(14, -11),
				Vector2(15, -2), Vector2(12, -2), Vector2(12, -6), Vector2(-2, -6), Vector2(-4, 6)])
			K.part(ci, helm, STEEL, alpha, s, head.x + 5 * s, 0.25, 0.2)
			if variant == &"ironbreaker":
				for side in [-1.0, 1.0]:
					var horn := K.pts(head, s, [Vector2(side * 10 - 3, -12), Vector2(side * 22, -22),
						Vector2(side * 12 + 2, -9)])
					K.part(ci, horn, Color(0.95, 0.9, 0.78), alpha, s)
			else:
				# Goggles for the flamer.
				K.ball(ci, head + Vector2(5, -4) * s, 4.0 * s, FIRE.darkened(0.2), alpha, s, false)
		&"engineer":
			# Goggles on the forehead, bald top.
			var scalp := K.pts(head, s, [Vector2(-13, -4), Vector2(-10, -12), Vector2(2, -14), Vector2(12, -9),
				Vector2(13, -4)])
			K.part(ci, scalp, SKIN, alpha, s)
			ci.draw_line(head + Vector2(-13, -7) * s, head + Vector2(13, -7) * s, K.a(LEATHER, alpha), 2.4 * s)
			for gx in [0.0, 8.0]:
				K.ball(ci, head + Vector2(gx, -8) * s, 3.6 * s, accent, alpha, s, false)
				ci.draw_circle(head + Vector2(gx - 1, -9) * s, 1.2 * s, K.a(Color(1, 1, 1, 0.7), alpha))
		&"runesmith":
			# Bronze circlet with a glowing rune.
			var band := K.pts(head, s, [Vector2(-13, -8), Vector2(13, -8), Vector2(13, -4), Vector2(-13, -4)])
			K.part(ci, band, BRONZE, alpha, s)
			K.glow(ci, head + Vector2(3, -6) * s, 7.0 * s, RUNE, alpha)
			ci.draw_line(head + Vector2(3, -9) * s, head + Vector2(3, -3) * s, K.a(RUNE.lightened(0.4), alpha), 1.6 * s)


static func _draw_back_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	match variant:
		&"miner":
			# Ore sack on the back.
			var sack := K.ellipse(o + Vector2(-20, -28) * s, Vector2(9, 11) * s, 16)
			K.part(ci, sack, LEATHER.lightened(0.15), alpha, s)
			K.ball(ci, o + Vector2(-20, -38) * s, 3.0 * s, STEEL, alpha, s, false)
		&"flamethrower":
			# Fuel tanks with a pipe.
			for x in [-26.0, -18.0]:
				var tank := K.pts(o, s, [Vector2(x - 4, -14), Vector2(x + 4, -14), Vector2(x + 4, -40), Vector2(x - 4, -40)])
				K.part(ci, tank, accent.darkened(0.2), alpha, s, o.x + (x + 2) * s)
				K.ball(ci, o + Vector2(x, -41) * s, 4.0 * s, BRONZE, alpha, s, false)
		&"engineer":
			# Tool backpack with a little chimney.
			var pack := K.pts(o, s, [Vector2(-28, -16), Vector2(-16, -16), Vector2(-16, -38), Vector2(-28, -38)])
			K.part(ci, pack, BRONZE.darkened(0.2), alpha, s)
			ci.draw_rect(Rect2(o + Vector2(-26, -46) * s, Vector2(4, 8) * s), K.a(IRON, alpha))
			for k in 2:
				ci.draw_circle(o + Vector2(-23 + k * 3, -50 - k * 6) * s, (3.0 + k) * s, K.a(Color(0.7, 0.7, 0.7, 0.5), alpha))


static func _draw_front_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var hand := o + Vector2(18, -22) * s
	match variant:
		&"prospector":
			# Gold pan full of nuggets.
			var pan := K.ellipse(hand + Vector2(6, 0) * s, Vector2(13, 4) * s, 16)
			K.part(ci, pan, IRON, alpha, s)
			for nx in [-4.0, 2.0, 7.0]:
				K.ball(ci, hand + Vector2(6 + nx, -3) * s, 2.4 * s, GOLD, alpha, s, false)
		&"miner":
			# Pickaxe over the shoulder.
			K.stroke(ci, hand + Vector2(-4, 6) * s, hand + Vector2(2, -34) * s, 3.2, WOOD, alpha, s)
			var head := K.pts(hand, s, [Vector2(-14, -30), Vector2(2, -38), Vector2(18, -32), Vector2(2, -34)])
			K.part(ci, head, STEEL, alpha, s)
		&"thunderer":
			# Long rifle held level, flared muzzle.
			K.stroke(ci, hand + Vector2(-16, 2) * s, hand + Vector2(30, -4) * s, 4.0, IRON, alpha, s)
			K.stroke(ci, hand + Vector2(-22, 6) * s, hand + Vector2(-6, 2) * s, 6.0, WOOD, alpha, s)
			var muzzle := K.pts(hand, s, [Vector2(28, -8), Vector2(34, -9), Vector2(34, 1), Vector2(28, 0)])
			K.part(ci, muzzle, BRONZE, alpha, s)
		&"ironbreaker":
			# Tower shield with a rune, axe behind it.
			K.stroke(ci, hand + Vector2(-4, 4) * s, hand + Vector2(4, -30) * s, 3.0, WOOD, alpha, s)
			var blade := K.pts(hand, s, [Vector2(2, -30), Vector2(14, -36), Vector2(16, -22), Vector2(4, -24)])
			K.part(ci, blade, STEEL, alpha, s)
			var shield := K.pts(o, s, [Vector2(12, -40), Vector2(28, -40), Vector2(30, -12), Vector2(20, -2),
				Vector2(10, -12)])
			K.part(ci, shield, accent, alpha, s, o.x + 24 * s, 0.25, 0.15)
			ci.draw_polyline(K.pts(o, s, [Vector2(20, -32), Vector2(20, -12), Vector2(14, -20), Vector2(26, -26)]),
				K.a(GOLD, alpha), 2.0 * s, true)
		&"engineer":
			# Big wrench.
			K.stroke(ci, hand + Vector2(-2, 6) * s, hand + Vector2(8, -22) * s, 4.0, STEEL, alpha, s)
			var jaw := K.pts(hand, s, [Vector2(2, -22), Vector2(14, -30), Vector2(18, -24), Vector2(12, -20),
				Vector2(14, -16), Vector2(8, -18)])
			K.part(ci, jaw, STEEL, alpha, s)
		&"runesmith":
			# Rune hammer and a glowing rune stone.
			K.stroke(ci, hand + Vector2(-2, 4) * s, hand + Vector2(6, -24) * s, 3.0, WOOD, alpha, s)
			var hammer := K.pts(hand, s, [Vector2(-2, -30), Vector2(14, -26), Vector2(12, -18), Vector2(-4, -22)])
			K.part(ci, hammer, BRONZE, alpha, s)
			var stone := K.pts(o, s, [Vector2(20, -2), Vector2(34, -2), Vector2(32, -14), Vector2(22, -14)])
			K.part(ci, stone, IRON.lightened(0.15), alpha, s)
			K.glow(ci, o + Vector2(27, -8) * s, 8.0 * s, RUNE, alpha)
			ci.draw_line(o + Vector2(27, -12) * s, o + Vector2(27, -4) * s, K.a(RUNE.lightened(0.4), alpha), 1.6 * s)
		&"flamethrower":
			# Bronze nozzle with a pilot flame.
			K.stroke(ci, o + Vector2(-16, -30) * s, hand, 3.0, IRON, alpha, s)
			var nozzle := K.pts(hand, s, [Vector2(-2, -4), Vector2(18, -6), Vector2(20, 2), Vector2(-2, 4)])
			K.part(ci, nozzle, BRONZE, alpha, s)
			K.glow(ci, hand + Vector2(24, -2) * s, 7.0 * s, FIRE, alpha)
			ci.draw_colored_polygon(K.pts(hand, s, [Vector2(20, -4), Vector2(30, -2), Vector2(20, 2)]), K.a(FIRE, alpha))
	# The hand itself.
	if variant != &"flamethrower":
		K.ball(ci, hand, 4.5 * s, SKIN, alpha, s, false)


## The siege cannon: a bronze barrel on a wooden carriage, a gunner behind it.
static func _draw_cannon(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	# Gunner (a small dwarf behind the gun).
	var gunner := o + Vector2(-16, 0) * s
	_draw_body(ci, gunner, s * 0.8, tint, accent, alpha, &"cannon")
	_draw_head(ci, gunner + Vector2(0, -44) * s * 0.8, s * 0.8, tint, accent, alpha, &"thunderer")
	# Carriage and wheel.
	var carriage := K.pts(o, s, [Vector2(-4, -6), Vector2(30, -6), Vector2(26, -20), Vector2(0, -16)])
	K.part(ci, carriage, WOOD, alpha, s)
	var wheel := o + Vector2(12, -8) * s
	K.ball(ci, wheel, 10.0 * s, WOOD.darkened(0.15), alpha, s, false)
	for i in 4:
		var dir := Vector2.from_angle(i * PI * 0.25 + 0.3)
		ci.draw_line(wheel - dir * 8.0 * s, wheel + dir * 8.0 * s, K.a(WOOD.darkened(0.45), alpha), 1.6 * s)
	ci.draw_arc(wheel, 10.0 * s, 0.0, TAU, 20, K.a(IRON, alpha), 2.2 * s, true)
	# Barrel tilted up a little.
	var barrel := K.pts(o, s, [Vector2(0, -24), Vector2(40, -34), Vector2(42, -24), Vector2(2, -14)])
	K.part(ci, barrel, BRONZE, alpha, s, o.x + 22 * s, 0.3, 0.15)
	for bx in [12.0, 30.0]:
		ci.draw_line(o + Vector2(bx, -30 + bx * -0.1) * s, o + Vector2(bx + 1, -19 + bx * -0.12) * s,
			K.a(BRONZE.darkened(0.35), alpha), 2.0 * s)
	var mouth := K.ellipse(o + Vector2(41, -29) * s, Vector2(3, 6) * s, 12)
	K.part(ci, mouth, BRONZE.darkened(0.2), alpha, s)
	ci.draw_circle(o + Vector2(41, -29) * s, 2.6 * s, K.a(Color(0.05, 0.04, 0.04), alpha))


## The Engineer's iron barricade: riveted plates between stone posts.
static func draw_barricade(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha := 1.0) -> void:
	for x in [-24.0, 20.0]:
		var post := K.pts(o, s, [Vector2(x - 5, 2), Vector2(x + 5, 2), Vector2(x + 4, -44), Vector2(x - 4, -44)])
		K.part(ci, post, Color(0.55, 0.53, 0.5), alpha, s)
	var plate := K.pts(o, s, [Vector2(-22, -4), Vector2(22, -4), Vector2(24, -38), Vector2(-24, -38)])
	K.part(ci, plate, tint, alpha, s, o.x + 10 * s, 0.25, 0.2)
	for y in [-32.0, -20.0, -9.0]:
		ci.draw_line(o + Vector2(-22, y) * s, o + Vector2(22, y) * s, K.a(tint.darkened(0.35), alpha), 1.5 * s)
		for rx in [-16.0, 0.0, 16.0]:
			ci.draw_circle(o + Vector2(rx, y - 2) * s, 1.6 * s, K.a(tint.lightened(0.35), alpha))
	# Spikes on top and an accent rune.
	for sx in [-16.0, -4.0, 8.0, 18.0]:
		var spike := K.pts(o, s, [Vector2(sx - 3, -38), Vector2(sx, -48), Vector2(sx + 3, -38)])
		K.part(ci, spike, STEEL, alpha, s)
	ci.draw_polyline(K.pts(o, s, [Vector2(-4, -28), Vector2(0, -14), Vector2(4, -28)]), K.a(accent, alpha), 2.0 * s, true)
