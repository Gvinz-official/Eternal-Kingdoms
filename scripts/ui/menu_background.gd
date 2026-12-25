@tool
extends Control
## Procedural dark-fantasy backdrop for menus: a starry sky with an aurora,
## a cratered moon, three layers of hazy mountains, a castle on a crag, the
## elven forest with a great tree on the left, orc war camps with fires on
## the right and mist over the ground. Static; redrawn only on resize.
## Moving fireflies are a separate node (Fireflies) so this stays cheap.

const SKY_TOP := Color(0.04, 0.03, 0.09)
const SKY_MID := Color(0.12, 0.08, 0.2)
const SKY_BOTTOM := Color(0.28, 0.14, 0.26)
const AURORA := Color(0.3, 0.9, 0.75)
const MOON := Color(0.96, 0.92, 0.78)
const MOUNTAIN_FAR := Color(0.16, 0.12, 0.24)
const MOUNTAIN_MID := Color(0.11, 0.09, 0.18)
const MOUNTAIN_NEAR := Color(0.07, 0.06, 0.12)
const CASTLE := Color(0.06, 0.05, 0.1)
const WINDOW := Color(1.0, 0.8, 0.4)
const FOREST := Color(0.03, 0.08, 0.07)
const FOREST_RIM := Color(0.12, 0.3, 0.26)
const ORC_FIRE := Color(1.0, 0.42, 0.15)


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
		var version := _cache_version
		DrawingCache.render(painter, Vector2i((size * supersample).ceil()), false, func(texture: Texture2D) -> void:
			if is_instance_valid(self) and version == _cache_version and texture != null:
				_cache_texture = texture
				queue_redraw())
	return false


func _draw() -> void:
	if _draw_cached():
		return
	var w := size.x
	var h := size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	_draw_sky(w, h, rng)
	_draw_moon(Vector2(w * 0.8, h * 0.2))
	_draw_mountains(w, h, h * 0.5, 160.0, MOUNTAIN_FAR, rng, 0.18)
	_draw_mountains(w, h, h * 0.6, 120.0, MOUNTAIN_MID, rng, 0.1)
	_draw_castle(Vector2(w * 0.24, h * 0.62))
	_draw_orc_camp(w, h, rng)
	_draw_mountains(w, h, h * 0.72, 70.0, MOUNTAIN_NEAR, rng, 0.0)
	_draw_great_tree(Vector2(w * 0.06, h * 0.9), h)
	_draw_forest(w, h, rng)
	_draw_mist(w, h)


func _draw_sky(w: float, h: float, rng: RandomNumberGenerator) -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.45), Vector2(0, h * 0.45)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_MID, SKY_MID]))
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.45), Vector2(w, h * 0.45), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([SKY_MID, SKY_MID, SKY_BOTTOM, SKY_BOTTOM]))
	# Aurora ribbon.
	var band := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 25:
		var x := w * i / 24.0
		var y := h * 0.16 + sin(i * 0.55) * h * 0.05 + i * h * 0.004
		band.append(Vector2(x, y))
		colors.append(Color(AURORA, 0.0))
	for i in range(24, -1, -1):
		var x := w * i / 24.0
		var y := h * 0.16 + sin(i * 0.55) * h * 0.05 + i * h * 0.004 + h * 0.07
		band.append(Vector2(x, y))
		colors.append(Color(AURORA.lerp(Color(0.6, 0.4, 0.95), i / 24.0), 0.16))
	if not Geometry2D.triangulate_polygon(band).is_empty():
		draw_polygon(band, colors)
	for i in 140:
		var star := Vector2(rng.randf() * w, rng.randf() * h * 0.6)
		var r := rng.randf_range(0.5, 1.6)
		draw_circle(star, r, Color(1, 1, 1, rng.randf_range(0.25, 0.9)))
		if r > 1.4:
			ArtKit.sparkle(self, star, r * 3.0, Color(1, 1, 1, 0.5), 1.0)


func _draw_moon(c: Vector2) -> void:
	ArtKit.glow(self, c, 150.0, MOON, 0.6)
	draw_circle(c, 50.0, MOON)
	for crater in [[Vector2(-14, -10), 9.0], [Vector2(12, 14), 7.0], [Vector2(18, -16), 5.0], [Vector2(-6, 20), 4.0]]:
		draw_circle(c + (crater[0] as Vector2), crater[1], MOON.darkened(0.1))
	draw_circle(c + Vector2(20, -10), 44.0, Color(SKY_TOP.lerp(SKY_MID, 0.4), 0.35))


func _draw_mountains(w: float, h: float, base_y: float, height: float, color: Color,
		rng: RandomNumberGenerator, snow: float) -> void:
	var outline := PackedVector2Array([Vector2(0, h)])
	var peaks: Array[Vector2] = []
	var x := -40.0
	while x <= w + 160.0:
		var peak := Vector2(x, base_y - rng.randf_range(height * 0.3, height))
		outline.append(peak)
		peaks.append(peak)
		x += rng.randf_range(70.0, 150.0)
	outline.append(Vector2(outline[outline.size() - 1].x, h))
	var colors := PackedColorArray()
	for p in outline:
		colors.append(color.lightened(0.08).lerp(color.darkened(0.2), clampf((p.y - base_y + height) / (h - base_y + height), 0.0, 1.0)))
	draw_polygon(outline, colors)
	if snow > 0.0:
		for peak in peaks:
			if peak.y < base_y - height * 0.7:
				draw_colored_polygon(PackedVector2Array([peak + Vector2(-12, 16), peak, peak + Vector2(12, 16),
					peak + Vector2(4, 11), peak + Vector2(-3, 14)]), Color(0.75, 0.75, 0.9, snow + 0.1))


func _draw_castle(base: Vector2) -> void:
	# Crag.
	draw_colored_polygon(PackedVector2Array([base + Vector2(-150, 40), base + Vector2(-100, -10),
		base + Vector2(-40, -6), base + Vector2(30, -14), base + Vector2(110, -4), base + Vector2(160, 40)]), CASTLE)
	draw_rect(Rect2(base + Vector2(-90, -76), Vector2(180, 70)), CASTLE)
	for i in 9:
		draw_rect(Rect2(base + Vector2(-90 + i * 20, -84), Vector2(12, 10)), CASTLE)
	for tower in [[-104.0, -120.0, 28.0], [-26.0, -168.0, 34.0], [70.0, -132.0, 30.0]]:
		var x: float = tower[0]
		var top_y: float = tower[1]
		var tw: float = tower[2]
		var top := base + Vector2(x, top_y)
		draw_rect(Rect2(top, Vector2(tw, base.y - top.y - 6)), CASTLE)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-6, 0), top + Vector2(tw * 0.5, -46),
			top + Vector2(tw + 6, 0)]), CASTLE)
		# Pennant.
		var pole := top + Vector2(tw * 0.5, -46)
		draw_line(pole, pole + Vector2(0, -16), CASTLE, 2.0)
		draw_colored_polygon(PackedVector2Array([pole + Vector2(0, -16), pole + Vector2(16, -12), pole + Vector2(0, -8)]),
			Color(0.3, 0.75, 0.6))
		for wy in [24.0, 56.0]:
			var window := Rect2(top + Vector2(tw * 0.5 - 4, wy), Vector2(8, 13))
			ArtKit.glow(self, window.get_center(), 14.0, WINDOW, 0.5)
			draw_rect(window, WINDOW)
	for wx in [-60.0, -10.0, 40.0]:
		var window := Rect2(base + Vector2(wx, -50), Vector2(9, 14))
		ArtKit.glow(self, window.get_center(), 12.0, WINDOW, 0.4)
		draw_rect(window, WINDOW)


func _draw_orc_camp(w: float, h: float, rng: RandomNumberGenerator) -> void:
	# Distant war camp: hide tents and fires with red smoke.
	for i in 6:
		var p := Vector2(w * rng.randf_range(0.6, 0.98), h * rng.randf_range(0.6, 0.68))
		ArtKit.glow(self, p, rng.randf_range(30.0, 55.0), ORC_FIRE, 0.7)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 6), p + Vector2(0, -16), p + Vector2(14, 6)]),
			Color(0.12, 0.06, 0.06))
		draw_circle(p + Vector2(18, 4), 3.0, Color(1.0, 0.75, 0.3))
		for k in 3:
			draw_circle(p + Vector2(18 + k * 4, -8 - k * 12), 5.0 + k * 3.0, Color(0.35, 0.12, 0.12, 0.18))


func _draw_great_tree(root: Vector2, h: float) -> void:
	var trunk := PackedVector2Array([root + Vector2(-70, 20), root + Vector2(-20, -40), root + Vector2(-10, -h * 0.55),
		root + Vector2(40, -h * 0.55), root + Vector2(50, -40), root + Vector2(110, 20)])
	draw_colored_polygon(trunk, FOREST)
	for c in [Vector2(-40, -0.62), Vector2(40, -0.7), Vector2(110, -0.6), Vector2(0, -0.8), Vector2(80, -0.82)]:
		var center := root + Vector2(c.x, c.y * h)
		draw_circle(center, h * 0.13, FOREST)
		draw_circle(center + Vector2(-h * 0.03, -h * 0.03), h * 0.08, FOREST.lightened(0.04))
		draw_arc(center, h * 0.13, PI * 1.0, PI * 1.75, 20, Color(FOREST_RIM, 0.8), 3.0, true)
		draw_arc(center + Vector2(-h * 0.03, -h * 0.03), h * 0.08, PI * 1.1, PI * 1.6, 12, Color(FOREST_RIM, 0.5), 2.0, true)
	# Elven lanterns hanging in the branches.
	for l in [Vector2(-30, -0.5), Vector2(60, -0.55), Vector2(120, -0.48), Vector2(20, -0.66)]:
		var p := root + Vector2(l.x, l.y * h)
		ArtKit.glow(self, p, 18.0, AURORA, 0.8)
		draw_circle(p, 3.5, Color(0.8, 1.0, 0.95))


func _draw_forest(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var x := -20.0
	var forest := PackedVector2Array([Vector2(x, h)])
	while x <= w + 40.0:
		var top := h * 0.86 - rng.randf_range(40.0, 100.0)
		forest.append(Vector2(x, h * 0.86))
		forest.append(Vector2(x + 18.0, top))
		x += 36.0
	forest.append(Vector2(forest[forest.size() - 1].x, h))
	draw_colored_polygon(forest, FOREST)
	for i in range(2, forest.size() - 1, 2):
		draw_line(forest[i - 1], forest[i], Color(FOREST_RIM, 0.5), 1.5, true)


func _draw_mist(w: float, h: float) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.78), Vector2(w, h * 0.78), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.6, 0.55, 0.8, 0.0), Color(0.6, 0.55, 0.8, 0.0), Color(0.15, 0.1, 0.2, 0.55),
			Color(0.15, 0.1, 0.2, 0.55)]))
