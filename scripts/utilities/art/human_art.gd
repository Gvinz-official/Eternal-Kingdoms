class_name HumanArt
extends RefCounted
## Procedural cartoon soldiers of the Kingdom of Light (face right): chibi
## proportions like the elves, but sturdier — legs in hose and boots, tunics,
## mail and plate in the kingdom's blue, gold and white. Each role has its
## own gear so the silhouettes read at a glance.
## Variants: collector, archer, crossbowman, shieldbearer, swordsman,
## standard_bearer, paladin, knight.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const SKIN := Color(0.98, 0.84, 0.7)
const BLUSH := Color(1.0, 0.55, 0.55, 0.35)
const WOOD := Color(0.55, 0.37, 0.2)
const LEATHER := Color(0.45, 0.3, 0.18)
const BOOTS := Color(0.3, 0.2, 0.13)
const STEEL := Color(0.72, 0.75, 0.8)
const MAIL := Color(0.58, 0.6, 0.66)
const GOLD := Color(0.98, 0.8, 0.32)
const WHITE := Color(0.95, 0.94, 0.9)
const BLUE := Color(0.2, 0.36, 0.72)
const RED := Color(0.85, 0.22, 0.2)

const HAIR := {
	&"collector": Color(0.45, 0.3, 0.18), &"archer": Color(0.82, 0.55, 0.25),
	&"crossbowman": Color(0.3, 0.2, 0.12), &"swordsman": Color(0.9, 0.75, 0.4),
	&"standard_bearer": Color(0.62, 0.38, 0.2), &"paladin": Color(0.95, 0.88, 0.6),
}
## Variants whose whole head is inside a helmet.
const FULL_HELM: Array[StringName] = [&"shieldbearer", &"knight"]
## Variants in plate or mail rather than cloth.
const ARMOURED: Array[StringName] = [&"shieldbearer", &"swordsman", &"paladin", &"knight", &"crossbowman"]


static func draw(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color,
		alpha: float, variant: StringName) -> void:
	var head := o + Vector2(0, -57) * s
	if variant == &"paladin":
		K.glow(ci, head + Vector2(0, -4) * s, 30.0 * s, accent, alpha * 0.8)
	_draw_back_gear(ci, o, s, tint, accent, alpha, variant)
	_draw_legs(ci, o, s, tint, alpha, variant)
	_draw_torso(ci, o, s, tint, accent, alpha, variant)
	# The head's shadow on the chest grounds it on the body.
	K.occlusion(ci, o + Vector2(2, -43) * s, Vector2(13, 4.5) * s, alpha)
	_draw_head(ci, head, s, tint, accent, alpha, variant)
	_draw_front_gear(ci, o, s, tint, accent, alpha, variant)


# --- Shading ------------------------------------------------------------------------

## Every body part goes through here: steel and gold get the polished-metal
## treatment, everything else rounded volume shading.
static func _part(ci: CanvasItem, shape: PackedVector2Array, base: Color, alpha: float, s: float,
		shade_x := INF, light := 0.2, dark := 0.28) -> void:
	if _is_metal(base):
		K.metal(ci, shape, base, alpha, s, shade_x)
	else:
		K.volume(ci, shape, base, alpha, s, shade_x, light, dark)


static func _is_metal(c: Color) -> bool:
	var steel := c.s < 0.15 and c.v > 0.4 and c.v < 0.88
	var gold := absf(c.h - GOLD.h) < 0.05 and c.s > 0.5 and c.v > 0.75
	return steel or gold


# --- Body ---------------------------------------------------------------------------

static func _draw_legs(ci: CanvasItem, o: Vector2, s: float, tint: Color, alpha: float,
		variant: StringName) -> void:
	var hose := tint.darkened(0.35) if not ARMOURED.has(variant) else MAIL.darkened(0.1)
	if variant == &"knight" or variant == &"paladin":
		hose = STEEL
	for x in [-7.0, 7.0]:
		# The far (left) leg sits a touch higher and in shadow: a three-quarter stance.
		var far: bool = x < 0.0
		var lift: float = -1.5 if far else 0.0
		var leg_color: Color = hose.darkened(0.22) if far else hose
		var leg := K.pts(o, s, [Vector2(x - 5, -21 + lift), Vector2(x + 5, -21 + lift), Vector2(x + 4.5, -3 + lift),
			Vector2(x - 4.5, -3 + lift)])
		_part(ci, leg, leg_color, alpha, s)
		var boot_color := BOOTS if hose != STEEL else STEEL.darkened(0.15)
		var boot := K.pts(o, s, [Vector2(x - 5.5, -7 + lift), Vector2(x + 4.5, -7 + lift), Vector2(x + 9.5, -1 + lift),
			Vector2(x + 9.5, 2 + lift), Vector2(x - 5.5, 2 + lift)])
		_part(ci, boot, boot_color.darkened(0.2) if far else boot_color, alpha, s)
	# Shadow of the tunic falling on the thighs.
	K.occlusion(ci, o + Vector2(0, -18) * s, Vector2(15, 4) * s, alpha)


static func _draw_torso(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	var wide := 21.0
	match variant:
		&"collector":
			wide = 23.0
		&"shieldbearer", &"knight":
			wide = 22.0
	# Tunic / coat / tabard: a short skirt over the legs.
	var coat_color := tint
	if variant == &"paladin":
		coat_color = WHITE
	var coat := K.pts(o, s, [Vector2(-wide * 0.8, -14), Vector2(-wide * 0.45, -12), Vector2(0, -11),
		Vector2(wide * 0.45, -12), Vector2(wide * 0.8, -14), Vector2(14, -42), Vector2(0, -44), Vector2(-14, -42)])
	if variant == &"collector":
		# A plump merchant's coat with a round belly.
		coat = K.pts(o, s, [Vector2(-wide * 0.8, -13), Vector2(0, -10), Vector2(wide * 0.85, -13),
			Vector2(wide * 0.95, -28), Vector2(14, -42), Vector2(0, -44), Vector2(-14, -42), Vector2(-wide * 0.85, -28)])
	if ARMOURED.has(variant) and variant != &"paladin":
		# Mail shirt under the tabard.
		var mail := K.pts(o, s, [Vector2(-17, -14), Vector2(17, -14), Vector2(15, -42), Vector2(-15, -42)])
		_part(ci, mail, MAIL, alpha, s, o.x + 6 * s)
		for y in [-36.0, -30.0, -24.0, -18.0]:
			ci.draw_line(o + Vector2(-15, y) * s, o + Vector2(15, y) * s, K.a(MAIL.darkened(0.3), alpha), 1.0 * s)
		coat = K.pts(o, s, [Vector2(-9, -12), Vector2(9, -12), Vector2(10, -42), Vector2(-10, -42)])
	_part(ci, coat, coat_color, alpha, s, o.x + 6 * s)
	# Trim and heraldry.
	match variant:
		&"collector":
			for y in [-34.0, -27.0, -20.0]:
				K.ball(ci, o + Vector2(3, y) * s, 1.8 * s, GOLD, alpha, s, false)
			ci.draw_line(o + Vector2(3, -42) * s, o + Vector2(3, -11) * s, K.a(coat_color.darkened(0.35), alpha), 1.4 * s)
		&"archer", &"standard_bearer":
			ci.draw_line(o + Vector2(-wide * 0.8, -14) * s, o + Vector2(wide * 0.8, -14) * s, K.a(accent, alpha), 2.0 * s)
		_:
			# A gold cross or sun on the tabard.
			var c := o + Vector2(0, -28) * s
			ci.draw_line(c + Vector2(0, -8) * s, c + Vector2(0, 8) * s, K.a(accent, alpha), 2.4 * s)
			ci.draw_line(c + Vector2(-5, -2) * s, c + Vector2(5, -2) * s, K.a(accent, alpha), 2.4 * s)
	# Belt.
	var belt := K.pts(o, s, [Vector2(-15, -24), Vector2(15, -24), Vector2(15, -20), Vector2(-15, -20)])
	if variant == &"collector":
		belt = K.pts(o, s, [Vector2(-20, -22), Vector2(20, -22), Vector2(20, -18), Vector2(-20, -18)])
	_part(ci, belt, LEATHER, alpha, s)
	K.ball(ci, o + Vector2(0, -21.5 if variant != &"collector" else -20.0) * s, 2.6 * s, GOLD, alpha, s, false)
	# Shoulders: pauldrons for the armoured, a cape collar for the rest.
	if ARMOURED.has(variant):
		for side in [-1.0, 1.0]:
			var pauldron := K.ellipse(o + Vector2(side * 13, -40) * s, Vector2(8, 6) * s, 16)
			_part(ci, pauldron, STEEL if variant != &"crossbowman" else LEATHER, alpha, s)
	else:
		var collar := K.pts(o, s, [Vector2(-15, -43), Vector2(15, -43), Vector2(17, -35), Vector2(0, -32),
			Vector2(-17, -35)])
		_part(ci, collar, accent if variant == &"standard_bearer" else tint.darkened(0.2), alpha, s)


static func _draw_head(ci: CanvasItem, head: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	if FULL_HELM.has(variant):
		_great_helm(ci, head, s, accent, alpha, variant)
		return
	var hair: Color = HAIR.get(variant, HAIR[&"collector"])
	# Round human ears.
	K.ball(ci, head + Vector2(-13, 2) * s, 4.0 * s, SKIN, alpha, s, false)
	var face := K.ellipse(head, Vector2(14.5, 14) * s, 26)
	_part(ci, face, SKIN, alpha, s, head.x + 9 * s, 0.06, 0.06)
	var stern := variant == &"swordsman" or variant == &"crossbowman"
	K.eye(ci, head + Vector2(-2, 2) * s, 4.3 * s, Color(0.3, 0.45, 0.75), Vector2(0.7, 0.1), alpha, s,
		0.3 if stern else 0.0)
	K.eye(ci, head + Vector2(8, 2) * s, 4.3 * s, Color(0.3, 0.45, 0.75), Vector2(0.7, 0.1), alpha, s,
		0.3 if stern else 0.0)
	ci.draw_circle(head + Vector2(-8, 8) * s, 2.6 * s, K.a(BLUSH, alpha))
	ci.draw_circle(head + Vector2(12, 8) * s, 2.2 * s, K.a(BLUSH, alpha))
	match variant:
		&"collector":
			# Moustache, a happy grin and a feathered cap.
			var stache := K.pts(head, s, [Vector2(0, 7), Vector2(5, 6), Vector2(11, 8), Vector2(5, 9)])
			_part(ci, stache, hair, alpha, s)
			K.mouth(ci, head + Vector2(5, 11) * s, 4.0 * s, 1.4 * s, alpha, s)
			var cap := K.pts(head, s, [Vector2(-16, -4), Vector2(-12, -14), Vector2(2, -18), Vector2(15, -12),
				Vector2(18, -6), Vector2(4, -8)])
			_part(ci, cap, tint.darkened(0.25), alpha, s)
			var feather := K.pts(head, s, [Vector2(-8, -14), Vector2(-22, -28), Vector2(-16, -26), Vector2(-4, -14)])
			_part(ci, feather, RED, alpha, s)
		&"archer":
			K.mouth(ci, head + Vector2(5, 10) * s, 4.0 * s, 1.0 * s, alpha, s)
			var hood := K.pts(head, s, [Vector2(-17, 8), Vector2(-17, -8), Vector2(-8, -18), Vector2(6, -18),
				Vector2(16, -10), Vector2(18, -2), Vector2(9, -9), Vector2(-4, -8), Vector2(-10, 4)])
			_part(ci, hood, tint.darkened(0.15), alpha, s, head.x + 8 * s)
			var tip := K.pts(head, s, [Vector2(-10, -16), Vector2(-26, -10), Vector2(-15, -6)])
			_part(ci, tip, tint.darkened(0.25), alpha, s)
		&"crossbowman":
			K.mouth(ci, head + Vector2(5, 10) * s, 3.5 * s, 0.4 * s, alpha, s)
			# Kettle hat with a wide brim.
			var dome := K.pts(head, s, [Vector2(-14, -6), Vector2(-12, -15), Vector2(0, -20), Vector2(12, -15),
				Vector2(14, -6)])
			_part(ci, dome, STEEL, alpha, s, head.x + 5 * s)
			var brim := K.pts(head, s, [Vector2(-20, -5), Vector2(20, -5), Vector2(17, -1), Vector2(-17, -1)])
			_part(ci, brim, STEEL.darkened(0.1), alpha, s)
		&"swordsman":
			K.mouth(ci, head + Vector2(5, 10) * s, 3.5 * s, 0.6 * s, alpha, s)
			# Round helm with a nasal guard.
			var helm := K.pts(head, s, [Vector2(-15, -2), Vector2(-14, -12), Vector2(0, -19), Vector2(14, -12),
				Vector2(15, -2), Vector2(9, -5), Vector2(-9, -5)])
			_part(ci, helm, STEEL, alpha, s, head.x + 6 * s)
			var nasal := K.pts(head, s, [Vector2(3, -5), Vector2(6, -5), Vector2(6, 5), Vector2(3, 5)])
			_part(ci, nasal, STEEL.darkened(0.1), alpha, s)
		&"standard_bearer":
			K.mouth(ci, head + Vector2(5, 10) * s, 5.0 * s, 2.0 * s, alpha, s)
			var hair_top := K.pts(head, s, [Vector2(-15, 0), Vector2(-13, -10), Vector2(-3, -16), Vector2(9, -14),
				Vector2(15, -6), Vector2(9, -8), Vector2(0, -6), Vector2(-8, -3)])
			_part(ci, hair_top, hair, alpha, s, head.x + 8 * s)
			var band := K.pts(head, s, [Vector2(-15, -5), Vector2(15, -5), Vector2(15, -2), Vector2(-15, -2)])
			_part(ci, band, accent, alpha, s)
		&"paladin":
			K.mouth(ci, head + Vector2(5, 10) * s, 4.0 * s, 1.2 * s, alpha, s)
			# Golden circlet over long fair hair, a halo above.
			var locks := K.pts(head, s, [Vector2(-16, 12), Vector2(-16, -6), Vector2(-6, -16), Vector2(8, -15),
				Vector2(15, -6), Vector2(8, -8), Vector2(-4, -6), Vector2(-10, 4), Vector2(-11, 14)])
			_part(ci, locks, hair, alpha, s, head.x + 8 * s)
			var circlet := K.pts(head, s, [Vector2(-15, -7), Vector2(15, -7), Vector2(15, -4), Vector2(-15, -4)])
			_part(ci, circlet, GOLD, alpha, s)
			K.ball(ci, head + Vector2(2, -6) * s, 2.2 * s, accent, alpha, s, false)
			ci.draw_arc(head + Vector2(0, -24) * s, 11.0 * s, 0.0, TAU, 24, K.a(Color(1, 0.95, 0.65, 0.9), alpha),
				2.2 * s, true)


## A closed great helm: a flat-topped bucket with an eye slit and breaths,
## a crest of plumes (knight) or a gold cross (shieldbearer).
static func _great_helm(ci: CanvasItem, head: Vector2, s: float, accent: Color, alpha: float,
		variant: StringName) -> void:
	var helm := K.pts(head, s, [Vector2(-14, 12), Vector2(-15, -10), Vector2(-10, -17), Vector2(10, -17),
		Vector2(15, -10), Vector2(15, 12), Vector2(0, 15)])
	_part(ci, helm, STEEL, alpha, s, head.x + 7 * s)
	ci.draw_line(head + Vector2(-12, -1) * s, head + Vector2(15, -1) * s, K.a(Color(0.08, 0.08, 0.12), alpha), 3.0 * s)
	for i in 3:
		ci.draw_circle(head + Vector2(8 + i * 2.5, 6 + (i % 2) * 2.5) * s, 0.9 * s, K.a(Color(0.08, 0.08, 0.12), alpha))
	ci.draw_line(head + Vector2(1, -16) * s, head + Vector2(1, 13) * s, K.a(accent, alpha), 1.6 * s)
	if variant == &"knight":
		var crown := K.pts(head, s, [Vector2(-10, -17), Vector2(-8, -23), Vector2(-4, -19), Vector2(0, -25),
			Vector2(4, -19), Vector2(8, -23), Vector2(10, -17)])
		_part(ci, crown, GOLD, alpha, s)
		var plume := K.pts(head, s, [Vector2(-2, -22), Vector2(-16, -36), Vector2(-30, -30), Vector2(-26, -22),
			Vector2(-12, -20)])
		_part(ci, plume, RED, alpha, s)
		ci.draw_line(head + Vector2(-6, -24) * s, head + Vector2(-24, -28) * s, K.a(RED.lightened(0.3), alpha), 1.4 * s)


# --- Gear -----------------------------------------------------------------------------

## Gear drawn behind the body: quivers, capes, the banner pole, the tower shield's
## back edge.
static func _draw_back_gear(ci: CanvasItem, o: Vector2, s: float, _tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	match variant:
		&"archer":
			var quiver := K.pts(o, s, [Vector2(-20, -60), Vector2(-12, -62), Vector2(-6, -24), Vector2(-14, -22)])
			_part(ci, quiver, LEATHER, alpha, s)
			for i in 3:
				var top := o + Vector2(-19 + i * 3, -64 - i * 2) * s
				ci.draw_line(top, top + Vector2(2, 8) * s, K.a(WOOD, alpha), 1.6 * s)
				ci.draw_colored_polygon(K.pts(top, s, [Vector2(0, 0), Vector2(-3, -4), Vector2(3, -3)]), K.a(accent, alpha))
		&"paladin", &"knight":
			var cape := K.pts(o, s, [Vector2(-14, -42), Vector2(-2, -42), Vector2(-6, -6), Vector2(-24, -4),
				Vector2(-26, -10)])
			_part(ci, cape, BLUE if variant == &"knight" else WHITE.darkened(0.08), alpha, s)
			ci.draw_line(o + Vector2(-24, -5) * s, o + Vector2(-6, -7) * s, K.a(GOLD, alpha), 2.0 * s)
		&"standard_bearer":
			# Tall banner pole planted behind, flag streaming right.
			K.stroke(ci, o + Vector2(-12, 2) * s, o + Vector2(-12, -104) * s, 3.2, WOOD, alpha, s)
			K.ball(ci, o + Vector2(-12, -106) * s, 3.4 * s, GOLD, alpha, s)
			var flag := K.pts(o, s, [Vector2(-11, -102), Vector2(26, -98), Vector2(20, -86), Vector2(28, -74),
				Vector2(-11, -72)])
			_part(ci, flag, accent, alpha, s, o.x + 14 * s)
			var lion := o + Vector2(6, -87) * s
			K.ball(ci, lion, 5.5 * s, GOLD, alpha, s, false)
			ci.draw_circle(lion + Vector2(2, -1) * s, 1.0 * s, K.a(Color(0.2, 0.1, 0.05), alpha))
			ci.draw_line(o + Vector2(-11, -72) * s, o + Vector2(28, -74) * s, K.a(GOLD, alpha), 1.6 * s)


## Gear drawn in front: weapons, shields, ledgers.
static func _draw_front_gear(ci: CanvasItem, o: Vector2, s: float, tint: Color, accent: Color, alpha: float,
		variant: StringName) -> void:
	match variant:
		&"collector":
			# A coin purse at the belt and a ledger in hand.
			K.ball(ci, o + Vector2(-14, -16) * s, 5.5 * s, LEATHER.lightened(0.15), alpha, s)
			ci.draw_line(o + Vector2(-17, -21) * s, o + Vector2(-11, -21) * s, K.a(GOLD, alpha), 1.6 * s)
			var book := K.pts(o, s, [Vector2(12, -38), Vector2(26, -36), Vector2(25, -20), Vector2(11, -22)])
			_part(ci, book, RED.darkened(0.25), alpha, s)
			ci.draw_line(o + Vector2(13, -35) * s, o + Vector2(24, -33) * s, K.a(GOLD, alpha), 1.4 * s)
			K.ball(ci, o + Vector2(18, -26) * s, 4.4 * s, SKIN, alpha, s, false)
			K.ball(ci, o + Vector2(22, -42) * s, 3.4 * s, GOLD, alpha, s)
		&"archer":
			# Longbow held in front, string drawn.
			var bow := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				bow.append(o + Vector2(22 + sin(t * PI) * 9.0, -74 + t * 64) * s)
			ci.draw_polyline(bow, K.a(K.INK, alpha), 5.0 * s, true)
			ci.draw_polyline(bow, K.a(WOOD, alpha), 3.0 * s, true)
			ci.draw_line(bow[0], bow[12], K.a(Color(0.95, 0.92, 0.85), alpha), 1.0 * s)
			K.ball(ci, o + Vector2(30, -42) * s, 4.4 * s, SKIN, alpha, s, false)
		&"crossbowman":
			# Crossbow levelled at the enemy.
			K.stroke(ci, o + Vector2(2, -34) * s, o + Vector2(34, -36) * s, 4.0, WOOD, alpha, s)
			var prod := PackedVector2Array([o + Vector2(30, -48) * s, o + Vector2(34, -36) * s, o + Vector2(30, -24) * s])
			ci.draw_polyline(prod, K.a(K.INK, alpha), 5.0 * s, true)
			ci.draw_polyline(prod, K.a(STEEL, alpha), 3.0 * s, true)
			ci.draw_line(prod[0], o + Vector2(22, -36) * s, K.a(WHITE, alpha), 1.0 * s)
			ci.draw_line(prod[2], o + Vector2(22, -36) * s, K.a(WHITE, alpha), 1.0 * s)
			K.ball(ci, o + Vector2(8, -32) * s, 4.4 * s, SKIN, alpha, s, false)
		&"shieldbearer":
			# Tower shield with spikes covering the front.
			var shield := K.pts(o, s, [Vector2(8, -62), Vector2(30, -60), Vector2(32, -14), Vector2(19, -2),
				Vector2(6, -14)])
			_part(ci, shield, tint, alpha, s, o.x + 24 * s)
			ci.draw_line(o + Vector2(19, -58) * s, o + Vector2(19, -5) * s, K.a(accent, alpha), 3.0 * s)
			ci.draw_line(o + Vector2(8, -40) * s, o + Vector2(31, -40) * s, K.a(accent, alpha), 3.0 * s)
			for y in [-52.0, -30.0, -16.0]:
				var spike := K.pts(o, s, [Vector2(30, y - 3), Vector2(39, y), Vector2(30, y + 3)])
				_part(ci, spike, STEEL, alpha, s)
			K.ball(ci, o + Vector2(19, -40) * s, 3.6 * s, STEEL, alpha, s)
		&"swordsman":
			# Sword raised forward, a buckler on the arm.
			K.stroke(ci, o + Vector2(20, -34) * s, o + Vector2(36, -72) * s, 4.0, STEEL, alpha, s)
			ci.draw_line(o + Vector2(15, -38) * s, o + Vector2(27, -32) * s, K.a(GOLD, alpha), 3.0 * s)
			K.ball(ci, o + Vector2(19, -33) * s, 4.4 * s, SKIN, alpha, s, false)
			var buckler := K.ellipse(o + Vector2(4, -28) * s, Vector2(9, 9) * s, 18)
			_part(ci, buckler, tint, alpha, s)
			K.ball(ci, o + Vector2(4, -28) * s, 3.0 * s, STEEL, alpha, s)
		&"standard_bearer":
			K.ball(ci, o + Vector2(-8, -40) * s, 4.4 * s, SKIN, alpha, s, false)
			# A short horn at the hip.
			var horn := K.pts(o, s, [Vector2(10, -20), Vector2(22, -24), Vector2(24, -16), Vector2(12, -15)])
			_part(ci, horn, Color(0.95, 0.9, 0.75), alpha, s)
		&"paladin":
			# Shining warhammer and a round sun shield.
			K.stroke(ci, o + Vector2(20, -24) * s, o + Vector2(30, -72) * s, 3.4, WOOD, alpha, s)
			var hammer := K.pts(o, s, [Vector2(22, -82), Vector2(40, -78), Vector2(38, -68), Vector2(20, -72)])
			_part(ci, hammer, STEEL, alpha, s)
			K.glow(ci, o + Vector2(31, -75) * s, 12.0 * s, accent, alpha * 0.7)
			K.ball(ci, o + Vector2(22, -32) * s, 4.4 * s, SKIN, alpha, s, false)
			var sun := K.ellipse(o + Vector2(2, -28) * s, Vector2(11, 11) * s, 20)
			_part(ci, sun, GOLD, alpha, s)
			for i in 8:
				var dir := Vector2.from_angle(i * TAU / 8.0)
				ci.draw_line(o + Vector2(2, -28) * s + dir * 4.0 * s, o + Vector2(2, -28) * s + dir * 8.5 * s,
					K.a(WHITE, alpha), 1.4 * s)
		&"knight":
			# Couched lance with a pennant, kite shield with the kingdom's arms.
			K.stroke(ci, o + Vector2(-6, -30) * s, o + Vector2(52, -46) * s, 3.6, WOOD, alpha, s)
			var tip := K.pts(o, s, [Vector2(50, -50), Vector2(62, -47), Vector2(51, -42)])
			_part(ci, tip, STEEL, alpha, s)
			var pennant := K.pts(o, s, [Vector2(38, -44), Vector2(30, -56), Vector2(24, -42)])
			_part(ci, pennant, accent, alpha, s)
			K.ball(ci, o + Vector2(12, -34) * s, 4.4 * s, STEEL.darkened(0.1), alpha, s, false)
			var kite := K.pts(o, s, [Vector2(-4, -50), Vector2(12, -50), Vector2(12, -30), Vector2(4, -16),
				Vector2(-4, -30)])
			_part(ci, kite, BLUE, alpha, s, o.x + 8 * s)
			ci.draw_line(o + Vector2(4, -48) * s, o + Vector2(4, -20) * s, K.a(GOLD, alpha), 2.0 * s)
			ci.draw_line(o + Vector2(-3, -40) * s, o + Vector2(11, -40) * s, K.a(GOLD, alpha), 2.0 * s)
