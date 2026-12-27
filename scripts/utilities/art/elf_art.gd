class_name ElfArt
extends RefCounted
## Procedural cartoon elves (face right): chibi proportions, big expressive
## eyes, layered robes, and a staff whose ornament tells the role.
## Variants: caster, rune_mage, frost, sun, summoner, moon, archmage.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const SKIN := Color(0.98, 0.87, 0.74)
const BLUSH := Color(1.0, 0.55, 0.55, 0.35)
const WOOD := Color(0.52, 0.34, 0.19)
const BOOTS := Color(0.32, 0.22, 0.14)
const GOLD := Color(0.98, 0.8, 0.32)
const BONE := Color(0.95, 0.92, 0.82)

const HAIR := {
	&"caster": Color(0.96, 0.8, 0.42), &"rune_mage": Color(0.55, 0.33, 0.2),
	&"frost": Color(0.9, 0.95, 1.0), &"sun": Color(1.0, 0.86, 0.38),
	&"summoner": Color(0.36, 0.25, 0.17), &"moon": Color(0.74, 0.78, 0.98),
	&"archmage": Color(0.93, 0.93, 0.97),
}
const IRIS := {
	&"caster": Color(0.2, 0.62, 0.35), &"rune_mage": Color(0.15, 0.7, 0.65),
	&"frost": Color(0.35, 0.7, 0.98), &"sun": Color(0.9, 0.6, 0.15),
	&"summoner": Color(0.25, 0.75, 0.6), &"moon": Color(0.55, 0.45, 0.95),
	&"archmage": Color(0.65, 0.35, 0.9),
}
## Variants whose head is covered by a hood.
const HOODED: Array[StringName] = [&"caster", &"summoner", &"moon"]


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	var hair: Color = HAIR.get(variant, HAIR[&"caster"])
	var head := o + Vector2(0, -57) * s
	var wide := 26.0 if variant == &"archmage" else 22.0

	_draw_aura(ci, o, head, s, accent, alpha, variant)
	# Hair falling down the back (or the hood's drape).
	var back := K.pts(o, s, [Vector2(-15, -64), Vector2(-19, -44), Vector2(-14, -30),
		Vector2(4, -32), Vector2(14, -48), Vector2(12, -64)])
	if HOODED.has(variant):
		K.volume(ci, back, tint.darkened(0.3), alpha, s)
	else:
		K.volume(ci, back, hair.darkened(0.12), alpha, s)
	_draw_staff(ci, o, s, accent, alpha, variant)

	# Little boots under the robe.
	for x in [-8.0, 8.0]:
		var boot := K.ellipse(o + Vector2(x, 1 - (1.5 if x < 0.0 else 0.0)) * s, Vector2(7, 4) * s, 14)
		K.volume(ci, boot, BOOTS.darkened(0.2) if x < 0.0 else BOOTS, alpha, s)

	# Robe: a bell with a darker right side, a lighter front panel and a hem trim.
	var robe := K.pts(o, s, [Vector2(-wide, 0), Vector2(-wide * 0.55, 2.5), Vector2(0, 3),
		Vector2(wide * 0.55, 2.5), Vector2(wide, 0), Vector2(13, -40), Vector2(0, -42), Vector2(-13, -40)])
	K.volume(ci, robe, tint, alpha, s, o.x + 6 * s)
	var panel := K.pts(o, s, [Vector2(-5, -40), Vector2(5, -40), Vector2(8, 2.8), Vector2(-8, 2.8)])
	K.gradient(ci, panel, K.a(tint.lightened(0.32), alpha), K.a(tint.lightened(0.12), alpha))
	ci.draw_line(o + Vector2(-5, -38) * s, o + Vector2(-8, 1) * s, K.a(accent, alpha), 1.6 * s, true)
	ci.draw_line(o + Vector2(5, -38) * s, o + Vector2(8, 1) * s, K.a(accent, alpha), 1.6 * s, true)
	var hem := K.pts(o, s, [Vector2(-wide, 0), Vector2(-wide * 0.55, 2.5), Vector2(0, 3),
		Vector2(wide * 0.55, 2.5), Vector2(wide, 0), Vector2(wide - 1.2, -5), Vector2(wide * 0.55, -2.5),
		Vector2(0, -2), Vector2(-wide * 0.55, -2.5), Vector2(-wide + 1.2, -5)])
	K.volume(ci, hem, accent, alpha, s, INF, 0.2, 0.1)
	for x in [-14.0, 0.0, 14.0]:
		ci.draw_circle(o + Vector2(x, -1) * s, 1.3 * s, K.a(Color.WHITE, 0.8 * alpha))
	if variant == &"sun" or variant == &"archmage":
		var stole := K.pts(o, s, [Vector2(-3, -40), Vector2(3, -40), Vector2(4, -6), Vector2(0, -2), Vector2(-4, -6)])
		K.volume(ci, stole, accent if variant == &"sun" else GOLD, alpha, s)

	# Belt with a gem buckle.
	var belt_half := 13.0 + (wide - 13.0) * 0.45
	var belt := K.pts(o, s, [Vector2(-belt_half, -24), Vector2(belt_half, -24),
		Vector2(belt_half - 0.6, -19.5), Vector2(-belt_half + 0.6, -19.5)])
	K.volume(ci, belt, tint.darkened(0.45), alpha, s)
	K.ball(ci, o + Vector2(0, -21.8) * s, 3.4 * s, accent, alpha, s)

	# The mantle's shadow falling over the robe.
	K.occlusion(ci, o + Vector2(1, -30) * s, Vector2(16, 3.5) * s, alpha)
	# Shoulder mantle.
	var mantle_color := GOLD if variant == &"archmage" else tint.darkened(0.22)
	var mantle := K.pts(o, s, [Vector2(-15, -42), Vector2(15, -42), Vector2(19, -31),
		Vector2(8, -28), Vector2(0, -30), Vector2(-8, -28), Vector2(-19, -31)])
	K.volume(ci, mantle, mantle_color, alpha, s, o.x + 7 * s)
	ci.draw_circle(o + Vector2(-9, -35) * s, 1.8 * s, K.a(accent, alpha))

	# Front arm: flared sleeve and a hand around the staff.
	var sleeve := K.pts(o, s, [Vector2(4, -40), Vector2(13, -39), Vector2(26, -30),
		Vector2(23, -22), Vector2(14, -25), Vector2(4, -30)])
	K.volume(ci, sleeve, tint.darkened(0.12), alpha, s, o.x + 18 * s)
	var cuff := K.pts(o, s, [Vector2(21, -31), Vector2(26, -30), Vector2(23.5, -22), Vector2(19, -24)])
	K.volume(ci, cuff, accent, alpha, s, INF, 0.2, 0.1)
	K.ball(ci, o + Vector2(24, -29) * s, 4.6 * s, SKIN, alpha, s, false)

	K.occlusion(ci, o + Vector2(2, -42) * s, Vector2(12, 4) * s, alpha)
	_draw_head(ci, head, s, tint, accent, hair, alpha, variant)


static func _draw_aura(ci: CanvasItem, o: Vector2, head: Vector2, s: float, accent: Color,
		alpha: float, variant: StringName) -> void:
	match variant:
		&"sun":
			K.glow(ci, head + Vector2(0, -2) * s, 30.0 * s, accent, alpha)
			ci.draw_arc(head + Vector2(0, -2) * s, 22.0 * s, 0.0, TAU, 32, K.a(Color(1, 0.95, 0.7, 0.9), alpha), 2.4 * s, true)
			for i in 12:
				var dir := Vector2.from_angle(i * TAU / 12.0)
				ci.draw_line(head + dir * 24.0 * s, head + dir * 28.0 * s, K.a(Color(accent, 0.8), alpha), 1.6 * s, true)
		&"archmage":
			for i in 3:
				var p := o + Vector2(-30 + i * 5, -26 - i * 18) * s
				K.glow(ci, p, 7.0 * s, accent, alpha)
				K.ball(ci, p, 2.8 * s, accent, alpha, s)
		&"frost":
			for p in [Vector2(-26, -70), Vector2(-30, -40), Vector2(-20, -88)]:
				K.sparkle(ci, o + (p as Vector2) * s, 4.5 * s, Color(0.85, 0.97, 1.0, 0.9), alpha)
		&"moon":
			for p in [Vector2(-26, -76), Vector2(-31, -52), Vector2(-22, -30)]:
				K.sparkle(ci, o + (p as Vector2) * s, 3.2 * s, Color(0.9, 0.9, 1.0, 0.9), alpha)


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color,
		hair: Color, alpha: float, variant: StringName) -> void:
	# Long pointed ears (behind the face).
	for side in [-1.0, 1.0]:
		var ear := K.pts(head, s, [Vector2(side * 11, -2), Vector2(side * 27, -12), Vector2(side * 13, 6)])
		K.volume(ci, ear, SKIN, alpha, s)
		ci.draw_line(head + Vector2(side * 14, 0) * s, head + Vector2(side * 23, -9) * s,
			K.a(Color(1, 0.6, 0.6, 0.6), alpha), 1.4 * s, true)
	# Face.
	var face := K.ellipse(head, Vector2(15, 14.5) * s, 26)
	K.volume(ci, face, SKIN, alpha, s, head.x + 9 * s, 0.06, 0.06)
	var hooded := HOODED.has(variant)
	if not hooded:
		# Fringe and side locks.
		var fringe := K.pts(head, s, [Vector2(-15.5, -1), Vector2(-14, -9), Vector2(-7, -15.5),
			Vector2(3, -16), Vector2(12, -11), Vector2(15.5, -2), Vector2(10, -7), Vector2(4, -4),
			Vector2(-2, -8), Vector2(-8, -3)])
		K.volume(ci, fringe, hair, alpha, s, head.x + 8 * s)
		var lock := K.pts(head, s, [Vector2(-15.5, -3), Vector2(-17, 12), Vector2(-12, 9), Vector2(-11.5, -2)])
		K.volume(ci, lock, hair, alpha, s)
	# Eyes, brows, cheeks, smile.
	var iris: Color = IRIS.get(variant, IRIS[&"caster"])
	var calm := variant == &"moon" or variant == &"archmage"
	K.eye(ci, head + Vector2(-2.5, 2) * s, 4.6 * s, iris, Vector2(0.7, 0.1), alpha, s, 0.35 if calm else 0.0)
	K.eye(ci, head + Vector2(8, 2) * s, 4.6 * s, iris, Vector2(0.7, 0.1), alpha, s, 0.35 if calm else 0.0)
	for x in [-2.5, 8.0]:
		ci.draw_arc(head + Vector2(x, -2.5) * s, 4.4 * s, PI * 1.2, PI * 1.8, 8,
			K.a(hair.darkened(0.35), alpha), 1.5 * s, true)
	ci.draw_circle(head + Vector2(-8, 8) * s, 2.8 * s, K.a(BLUSH, alpha))
	ci.draw_circle(head + Vector2(12.5, 8) * s, 2.4 * s, K.a(BLUSH, alpha))
	K.mouth(ci, head + Vector2(4.5, 9.5) * s, 4.5 * s, 1.3 * s, alpha, s)
	_draw_headwear(ci, head, s, tint, accent, hair, alpha, variant)


static func _draw_headwear(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color,
		hair: Color, alpha: float, variant: StringName) -> void:
	match variant:
		&"rune_mage":
			_wizard_hat(ci, head, s, tint.darkened(0.2), accent, alpha, 40.0, false)
		&"archmage":
			_wizard_hat(ci, head, s, tint.darkened(0.1), accent, alpha, 50.0, true)
		&"frost":
			var circlet := K.pts(head, s, [Vector2(-14, -6), Vector2(14, -6), Vector2(13, -9.5), Vector2(-13, -9.5)])
			K.volume(ci, circlet, Color(0.75, 0.9, 1.0), alpha, s)
			for i in 5:
				var x := -10.0 + i * 5.0
				var tall := 15.0 - absf(x) * 0.6
				var spike := K.pts(head, s, [Vector2(x - 2.6, -9), Vector2(x, -9 - tall), Vector2(x + 2.6, -9)])
				K.volume(ci, spike, Color(0.78, 0.95, 1.0), alpha, s, head.x + (x + 0.5) * s, 0.3, 0.05)
		&"sun":
			ci.draw_arc(head, 14.0 * s, PI * 1.12, PI * 1.88, 18, K.a(GOLD, alpha), 3.2 * s, true)
			K.ball(ci, head + Vector2(0, -13.5) * s, 3.2 * s, accent.lightened(0.2), alpha, s)
		_:
			_hood(ci, head, s, tint, accent, alpha, variant)


static func _hood(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	var hood_color := tint.darkened(0.18)
	var hood := K.pts(head, s, [Vector2(-17, 6), Vector2(-18.5, -6), Vector2(-11, -18),
		Vector2(0, -23), Vector2(11, -18), Vector2(18.5, -6), Vector2(17, 6),
		Vector2(13, -2), Vector2(9, -9), Vector2(0, -12), Vector2(-9, -9), Vector2(-13, -2)])
	K.volume(ci, hood, hood_color, alpha, s, head.x + 9 * s)
	ci.draw_polyline(K.pts(head, s, [Vector2(-13, -2), Vector2(-9, -9), Vector2(0, -12),
		Vector2(9, -9), Vector2(13, -2)]), K.a(accent, alpha), 1.6 * s, true)
	match variant:
		&"summoner":
			for side in [-1.0, 1.0]:
				var root := head + Vector2(side * 9, -16) * s
				var tip := root + Vector2(side * 11, -17) * s
				K.stroke(ci, root, tip, 2.6, BONE, alpha, s)
				K.stroke(ci, root + Vector2(side * 5, -8) * s, root + Vector2(side * 14, -8) * s, 2.0, BONE, alpha, s)
				K.stroke(ci, tip + Vector2(-side * 2, 2) * s, tip + Vector2(-side * 6, -5) * s, 1.8, BONE, alpha, s)
		&"moon":
			var moon_c := head + Vector2(0, -15.5) * s
			ci.draw_circle(moon_c, 4.2 * s, K.a(accent, alpha))
			ci.draw_circle(moon_c + Vector2(1.8, -1.2) * s, 3.6 * s, K.a(hood_color.lightened(0.14), alpha))
		_:
			# Leaf brooch.
			var leaf := K.pts(head, s, [Vector2(-3, -15), Vector2(0, -21), Vector2(3, -15), Vector2(0, -12.5)])
			K.volume(ci, leaf, accent, alpha, s)


static func _wizard_hat(ci: CanvasItem, head: Vector2, s: float, color: Color, accent: Color,
		alpha: float, height: float, stars: bool) -> void:
	var brim := K.ellipse(head + Vector2(0, -9) * s, Vector2(23, 5.5) * s, 24)
	K.volume(ci, brim, color.darkened(0.1), alpha, s, head.x + 12 * s)
	var cone := K.pts(head, s, [Vector2(-13, -10), Vector2(13, -10), Vector2(8, -10 - height * 0.45),
		Vector2(5, -10 - height * 0.8), Vector2(-4, -10 - height), Vector2(-2, -10 - height * 0.75),
		Vector2(-7, -10 - height * 0.4)])
	K.volume(ci, cone, color, alpha, s, head.x + 4 * s)
	var band := K.pts(head, s, [Vector2(-13, -10), Vector2(13, -10), Vector2(12, -15), Vector2(-12, -15)])
	K.volume(ci, band, GOLD if stars else accent, alpha, s, INF, 0.2, 0.1)
	if stars:
		K.sparkle(ci, head + Vector2(-1, -28) * s, 4.0 * s, GOLD, alpha)
		K.sparkle(ci, head + Vector2(3, -40) * s, 2.8 * s, accent, alpha)
		K.ball(ci, head + Vector2(-4, -10 - height) * s, 2.6 * s, GOLD, alpha, s)
	else:
		for p in [Vector2(-3, -24), Vector2(3, -31), Vector2(-1, -38)]:
			K.glow(ci, head + (p as Vector2) * s, 3.5 * s, accent, alpha)
			ci.draw_circle(head + (p as Vector2) * s, 1.4 * s, K.a(accent.lightened(0.3), alpha))


static func _draw_staff(ci: CanvasItem, o: Vector2, s: float, accent: Color, alpha: float,
		variant: StringName) -> void:
	var bottom := o + Vector2(22, 3) * s
	var top := o + Vector2(28, -78) * s
	K.stroke(ci, bottom, top, 3.6, WOOD, alpha, s)
	for t in [0.35, 0.6]:
		var wrap: Vector2 = bottom.lerp(top, float(t))
		ci.draw_line(wrap + Vector2(-3, 0.5) * s, wrap + Vector2(3, -0.5) * s, K.a(accent.darkened(0.2), alpha), 2.2 * s, true)
	K.glow(ci, top, 15.0 * s, accent, alpha)
	match variant:
		&"frost":
			for shard in [Vector2(0, -17), Vector2(-9, -9), Vector2(9, -10)]:
				var tip: Vector2 = top + (shard as Vector2) * s
				var crystal := PackedVector2Array([top + Vector2(-3.2, 2) * s, tip, top + Vector2(3.2, 2) * s])
				K.volume(ci, crystal, Color(0.8, 0.96, 1.0), alpha, s, INF, 0.3, 0.05)
			K.ball(ci, top, 3.8 * s, Color.WHITE, alpha, s)
		&"sun":
			for i in 8:
				var dir := Vector2.from_angle(i * TAU / 8.0)
				var ray := PackedVector2Array([top + dir.rotated(0.25) * 7.0 * s, top + dir * 15.0 * s,
					top + dir.rotated(-0.25) * 7.0 * s])
				K.fill(ci, ray, K.a(accent, alpha))
			K.ball(ci, top, 7.5 * s, accent.lightened(0.15), alpha, s)
		&"summoner":
			K.ball(ci, top, 7.0 * s, accent, alpha, s)
			ci.draw_arc(top, 11.5 * s, 0.5, 4.2, 16, K.a(Color.WHITE, 0.8 * alpha), 2.0 * s, true)
			var wisp := top + Vector2(14, 12) * s
			K.glow(ci, wisp, 7.0 * s, accent, alpha)
			ci.draw_circle(wisp, 2.8 * s, K.a(Color.WHITE, 0.9 * alpha))
		&"moon":
			ci.draw_circle(top, 9.5 * s, K.a(accent, alpha))
			ci.draw_circle(top + Vector2(4.5, -3) * s, 8.2 * s, K.a(Color(0.1, 0.1, 0.25), alpha))
			ci.draw_arc(top, 9.5 * s, 0.0, TAU, 24, K.a(K.INK, alpha), 1.2 * s, true)
			K.sparkle(ci, top + Vector2(-13, -11) * s, 2.8 * s, accent, alpha)
			K.sparkle(ci, top + Vector2(11, 9) * s, 2.2 * s, accent, alpha)
		&"archmage":
			var claw := K.pts(top, s, [Vector2(-8, 6), Vector2(-10, -6), Vector2(-4, 2), Vector2(4, 2),
				Vector2(10, -6), Vector2(8, 6)])
			K.volume(ci, claw, GOLD, alpha, s)
			K.ball(ci, top + Vector2(0, -3) * s, 7.0 * s, accent, alpha, s)
			for i in 3:
				var mark := top + Vector2.from_angle(i * TAU / 3.0 - 0.5) * 17.0 * s
				K.sparkle(ci, mark, 3.4 * s, accent.lightened(0.3), alpha)
		_:
			if variant == &"rune_mage":
				ci.draw_arc(top, 15.0 * s, 0.0, TAU, 28, K.a(Color(accent, 0.8), alpha), 1.8 * s, true)
				for i in 4:
					var mark := top + Vector2.from_angle(i * TAU / 4.0 + 0.4) * 15.0 * s
					K.ball(ci, mark, 2.4 * s, accent, alpha, s, false)
			var gem := K.pts(top, s, [Vector2(0, -10), Vector2(6.5, 0), Vector2(0, 9), Vector2(-6.5, 0)])
			K.volume(ci, gem, accent, alpha, s, top.x + 1 * s, 0.35, 0.1)
			ci.draw_line(top + Vector2(-2, -4) * s, top + Vector2(0, -7) * s, K.a(Color.WHITE, 0.9 * alpha), 1.4 * s, true)
