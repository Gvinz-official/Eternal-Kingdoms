class_name BeastArt
extends RefCounted
## Procedural cartoon creatures: the elven Grove Guardian (a walking tree),
## the summoned spirit wolf and the orcs' war wolf.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const LEAVES := Color(0.27, 0.6, 0.3)
const MOSS := Color(0.42, 0.62, 0.28)
const MUSHROOM := Color(0.9, 0.32, 0.28)
const FUR := Color(0.36, 0.34, 0.38)


## Ancient grove guardian (tank): bark trunk with knots and moss, a crown of
## leaf clusters with flowers, glowing eyes in hollows and branch arms.
static func draw_grove_guardian(ci: CanvasItem, o: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	# Roots.
	for root in [[Vector2(-16, -6), Vector2(-30, 2)], [Vector2(-8, -4), Vector2(-14, 3)],
			[Vector2(10, -4), Vector2(16, 3)], [Vector2(16, -6), Vector2(31, 2)]]:
		K.stroke(ci, o + (root[0] as Vector2) * s, o + (root[1] as Vector2) * s, 5.0, tint.darkened(0.2), alpha, s)
	# Back arm (behind the trunk).
	K.stroke(ci, o + Vector2(18, -40) * s, o + Vector2(36, -28) * s, 6.0, tint.darkened(0.25), alpha, s)
	K.stroke(ci, o + Vector2(33, -30) * s, o + Vector2(40, -36) * s, 3.0, tint.darkened(0.25), alpha, s)
	# Trunk, slightly tapered and bulging.
	var trunk := K.pts(o, s, [Vector2(-24, 0), Vector2(-12, 2), Vector2(12, 2), Vector2(24, 0),
		Vector2(21, -24), Vector2(22, -46), Vector2(18, -60), Vector2(-18, -60), Vector2(-22, -46), Vector2(-21, -24)])
	K.body(ci, trunk, tint, alpha, s, o.x + 7 * s, 0.12, 0.25)
	# Bark grooves.
	var groove := K.a(tint.darkened(0.45), alpha)
	for line in [[Vector2(-13, -2), Vector2(-15, -22), Vector2(-12, -44)], [Vector2(1, -1), Vector2(3, -18)],
			[Vector2(14, -2), Vector2(12, -20), Vector2(15, -38)]]:
		ci.draw_polyline(K.pts(o, s, line), groove, 1.8 * s, true)
	# Moss patch and knot.
	var moss := K.pts(o, s, [Vector2(-22, -16), Vector2(-14, -20), Vector2(-8, -14), Vector2(-12, -8), Vector2(-21, -8)])
	K.body(ci, moss, MOSS, alpha, s)
	var knot := K.ellipse(o + Vector2(12, -12) * s, Vector2(3.5, 4.5) * s, 12)
	K.body(ci, knot, tint.darkened(0.4), alpha, s)
	# Face: dark hollows with glowing eyes, a wooden grin.
	for x in [-7.0, 9.0]:
		var hollow := K.ellipse(o + Vector2(x, -42) * s, Vector2(5.5, 6) * s, 14)
		K.fill(ci, hollow, K.a(Color(0.08, 0.05, 0.04), alpha))
		K.glow(ci, o + Vector2(x + 0.8, -42) * s, 6.0 * s, accent, alpha)
		ci.draw_circle(o + Vector2(x + 0.8, -42) * s, 2.4 * s, K.a(accent.lightened(0.4), alpha))
	ci.draw_line(o + Vector2(-13, -48) * s, o + Vector2(-2, -50) * s, groove, 2.4 * s, true)
	ci.draw_line(o + Vector2(4, -50) * s, o + Vector2(15, -48) * s, groove, 2.4 * s, true)
	var grin := K.pts(o, s, [Vector2(-6, -31), Vector2(10, -31), Vector2(7, -27), Vector2(-3, -27)])
	K.fill(ci, grin, K.a(Color(0.1, 0.06, 0.04), alpha))
	# Front arm reaching out with leafy twigs.
	K.stroke(ci, o + Vector2(-19, -40) * s, o + Vector2(-34, -54) * s, 6.0, tint, alpha, s)
	K.stroke(ci, o + Vector2(-31, -51) * s, o + Vector2(-40, -50) * s, 3.0, tint, alpha, s)
	_leaf_cluster(ci, o + Vector2(-37, -58) * s, 7.5 * s, alpha, s)
	# Crown.
	for c in [Vector2(-19, -64), Vector2(19, -64), Vector2(-10, -78), Vector2(10, -79), Vector2(0, -66), Vector2(0, -86)]:
		_leaf_cluster(ci, o + (c as Vector2) * s, 13.0 * s, alpha, s)
	for f in [Vector2(-14, -74), Vector2(12, -70), Vector2(3, -88)]:
		_flower(ci, o + (f as Vector2) * s, 3.0 * s, alpha)
	# Mushrooms at the roots.
	for m in [Vector2(-22, -2), Vector2(20, -1)]:
		var stem := o + (m as Vector2) * s
		K.stroke(ci, stem, stem + Vector2(0, -5) * s, 2.2, Color(0.95, 0.9, 0.8), alpha, s)
		var cap := K.pts(stem, s, [Vector2(-5, -4), Vector2(0, -9), Vector2(5, -4)])
		K.body(ci, cap, MUSHROOM, alpha, s)
		ci.draw_circle(stem + Vector2(-1.5, -6) * s, 0.9 * s, K.a(Color.WHITE, alpha))


static func _leaf_cluster(ci: CanvasItem, center: Vector2, r: float, alpha: float, s: float) -> void:
	var blob := PackedVector2Array()
	for i in 30:
		var angle := i * TAU / 30.0
		var bump := r * (0.9 + 0.1 * cos(angle * 6.0))
		blob.append(center + Vector2(cos(angle), sin(angle)) * bump)
	K.body(ci, blob, LEAVES, alpha, s, center.x + r * 0.35, 0.2, 0.15)
	ci.draw_circle(center + Vector2(-0.3, -0.35) * r, r * 0.3, K.a(Color(0.55, 0.82, 0.45, 0.8), alpha))


static func _flower(ci: CanvasItem, center: Vector2, r: float, alpha: float) -> void:
	for i in 5:
		ci.draw_circle(center + Vector2.from_angle(i * TAU / 5.0) * r, r * 0.75, K.a(Color(1, 0.85, 0.95), alpha))
	ci.draw_circle(center, r * 0.6, K.a(Color(1, 0.8, 0.3), alpha))


## Translucent spirit wolf facing right (summoned creature), trailing wisps.
static func draw_spirit_wolf(ci: CanvasItem, o: Vector2, s: float, tint: Color,
		accent: Color, alpha := 1.0) -> void:
	var a := alpha * 0.85
	K.glow(ci, o + Vector2(0, -28) * s, 32.0 * s, tint, alpha * 0.8)
	for w in [Vector2(-40, -36), Vector2(-48, -26), Vector2(-36, -18)]:
		ci.draw_circle(o + (w as Vector2) * s, 3.0 * s, K.a(Color(accent, 0.6), alpha))
	_wolf_body(ci, o, s, tint, accent, a, 1.0, Color(tint.lightened(0.5), 0.9))


## Orcish war wolf facing left (mount of the wolf rider).
static func draw_war_wolf(ci: CanvasItem, o: Vector2, s: float, eye_color: Color, alpha := 1.0) -> void:
	_wolf_body(ci, o, s, FUR, eye_color, alpha, -1.0, FUR.lightened(0.35))


## Shared wolf: [param dir] 1 faces right, -1 faces left.
static func _wolf_body(ci: CanvasItem, o: Vector2, s: float, fur: Color, eye_color: Color,
		alpha: float, dir: float, belly: Color) -> void:
	var f := Vector2(dir, 1)
	# Far legs (darker), body, near legs.
	for x in [-14.0, 16.0]:
		_leg(ci, o + Vector2(x * dir + 3 * dir, 0) * s, s, fur.darkened(0.3), alpha)
	# Tail.
	var tail := K.pts(o, s, [Vector2(-22, -32) * f, Vector2(-38, -48) * f, Vector2(-44, -40) * f,
		Vector2(-36, -32) * f, Vector2(-22, -26) * f])
	K.body(ci, tail, fur, alpha, s)
	# Body.
	var torso := K.pts(o, s, [Vector2(-26, -22) * f, Vector2(-28, -34) * f, Vector2(-14, -44) * f,
		Vector2(10, -46) * f, Vector2(24, -40) * f, Vector2(26, -26) * f, Vector2(14, -18) * f, Vector2(-14, -18) * f])
	K.body(ci, torso, fur, alpha, s, o.x + 6 * s)
	var chest := K.pts(o, s, [Vector2(14, -22) * f, Vector2(21, -36) * f, Vector2(25, -27) * f, Vector2(19, -19) * f])
	K.fill(ci, chest, K.a(belly, alpha))
	# Fur tufts along the back.
	for x in [-12.0, -2.0, 8.0]:
		var tuft := K.pts(o, s, [Vector2(x - 4, -43) * f, Vector2(x + 1, -50) * f, Vector2(x + 4, -44) * f])
		K.body(ci, tuft, fur.darkened(0.12), alpha, s)
	for x in [-18.0, 12.0]:
		_leg(ci, o + Vector2(x * dir, 0) * s, s, fur, alpha)
	# Head with ears, snout and teeth.
	var head := o + Vector2(28 * dir, -42) * s
	for ear in [-6.0, 3.0]:
		var e := K.pts(head, s, [Vector2(ear - 4, -6) * f, Vector2(ear - 1, -19) * f, Vector2(ear + 4, -6) * f])
		K.body(ci, e, fur.darkened(0.15), alpha, s)
	var skull := K.pts(head, s, [Vector2(-10, 6) * f, Vector2(-11, -4) * f, Vector2(-3, -10) * f,
		Vector2(6, -8) * f, Vector2(19, -2) * f, Vector2(20, 3) * f, Vector2(8, 8) * f])
	K.body(ci, skull, fur, alpha, s)
	var jaw := K.pts(head, s, [Vector2(-2, 8) * f, Vector2(17, 4) * f, Vector2(14, 9) * f, Vector2(0, 11) * f])
	K.body(ci, jaw, fur.darkened(0.2), alpha, s)
	for t in [8.0, 13.0]:
		K.fill(ci, K.pts(head, s, [Vector2(t, 3.5) * f, Vector2(t + 1.2, 7) * f, Vector2(t + 2.4, 3.5) * f]),
			K.a(Color.WHITE, alpha))
	ci.draw_circle(head + Vector2(19.5 * dir, -0.5) * s, 2.0 * s, K.a(K.INK, alpha))
	K.glow(ci, head + Vector2(3 * dir, -3) * s, 4.0 * s, eye_color, alpha)
	ci.draw_circle(head + Vector2(3 * dir, -3) * s, 1.8 * s, K.a(eye_color.lightened(0.3), alpha))


static func _leg(ci: CanvasItem, foot: Vector2, s: float, fur: Color, alpha: float) -> void:
	var leg := K.pts(foot, s, [Vector2(-5, -26), Vector2(5, -26), Vector2(3, -12), Vector2(2.4, -3),
		Vector2(-2.4, -3), Vector2(-3, -12)])
	K.body(ci, leg, fur, alpha, s)
	var paw := K.ellipse(foot + Vector2(0, -1.5) * s, Vector2(4.5, 2.6) * s, 12)
	K.body(ci, paw, fur.darkened(0.1), alpha, s)
