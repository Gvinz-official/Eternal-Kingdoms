class_name TerritoryNode
extends Button
## A territory on the campaign map: banner in the owner's colours, a ring
## showing its status, name and progress underneath.

signal territory_pressed(territory: TerritoryData)

const SIZE := Vector2(170, 132)
const STATUS_COLORS := {
	TerritoryData.Status.LOCKED: Color(0.45, 0.42, 0.45),
	TerritoryData.Status.AVAILABLE: Color(0.98, 0.84, 0.42),
	TerritoryData.Status.IN_PROGRESS: Color(1.0, 0.6, 0.25),
	TerritoryData.Status.CAPTURED: Color(0.45, 1.0, 0.75),
}

var territory: TerritoryData
var status: TerritoryData.Status = TerritoryData.Status.LOCKED
var owner_color: Color = Color.GRAY
var progress_text: String = ""


func setup(data: TerritoryData, territory_status: TerritoryData.Status, color: Color, progress: String) -> void:
	territory = data
	status = territory_status
	owner_color = color
	progress_text = progress
	custom_minimum_size = SIZE
	size = SIZE
	flat = true
	text = ""
	tooltip_text = data.display_name
	queue_redraw()


func _ready() -> void:
	pressed.connect(func() -> void: territory_pressed.emit(territory))


func _draw() -> void:
	if territory == null:
		return
	var center := Vector2(size.x * 0.5, 46)
	var ring: Color = STATUS_COLORS[status]
	var locked := status == TerritoryData.Status.LOCKED
	if has_focus() or is_hovered():
		ArtKit.glow(self, center, 56.0, ring, 1.0)
	elif status == TerritoryData.Status.AVAILABLE or status == TerritoryData.Status.IN_PROGRESS:
		ArtKit.glow(self, center, 48.0, ring, 0.6)
	# Heraldic shield in the owner's colours.
	var shield := ArtKit.pts(center, 1.0, [Vector2(-30, -32), Vector2(30, -32), Vector2(32, 0), Vector2(18, 26),
		Vector2(0, 36), Vector2(-18, 26), Vector2(-32, 0)])
	draw_set_transform(Vector2(0, 4))
	ArtKit.fill(self, shield, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var base := owner_color.darkened(0.6) if locked else owner_color.darkened(0.15)
	ArtKit.gradient(self, shield, base.lightened(0.2), base.darkened(0.25))
	_draw_terrain_icon(center)
	ArtKit.outline(self, shield, 1.0)
	var rim := PackedVector2Array(shield)
	rim.append(shield[0])
	draw_polyline(rim, ring, 3.0, true)
	if locked:
		ArtKit.fill(self, shield, Color(0, 0, 0, 0.35))
		var lock := ArtKit.pts(center, 1.0, [Vector2(-9, -2), Vector2(9, -2), Vector2(9, 12), Vector2(-9, 12)])
		ArtKit.body(self, lock, Color(0.85, 0.8, 0.7), 1.0, 1.0)
		draw_arc(center + Vector2(0, -3), 6.0, PI, TAU, 10, ArtKit.INK, 5.0, true)
		draw_arc(center + Vector2(0, -3), 6.0, PI, TAU, 10, Color(0.85, 0.8, 0.7), 2.6, true)
	if status == TerritoryData.Status.CAPTURED:
		# Victory pennant on top.
		draw_line(center + Vector2(0, -32), center + Vector2(0, -50), ArtKit.INK, 2.0)
		var flag := ArtKit.pts(center, 1.0, [Vector2(0, -50), Vector2(16, -46), Vector2(0, -41)])
		ArtKit.body(self, flag, Color(0.4, 0.95, 0.75), 1.0, 0.8)
	# Name on a ribbon.
	var font := get_theme_default_font()
	var name_text := tr(territory.display_name)
	var text_width := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var half := clampf(text_width * 0.5 + 14.0, 40.0, size.x * 0.5)
	var ribbon := ArtKit.pts(Vector2(size.x * 0.5, 0), 1.0, [Vector2(-half, 88), Vector2(half, 88), Vector2(half + 8, 98),
		Vector2(half, 108), Vector2(-half, 108), Vector2(-half - 8, 98)])
	ArtKit.body(self, ribbon, Color(0.25, 0.17, 0.12), 1.0, 1.0)
	draw_string(font, Vector2(0, 104), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1, 0.94, 0.8))
	if not progress_text.is_empty():
		draw_string_outline(font, Vector2(0, 126), progress_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, 5, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(0, 126), progress_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, ring)


func _draw_terrain_icon(center: Vector2) -> void:
	match territory.terrain:
		&"hills":
			for h in [[Vector2(-9, 10), 13.0], [Vector2(9, 12), 11.0]]:
				var c: Vector2 = center + (h[0] as Vector2)
				var r: float = h[1]
				var hill := PackedVector2Array()
				for i in 9:
					var angle := PI + i * PI / 8.0
					hill.append(c + Vector2(cos(angle) * r, sin(angle) * r))
				ArtKit.body(self, hill, Color(0.6, 0.35, 0.22), 1.0, 0.8, c.x + 3)
			draw_line(center + Vector2(0, -2), center + Vector2(0, -18), ArtKit.INK, 2.0)
			ArtKit.ball(self, center + Vector2(0, -20), 4.0, Color(0.95, 0.9, 0.8), 1.0, 0.7, false)
		&"wasteland":
			# Cracked ash ground with a smoking forge chimney and an ember.
			var ground := ArtKit.pts(center, 1.0, [Vector2(-20, 6), Vector2(20, 6), Vector2(17, 16), Vector2(-17, 16)])
			ArtKit.body(self, ground, Color(0.42, 0.38, 0.36), 1.0, 0.8, center.x + 4)
			draw_polyline(ArtKit.pts(center, 1.0, [Vector2(-12, 8), Vector2(-6, 12), Vector2(-9, 15)]), ArtKit.INK, 1.4)
			draw_polyline(ArtKit.pts(center, 1.0, [Vector2(6, 7), Vector2(10, 11), Vector2(15, 12)]), ArtKit.INK, 1.4)
			var chimney := ArtKit.pts(center, 1.0, [Vector2(-5, 6), Vector2(5, 6), Vector2(4, -10), Vector2(-4, -10)])
			ArtKit.body(self, chimney, Color(0.3, 0.26, 0.26), 1.0, 0.8, center.x + 2)
			for k in 3:
				draw_circle(center + Vector2(2 + k * 3, -15 - k * 6), 3.5 + k * 1.5, Color(0.55, 0.52, 0.5, 0.7 - k * 0.15))
			ArtKit.glow(self, center + Vector2(0, -2), 6.0, Color(1.0, 0.45, 0.15), 1.0)
		&"plains":
			# A field with wheat rows, a sheaf and a fence.
			var field := ArtKit.pts(center, 1.0, [Vector2(-22, 8), Vector2(22, 8), Vector2(18, 18), Vector2(-18, 18)])
			ArtKit.body(self, field, Color(0.78, 0.62, 0.28), 1.0, 0.8, center.x + 4)
			for row in 3:
				draw_line(center + Vector2(-16 + row * 3, 11 + row * 2.5), center + Vector2(16 - row * 3, 11 + row * 2.5),
					Color(0.55, 0.4, 0.16), 1.2)
			for post in [-14.0, -4.0, 6.0]:
				draw_line(center + Vector2(post, 8), center + Vector2(post, -2), Color(0.42, 0.28, 0.16), 2.0)
			draw_line(center + Vector2(-16, 1), center + Vector2(8, 1), Color(0.42, 0.28, 0.16), 1.6)
			var sheaf := ArtKit.pts(center, 1.0, [Vector2(10, 6), Vector2(18, 6), Vector2(22, -14), Vector2(14, -10),
				Vector2(6, -14)])
			ArtKit.body(self, sheaf, Color(0.95, 0.8, 0.38), 1.0, 0.8, center.x + 16)
			draw_line(center + Vector2(9, -3), center + Vector2(19, -3), Color(0.6, 0.38, 0.15), 1.6)
		&"mountains":
			# Two peaks with snow and a carved gate.
			for peak in [[Vector2(-10, 14), 15.0, 28.0], [Vector2(10, 14), 13.0, 22.0]]:
				var foot: Vector2 = center + (peak[0] as Vector2)
				var w: float = peak[1]
				var h: float = peak[2]
				var mountain := PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(0, -h), foot + Vector2(w, 0)])
				ArtKit.body(self, mountain, Color(0.5, 0.48, 0.54), 1.0, 0.8, foot.x + 3)
				draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.35, -h * 0.65), foot + Vector2(0, -h),
					foot + Vector2(w * 0.35, -h * 0.65)]), Color(0.92, 0.93, 0.96))
			draw_rect(Rect2(center + Vector2(-5, 4), Vector2(10, 10)), Color(0.1, 0.07, 0.05))
			draw_rect(Rect2(center + Vector2(-7, 1), Vector2(14, 3)), Color(0.8, 0.52, 0.24))
		&"caves":
			# A burrow mouth in a mound, propped with planks, two yellow eyes.
			var mound := ArtKit.pts(center, 1.0, [Vector2(-20, 16), Vector2(-14, -4), Vector2(0, -12),
				Vector2(14, -4), Vector2(20, 16)])
			ArtKit.body(self, mound, Color(0.5, 0.48, 0.26), 1.0, 0.8, center.x + 5)
			draw_circle(center + Vector2(0, 8), 9.0, Color(0.08, 0.05, 0.03))
			draw_line(center + Vector2(-10, 0), center + Vector2(10, 0), Color(0.6, 0.42, 0.22), 3.0)
			draw_circle(center + Vector2(-3, 8), 1.6, Color(1, 0.85, 0.2))
			draw_circle(center + Vector2(3, 8), 1.6, Color(1, 0.85, 0.2))
		&"glacier":
			# Ice peaks with a cold glow.
			for peak in [[Vector2(-12, 12), Vector2(-3, -12), Vector2(6, 12)], [Vector2(0, 12), Vector2(10, -6), Vector2(19, 12)]]:
				var pts := PackedVector2Array()
				for v: Vector2 in peak:
					pts.append(center + v)
				ArtKit.body(self, pts, Color(0.68, 0.84, 0.96), 1.0, 0.8, center.x + 6)
			draw_colored_polygon(PackedVector2Array([center + Vector2(-3, -12), center + Vector2(1, -4), center + Vector2(-7, -4)]),
				Color(1, 1, 1, 0.95))
			ArtKit.glow(self, center + Vector2(-10, -12), 8.0, Color(0.5, 0.95, 0.9), 0.8)
		&"fortress":
			# A black keep with a red banner.
			var keep := ArtKit.pts(center, 1.0, [Vector2(-14, 12), Vector2(-14, -8), Vector2(-8, -8), Vector2(-8, -14),
				Vector2(8, -14), Vector2(8, -8), Vector2(14, -8), Vector2(14, 12)])
			ArtKit.body(self, keep, Color(0.26, 0.24, 0.26), 1.0, 0.8, center.x + 6)
			draw_rect(Rect2(center + Vector2(-4, 2), Vector2(8, 10)), Color(1.0, 0.45, 0.15))
			draw_line(center + Vector2(0, -14), center + Vector2(0, -26), Color(0.2, 0.16, 0.14), 2.0)
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -26), center + Vector2(12, -22), center + Vector2(0, -18)]),
				Color(0.85, 0.12, 0.1))
		&"swamp":
			# Dark water, a gravestone and a ghost-light.
			draw_set_transform(center + Vector2(0, 10), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 20.0, Color(0.22, 0.26, 0.24))
			draw_set_transform(Vector2.ZERO)
			var stone := ArtKit.pts(center, 1.0, [Vector2(-7, 10), Vector2(7, 10), Vector2(7, -6), Vector2(0, -12),
				Vector2(-7, -6)])
			ArtKit.body(self, stone, Color(0.62, 0.6, 0.68), 1.0, 0.8, center.x + 2)
			draw_line(center + Vector2(0, -6), center + Vector2(0, 4), Color(0.3, 0.3, 0.36), 2.0)
			draw_line(center + Vector2(-4, -2), center + Vector2(4, -2), Color(0.3, 0.3, 0.36), 2.0)
			ArtKit.glow(self, center + Vector2(13, -10), 9.0, Color(0.6, 0.4, 1.0), 1.0)
		&"kingdom":
			# Castle keep with two towers and a crown banner.
			var stone := Color(0.82, 0.8, 0.74)
			for tower_x in [-15.0, 15.0]:
				var tower := ArtKit.pts(center, 1.0, [Vector2(tower_x - 6, 16), Vector2(tower_x + 6, 16),
					Vector2(tower_x + 6, -6), Vector2(tower_x - 6, -6)])
				ArtKit.body(self, tower, stone.darkened(0.08), 1.0, 0.8, center.x + tower_x + 3)
				var roof := ArtKit.pts(center, 1.0, [Vector2(tower_x - 8, -6), Vector2(tower_x, -18), Vector2(tower_x + 8, -6)])
				ArtKit.body(self, roof, Color(0.22, 0.36, 0.72), 1.0, 0.8, center.x + tower_x + 2)
			var keep := ArtKit.pts(center, 1.0, [Vector2(-9, 16), Vector2(9, 16), Vector2(9, -2), Vector2(-9, -2)])
			ArtKit.body(self, keep, stone, 1.0, 0.8, center.x + 3)
			for merlon in [-7.0, -1.0, 5.0]:
				draw_rect(Rect2(center + Vector2(merlon, -6), Vector2(3, 4)), stone)
			draw_rect(Rect2(center + Vector2(-3, 7), Vector2(6, 9)), Color(0.25, 0.16, 0.1))
			draw_line(center + Vector2(0, -6), center + Vector2(0, -22), ArtKit.INK, 1.6)
			draw_colored_polygon(ArtKit.pts(center, 1.0, [Vector2(0, -22), Vector2(11, -19), Vector2(0, -15)]),
				Color(0.98, 0.8, 0.32))
		_:
			for offset in [Vector2(-12, 8), Vector2(12, 8), Vector2(0, 2)]:
				var base: Vector2 = center + offset
				var tree := ArtKit.pts(base, 1.0, [Vector2(-9, 10), Vector2(0, -16), Vector2(9, 10)])
				ArtKit.body(self, tree, Color(0.25, 0.62, 0.35), 1.0, 0.8, base.x + 2)
	if territory.starts_captured and status == TerritoryData.Status.CAPTURED:
		ArtKit.sparkle(self, center + Vector2(0, -20), 6.0, Color(1, 1, 0.85), 1.0)
