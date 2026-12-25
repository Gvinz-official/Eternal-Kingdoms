@tool
class_name BaseUpgradeIcon
extends Control
## Icon of a base upgrade, drawn from its stat (placeholder art in the
## faction's colours): a resource gem, falling gems, a fan of cards, a
## guardian spirit in front of a tower.

var stat: UpgradeData.Stat = UpgradeData.Stat.STARTING_RESOURCE:
	set(value):
		stat = value
		queue_redraw()
var color: Color = Color(0.45, 0.95, 0.6):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.5
	draw_circle(c, r * 0.95, Color(0.06, 0.05, 0.08, 0.85))
	draw_arc(c, r * 0.95, 0.0, TAU, 40, Color(0.85, 0.65, 0.25, 0.8), 2.0, true)
	match stat:
		UpgradeData.Stat.STARTING_RESOURCE:
			_gem(c + Vector2(0, r * 0.05), r * 0.42)
			_plus(c + Vector2(r * 0.42, -r * 0.4), r * 0.16)
		UpgradeData.Stat.SKY_DROP_AMOUNT:
			_gem(c + Vector2(-r * 0.18, r * 0.12), r * 0.3)
			_gem(c + Vector2(r * 0.22, r * 0.2), r * 0.26)
			_gem(c + Vector2(r * 0.02, -r * 0.3), r * 0.24)
		UpgradeData.Stat.SKY_DROP_RATE:
			for i in 3:
				var p := c + Vector2((i - 1) * r * 0.36, -r * 0.1 + (i % 2) * r * 0.3)
				draw_line(p + Vector2(0, -r * 0.42), p, Color(color, 0.4), 3.0, true)
				_gem(p, r * 0.17)
		UpgradeData.Stat.DECK_SLOTS:
			for i in 3:
				var card := Rect2(-r * 0.22, -r * 0.34, r * 0.44, r * 0.62)
				draw_set_transform(c + Vector2(0, r * 0.12), (i - 1) * 0.35, Vector2.ONE)
				draw_rect(card, Color(0.2, 0.15, 0.22))
				draw_rect(card, Color(0.9, 0.72, 0.35), false, 2.0)
				draw_circle(card.get_center() + Vector2(0, -r * 0.05), r * 0.09, color)
			draw_set_transform(Vector2.ZERO)
			_plus(c + Vector2(r * 0.45, -r * 0.45), r * 0.16)
		UpgradeData.Stat.LAST_DEFENSE_POWER:
			var wall := Color(0.42, 0.38, 0.36)
			draw_rect(Rect2(c + Vector2(-r * 0.58, -r * 0.2), Vector2(r * 0.36, r * 0.72)), wall)
			for i in 2:
				draw_rect(Rect2(c + Vector2(-r * 0.58 + i * r * 0.22, -r * 0.32), Vector2(r * 0.14, r * 0.14)), wall)
			draw_circle(c + Vector2(r * 0.2, 0), r * 0.32, Color(color, 0.35))
			draw_circle(c + Vector2(r * 0.2, 0), r * 0.22, color.lightened(0.3))
			draw_circle(c + Vector2(r * 0.13, -r * 0.04), r * 0.05, Color(0.05, 0.1, 0.1))
			draw_circle(c + Vector2(r * 0.28, -r * 0.04), r * 0.05, Color(0.05, 0.1, 0.1))
			for i in 3:
				var y := c.y + (i - 1) * r * 0.2
				draw_line(Vector2(c.x + r * 0.5, y), Vector2(c.x + r * 0.78, y), Color(color, 0.7), 2.0, true)


func _gem(at: Vector2, s: float) -> void:
	var points := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.8, -s * 0.2),
		at + Vector2(0, s), at + Vector2(-s * 0.8, -s * 0.2)])
	draw_colored_polygon(points, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.8, -s * 0.2),
		at + Vector2(0, -s * 0.1)]), color.lightened(0.35))
	points.append(points[0])
	draw_polyline(points, color.darkened(0.55), 1.5, true)


func _plus(at: Vector2, s: float) -> void:
	draw_circle(at, s * 1.2, Color(0.98, 0.84, 0.42))
	draw_line(at - Vector2(s * 0.7, 0), at + Vector2(s * 0.7, 0), Color(0.2, 0.12, 0.05), 2.5)
	draw_line(at - Vector2(0, s * 0.7), at + Vector2(0, s * 0.7), Color(0.2, 0.12, 0.05), 2.5)
