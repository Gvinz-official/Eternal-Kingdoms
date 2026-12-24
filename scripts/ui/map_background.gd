@tool
class_name MapBackground
extends Control
## Painted campaign map (procedural placeholder art): the elven forest in the
## west, the orc hills in the east, a river and mountains, and the roads
## between territories (bright when open, dashed when still locked).

const SEA := Color(0.05, 0.07, 0.1)
const LAND := Color(0.2, 0.24, 0.16)
const FOREST := Color(0.1, 0.3, 0.17)
const FOREST_LIGHT := Color(0.16, 0.42, 0.24)
const HILLS := Color(0.36, 0.2, 0.14)
const MOUNTAIN := Color(0.3, 0.29, 0.33)
const SNOW := Color(0.85, 0.86, 0.9)
const RIVER := Color(0.2, 0.42, 0.55)
const ROAD_OPEN := Color(0.98, 0.84, 0.48)
const ROAD_LOCKED := Color(0.55, 0.5, 0.45, 0.6)
const REFERENCE := Vector2(1280, 720)

## Roads: [[from_reference_pos, to_reference_pos, open], ...]
var links: Array = []:
	set(value):
		links = value
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


## Converts a position in the 1280×720 reference space to this control.
func to_map(reference_pos: Vector2) -> Vector2:
	return reference_pos * size / REFERENCE


func _draw() -> void:
	var k := size / REFERENCE
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	var land := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 28:
		var angle := i * TAU / 28.0
		var radius := Vector2(600, 300) * rng.randf_range(0.92, 1.05)
		land.append((Vector2(640, 380) + Vector2(cos(angle) * radius.x, sin(angle) * radius.y)) * k)
	draw_colored_polygon(land, LAND)
	# Elven forest (west).
	for i in 70:
		var p := Vector2(rng.randf_range(40, 560), rng.randf_range(200, 660))
		if p.distance_to(Vector2(290, 440)) > 270:
			continue
		var s := rng.randf_range(12, 22)
		draw_colored_polygon(PackedVector2Array([
			(p + Vector2(-s * 0.6, 0)) * k, (p + Vector2(0, -s * 1.6)) * k, (p + Vector2(s * 0.6, 0)) * k,
		]), FOREST if i % 3 else FOREST_LIGHT)
	# Orc hills (east).
	for i in 22:
		var p := Vector2(rng.randf_range(620, 1100), rng.randf_range(170, 520))
		draw_circle(p * k, rng.randf_range(18, 34) * k.x, HILLS.darkened(rng.randf_range(0.0, 0.3)))
	# Mountains (north).
	for i in 9:
		var base := Vector2(250 + i * 85, 150 + (i % 2) * 18)
		var peak := base + Vector2(0, -rng.randf_range(60, 90))
		draw_colored_polygon(PackedVector2Array([
			(base + Vector2(-55, 0)) * k, peak * k, (base + Vector2(55, 0)) * k]), MOUNTAIN)
		draw_colored_polygon(PackedVector2Array([
			(peak + Vector2(-14, 18)) * k, peak * k, (peak + Vector2(14, 18)) * k]), SNOW)
	# River from the mountains to the southern sea.
	var river := PackedVector2Array()
	for i in 12:
		river.append(Vector2(580 + sin(i * 0.9) * 40, 170 + i * 46) * k)
	draw_polyline(river, RIVER, 7.0 * k.x, true)
	# Roads.
	for link: Array in links:
		var a: Vector2 = link[0] * k
		var b: Vector2 = link[1] * k
		if link[2]:
			draw_line(a, b, Color(0, 0, 0, 0.5), 9.0, true)
			draw_line(a, b, ROAD_OPEN, 5.0, true)
		else:
			draw_dashed_line(a, b, ROAD_LOCKED, 4.0, 14.0, true, true)
