extends Node2D
## Burst of light where the two armies' magic meets (drawn over the figures).

func _draw() -> void:
	var c := Vector2.ZERO
	for i in 12:
		var t := float(i) / 12.0
		draw_circle(c, 120.0 * (1.0 - t), Color(1.0, 0.85, 0.5, 0.05 + t * 0.03))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 18:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(40, 110)
		draw_line(c + Vector2.from_angle(a) * 12.0, c + Vector2.from_angle(a) * r,
			Color(1.0, 0.95, 0.75, 0.55), rng.randf_range(1.5, 3.5), true)
	draw_circle(c, 18.0, Color(1, 1, 0.9, 0.95))
	# Bolts: teal from the kingdoms, red from the horde.
	_bolt(Vector2(-330, 30), c, Color(0.45, 1.0, 0.85))
	_bolt(Vector2(260, -10), c, Color(1.0, 0.4, 0.2))


func _bolt(from: Vector2, to: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from.x)
	for i in 9:
		var t := i / 8.0
		var p := from.lerp(to, t)
		if i > 0 and i < 8:
			p += Vector2(0, rng.randf_range(-14, 14))
		pts.append(p)
	draw_polyline(pts, Color(color, 0.35), 12.0, true)
	draw_polyline(pts, Color(color, 0.9), 4.0, true)
	draw_polyline(pts, Color(1, 1, 1, 0.9), 1.5, true)
