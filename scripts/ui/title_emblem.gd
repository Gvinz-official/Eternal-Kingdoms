@tool
class_name TitleEmblem
extends Control
## Crest above the game title: a shield split between the elven tree and the
## orc tusks under a crown, flanked by laurel wings. Pure drawing.

const GOLD := Color(0.96, 0.8, 0.4)


func _draw() -> void:
	var c := size * 0.5
	var k := minf(size.x / 260.0, size.y / 110.0)
	# Laurel branches curving up from under the shield.
	for side in [-1.0, 1.0]:
		var stem := PackedVector2Array()
		for i in 9:
			var angle := deg_to_rad(100.0 - i * 13.0)
			stem.append(c + Vector2(side * cos(angle) * 58.0, 26.0 - sin(angle) * 58.0 + 18.0) * k)
		ci_polyline(stem, k)
		for i in range(1, 9):
			var p := stem[i]
			var dir := (stem[i] - stem[i - 1]).normalized()
			for flip in [-1.0, 1.0]:
				var normal: Vector2 = dir.orthogonal() * float(flip)
				var tip: Vector2 = p + (dir * 6.0 + normal * 9.0) * k
				var leaf := PackedVector2Array([p, p + (dir * 7.0 + normal * 3.0) * k, tip, p + (normal * 4.0 - dir * 1.0) * k])
				ArtKit.body(self, leaf, GOLD.darkened(0.05 + i * 0.03), 1.0, k * 0.6)
	# Shield.
	var shield := ArtKit.pts(c, k, [Vector2(-30, -26), Vector2(30, -26), Vector2(30, 8), Vector2(0, 36), Vector2(-30, 8)])
	ArtKit.body(self, shield, Color(0.18, 0.12, 0.24), 1.0, k * 1.4)
	var left := ArtKit.pts(c, k, [Vector2(-26, -22), Vector2(0, -22), Vector2(0, 30), Vector2(-26, 7)])
	ArtKit.gradient(self, left, Color(0.25, 0.65, 0.45), Color(0.12, 0.35, 0.25))
	var right := ArtKit.pts(c, k, [Vector2(0, -22), Vector2(26, -22), Vector2(26, 7), Vector2(0, 30)])
	ArtKit.gradient(self, right, Color(0.75, 0.2, 0.15), Color(0.4, 0.08, 0.06))
	# Tree on the elven half.
	ArtKit.stroke(self, c + Vector2(-13, 14) * k, c + Vector2(-13, -2) * k, 2.4, Color(0.55, 0.38, 0.2), 1.0, k)
	ArtKit.ball(self, c + Vector2(-13, -8) * k, 8.0 * k, Color(0.4, 0.85, 0.5), 1.0, k * 0.8)
	# Tusks on the orc half.
	for x in [7.0, 19.0]:
		var tusk := ArtKit.pts(c, k, [Vector2(x - 3, 14), Vector2(x + (2.0 if x < 13 else -2.0), -10), Vector2(x + 3, 14)])
		ArtKit.body(self, tusk, Color(0.96, 0.92, 0.8), 1.0, k * 0.8)
	ArtKit.outline(self, shield, k * 1.4)
	# Crown.
	var crown := ArtKit.pts(c, k, [Vector2(-22, -28), Vector2(-24, -46), Vector2(-12, -36), Vector2(0, -52),
		Vector2(12, -36), Vector2(24, -46), Vector2(22, -28)])
	ArtKit.body(self, crown, GOLD, 1.0, k, c.x + 8 * k, 0.25, 0.2)
	for g in [[Vector2(0, -36), Color(0.4, 0.95, 0.8)], [Vector2(-14, -33), Color(0.9, 0.25, 0.2)],
			[Vector2(14, -33), Color(0.9, 0.25, 0.2)]]:
		ArtKit.ball(self, c + (g[0] as Vector2) * k, 3.2 * k, g[1], 1.0, k * 0.7)


func ci_polyline(points: PackedVector2Array, k: float) -> void:
	draw_polyline(points, ArtKit.INK, 4.5 * k, true)
	draw_polyline(points, GOLD.darkened(0.25), 2.4 * k, true)
