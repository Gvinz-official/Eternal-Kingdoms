class_name ArtKit
extends RefCounted
## Drawing toolkit for the procedural cartoon art: shapes in local figure
## space, vertical gradients, cel shading, ink outlines, glows and eyes.
##
## Shapes are given in "figure units" relative to an origin (usually the
## feet) and scaled by s, so every drawing works at any size (field, card,
## preview). Light comes from the upper left: surfaces get lighter at the
## top and a shaded band on the right.

const INK := Color(0.08, 0.06, 0.1)
const OUTLINE_WIDTH := 1.9


## Converts local points to canvas points: origin + p * s.
static func pts(origin: Vector2, s: float, local: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(local.size())
	for i in local.size():
		out[i] = origin + (local[i] as Vector2) * s
	return out


## Points of an ellipse (canvas space).
static func ellipse(center: Vector2, radii: Vector2, segments := 22) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(segments)
	for i in segments:
		var angle := i * TAU / segments
		out[i] = center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y)
	return out


static func a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


## Solid fill; silently skips shapes that cannot be triangulated.
static func fill(ci: CanvasItem, shape: PackedVector2Array, color: Color) -> void:
	if shape.size() >= 3 and not Geometry2D.triangulate_polygon(shape).is_empty():
		ci.draw_colored_polygon(shape, color)


## Vertical gradient fill from [param top] to [param bottom].
static func gradient(ci: CanvasItem, shape: PackedVector2Array, top: Color, bottom: Color) -> void:
	if shape.size() < 3 or Geometry2D.triangulate_polygon(shape).is_empty():
		return
	var min_y := INF
	var max_y := -INF
	for p in shape:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var span := maxf(max_y - min_y, 0.001)
	var colors := PackedColorArray()
	colors.resize(shape.size())
	for i in shape.size():
		colors[i] = top.lerp(bottom, (shape[i].y - min_y) / span)
	ci.draw_polygon(shape, colors)


## Closed ink outline.
static func outline(ci: CanvasItem, shape: PackedVector2Array, s: float, alpha := 1.0,
		width := OUTLINE_WIDTH) -> void:
	if shape.size() < 2:
		return
	var closed := shape.duplicate()
	closed.append(shape[0])
	ci.draw_polyline(closed, a(INK, alpha), width * s, true)


## Fills the part of [param shape] right of canvas x [param cut_x].
static func shade_right(ci: CanvasItem, shape: PackedVector2Array, cut_x: float, color: Color) -> void:
	var half := PackedVector2Array([
		Vector2(cut_x, -100000), Vector2(100000, -100000),
		Vector2(100000, 100000), Vector2(cut_x, 100000),
	])
	for piece in Geometry2D.intersect_polygons(shape, half):
		fill(ci, piece, color)


## Fills the part of [param shape] above canvas y [param cut_y].
static func shade_above(ci: CanvasItem, shape: PackedVector2Array, cut_y: float, color: Color) -> void:
	var half := PackedVector2Array([
		Vector2(-100000, -100000), Vector2(100000, -100000),
		Vector2(100000, cut_y), Vector2(-100000, cut_y),
	])
	for piece in Geometry2D.intersect_polygons(shape, half):
		fill(ci, piece, color)


## The workhorse: a cel-shaded, outlined body part. Gradient from a lighter
## top to a darker bottom, a shade band right of [param shade_x] (canvas x;
## INF = none) and an ink outline.
static func body(ci: CanvasItem, shape: PackedVector2Array, base: Color, alpha: float, s: float,
		shade_x := INF, light := 0.14, dark := 0.18) -> void:
	gradient(ci, shape, a(base.lightened(light), alpha), a(base.darkened(dark), alpha))
	if shade_x < INF:
		shade_right(ci, shape, shade_x, a(Color(base.darkened(0.45), 0.45), alpha))
	outline(ci, shape, s, alpha)


## Fills the part of [param shape] left of canvas x [param cut_x].
static func shade_left(ci: CanvasItem, shape: PackedVector2Array, cut_x: float, color: Color) -> void:
	var half := PackedVector2Array([
		Vector2(-100000, -100000), Vector2(cut_x, -100000),
		Vector2(cut_x, 100000), Vector2(-100000, 100000),
	])
	for piece in Geometry2D.intersect_polygons(shape, half):
		fill(ci, piece, color)


static func _bounds(shape: PackedVector2Array) -> Rect2:
	var r := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		r = r.expand(p)
	return r


## A rounded, lit body part for light from the upper left: a stronger
## top-to-bottom gradient, a form shadow on the right third (or right of
## [param shade_x]), a cool reflected light along the shadow's far edge and a
## warm rim on the lit left edge, then the ink outline.
static func volume(ci: CanvasItem, shape: PackedVector2Array, base: Color, alpha: float, s: float,
		shade_x := INF, light := 0.2, dark := 0.28) -> void:
	if shape.size() < 3 or Geometry2D.triangulate_polygon(shape).is_empty():
		return
	var box := _bounds(shape)
	gradient(ci, shape, a(base.lightened(light), alpha), a(base.darkened(dark), alpha))
	var cut := shade_x if shade_x < INF else box.position.x + box.size.x * 0.66
	shade_right(ci, shape, cut, a(Color(base.darkened(0.5), 0.42), alpha))
	# Bounce light inside the shadow, near the far edge.
	if box.size.x > 6.0 * s:
		shade_right(ci, shape, box.end.x - box.size.x * 0.1, a(Color(0.6, 0.75, 1.0, 0.12), alpha))
	# Rim light on the lit side and a soft top highlight.
	shade_left(ci, shape, box.position.x + maxf(box.size.x * 0.14, 1.2 * s), a(Color(1.0, 0.96, 0.85, 0.22), alpha))
	shade_above(ci, shape, box.position.y + box.size.y * 0.16, a(Color(1, 1, 1, 0.1), alpha))
	outline(ci, shape, s, alpha)


## Polished metal: sky reflected in the upper half, a hard horizon line, dark
## ground reflection below, a form shadow on the right and a bright glint.
static func metal(ci: CanvasItem, shape: PackedVector2Array, base: Color, alpha: float, s: float,
		shade_x := INF) -> void:
	if shape.size() < 3 or Geometry2D.triangulate_polygon(shape).is_empty():
		return
	var box := _bounds(shape)
	gradient(ci, shape, a(base.lightened(0.5).lerp(Color(0.8, 0.9, 1.0), 0.25), alpha), a(base.darkened(0.15), alpha))
	var horizon := box.position.y + box.size.y * 0.5
	var below := PackedVector2Array([Vector2(-100000, horizon), Vector2(100000, horizon),
		Vector2(100000, 100000), Vector2(-100000, 100000)])
	for piece in Geometry2D.intersect_polygons(shape, below):
		gradient(ci, piece, a(base.darkened(0.42), alpha), a(base.darkened(0.12), alpha))
	var cut := shade_x if shade_x < INF else box.position.x + box.size.x * 0.7
	shade_right(ci, shape, cut, a(Color(base.darkened(0.6), 0.35), alpha))
	shade_left(ci, shape, box.position.x + maxf(box.size.x * 0.12, 1.2 * s), a(Color(1, 1, 1, 0.25), alpha))
	outline(ci, shape, s, alpha)
	# Glint: a short bright stroke and a sparkle point in the upper left.
	if box.size.x > 5.0 * s and box.size.y > 5.0 * s:
		var g := box.position + Vector2(box.size.x * 0.3, box.size.y * 0.24)
		ci.draw_line(g - Vector2(box.size.x * 0.12, -box.size.y * 0.05), g + Vector2(box.size.x * 0.12, -box.size.y * 0.05),
			a(Color(1, 1, 1, 0.8), alpha), maxf(1.2 * s, 1.0), true)
		ci.draw_circle(g + Vector2(box.size.x * 0.12, -box.size.y * 0.05), 1.1 * s, a(Color(1, 1, 1, 0.9), alpha))


## Picks the treatment by colour: steel, iron, gold and bronze get polished
## metal, everything else rounded volume.
static func part(ci: CanvasItem, shape: PackedVector2Array, base: Color, alpha: float, s: float,
		shade_x := INF, light := 0.2, dark := 0.28) -> void:
	if is_metal(base):
		metal(ci, shape, base, alpha, s, shade_x)
	else:
		volume(ci, shape, base, alpha, s, shade_x, light, dark)


static func is_metal(c: Color) -> bool:
	var steel := c.s < 0.15 and c.v > 0.4 and c.v < 0.88
	var gold := absf(c.h - 0.121) < 0.04 and c.s > 0.5 and c.s < 0.8 and c.v > 0.75
	var bronze := absf(c.h - 0.083) < 0.015 and c.s > 0.6 and c.s < 0.75 and c.v > 0.65 and c.v < 0.88
	return steel or gold or bronze


## Soft contact shadow where one part tucks under another (chin, arms, belt).
static func occlusion(ci: CanvasItem, center: Vector2, radii: Vector2, alpha: float) -> void:
	ci.draw_colored_polygon(ellipse(center, radii, 18), a(Color(0.05, 0.03, 0.06, 0.28), alpha))
	ci.draw_colored_polygon(ellipse(center, radii * 0.6, 14), a(Color(0.05, 0.03, 0.06, 0.18), alpha))


## Outlined circle with a soft shade and a highlight.
static func ball(ci: CanvasItem, center: Vector2, radius: float, base: Color, alpha: float,
		s: float, shine := true) -> void:
	var shape := ellipse(center, Vector2(radius, radius), 20)
	body(ci, shape, base, alpha, s, center.x + radius * 0.35)
	if shine:
		ci.draw_circle(center + Vector2(-0.35, -0.4) * radius, radius * 0.28,
			a(Color(1, 1, 1, 0.55), alpha))


## Thick line with an ink border (staffs, handles, limbs).
static func stroke(ci: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color,
		alpha: float, s: float) -> void:
	ci.draw_line(from, to, a(INK, alpha), (width + OUTLINE_WIDTH * 2.0) * s, true)
	ci.draw_line(from, to, a(color, alpha), width * s, true)
	var offset := (to - from).orthogonal().normalized() * width * 0.22 * s
	ci.draw_line(from - offset, to - offset, a(color.lightened(0.3), 0.7 * alpha), width * 0.3 * s, true)


## Soft round glow made of layered translucent circles.
static func glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, alpha: float) -> void:
	for i in 4:
		var k := 1.0 - i * 0.22
		ci.draw_circle(center, radius * k, a(Color(color, 0.12 + i * 0.05), alpha))


## Big cartoon eye: white, iris looking towards [param look] (-1..1), pupil
## and a highlight. [param lid] (0..1) closes the top for a stern look.
static func eye(ci: CanvasItem, center: Vector2, radius: float, iris: Color, look: Vector2,
		alpha: float, s: float, lid := 0.0, sclera := Color(1, 1, 1)) -> void:
	var white := ellipse(center, Vector2(radius * 0.82, radius), 18)
	fill(ci, white, a(sclera, alpha))
	var iris_center := center + Vector2(look.x * radius * 0.32, look.y * radius * 0.3)
	ci.draw_circle(iris_center, radius * 0.58, a(iris, alpha))
	ci.draw_circle(iris_center, radius * 0.3, a(INK, alpha))
	ci.draw_circle(iris_center + Vector2(-0.22, -0.28) * radius, radius * 0.2, a(Color.WHITE, alpha))
	if lid > 0.0:
		shade_above(ci, white, center.y - radius + radius * 2.0 * lid * 0.5, a(INK, alpha))
	outline(ci, white, s, alpha, 1.3)


## Small arc mouth (smile when [param curve] > 0, frown when < 0).
static func mouth(ci: CanvasItem, center: Vector2, width: float, curve: float, alpha: float, s: float) -> void:
	var points := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		points.append(center + Vector2((t - 0.5) * width, curve * (1.0 - pow(2.0 * t - 1.0, 2.0))))
	ci.draw_polyline(points, a(INK, alpha), 1.4 * s, true)


## Four-pointed sparkle.
static func sparkle(ci: CanvasItem, center: Vector2, size: float, color: Color, alpha: float) -> void:
	var c := a(color, alpha)
	fill(ci, PackedVector2Array([
		center + Vector2(0, -size), center + Vector2(size * 0.22, -size * 0.22),
		center + Vector2(size, 0), center + Vector2(size * 0.22, size * 0.22),
		center + Vector2(0, size), center + Vector2(-size * 0.22, size * 0.22),
		center + Vector2(-size, 0), center + Vector2(-size * 0.22, -size * 0.22),
	]), c)
