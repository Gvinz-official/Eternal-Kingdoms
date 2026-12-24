@tool
extends Control
## Procedural dark-fantasy backdrop for menus: night sky, moon, mountains,
## a distant castle and a forest edge. Redrawn only on resize.

const SKY_TOP := Color(0.05, 0.04, 0.1)
const SKY_BOTTOM := Color(0.2, 0.12, 0.24)
const MOON := Color(0.95, 0.9, 0.75)
const MOUNTAINS := Color(0.11, 0.09, 0.17)
const CASTLE := Color(0.07, 0.06, 0.11)
const WINDOW := Color(0.98, 0.78, 0.35)
const FOREST := Color(0.04, 0.08, 0.07)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))

	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for i in 90:
		var star := Vector2(rng.randf() * w, rng.randf() * h * 0.55)
		draw_circle(star, rng.randf_range(0.6, 1.8), Color(1, 1, 1, rng.randf_range(0.3, 0.9)))

	var moon := Vector2(w * 0.78, h * 0.2)
	for i in 3:
		draw_circle(moon, 60.0 + i * 26.0, Color(MOON, 0.05))
	draw_circle(moon, 48.0, MOON)
	draw_circle(moon + Vector2(16, -8), 40.0, Color(SKY_TOP.lerp(SKY_BOTTOM, 0.2), 0.35))

	var mountains := PackedVector2Array([Vector2(0, h)])
	var x := 0.0
	while x <= w + 120.0:
		mountains.append(Vector2(x, h * 0.62 - rng.randf_range(20.0, 140.0)))
		x += rng.randf_range(80.0, 160.0)
	# Close the outline straight down from the last peak so it never folds back.
	mountains.append(Vector2(mountains[mountains.size() - 1].x, h))
	draw_colored_polygon(mountains, MOUNTAINS)

	_draw_castle(Vector2(w * 0.24, h * 0.66))

	x = -20.0
	var forest := PackedVector2Array([Vector2(x, h)])
	while x <= w + 40.0:
		forest.append(Vector2(x, h * 0.86))
		forest.append(Vector2(x + 18.0, h * 0.86 - rng.randf_range(40.0, 90.0)))
		x += 36.0
	forest.append(Vector2(forest[forest.size() - 1].x, h))
	draw_colored_polygon(forest, FOREST)


func _draw_castle(base: Vector2) -> void:
	draw_rect(Rect2(base + Vector2(-90, -70), Vector2(180, 70)), CASTLE)
	for tower_x in [-100.0, -20.0, 70.0]:
		var top := base + Vector2(tower_x, -150 if tower_x == -20.0 else -115)
		draw_rect(Rect2(top, Vector2(30, base.y - top.y)), CASTLE)
		draw_colored_polygon(PackedVector2Array([
			top + Vector2(-6, 0), top + Vector2(15, -40), top + Vector2(36, 0),
		]), CASTLE)
		draw_rect(Rect2(top + Vector2(11, 26), Vector2(8, 12)), WINDOW)
