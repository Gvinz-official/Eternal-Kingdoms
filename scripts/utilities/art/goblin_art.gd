class_name GoblinArt
extends RefCounted
## Procedural cartoon goblins of the Underground Clans (face right): small
## and wiry, huge ears, long noses, yellow eyes and patched leather. Also
## draws the clans' gadgets that are not goblins at all: the snap trap, the
## spike pit, the powder keg and the junk wall.
## Variants: scavenger, slinger, alchemist, tinker.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const SKIN := Color(0.56, 0.66, 0.3)
const EYE := Color(1.0, 0.85, 0.2)
const LEATHER := Color(0.45, 0.3, 0.17)
const CLOTH := Color(0.62, 0.55, 0.3)
const WOOD := Color(0.5, 0.33, 0.18)
const RUST := Color(0.6, 0.38, 0.22)
const IRON := Color(0.45, 0.46, 0.5)
const STEEL := Color(0.7, 0.72, 0.76)
const ACID := Color(0.6, 1.0, 0.25)


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	var head := o + Vector2(2, -36) * s
	_draw_back_gear(ci, o, s, tint, accent, alpha, variant)
	_draw_body(ci, o, s, tint, accent, alpha, variant)
	K.occlusion(ci, o + Vector2(3, -28) * s, Vector2(11, 3.5) * s, alpha)
	_draw_head(ci, head, s, tint, accent, alpha, variant)
	_draw_front_gear(ci, o, s, tint, accent, alpha, variant)


static func _draw_body(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	# Skinny bent legs and bare feet with long toes.
	for x in [-6.0, 6.0]:
		var far: bool = x < 0.0
		var leg_skin: Color = SKIN.darkened(0.3 if far else 0.1)
		K.stroke(ci, o + Vector2(x, -16) * s, o + Vector2(x - 2, -2) * s, 4.0, leg_skin, alpha, s)
		var foot := K.pts(o, s, [Vector2(x - 5, -3), Vector2(x + 6, -3), Vector2(x + 9, 1), Vector2(x - 5, 1)])
		K.part(ci, foot, SKIN.darkened(0.35 if far else 0.15), alpha, s)
	# Hunched torso in a patched tunic.
	var torso := K.pts(o, s, [Vector2(-12, -12), Vector2(12, -12), Vector2(14, -22), Vector2(9, -30),
		Vector2(-6, -31), Vector2(-14, -24)])
	K.part(ci, torso, tint, alpha, s, o.x + 6 * s)
	var patch := K.pts(o, s, [Vector2(-8, -24), Vector2(-2, -25), Vector2(-1, -19), Vector2(-7, -18)])
	K.part(ci, patch, CLOTH, alpha, s)
	ci.draw_line(o + Vector2(-6, -22) * s, o + Vector2(-3, -21) * s, K.a(LEATHER, alpha), 1.0 * s)
	var belt := K.pts(o, s, [Vector2(-13, -16), Vector2(13, -16), Vector2(13, -12), Vector2(-13, -12)])
	K.part(ci, belt, LEATHER, alpha, s)
	K.ball(ci, o + Vector2(2, -14) * s, 2.4 * s, accent, alpha, s, false)


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	# Huge droopy ears first, so the head overlaps them.
	for side in [-1.0, 1.0]:
		var ear := K.pts(head, s, [Vector2(side * 7, -6), Vector2(side * 26, -12), Vector2(side * 20, -4),
			Vector2(side * 8, 2)])
		K.part(ci, ear, SKIN, alpha, s)
		ci.draw_line(head + Vector2(side * 10, -4) * s, head + Vector2(side * 20, -8) * s,
			K.a(SKIN.darkened(0.3), alpha), 1.2 * s)
	var face := K.ellipse(head, Vector2(11, 10.5) * s, 22)
	K.part(ci, face, SKIN, alpha, s, head.x + 6 * s, 0.08, 0.08)
	# Long pointy nose and a toothy grin.
	var nose := K.pts(head, s, [Vector2(6, -2), Vector2(22, 3), Vector2(7, 5)])
	K.part(ci, nose, SKIN.darkened(0.06), alpha, s)
	K.eye(ci, head + Vector2(1, -2) * s, 3.4 * s, EYE, Vector2(0.8, 0.1), alpha, s, 0.25)
	K.eye(ci, head + Vector2(8, -3) * s, 3.0 * s, EYE, Vector2(0.8, 0.1), alpha, s, 0.25)
	ci.draw_arc(head + Vector2(5, 6) * s, 4.0 * s, 0.2, PI - 0.4, 8, K.a(K.INK, alpha), 1.4 * s, true)
	for tx in [3.0, 7.0]:
		ci.draw_colored_polygon(K.pts(head, s, [Vector2(tx - 1, 7), Vector2(tx + 1, 7), Vector2(tx, 9.5)]),
			K.a(Color(1, 0.97, 0.85), alpha))
	match variant:
		&"scavenger":
			# Pot worn as a helmet.
			var pot := K.pts(head, s, [Vector2(-11, -5), Vector2(-9, -14), Vector2(9, -14), Vector2(11, -5)])
			K.part(ci, pot, IRON, alpha, s, head.x + 4 * s)
			K.stroke(ci, head + Vector2(10, -11) * s, head + Vector2(17, -13) * s, 2.0, IRON.darkened(0.2), alpha, s)
		&"slinger":
			# Bandana with knot.
			var band := K.pts(head, s, [Vector2(-11, -6), Vector2(10, -8), Vector2(10, -4), Vector2(-11, -2)])
			K.part(ci, band, accent, alpha, s)
			var knot := K.pts(head, s, [Vector2(-11, -4), Vector2(-18, -9), Vector2(-17, 0)])
			K.part(ci, knot, accent.darkened(0.2), alpha, s)
		&"alchemist":
			# Goggles with green lenses and a singed tuft of hair.
			for gx in [1.0, 8.0]:
				K.ball(ci, head + Vector2(gx, -3) * s, 3.8 * s, ACID.darkened(0.3), alpha, s, false)
				ci.draw_circle(head + Vector2(gx - 1, -4) * s, 1.2 * s, K.a(Color(1, 1, 1, 0.7), alpha))
			ci.draw_line(head + Vector2(-10, -3) * s, head + Vector2(11, -4) * s, K.a(LEATHER, alpha), 1.6 * s)
			for hx in [-4.0, -1.0, 2.0]:
				K.stroke(ci, head + Vector2(hx, -10) * s, head + Vector2(hx + 1, -16) * s, 1.4, Color(0.2, 0.2, 0.2), alpha, s)
		&"tinker":
			# Monocle loupe and a leather cap.
			var cap := K.pts(head, s, [Vector2(-11, -5), Vector2(-8, -13), Vector2(8, -13), Vector2(11, -6)])
			K.part(ci, cap, LEATHER, alpha, s)
			K.ball(ci, head + Vector2(8, -3) * s, 4.4 * s, Color(0.8, 0.9, 1.0, 0.7), alpha, s, false)
			ci.draw_arc(head + Vector2(8, -3) * s, 4.4 * s, 0, TAU, 14, K.a(Color(0.85, 0.65, 0.25), alpha), 1.6 * s)


static func _draw_back_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	match variant:
		&"scavenger":
			# Overflowing junk sack.
			var sack := K.ellipse(o + Vector2(-16, -22) * s, Vector2(10, 12) * s, 16)
			K.part(ci, sack, CLOTH.darkened(0.1), alpha, s)
			K.ball(ci, o + Vector2(-19, -34) * s, 3.0 * s, Color(0.98, 0.8, 0.32), alpha, s, false)
			K.stroke(ci, o + Vector2(-12, -33) * s, o + Vector2(-6, -44) * s, 2.0, RUST, alpha, s)
		&"alchemist":
			# Bubbling flask rack.
			for i in 3:
				var c := o + Vector2(-20 + i * 5, -28 + (i % 2) * 3) * s
				K.ball(ci, c, 3.6 * s, [ACID, Color(0.7, 0.4, 1.0), Color(1.0, 0.5, 0.3)][i], alpha, s, false)
		&"tinker":
			# Crate of springs and teeth for the traps.
			var crate := K.pts(o, s, [Vector2(-26, -10), Vector2(-14, -10), Vector2(-14, -26), Vector2(-26, -26)])
			K.part(ci, crate, WOOD, alpha, s)
			ci.draw_line(o + Vector2(-26, -18) * s, o + Vector2(-14, -18) * s, K.a(WOOD.darkened(0.4), alpha), 1.2 * s)
			ci.draw_arc(o + Vector2(-20, -30) * s, 4.0 * s, PI, TAU, 8, K.a(STEEL, alpha), 1.8 * s)


static func _draw_front_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var hand := o + Vector2(15, -18) * s
	match variant:
		&"scavenger":
			# A rusty hook on a stick.
			K.stroke(ci, hand + Vector2(-2, 6) * s, hand + Vector2(6, -22) * s, 2.6, WOOD, alpha, s)
			ci.draw_arc(hand + Vector2(10, -22) * s, 4.0 * s, PI, TAU * 0.95, 8, K.a(RUST, alpha), 2.0 * s)
		&"slinger":
			# Sling swung overhead.
			K.stroke(ci, hand, hand + Vector2(8, -18) * s, 1.4, LEATHER, alpha, s)
			K.stroke(ci, hand, hand + Vector2(14, -12) * s, 1.4, LEATHER, alpha, s)
			K.ball(ci, hand + Vector2(11, -16) * s, 3.4 * s, Color(0.6, 0.58, 0.55), alpha, s, false)
			for i in 3:
				ci.draw_arc(hand + Vector2(8, -14) * s, (10.0 + i * 3.0) * s, -PI * 0.9, -PI * 0.4, 8,
					K.a(Color(1, 1, 1, 0.25 - i * 0.07), alpha), 1.2 * s)
		&"alchemist":
			# Flask ready to throw.
			var flask := hand + Vector2(4, -6) * s
			K.ball(ci, flask, 5.0 * s, ACID, alpha, s, false)
			ci.draw_rect(Rect2(flask + Vector2(-1.5, -9) * s, Vector2(3, 5) * s), K.a(Color(0.85, 0.9, 0.95), alpha))
			K.glow(ci, flask, 9.0 * s, ACID, alpha * 0.8)
		&"tinker":
			# Spanner and a sprung snare jaw.
			K.stroke(ci, hand + Vector2(-2, 4) * s, hand + Vector2(6, -16) * s, 2.6, STEEL, alpha, s)
			ci.draw_arc(hand + Vector2(7, -18) * s, 3.6 * s, 0.6, TAU - 0.6, 10, K.a(STEEL, alpha), 2.2 * s)
	K.ball(ci, hand, 3.4 * s, SKIN, alpha, s, false)


# --- Gadgets ---------------------------------------------------------------------

## A rusty snap trap lying on the ground: open jaws with teeth. [param armed]
## false draws it half-buried while it is being set.
static func draw_snap_trap(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	ci.draw_set_transform(o + Vector2(0, -4) * s, 0.0, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, 20.0 * s, K.a(Color(0.25, 0.18, 0.1, 0.55), alpha))
	ci.draw_arc(Vector2.ZERO, 16.0 * s, 0.0, TAU, 24, K.a(tint, alpha), 3.4 * s, true)
	ci.draw_arc(Vector2.ZERO, 16.0 * s, 0.0, TAU, 24, K.a(K.INK, alpha), 0.9 * s, true)
	ci.draw_set_transform(Vector2.ZERO)
	for side in [-1.0, 1.0]:
		var jaw := o + Vector2(side * 12, -6) * s
		for i in 5:
			var tx := -8.0 + i * 4.0
			var tooth := K.pts(jaw, s, [Vector2(-side * 2, tx - 1.6), Vector2(-side * 2, tx + 1.6),
				Vector2(-side * 7, tx)])
			K.part(ci, PackedVector2Array([tooth[0], tooth[1], tooth[2]]), STEEL, alpha, s * 0.6)
	K.ball(ci, o + Vector2(0, -5) * s, 4.2 * s, accent, alpha, s, false)
	ci.draw_line(o + Vector2(-16, -5) * s, o + Vector2(16, -5) * s, K.a(tint.darkened(0.3), alpha), 1.6 * s)


## A pit lined with sharpened stakes, half covered by leaves.
static func draw_spike_pit(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	ci.draw_set_transform(o + Vector2(0, -4) * s, 0.0, Vector2(1.0, 0.38))
	ci.draw_circle(Vector2.ZERO, 26.0 * s, K.a(Color(0.18, 0.12, 0.07, 0.85), alpha))
	ci.draw_circle(Vector2(0, -3) * s, 22.0 * s, K.a(Color(0.08, 0.05, 0.03, 0.9), alpha))
	ci.draw_set_transform(Vector2.ZERO)
	for i in 7:
		var x := -18.0 + i * 6.0
		var h := 14.0 + (i % 3) * 4.0
		var stake := K.pts(o, s, [Vector2(x - 2.4, -2), Vector2(x + 2.4, -2), Vector2(x + 0.6, -h)])
		K.part(ci, stake, tint, alpha, s * 0.7)
	for leaf in [Vector2(-20, -3), Vector2(16, -1), Vector2(-4, 0)]:
		var l := K.ellipse(o + (leaf as Vector2) * s, Vector2(6, 2.4) * s, 10)
		ci.draw_colored_polygon(l, K.a(accent, alpha))


## A powder keg with a lit fuse: goes off in a big blast.
static func draw_powder_keg(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	var keg := K.pts(o, s, [Vector2(-13, 0), Vector2(13, 0), Vector2(16, -14), Vector2(13, -30),
		Vector2(-13, -30), Vector2(-16, -14)])
	K.part(ci, keg, tint, alpha, s, o.x + 6 * s)
	for y in [-6.0, -24.0]:
		ci.draw_line(o + Vector2(-14, y) * s, o + Vector2(14, y) * s, K.a(IRON, alpha), 2.2 * s)
	# Skull-and-crossbones splash of paint.
	K.ball(ci, o + Vector2(0, -16) * s, 4.6 * s, Color(0.95, 0.92, 0.85), alpha, s, false)
	for d in [Vector2(-6, -10), Vector2(6, -10)]:
		ci.draw_line(o + Vector2(0, -16) * s, o + (d as Vector2) * s, K.a(Color(0.95, 0.92, 0.85), alpha), 1.8 * s)
	ci.draw_circle(o + Vector2(-1.5, -17) * s, 1.0 * s, K.a(K.INK, alpha))
	ci.draw_circle(o + Vector2(1.5, -17) * s, 1.0 * s, K.a(K.INK, alpha))
	# Fuse and spark.
	ci.draw_polyline(K.pts(o, s, [Vector2(2, -30), Vector2(5, -36), Vector2(2, -41), Vector2(6, -45)]),
		K.a(Color(0.3, 0.25, 0.2), alpha), 1.8 * s, true)
	K.glow(ci, o + Vector2(6, -46) * s, 9.0 * s, accent, alpha)
	K.sparkle(ci, o + Vector2(6, -46) * s, 5.0 * s, Color(1, 0.95, 0.6), alpha)


## A wall of scrap: planks, a cart wheel, a door and spikes, bound with rope.
static func draw_junk_wall(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	for i in 4:
		var x := -20.0 + i * 12.0
		var plank := K.pts(o, s, [Vector2(x - 6, 2), Vector2(x + 6, 2), Vector2(x + 5 + (i % 2) * 2, -40 + (i % 3) * 5),
			Vector2(x - 5, -38 + (i % 2) * 6)])
		K.part(ci, plank, tint.darkened(0.08 * i), alpha, s)
	var wheel := o + Vector2(-8, -18) * s
	ci.draw_arc(wheel, 10.0 * s, 0.0, TAU, 18, K.a(WOOD.darkened(0.3), alpha), 3.0 * s, true)
	for i in 3:
		var d := Vector2.from_angle(i * PI / 3.0)
		ci.draw_line(wheel - d * 9.0 * s, wheel + d * 9.0 * s, K.a(WOOD.darkened(0.3), alpha), 1.6 * s)
	var door := K.pts(o, s, [Vector2(4, -6), Vector2(20, -8), Vector2(22, -30), Vector2(6, -28)])
	K.part(ci, door, RUST, alpha, s)
	ci.draw_circle(o + Vector2(17, -18) * s, 1.6 * s, K.a(Color(0.98, 0.8, 0.32), alpha))
	for sx in [-18.0, -2.0, 14.0]:
		var spike := K.pts(o, s, [Vector2(sx - 2.5, -36), Vector2(sx + 12, -46), Vector2(sx + 2.5, -33)])
		K.part(ci, spike, STEEL, alpha, s * 0.7)
	ci.draw_line(o + Vector2(-24, -22) * s, o + Vector2(24, -24) * s, K.a(accent, alpha), 2.0 * s)
