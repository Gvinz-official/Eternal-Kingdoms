class_name UndeadArt
extends RefCounted
## Procedural cartoon undead of the Kingdom of the Dead (face right): bony,
## hollow-eyed and glowing with cold ghost-light in violet and icy blue.
## Variants: gravedigger, skeleton_archer, skeleton_warrior, ghoul,
## necromancer, banshee, bone_golem, lich.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const BONE := Color(0.9, 0.88, 0.8)
const BONE_DARK := Color(0.66, 0.63, 0.56)
const GHOST := Color(0.55, 1.0, 0.75)
const VIOLET := Color(0.6, 0.35, 0.95)
const ICE := Color(0.55, 0.8, 1.0)
const ROT := Color(0.5, 0.6, 0.5)
const CLOTH := Color(0.22, 0.18, 0.3)
const WOOD := Color(0.42, 0.3, 0.2)
const IRON := Color(0.42, 0.42, 0.48)

const SKELETAL: Array[StringName] = [&"skeleton_archer", &"skeleton_warrior", &"bone_golem"]
const ROBED: Array[StringName] = [&"necromancer", &"lich", &"gravedigger"]


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	match variant:
		&"banshee":
			_draw_banshee(ci, o, s, tint, accent, alpha)
			return
		&"bone_golem":
			_draw_golem(ci, o, s, tint, accent, alpha)
			return
	if variant == &"lich" or variant == &"necromancer":
		K.glow(ci, o + Vector2(0, -34) * s, 28.0 * s, accent, alpha * 0.6)
	_draw_back(ci, o, s, tint, accent, alpha, variant)
	if ROBED.has(variant):
		_draw_robe(ci, o, s, tint, accent, alpha, variant)
	elif variant == &"ghoul":
		_draw_ghoul_body(ci, o, s, tint, accent, alpha)
	else:
		_draw_skeleton_body(ci, o, s, tint, accent, alpha, variant)
	var head := o + Vector2(2, -48) * s
	if variant == &"ghoul":
		head = o + Vector2(10, -34) * s
	K.occlusion(ci, head + Vector2(0, 11) * s, Vector2(11, 3.5) * s, alpha)
	_draw_head(ci, head, s, tint, accent, alpha, variant)
	_draw_front(ci, o, s, tint, accent, alpha, variant)


# --- Bodies -------------------------------------------------------------------

static func _draw_skeleton_body(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	for x in [-6.0, 6.0]:
		K.stroke(ci, o + Vector2(x, -20) * s, o + Vector2(x, -2) * s, 3.0, BONE_DARK if x < 0.0 else BONE, alpha, s)
		K.ball(ci, o + Vector2(x, -11) * s, 2.4 * s, BONE, alpha, s, false)
		var foot := K.pts(o, s, [Vector2(x - 3, -3), Vector2(x + 6, -3), Vector2(x + 6, 1), Vector2(x - 3, 1)])
		K.part(ci, foot, BONE, alpha, s * 0.7)
	var pelvis := K.ellipse(o + Vector2(0, -21) * s, Vector2(9, 4) * s, 14)
	K.part(ci, pelvis, BONE, alpha, s)
	# Spine and ribs (behind armour scraps for the warrior).
	K.stroke(ci, o + Vector2(0, -22) * s, o + Vector2(0, -42) * s, 3.0, BONE_DARK, alpha, s)
	for i in 4:
		var y := -38.0 + i * 4.5
		var w := 11.0 - i * 1.2
		ci.draw_arc(o + Vector2(0, y) * s, w * s, PI * 0.1, PI * 0.9, 8, K.a(K.INK, alpha), 3.4 * s, true)
		ci.draw_arc(o + Vector2(0, y) * s, w * s, PI * 0.1, PI * 0.9, 8, K.a(BONE, alpha), 2.0 * s, true)
	if variant == &"skeleton_warrior":
		var plate := K.pts(o, s, [Vector2(-11, -26), Vector2(11, -26), Vector2(12, -40), Vector2(-12, -40)])
		K.part(ci, plate, tint, alpha, s, o.x + 6 * s, 0.2, 0.2)
		ci.draw_line(o + Vector2(-8, -34) * s, o + Vector2(8, -32) * s, K.a(tint.darkened(0.4), alpha), 1.4 * s)
	for side in [-1.0, 1.0]:
		K.ball(ci, o + Vector2(side * 12, -41) * s, 3.4 * s, BONE, alpha, s, false)


static func _draw_robe(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var robe := K.pts(o, s, [Vector2(-16, 2), Vector2(16, 2), Vector2(12, -30), Vector2(8, -42), Vector2(-8, -42),
		Vector2(-12, -30)])
	K.part(ci, robe, tint, alpha, s, o.x + 6 * s)
	# Ragged hem.
	for i in 5:
		var x := -14.0 + i * 7.0
		ci.draw_colored_polygon(K.pts(o, s, [Vector2(x, 1), Vector2(x + 7, 1), Vector2(x + 3.5, 6)]),
			K.a(tint.darkened(0.2), alpha))
	var trim := K.pts(o, s, [Vector2(-3, 2), Vector2(3, 2), Vector2(3, -40), Vector2(-3, -40)])
	K.part(ci, trim, accent.darkened(0.3) if variant != &"gravedigger" else Color(0.4, 0.32, 0.22), alpha, s * 0.6)
	if variant == &"lich":
		for side in [-1.0, 1.0]:
			var spike := K.pts(o, s, [Vector2(side * 8, -42), Vector2(side * 18, -50), Vector2(side * 14, -38)])
			K.part(ci, spike, BONE, alpha, s * 0.8)


static func _draw_ghoul_body(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	# Hunched on all fours-ish: crouched legs, long arms, bony back.
	for x in [-10.0, 0.0]:
		var leg := K.pts(o, s, [Vector2(x - 4, -2), Vector2(x + 4, -2), Vector2(x + 6, -14), Vector2(x - 2, -16)])
		K.part(ci, leg, ROT, alpha, s)
	var back := K.pts(o, s, [Vector2(-16, -12), Vector2(10, -16), Vector2(18, -26), Vector2(8, -36), Vector2(-8, -34),
		Vector2(-18, -22)])
	K.part(ci, back, ROT.lightened(0.05), alpha, s, o.x + 6 * s)
	for i in 4:
		var p := o + Vector2(-10 + i * 5, -34 + absf(i - 1.5) * 1.5) * s
		ci.draw_colored_polygon(K.pts(p, s, [Vector2(-2, 1), Vector2(0, -5), Vector2(2, 1)]), K.a(BONE, alpha))
	var rag := K.pts(o, s, [Vector2(-14, -14), Vector2(8, -17), Vector2(6, -11), Vector2(-12, -9)])
	K.part(ci, rag, tint, alpha, s)


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	if variant == &"ghoul":
		var face := K.ellipse(head, Vector2(11, 9) * s, 20)
		K.part(ci, face, ROT.lightened(0.1), alpha, s, head.x + 5 * s)
		for ex in [2.0, 8.0]:
			ci.draw_circle(head + Vector2(ex, -2) * s, 2.6 * s, K.a(Color(0.1, 0.05, 0.05), alpha))
			ci.draw_circle(head + Vector2(ex, -2) * s, 1.2 * s, K.a(Color(1.0, 0.35, 0.3), alpha))
		var jaw := K.pts(head, s, [Vector2(2, 4), Vector2(14, 3), Vector2(12, 8), Vector2(3, 8)])
		K.part(ci, jaw, Color(0.25, 0.08, 0.08), alpha, s * 0.6)
		for tx in [5.0, 8.0, 11.0]:
			ci.draw_colored_polygon(K.pts(head, s, [Vector2(tx - 1, 4), Vector2(tx + 1, 4), Vector2(tx, 7)]),
				K.a(BONE, alpha))
		return
	# A skull (under a hood for robed casters).
	var skull := K.ellipse(head, Vector2(10, 10.5) * s, 22)
	K.part(ci, skull, BONE, alpha, s, head.x + 5 * s, 0.06, 0.08)
	var jaw := K.pts(head, s, [Vector2(-3, 6), Vector2(9, 6), Vector2(8, 11), Vector2(-2, 11)])
	K.part(ci, jaw, BONE_DARK, alpha, s * 0.7)
	for tx in [0.0, 3.0, 6.0]:
		ci.draw_line(head + Vector2(tx, 6) * s, head + Vector2(tx, 10) * s, K.a(K.INK, alpha), 0.9 * s)
	var glow_color := accent if variant != &"gravedigger" else GHOST
	for ex in [0.0, 7.0]:
		ci.draw_circle(head + Vector2(ex, -1) * s, 3.0 * s, K.a(Color(0.05, 0.03, 0.08), alpha))
		K.glow(ci, head + Vector2(ex, -1) * s, 4.0 * s, glow_color, alpha)
		ci.draw_circle(head + Vector2(ex, -1) * s, 1.3 * s, K.a(glow_color.lightened(0.4), alpha))
	ci.draw_colored_polygon(K.pts(head, s, [Vector2(3, 2), Vector2(5, 2), Vector2(4, 5)]), K.a(K.INK, alpha))
	match variant:
		&"necromancer", &"gravedigger":
			var hood := K.pts(head, s, [Vector2(-14, 8), Vector2(-14, -6), Vector2(-4, -15), Vector2(8, -14),
				Vector2(14, -6), Vector2(11, -7), Vector2(6, -10), Vector2(-6, -9), Vector2(-9, 8)])
			K.part(ci, hood, tint.darkened(0.15), alpha, s)
		&"lich":
			var crown := K.pts(head, s, [Vector2(-10, -7), Vector2(-9, -17), Vector2(-5, -11), Vector2(0, -20),
				Vector2(5, -11), Vector2(9, -17), Vector2(10, -7)])
			K.part(ci, crown, Color(0.75, 0.68, 0.4), alpha, s)
			ci.draw_circle(head + Vector2(0, -12) * s, 1.8 * s, K.a(accent, alpha))
		&"skeleton_warrior":
			var helm := K.pts(head, s, [Vector2(-11, 0), Vector2(-10, -10), Vector2(0, -14), Vector2(10, -10),
				Vector2(11, -3), Vector2(4, -4), Vector2(-4, 2)])
			K.part(ci, helm, IRON, alpha, s, head.x + 4 * s)
		&"skeleton_archer":
			var cap := K.pts(head, s, [Vector2(-11, -3), Vector2(-7, -12), Vector2(6, -13), Vector2(11, -5)])
			K.part(ci, cap, tint, alpha, s)


static func _draw_back(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	match variant:
		&"skeleton_archer":
			var quiver := K.pts(o, s, [Vector2(-16, -24), Vector2(-9, -26), Vector2(-6, -44), Vector2(-13, -42)])
			K.part(ci, quiver, WOOD, alpha, s)
			for i in 3:
				K.stroke(ci, o + Vector2(-10 + i * 2, -42) * s, o + Vector2(-8 + i * 2, -50) * s, 1.2, BONE_DARK, alpha, s)
		&"gravedigger":
			# Lantern on a pole behind him.
			K.stroke(ci, o + Vector2(-16, 0) * s, o + Vector2(-16, -56) * s, 2.2, WOOD, alpha, s)
			K.glow(ci, o + Vector2(-16, -52) * s, 10.0 * s, GHOST, alpha)
			K.ball(ci, o + Vector2(-16, -52) * s, 3.6 * s, GHOST, alpha, s, false)


static func _draw_front(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var hand := o + Vector2(15, -28) * s
	match variant:
		&"gravedigger":
			K.stroke(ci, hand + Vector2(-4, 10) * s, hand + Vector2(4, -20) * s, 2.6, WOOD, alpha, s)
			var blade := K.pts(hand, s, [Vector2(-10, 10), Vector2(2, 8), Vector2(0, 22), Vector2(-8, 22)])
			K.part(ci, blade, IRON, alpha, s)
		&"skeleton_archer":
			ci.draw_arc(hand + Vector2(6, 0) * s, 16.0 * s, -PI * 0.42, PI * 0.42, 12, K.a(K.INK, alpha), 4.2 * s, true)
			ci.draw_arc(hand + Vector2(6, 0) * s, 16.0 * s, -PI * 0.42, PI * 0.42, 12, K.a(WOOD, alpha), 2.6 * s, true)
			var top := hand + Vector2(6, 0) * s + Vector2.from_angle(-PI * 0.42) * 16.0 * s
			var bottom := hand + Vector2(6, 0) * s + Vector2.from_angle(PI * 0.42) * 16.0 * s
			ci.draw_line(top, bottom, K.a(Color(0.85, 0.85, 0.8), alpha), 1.0 * s)
		&"skeleton_warrior":
			var shield := K.ellipse(o + Vector2(16, -24) * s, Vector2(9, 12) * s, 18)
			K.part(ci, shield, WOOD, alpha, s)
			ci.draw_arc(o + Vector2(16, -24) * s, 9.0 * s, 0, TAU, 16, K.a(IRON, alpha), 2.0 * s)
			K.ball(ci, o + Vector2(16, -24) * s, 2.6 * s, IRON, alpha, s, false)
			K.stroke(ci, o + Vector2(10, -20) * s, o + Vector2(24, -52) * s, 2.6, IRON.lightened(0.2), alpha, s)
		&"ghoul":
			for claw in [Vector2(20, -16), Vector2(16, -8)]:
				var c := o + (claw as Vector2) * s
				K.stroke(ci, o + Vector2(6, -24) * s, c, 3.2, ROT, alpha, s)
				for i in 3:
					ci.draw_line(c, c + Vector2.from_angle(-0.6 + i * 0.5) * 6.0 * s, K.a(BONE, alpha), 1.4 * s)
		&"necromancer":
			K.stroke(ci, hand + Vector2(-2, 26) * s, hand + Vector2(2, -24) * s, 2.6, Color(0.28, 0.24, 0.3), alpha, s)
			K.ball(ci, hand + Vector2(2, -27) * s, 4.6 * s, BONE, alpha, s, false)
			K.glow(ci, hand + Vector2(2, -27) * s, 9.0 * s, accent, alpha)
			ci.draw_circle(hand + Vector2(1, -28) * s, 1.2 * s, K.a(accent.lightened(0.4), alpha))
		&"lich":
			K.glow(ci, hand + Vector2(4, -4) * s, 12.0 * s, accent, alpha)
			var orb := hand + Vector2(4, -4) * s
			K.ball(ci, orb, 5.0 * s, accent.lightened(0.2), alpha, s, false)
			for i in 3:
				var d := Vector2.from_angle(i * TAU / 3.0 + 0.4)
				ci.draw_line(orb + d * 6.0 * s, orb + d * 10.0 * s, K.a(ICE, alpha), 1.4 * s)
	if variant != &"ghoul":
		K.ball(ci, hand, 3.0 * s, BONE, alpha, s, false)


## The banshee: a wailing ghost with streaming hair and no legs.
static func _draw_banshee(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	var c := o + Vector2(0, -30) * s
	K.glow(ci, c, 34.0 * s, accent, alpha * 0.6)
	var body := K.pts(o, s, [Vector2(-12, -46), Vector2(10, -46), Vector2(16, -24), Vector2(10, -10), Vector2(14, 0),
		Vector2(4, -6), Vector2(-2, 2), Vector2(-6, -8), Vector2(-16, -2), Vector2(-14, -20)])
	K.gradient(ci, body, Color(tint.lightened(0.3), alpha * 0.85), Color(tint.darkened(0.2), alpha * 0.35))
	K.outline(ci, body, s, alpha * 0.6)
	for i in 4:
		var start := o + Vector2(-6 + i * 3, -60) * s
		ci.draw_polyline(PackedVector2Array([start, start + Vector2(-10, 8) * s, start + Vector2(-18, 20) * s,
			start + Vector2(-26, 30) * s]), K.a(Color(0.85, 0.9, 1.0, 0.8), alpha), 2.0 * s, true)
	var face := K.ellipse(o + Vector2(2, -52) * s, Vector2(9, 10) * s, 20)
	K.part(ci, face, Color(0.88, 0.92, 1.0), alpha, s)
	for ex in [-1.0, 6.0]:
		ci.draw_circle(o + Vector2(ex, -54) * s, 2.6 * s, K.a(Color(0.08, 0.04, 0.15), alpha))
	var mouth := K.ellipse(o + Vector2(3, -46) * s, Vector2(3, 4.5) * s, 12)
	ci.draw_colored_polygon(mouth, K.a(Color(0.08, 0.04, 0.15), alpha))
	for i in 3:
		ci.draw_arc(o + Vector2(10, -46) * s, (8.0 + i * 5.0) * s, -0.6, 0.6, 8,
			K.a(Color(accent, 0.6 - i * 0.18), alpha), 1.6 * s, true)


## The bone golem: a hulk stitched together from many skeletons.
static func _draw_golem(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float) -> void:
	for x in [-11.0, 11.0]:
		var leg := K.pts(o, s, [Vector2(x - 7, 2), Vector2(x + 7, 2), Vector2(x + 6, -20), Vector2(x - 6, -20)])
		K.part(ci, leg, BONE_DARK, alpha, s)
	var torso := K.pts(o, s, [Vector2(-22, -16), Vector2(22, -16), Vector2(26, -40), Vector2(14, -54),
		Vector2(-14, -54), Vector2(-26, -40)])
	K.part(ci, torso, BONE, alpha, s, o.x + 10 * s, 0.1, 0.2)
	for p in [Vector2(-12, -44), Vector2(6, -46), Vector2(-4, -30), Vector2(14, -30), Vector2(-16, -26)]:
		var c := o + (p as Vector2) * s
		K.ball(ci, c, 4.6 * s, BONE.lightened(0.04), alpha, s, true)
		ci.draw_circle(c + Vector2(-1.4, -0.6) * s, 1.1 * s, K.a(K.INK, alpha))
		ci.draw_circle(c + Vector2(1.4, -0.6) * s, 1.1 * s, K.a(K.INK, alpha))
	ci.draw_polyline(K.pts(o, s, [Vector2(-20, -36), Vector2(-8, -38), Vector2(4, -36), Vector2(20, -38)]),
		K.a(tint, alpha), 2.0 * s, true)
	K.glow(ci, o + Vector2(2, -38) * s, 10.0 * s, accent, alpha)
	for side in [-1.0, 1.0]:
		var arm := K.pts(o, s, [Vector2(side * 22, -50), Vector2(side * 32, -46), Vector2(side * 30, -16),
			Vector2(side * 22, -18)])
		K.part(ci, arm, BONE_DARK, alpha, s)
		K.ball(ci, o + Vector2(side * 27, -14) * s, 6.0 * s, BONE, alpha, s, true)
	var head := o + Vector2(4, -60) * s
	var skull := K.ellipse(head, Vector2(8, 8) * s, 18)
	K.part(ci, skull, BONE, alpha, s)
	for ex in [1.0, 7.0]:
		K.glow(ci, head + Vector2(ex - 2, 0) * s, 3.0 * s, accent, alpha)
		ci.draw_circle(head + Vector2(ex - 2, 0) * s, 1.2 * s, K.a(accent.lightened(0.4), alpha))
