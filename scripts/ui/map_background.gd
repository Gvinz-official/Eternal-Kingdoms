@tool
class_name MapBackground
extends Control
## Painted campaign map (procedural placeholder art): a dark sea with wave
## marks, a coastline with a light shore, the elven forest in the west, the
## orc hills with totems in the east, snowy mountains in the north, a river,
## roads between territories (bright when open, dashed when still locked),
## a compass rose and a vignette. Redrawn only when links or size change.

const K := preload("res://scripts/utilities/art/art_kit.gd")

const SEA := Color(0.05, 0.1, 0.13)
const SEA_LIGHT := Color(0.1, 0.2, 0.24)
const SHORE := Color(0.62, 0.55, 0.38)
const LAND := Color(0.27, 0.3, 0.19)
const FOREST := Color(0.15, 0.38, 0.2)
const HILLS := Color(0.45, 0.24, 0.16)
const FIELDS: Array[Color] = [Color(0.66, 0.56, 0.26), Color(0.5, 0.52, 0.22), Color(0.58, 0.45, 0.22),
	Color(0.42, 0.47, 0.2)]
const ROOF := Color(0.62, 0.24, 0.16)
const MOUNTAIN := Color(0.38, 0.36, 0.42)
const SNOW := Color(0.9, 0.91, 0.95)
const RIVER := Color(0.25, 0.5, 0.62)
const ROAD_OPEN := Color(0.98, 0.84, 0.48)
const ROAD_LOCKED := Color(0.6, 0.55, 0.5, 0.7)
const REFERENCE := Vector2(1280, 720)

## Roads: [[from_reference_pos, to_reference_pos, open], ...]
var links: Array = []:
	set(value):
		links = value
		_invalidate_cache()


## Off for the painter that renders the cache itself.
var cache_enabled := true
var _cache_texture: Texture2D
var _cache_version := 0
var _cache_requested := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_invalidate_cache()


func _invalidate_cache() -> void:
	_cache_texture = null
	_cache_requested = false
	_cache_version += 1
	queue_redraw()


## Draws the cached picture; returns false when the art must be drawn
## directly (no cache yet, or caching unavailable).
func _draw_cached() -> bool:
	if not cache_enabled or not DrawingCache.is_enabled() or size.x < 1.0 or size.y < 1.0:
		return false
	if _cache_texture != null:
		draw_texture_rect(_cache_texture, Rect2(Vector2.ZERO, size), false)
		return true
	if not _cache_requested:
		_cache_requested = true
		var supersample := minf(DrawingCache.screen_scale(), DrawingCache.MAX_TEXTURE_SIDE / maxf(size.x, size.y))
		var painter: Control = get_script().new()
		painter.cache_enabled = false
		painter.size = size
		painter.scale = Vector2.ONE * supersample
		painter.links = links
		var version := _cache_version
		DrawingCache.render(painter, Vector2i((size * supersample).ceil()), false, func(texture: Texture2D) -> void:
			if is_instance_valid(self) and version == _cache_version and texture != null:
				_cache_texture = texture
				queue_redraw())
	return false


## Converts a position in the 1280×720 reference space to this control.
func to_map(reference_pos: Vector2) -> Vector2:
	return reference_pos * size / REFERENCE


func _draw() -> void:
	if _draw_cached():
		return
	var k := size / REFERENCE
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_draw_sea(k, rng)
	var land := _land_shape(k, rng)
	# Shore ring, then land.
	var shore := Geometry2D.offset_polygon(land, 10.0 * k.x)
	if not shore.is_empty():
		K.fill(self, shore[0], Color(SHORE, 0.8))
	K.gradient(self, land, LAND.lightened(0.08), LAND.darkened(0.15))
	K.outline(self, land, k.x, 0.8, 2.4)
	_draw_farmland(k, rng)
	_draw_hills(k, rng)
	_draw_mountains(k, rng)
	_draw_hold(k)
	_draw_river(k)
	_draw_forest(k, rng)
	_draw_warrens(k)
	_draw_bog(k, rng)
	_draw_glacier(k, rng)
	_draw_citadel(k)
	_draw_roads(k)
	_draw_compass(Vector2(70, 650) * k, 38.0 * k.x)
	_draw_vignette()


func _draw_sea(k: Vector2, rng: RandomNumberGenerator) -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([SEA_LIGHT, SEA, SEA_LIGHT, SEA]))
	for i in 40:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		draw_arc(p, 6.0 * k.x, PI * 1.15, PI * 1.85, 6, Color(0.5, 0.7, 0.75, 0.25), 1.4, true)
		draw_arc(p + Vector2(11, 0) * k, 6.0 * k.x, PI * 1.15, PI * 1.85, 6, Color(0.5, 0.7, 0.75, 0.25), 1.4, true)


func _land_shape(k: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var land := PackedVector2Array()
	for i in 48:
		var angle := i * TAU / 48.0
		var wobble := 1.0 + 0.06 * sin(angle * 5.0) + 0.04 * sin(angle * 11.0) + rng.randf_range(-0.02, 0.02)
		land.append((Vector2(600, 390) + Vector2(cos(angle) * 590, sin(angle) * 305) * wobble) * k)
	return land


func _draw_forest(k: Vector2, rng: RandomNumberGenerator) -> void:
	# Darker woodland floor, then trees back to front: firs and round oaks.
	var floor := PackedVector2Array()
	for i in 36:
		var angle := i * TAU / 36.0
		var r := 255.0 * (1.0 + 0.07 * sin(angle * 6.0))
		floor.append((Vector2(290, 440) + Vector2(cos(angle) * r, sin(angle) * r * 0.85)) * k)
	K.fill(self, floor, Color(FOREST.darkened(0.45), 0.7))
	var trees: Array[Vector2] = []
	for i in 260:
		var p := Vector2(rng.randf_range(40, 600), rng.randf_range(220, 670))
		var q := p - Vector2(290, 440)
		if Vector2(q.x, q.y / 0.85).length() < 245 and absf(p.x - 585) > 20:
			trees.append(p)
	trees.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for p in trees:
		var c := p * k
		var r := rng.randf_range(7.0, 11.0) * k.x
		var green := FOREST.lightened(rng.randf_range(-0.08, 0.12))
		if rng.randf() < 0.6:
			var fir := PackedVector2Array([c + Vector2(-r, r * 0.6), c + Vector2(0, -r * 1.6), c + Vector2(r, r * 0.6)])
			K.body(self, fir, green, 1.0, k.x * 0.5, c.x + r * 0.15)
		else:
			draw_line(c, c + Vector2(0, r * 0.9), Color(0.25, 0.16, 0.1), 2.0 * k.x)
			K.ball(self, c, r, green, 1.0, k.x * 0.5, false)


func _draw_hills(k: Vector2, rng: RandomNumberGenerator) -> void:
	var hills: Array[Vector2] = []
	for i in 26:
		hills.append(Vector2(rng.randf_range(640, 1120), rng.randf_range(190, 450)))
	hills.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for p in hills:
		var c := p * k
		var r := rng.randf_range(20, 34) * k.x
		var hill := PackedVector2Array()
		for i in 13:
			var angle := PI + i * PI / 12.0
			hill.append(c + Vector2(cos(angle) * r, sin(angle) * r * 0.7))
		K.body(self, hill, HILLS.darkened(rng.randf_range(0.0, 0.2)), 1.0, k.x * 0.7, c.x + r * 0.2)
		for t in 3:
			var tuft := c + Vector2(rng.randf_range(-r * 0.6, r * 0.6), -rng.randf_range(2, r * 0.5))
			draw_line(tuft, tuft + Vector2(-2, -4) * k, Color(0.6, 0.4, 0.25), 1.2)
	# War totems among the hills.
	for t in [Vector2(820, 300), Vector2(1010, 420), Vector2(900, 440)]:
		var foot := (t as Vector2) * k
		K.stroke(self, foot, foot + Vector2(0, -26) * k, 3.0 * k.x, Color(0.4, 0.27, 0.15), 1.0, k.x)
		K.ball(self, foot + Vector2(0, -28) * k, 5.0 * k.x, Color(0.95, 0.9, 0.8), 1.0, k.x * 0.6, false)
		draw_circle(foot + Vector2(-1.8, -28.5) * k, 1.1 * k.x, Color(0.7, 0.1, 0.05))
		draw_circle(foot + Vector2(1.8, -28.5) * k, 1.1 * k.x, Color(0.7, 0.1, 0.05))


## The Kingdom of Light in the south-east: patchwork fields, hedges,
## villages, a windmill and the royal castle.
func _draw_farmland(k: Vector2, rng: RandomNumberGenerator) -> void:
	# Patchwork of fields: tilted quads in rows.
	for row in 5:
		var y := 488.0 + row * 38.0
		var x := 650.0 + (row % 2) * 30.0 + row * 8.0
		while true:
			var w := rng.randf_range(54, 84)
			if x + w > 1150.0 - row * 30.0:
				break
			var skew := rng.randf_range(-8, 8)
			var quad := PackedVector2Array([Vector2(x + skew, y), Vector2(x + w + skew, y + 2),
				Vector2(x + w - skew, y + 34), Vector2(x - skew, y + 32)])
			for i in quad.size():
				quad[i] *= k
			var color: Color = FIELDS[rng.randi() % FIELDS.size()].darkened(rng.randf_range(0.0, 0.12))
			K.fill(self, quad, color)
			# Furrows.
			for f in 3:
				var t := (f + 1) / 4.0
				draw_line(quad[0].lerp(quad[3], t), quad[1].lerp(quad[2], t), color.darkened(0.18), 1.0 * k.x, true)
			draw_polyline(PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]]),
				Color(0.2, 0.26, 0.12, 0.9), 1.6 * k.x, true)
			x += w + 4.0
	# Villages: little houses with red roofs.
	for village in [Vector2(760, 610), Vector2(905, 515), Vector2(1100, 500), Vector2(980, 650)]:
		for h in 3:
			var c: Vector2 = (village + Vector2(h * 12 - 12, (h % 2) * 6)) * k
			var s := 5.0 * k.x
			draw_rect(Rect2(c + Vector2(-s, -s * 0.4), Vector2(s * 2, s * 1.4)), Color(0.88, 0.82, 0.68))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.3, -s * 0.4), c + Vector2(0, -s * 1.5),
				c + Vector2(s * 1.3, -s * 0.4)]), ROOF)
	# Windmill.
	var mill := Vector2(880, 640) * k
	K.body(self, PackedVector2Array([mill + Vector2(-7, 0) * k, mill + Vector2(7, 0) * k, mill + Vector2(4, -24) * k,
		mill + Vector2(-4, -24) * k]), Color(0.86, 0.8, 0.68), 1.0, k.x * 0.6, mill.x + 3 * k.x)
	var hub := mill + Vector2(0, -24) * k
	for i in 4:
		var dir := Vector2.from_angle(i * PI * 0.5 + 0.4)
		draw_line(hub, hub + dir * 16.0 * k.x, Color(0.35, 0.24, 0.14), 2.0 * k.x, true)
		draw_colored_polygon(PackedVector2Array([hub + dir * 5.0 * k.x, hub + dir * 16.0 * k.x,
			hub + dir * 16.0 * k.x + dir.orthogonal() * 5.0 * k.x, hub + dir * 5.0 * k.x + dir.orthogonal() * 5.0 * k.x]),
			Color(0.93, 0.9, 0.82))
	# Royal castle behind the home shield.
	var castle := Vector2(1080, 640) * k
	var stone := Color(0.78, 0.76, 0.7)
	draw_rect(Rect2(castle + Vector2(-34, -16) * k, Vector2(68, 18) * k), stone.darkened(0.1))
	for tower_x in [-34.0, -8.0, 22.0]:
		var top := castle + Vector2(tower_x, -34) * k
		draw_rect(Rect2(top, Vector2(12, 36) * k), stone)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-2, 0) * k, top + Vector2(6, -14) * k,
			top + Vector2(14, 0) * k]), Color(0.22, 0.36, 0.72))
	draw_line(castle + Vector2(-2, -48) * k, castle + Vector2(-2, -62) * k, Color(0.3, 0.22, 0.14), 1.4 * k.x)
	draw_colored_polygon(PackedVector2Array([castle + Vector2(-2, -62) * k, castle + Vector2(9, -58) * k,
		castle + Vector2(-2, -54) * k]), Color(0.98, 0.8, 0.32))


func _draw_mountains(k: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 10:
		var base := Vector2(230 + i * 82, 160 + (i % 2) * 20)
		var height := rng.randf_range(62, 95)
		var peak := base + Vector2(rng.randf_range(-8, 8), -height)
		var mountain := K.pts(Vector2.ZERO, 1.0, [(base + Vector2(-56, 0)) * k, peak * k, (base + Vector2(56, 0)) * k])
		K.body(self, mountain, MOUNTAIN, 1.0, k.x * 0.8, peak.x * k.x)
		var cap := PackedVector2Array([(peak + Vector2(-15, 22)) * k, peak * k, (peak + Vector2(15, 22)) * k,
			(peak + Vector2(6, 16)) * k, (peak + Vector2(-3, 20)) * k])
		K.fill(self, cap, SNOW)


## The dwarves' Ironhold carved into the mountains: a gate with glowing
## windows and a forge chimney.
func _draw_hold(k: Vector2) -> void:
	var c := Vector2(330, 196) * k
	var rock := Color(0.32, 0.3, 0.34)
	K.body(self, PackedVector2Array([c + Vector2(-34, 12) * k, c + Vector2(-26, -26) * k, c + Vector2(-8, -40) * k,
		c + Vector2(14, -32) * k, c + Vector2(30, 12) * k]), rock, 1.0, k.x * 0.7, c.x + 10 * k.x)
	draw_rect(Rect2(c + Vector2(-8, -12) * k, Vector2(16, 24) * k), Color(0.08, 0.06, 0.05))
	draw_rect(Rect2(c + Vector2(-12, -18) * k, Vector2(24, 6) * k), Color(0.5, 0.48, 0.46))
	for w in [Vector2(-22, -8), Vector2(18, -10), Vector2(-14, -26), Vector2(6, -26)]:
		draw_rect(Rect2(c + (w as Vector2) * k, Vector2(4, 5) * k), Color(1.0, 0.75, 0.35))
	draw_rect(Rect2(c + Vector2(20, -48) * k, Vector2(6, 16) * k), rock.darkened(0.2))
	for i in 3:
		draw_circle(c + Vector2(24 + i * 4, -54 - i * 8) * k, (4.0 + i * 2.0) * k.x, Color(0.6, 0.58, 0.56, 0.5 - i * 0.12))


## The goblins' Rust Warrens: mounds with burrow mouths and junk heaps.
func _draw_warrens(k: Vector2) -> void:
	for m in [[Vector2(600, 470), 30.0], [Vector2(668, 486), 22.0], [Vector2(640, 430), 18.0]]:
		var c: Vector2 = (m[0] as Vector2) * k
		var r: float = m[1] * k.x
		K.body(self, PackedVector2Array([c + Vector2(-r, r * 0.4), c + Vector2(-r * 0.6, -r * 0.5), c + Vector2(0, -r * 0.7),
			c + Vector2(r * 0.6, -r * 0.5), c + Vector2(r, r * 0.4)]), Color(0.46, 0.44, 0.24), 1.0, k.x * 0.6, c.x + r * 0.3)
		draw_circle(c + Vector2(0, r * 0.1), r * 0.3, Color(0.08, 0.05, 0.03))
	for j in [Vector2(626, 500), Vector2(690, 460)]:
		var c: Vector2 = (j as Vector2) * k
		draw_rect(Rect2(c, Vector2(10, 4) * k), Color(0.55, 0.38, 0.2))
		draw_circle(c + Vector2(4, -3) * k, 3.0 * k.x, Color(0.5, 0.5, 0.55))


## The undead's Dead Bog in the south of the forest: black water, dead
## trees, gravestones and ghost-lights.
func _draw_bog(k: Vector2, rng: RandomNumberGenerator) -> void:
	var c := Vector2(300, 640) * k
	var pool := K.ellipse(c, Vector2(110, 40) * k, 28)
	K.fill(self, pool, Color(0.16, 0.2, 0.2, 0.92))
	K.outline(self, pool, k.x, 0.6, 1.6)
	for i in 6:
		var p := c + Vector2(rng.randf_range(-95, 95), rng.randf_range(-30, 28)) * k
		if i % 2 == 0:
			var trunk := p + Vector2(0, -22) * k
			draw_line(p, trunk, Color(0.2, 0.17, 0.16), 3.0 * k.x)
			draw_line(trunk + Vector2(0, 6) * k, trunk + Vector2(-8, -2) * k, Color(0.2, 0.17, 0.16), 2.0 * k.x)
			draw_line(trunk + Vector2(0, 10) * k, trunk + Vector2(7, 2) * k, Color(0.2, 0.17, 0.16), 2.0 * k.x)
		else:
			draw_rect(Rect2(p - Vector2(4, 10) * k, Vector2(8, 10) * k), Color(0.55, 0.54, 0.6))
		K.glow(self, p + Vector2(10, -16) * k, 6.0 * k.x, Color(0.6, 0.4, 1.0), 0.8)


## The Frost Fangs in the far north-east: a field of ice peaks.
func _draw_glacier(k: Vector2, rng: RandomNumberGenerator) -> void:
	var c := Vector2(1120, 150) * k
	K.fill(self, K.ellipse(c + Vector2(0, 18) * k, Vector2(110, 40) * k, 24), Color(0.82, 0.9, 0.96, 0.7))
	for i in 6:
		var p := c + Vector2(rng.randf_range(-90, 90), rng.randf_range(-10, 30)) * k
		var h := rng.randf_range(26.0, 44.0) * k.y
		var w := rng.randf_range(16.0, 26.0) * k.x
		K.body(self, PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, -h), p + Vector2(w, 0)]),
			Color(0.66, 0.82, 0.94), 1.0, k.x * 0.6, p.x + w * 0.3)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(w * 0.35, -h * 0.6),
			p + Vector2(-w * 0.35, -h * 0.6)]), Color(1, 1, 1, 0.95))


## The orcs' Black Citadel in the east: walls, towers and fire.
func _draw_citadel(k: Vector2) -> void:
	var c := Vector2(1175, 440) * k
	var stone := Color(0.22, 0.2, 0.22)
	K.body(self, PackedVector2Array([c + Vector2(-60, 16) * k, c + Vector2(-60, -14) * k, c + Vector2(60, -14) * k,
		c + Vector2(60, 16) * k]), stone, 1.0, k.x * 0.7, c.x + 30 * k.x)
	for x in [-52.0, -10.0, 32.0]:
		K.body(self, PackedVector2Array([c + Vector2(x, -14) * k, c + Vector2(x, -44) * k, c + Vector2(x + 20, -44) * k,
			c + Vector2(x + 20, -14) * k]), stone.lightened(0.06), 1.0, k.x * 0.6, c.x + (x + 14) * k.x)
		draw_colored_polygon(PackedVector2Array([c + Vector2(x - 4, -44) * k, c + Vector2(x + 10, -60) * k,
			c + Vector2(x + 24, -44) * k]), stone.darkened(0.3))
		draw_rect(Rect2(c + Vector2(x + 7, -36) * k, Vector2(6, 8) * k), Color(1.0, 0.45, 0.15))
	draw_circle(c + Vector2(0, -4) * k, 22.0 * k.x, Color(1.0, 0.35, 0.1, 0.18))


func _draw_river(k: Vector2) -> void:
	var river := PackedVector2Array()
	for i in 14:
		river.append(Vector2(585 + sin(i * 0.85) * 34, 170 + i * 40) * k)
	draw_polyline(river, Color(0.05, 0.12, 0.16), 11.0 * k.x, true)
	draw_polyline(river, RIVER, 7.0 * k.x, true)
	draw_polyline(river, Color(0.6, 0.85, 0.95, 0.6), 2.0 * k.x, true)


func _draw_roads(k: Vector2) -> void:
	for link: Array in links:
		var a: Vector2 = link[0] * k
		var b: Vector2 = link[1] * k
		# A gentle curve instead of a ruler-straight line.
		var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 26.0 * k.x
		var road := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			road.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
		if link[2]:
			draw_polyline(road, Color(0.1, 0.06, 0.03, 0.8), 9.0 * k.x, true)
			draw_polyline(road, ROAD_OPEN, 5.0 * k.x, true)
			for i in range(2, 16, 3):
				draw_circle(road[i], 1.6 * k.x, Color(0.6, 0.45, 0.2))
		else:
			for i in range(0, 16, 2):
				draw_line(road[i], road[i + 1], ROAD_LOCKED, 4.0 * k.x, true)


func _draw_compass(c: Vector2, r: float) -> void:
	draw_circle(c, r * 1.05, Color(0.08, 0.06, 0.05, 0.6))
	draw_arc(c, r, 0.0, TAU, 32, Color(0.95, 0.8, 0.45, 0.8), 1.6, true)
	for i in 4:
		var dir := Vector2.from_angle(i * PI * 0.5 - PI * 0.5)
		var side := dir.orthogonal()
		var big := PackedVector2Array([c + dir * r * 0.95, c + side * r * 0.16, c - side * r * 0.16])
		draw_colored_polygon(big, Color(0.95, 0.8, 0.45) if i == 0 else Color(0.8, 0.75, 0.65))
		var small_dir := dir.rotated(PI * 0.25)
		draw_colored_polygon(PackedVector2Array([c + small_dir * r * 0.55, c + small_dir.orthogonal() * r * 0.1,
			c - small_dir.orthogonal() * r * 0.1]), Color(0.6, 0.55, 0.45))
	draw_circle(c, r * 0.12, Color(0.95, 0.8, 0.45))


func _draw_vignette() -> void:
	var e := minf(size.x, size.y) * 0.18
	var dark := Color(0, 0, 0, 0.55)
	var clear := Color(0, 0, 0, 0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, e), Vector2(0, e)]),
		PackedColorArray([dark, dark, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y - e), Vector2(size.x, size.y - e), size, Vector2(0, size.y)]),
		PackedColorArray([clear, clear, dark, dark]))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(e, 0), Vector2(e, size.y), Vector2(0, size.y)]),
		PackedColorArray([dark, clear, clear, dark]))
	draw_polygon(PackedVector2Array([Vector2(size.x - e, 0), Vector2(size.x, 0), size, Vector2(size.x - e, size.y)]),
		PackedColorArray([clear, dark, dark, clear]))
