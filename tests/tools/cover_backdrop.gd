extends Node2D
## Ground and light for the store cover (render_cover.gd): a dark hill the two
## armies stand on, a teal glow behind the kingdoms, a red one behind the
## horde and a bright clash of magic between them.

var size := Vector2(1260, 1000)
var ground_y := 900.0


func _draw() -> void:
	_glow(Vector2(size.x * 0.24, ground_y - 160), 420.0, Color(0.3, 0.95, 0.8), 0.22)
	_glow(Vector2(size.x * 0.8, ground_y - 200), 460.0, Color(1.0, 0.3, 0.12), 0.26)
	# Rolling hill: lit rim, grass, falling into darkness at the bottom.
	var hill := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 65:
		var x := size.x * i / 64.0
		var y := ground_y - 26.0 * sin(i / 64.0 * PI) - 8.0 * sin(i * 0.9)
		hill.append(Vector2(x, y))
		colors.append(Color(0.2, 0.32, 0.17))
	hill.append(Vector2(size.x, size.y))
	colors.append(Color(0.02, 0.03, 0.03))
	hill.append(Vector2(0, size.y))
	colors.append(Color(0.02, 0.03, 0.03))
	draw_polygon(hill, colors)
	var rim := hill.slice(0, 65)
	draw_polyline(rim, Color(0.55, 0.85, 0.5, 0.55), 3.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 160:
		var x := rng.randf_range(0, size.x)
		var y := ground_y - 20.0 + rng.randf_range(0, 60)
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(-3, 3), y - rng.randf_range(6, 14)),
			Color(0.35, 0.55, 0.28, 0.8), 2.0, true)


func clash(center: Vector2) -> void:
	set_meta("clash", center)
	queue_redraw()


func _glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	for i in 14:
		var t := float(i) / 14.0
		draw_circle(center, radius * (1.0 - t), Color(color, strength * 0.12))
