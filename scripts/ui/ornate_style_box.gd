@tool
class_name OrnateStyleBox
extends StyleBox
## The game's button and panel frame: a vertical gradient body inside a
## metallic (gradient) border, a glossy highlight on the upper half, a soft
## drop shadow, an optional outer glow (hover) and small gems on the side
## edges. Pressed buttons use [member inset]: the gloss moves to the bottom
## and the shadow goes, so the button reads as pushed in.
## Drawn with a handful of convex polygons through the RenderingServer, so it
## is as cheap as a StyleBoxFlat with a shadow.

@export var top_color := Color(0.27, 0.19, 0.31):
	set(v):
		top_color = v
		emit_changed()
@export var bottom_color := Color(0.14, 0.1, 0.18):
	set(v):
		bottom_color = v
		emit_changed()
@export var border_light := Color(0.98, 0.84, 0.5):
	set(v):
		border_light = v
		emit_changed()
@export var border_dark := Color(0.62, 0.45, 0.2):
	set(v):
		border_dark = v
		emit_changed()
@export var border_width := 2.0:
	set(v):
		border_width = v
		emit_changed()
@export var corner_radius := 10.0:
	set(v):
		corner_radius = v
		emit_changed()
## Strength of the glossy highlight (0 = none).
@export_range(0.0, 1.0) var gloss := 0.12:
	set(v):
		gloss = v
		emit_changed()
@export var shadow_size := 4.0:
	set(v):
		shadow_size = v
		emit_changed()
@export var shadow_color := Color(0, 0, 0, 0.45):
	set(v):
		shadow_color = v
		emit_changed()
## Outer glow colour (alpha 0 = no glow).
@export var glow_color := Color(0, 0, 0, 0):
	set(v):
		glow_color = v
		emit_changed()
@export var glow_size := 6.0:
	set(v):
		glow_size = v
		emit_changed()
## Small diamond gems on the middle of the left and right edges.
@export var gems := true:
	set(v):
		gems = v
		emit_changed()
@export var gem_color := Color(0.4, 0.9, 0.8):
	set(v):
		gem_color = v
		emit_changed()
## Pressed look.
@export var inset := false:
	set(v):
		inset = v
		emit_changed()

const SEGMENTS := 5


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var rs := RenderingServer
	var radius := minf(corner_radius, minf(rect.size.x, rect.size.y) * 0.5)
	if not inset and shadow_size > 0.0 and shadow_color.a > 0.0:
		var shadow_rect := Rect2(rect.position + Vector2(0, shadow_size * 0.75), rect.size).grow(shadow_size * 0.25)
		_fill(to_canvas_item, shadow_rect, radius + shadow_size * 0.25, shadow_color, shadow_color)
		_fill(to_canvas_item, shadow_rect.grow(shadow_size * 0.5), radius + shadow_size * 0.75,
			Color(shadow_color, shadow_color.a * 0.35), Color(shadow_color, shadow_color.a * 0.35))
	if glow_color.a > 0.0:
		for i in 3:
			var g := glow_size * (1.0 - i * 0.33)
			_fill(to_canvas_item, rect.grow(g), radius + g, Color(glow_color, glow_color.a * (0.25 + i * 0.2)),
				Color(glow_color, glow_color.a * (0.25 + i * 0.2)))
	# Metallic border: light at the top, dark at the bottom (reversed when pressed).
	var b_top := border_dark if inset else border_light
	var b_bottom := border_light if inset else border_dark
	_fill(to_canvas_item, rect, radius, b_top, b_bottom)
	var inner := rect.grow(-border_width)
	var inner_radius := maxf(radius - border_width, 0.0)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	var body_top := bottom_color if inset else top_color
	var body_bottom := top_color.darkened(0.15) if inset else bottom_color
	_fill(to_canvas_item, inner, inner_radius, body_top, body_bottom)
	# Thin dark line inside the border for depth.
	_outline(to_canvas_item, inner, inner_radius, Color(0, 0, 0, 0.35), 1.0)
	if gloss > 0.0:
		var gloss_rect := Rect2(inner.position + Vector2(2, 2), Vector2(inner.size.x - 4, inner.size.y * 0.45))
		if inset:
			gloss_rect.position.y = inner.end.y - gloss_rect.size.y - 2
		if gloss_rect.size.x > 2.0 and gloss_rect.size.y > 2.0:
			var a := Color(1, 1, 1, gloss)
			var z := Color(1, 1, 1, 0.0)
			_fill(to_canvas_item, gloss_rect, maxf(inner_radius - 2.0, 0.0), z if inset else a, a if inset else z)
	if gems and rect.size.y >= 24.0:
		for x in [rect.position.x + border_width * 0.5, rect.end.x - border_width * 0.5]:
			var c := Vector2(x, rect.position.y + rect.size.y * 0.5)
			var s := clampf(rect.size.y * 0.12, 3.5, 6.0)
			var diamond := PackedVector2Array([c + Vector2(0, -s - 1.5), c + Vector2(s + 1.5, 0), c + Vector2(0, s + 1.5),
				c + Vector2(-s - 1.5, 0)])
			rs.canvas_item_add_polygon(to_canvas_item, diamond, PackedColorArray([border_dark.darkened(0.3)]))
			var gem := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
			rs.canvas_item_add_polygon(to_canvas_item, gem, PackedColorArray([gem_color.lightened(0.35), gem_color,
				gem_color.darkened(0.35), gem_color]))
			rs.canvas_item_add_circle(to_canvas_item, c + Vector2(-s * 0.3, -s * 0.3), s * 0.22, Color(1, 1, 1, 0.8))


## Points of a rounded rectangle, clockwise from the top-left corner.
static func rounded_rect(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	if r <= 0.5:
		return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	var corners := [
		[Vector2(rect.position.x + r, rect.position.y + r), PI],
		[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5],
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5],
	]
	for corner: Array in corners:
		for i in SEGMENTS + 1:
			var angle: float = corner[1] + (PI * 0.5) * i / SEGMENTS
			points.append((corner[0] as Vector2) + Vector2(cos(angle), sin(angle)) * r)
	return points


func _fill(item: RID, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	var points := rounded_rect(rect, radius)
	var colors := PackedColorArray()
	colors.resize(points.size())
	for i in points.size():
		colors[i] = top.lerp(bottom, clampf((points[i].y - rect.position.y) / maxf(rect.size.y, 1.0), 0.0, 1.0))
	RenderingServer.canvas_item_add_polygon(item, points, colors)


func _outline(item: RID, rect: Rect2, radius: float, color: Color, width: float) -> void:
	var points := rounded_rect(rect.grow(-width * 0.5), maxf(radius - width * 0.5, 0.0))
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([color]), width, true)
