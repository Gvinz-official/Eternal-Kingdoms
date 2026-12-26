@tool
class_name BattlefieldBackground
extends Node2D
## Draws the battlefield terrain around and under the grid from a
## [BattlefieldTheme]: a layered forest behind the field, textured grass
## lanes, the elven grove (ancient tree, rune lanterns, living palisade) on
## the left and the orc warpath (dirt road, banners, torches, bones) on the
## right. Everything is deterministic. In the running game the picture is
## rendered once into a texture ([DrawingCache]) and shown as one sprite.
## Shares its origin with the GridManager (top-left of cell (0, 0)).

const K := preload("res://scripts/utilities/art/art_kit.gd")

const BASE_WIDTH := 150.0
const PATH_WIDTH := 190.0
const BACKDROP_EXTENT := 3000.0
const SIDE_EXTENT := 600.0
## Area kept in the cached texture, around the field (wider than any phone).
const CACHE_SIDE := 430.0
const CACHE_TOP := 300.0
const CACHE_BOTTOM := 90.0
## Bases the player's faction can have on the left of the field.
const BASE_STYLES: Array[StringName] = [&"grove", &"castle", &"fortress", &"warren", &"crypt"]

@export var battlefield_theme: BattlefieldTheme:
	set(value):
		battlefield_theme = value
		_invalidate_cache()
@export var columns: int = GridManager.COLUMNS
@export var rows: int = GridManager.ROWS
@export var cell_size: Vector2 = Vector2(104, 112):
	set(value):
		cell_size = value
		_invalidate_cache()

## Rocky cells of the level (boulders are drawn there).
var blocked_cells: Array[Vector2i] = []:
	set(value):
		blocked_cells = value
		_invalidate_cache()

## Wheat fields of the level (fertile cells).
var fertile_cells: Array[Vector2i] = []:
	set(value):
		fertile_cells = value
		_invalidate_cache()

## The player's base: the elves' grove or the humans' castle wall.
var base_style: StringName = &"grove":
	set(value):
		base_style = value
		_invalidate_cache()

## Off for the painter that renders the cache itself.
var cache_enabled := true
var _cache_texture: Texture2D
var _cache_rect: Rect2
var _cache_scale := 0.0
var _cache_version := 0


func get_cache_texture() -> Texture2D:
	return _cache_texture


func _draw() -> void:
	if battlefield_theme == null:
		return
	var t := battlefield_theme
	var field := Vector2(columns * cell_size.x, rows * cell_size.y)
	if cache_enabled and DrawingCache.is_enabled():
		if _cache_texture == null or DrawingCache.screen_scale() > _cache_scale + 0.2:
			_request_cache(field)
		if _cache_texture != null:
			draw_rect(Rect2(Vector2.ONE * -BACKDROP_EXTENT, Vector2.ONE * BACKDROP_EXTENT * 2.0), t.backdrop)
			draw_texture_rect(_cache_texture, _cache_rect, false)
			return

	# Backdrop covering any screen aspect ratio.
	draw_rect(Rect2(Vector2.ONE * -BACKDROP_EXTENT, Vector2.ONE * BACKDROP_EXTENT * 2.0), t.backdrop)
	_draw_forest(field, t)
	_draw_enemy_path(field, t)
	_draw_lanes(field, t)
	for cell in fertile_cells:
		if t.terrain_style == "mountains":
			_draw_ore_vein(cell, t)
		elif t.terrain_style == "swamp":
			_draw_grave_plot(cell, t)
		else:
			_draw_wheat_field(cell, t)
	_draw_decorations(field, t)
	for cell in blocked_cells:
		_draw_boulder(cell, t)
	_draw_base(field, t)
	_draw_bottom_edge(field, t)


func _invalidate_cache() -> void:
	_cache_texture = null
	_cache_scale = 0.0
	_cache_version += 1
	queue_redraw()


func _request_cache(field: Vector2) -> void:
	var supersample := DrawingCache.screen_scale()
	if _cache_scale >= supersample:
		return  # already rendering at this sharpness
	_cache_scale = supersample
	var rect := Rect2(Vector2(-BASE_WIDTH - CACHE_SIDE, -CACHE_TOP),
		Vector2(field.x + BASE_WIDTH + PATH_WIDTH + CACHE_SIDE * 2.0, field.y + CACHE_TOP + CACHE_BOTTOM))
	supersample = minf(supersample, DrawingCache.MAX_TEXTURE_SIDE / rect.size.x)
	var painter := BattlefieldBackground.new()
	painter.cache_enabled = false
	painter.columns = columns
	painter.rows = rows
	painter.cell_size = cell_size
	painter.battlefield_theme = battlefield_theme
	painter.blocked_cells = blocked_cells
	painter.fertile_cells = fertile_cells
	painter.base_style = base_style
	painter.scale = Vector2.ONE * supersample
	painter.position = -rect.position * supersample
	var version := _cache_version
	DrawingCache.render(painter, Vector2i((rect.size * supersample).ceil()), false, func(texture: Texture2D) -> void:
		if not is_instance_valid(self) or version != _cache_version or texture == null:
			return
		_cache_texture = texture
		_cache_rect = rect
		queue_redraw())


# --- Forest behind the field --------------------------------------------------

func _draw_forest(field: Vector2, t: BattlefieldTheme) -> void:
	var left := -BASE_WIDTH - SIDE_EXTENT
	var right := field.x + PATH_WIDTH + SIDE_EXTENT
	# Sky glow above the trees: green-blue on the grove side, red on the orc side.
	var sky := PackedVector2Array([Vector2(left, -260), Vector2(right, -260), Vector2(right, 0), Vector2(left, 0)])
	draw_polygon(sky, PackedColorArray([t.backdrop, t.backdrop.lerp(t.enemy_glow, 0.35),
		t.backdrop.lerp(t.enemy_glow, 0.2), t.backdrop.lerp(t.base_glow, 0.12)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed * 7919
	if t.terrain_style == "hills":
		_draw_hills_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "wasteland":
		_draw_wasteland_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "plains":
		_draw_plains_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "mountains":
		_draw_mountains_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "caves":
		_draw_caves_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "swamp":
		_draw_swamp_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "frost":
		_draw_frost_backdrop(left, right, t, rng)
		return
	if t.terrain_style == "citadel":
		_draw_citadel_backdrop(left, right, t, rng)
		return
	for layer in 3:
		var color := t.treeline.lightened(0.04 * layer)
		var base_y := -6.0 + layer * 4.0
		var x := left
		while x < right:
			var height := rng.randf_range(60.0, 130.0) - layer * 18.0
			var width := rng.randf_range(46.0, 80.0)
			_conifer(Vector2(x, base_y), width, height, color, color.lightened(0.07))
			x += width * rng.randf_range(0.45, 0.7)
	draw_rect(Rect2(left, -8.0, right - left, 12.0), t.treeline.darkened(0.35))


## Rolling red hills with dead trees, war totems and camp smoke.
func _draw_hills_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	for layer in 3:
		var color := t.treeline.lightened(0.05 * layer)
		var base_y := -4.0 + layer * 3.0
		var ridge := PackedVector2Array([Vector2(left, base_y + 4.0)])
		var x := left
		var phase := rng.randf() * TAU
		while x <= right + 40.0:
			ridge.append(Vector2(x, base_y - _hill_height(x, layer, phase)))
			x += 40.0
		ridge.append(Vector2(right + 40.0, base_y + 4.0))
		draw_colored_polygon(ridge, color)
		# Light rim along the ridge.
		var rim := ridge.slice(1, ridge.size() - 1)
		draw_polyline(rim, color.lightened(0.12), 2.0, true)
		# Silhouettes on the nearest hills.
		if layer == 2:
			x = left + rng.randf_range(20.0, 80.0)
			while x < right:
				var ground := base_y - _hill_height(x, layer, phase) + 4.0
				var roll := rng.randf()
				if roll < 0.45:
					_dead_tree(Vector2(x, ground), rng.randf_range(34.0, 58.0), color.darkened(0.3), rng)
				elif roll < 0.7:
					_totem(Vector2(x, ground), rng.randf_range(26.0, 40.0), color.darkened(0.35), t.enemy_glow)
				x += rng.randf_range(70.0, 150.0)
	# Smoke columns from distant war camps on the orc side.
	for i in 4:
		var foot := Vector2(lerpf(left + (right - left) * 0.55, right, i / 3.5) + rng.randf_range(-30, 30),
			-40.0 - rng.randf_range(0, 20))
		for k in 5:
			var p := foot + Vector2(sin(k * 1.3 + i) * 8.0 + k * 6.0, -k * 26.0)
			draw_circle(p, 10.0 + k * 4.0, Color(t.treeline.lightened(0.25), 0.18 - k * 0.03))
		draw_circle(foot + Vector2(0, 6), 6.0, Color(t.enemy_glow, 0.55))
	draw_rect(Rect2(left, -8.0, right - left, 12.0), t.treeline.darkened(0.35))


## Snow-capped peaks behind a pine forest; a dwarven watchtower on the
## defenders' side, orc war banners in the pass on the other.
func _draw_mountains_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	for layer in 2:
		var color := t.treeline.lightened(0.16 - 0.08 * layer)
		var x := left - 60.0
		while x < right + 60.0:
			var half := rng.randf_range(90.0, 150.0) - layer * 25.0
			var height := rng.randf_range(150.0, 230.0) - layer * 60.0
			var peak := Vector2(x + rng.randf_range(-20, 20), -height)
			var foot_l := Vector2(x - half, 2.0)
			var foot_r := Vector2(x + half, 2.0)
			draw_colored_polygon(PackedVector2Array([foot_l, peak, foot_r]), color)
			# Shadowed east face and a ragged snow cap.
			draw_colored_polygon(PackedVector2Array([peak, foot_r, Vector2(peak.x + half * 0.15, 2.0)]), color.darkened(0.18))
			var cap := 0.3
			var cl := peak.lerp(foot_l, cap)
			var cr := peak.lerp(foot_r, cap)
			draw_colored_polygon(PackedVector2Array([peak, cr, cr.lerp(cl, 0.3) + Vector2(0, 10),
				cr.lerp(cl, 0.55) + Vector2(0, -2), cr.lerp(cl, 0.8) + Vector2(0, 12), cl]),
				Color(0.88, 0.9, 0.95).lerp(color, 0.25 * layer))
			x += half * rng.randf_range(1.1, 1.5)
	# Pines along the foot of the mountains.
	var px := left
	while px < right:
		var h := rng.randf_range(50.0, 90.0)
		_conifer(Vector2(px, -2.0), h * 0.6, h, t.decoration_color.darkened(0.55), t.decoration_color.darkened(0.42))
		px += rng.randf_range(26.0, 48.0)
	# A dwarven watchtower on the defenders' side.
	var tower := Vector2(left + (right - left) * 0.18, -4.0)
	draw_rect(Rect2(tower.x - 16, tower.y - 92, 32, 92), t.base_structure.darkened(0.25))
	for k in 4:
		draw_rect(Rect2(tower.x - 20 + k * 11, tower.y - 104, 8, 12), t.base_structure.darkened(0.25))
	draw_rect(Rect2(tower.x - 5, tower.y - 70, 10, 14), Color(t.base_glow, 0.85))
	# Orc banners in the pass on the enemy side.
	for i in 3:
		var foot := Vector2(lerpf(left + (right - left) * 0.62, right - 60.0, i / 2.0), -6.0)
		draw_line(foot, foot + Vector2(0, -60), t.treeline.darkened(0.5), 3.0, true)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(1, -60), foot + Vector2(24, -54),
			foot + Vector2(1, -44)]), t.enemy_glow.darkened(0.2))
	draw_rect(Rect2(left, -8.0, right - left, 12.0), t.treeline.darkened(0.35))


## A cavern wall with timbered mine shafts, hanging stalactites and glowing
## crystals; sulphur fumes leak from the orc side.
func _draw_caves_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(left, -260.0, right - left, 262.0), t.treeline)
	# Rough rock strata.
	for k in 6:
		var y := -230.0 + k * 38.0
		var strata := PackedVector2Array()
		var x := left
		while x <= right + 40.0:
			strata.append(Vector2(x, y + sin(x * 0.01 + k) * 8.0))
			x += 40.0
		draw_polyline(strata, t.treeline.lightened(0.07 + 0.02 * (k % 2)), 3.0, true)
	# Mine shafts with timber frames and lanterns.
	var sx := left + rng.randf_range(80.0, 160.0)
	while sx < right - 60.0:
		var w := rng.randf_range(54.0, 76.0)
		var shaft := K.ellipse(Vector2(sx, -6.0), Vector2(w * 0.5, 70.0), 24).slice(0, 13)
		shaft.append(Vector2(sx - w * 0.5, -6.0))
		draw_colored_polygon(shaft, t.backdrop.darkened(0.5))
		var wood := Color(0.36, 0.24, 0.13)
		draw_line(Vector2(sx - w * 0.5, -6.0), Vector2(sx - w * 0.5, -60.0), wood, 6.0, true)
		draw_line(Vector2(sx + w * 0.5, -6.0), Vector2(sx + w * 0.5, -60.0), wood, 6.0, true)
		draw_line(Vector2(sx - w * 0.6, -60.0), Vector2(sx + w * 0.6, -60.0), wood.lightened(0.1), 7.0, true)
		var lamp := Vector2(sx + w * 0.62, -48.0)
		draw_circle(lamp, 14.0, Color(t.base_glow, 0.18))
		draw_circle(lamp, 4.0, t.base_glow)
		sx += rng.randf_range(190.0, 280.0)
	# Stalactites along the top.
	var tx := left
	while tx < right:
		var len := rng.randf_range(30.0, 80.0)
		var w2 := rng.randf_range(10.0, 22.0)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - w2, -262.0), Vector2(tx + w2, -262.0),
			Vector2(tx + rng.randf_range(-3, 3), -262.0 + len + 60.0)]), t.treeline.lightened(0.1))
		tx += rng.randf_range(30.0, 60.0)
	# Glowing crystal clusters on the wall.
	for i in 9:
		var c := Vector2(rng.randf_range(left, right), rng.randf_range(-150.0, -70.0))
		for k in 3:
			var a := -0.5 + k * 0.5
			var tip := c + Vector2(sin(a) * 16.0, -cos(a) * 18.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 0), tip, c + Vector2(4, 0)]),
				Color(t.accent_decoration_color, 0.85))
		draw_circle(c, 16.0, Color(t.accent_decoration_color, 0.12))
	# Sulphur fumes on the orc side.
	for i in 5:
		var foot := Vector2(lerpf(left + (right - left) * 0.6, right, i / 4.0), -20.0)
		for k in 4:
			draw_circle(foot + Vector2(k * 7.0, -k * 22.0), 12.0 + k * 5.0, Color(t.enemy_glow, 0.12 - k * 0.025))
	# Mine-cart rails at the foot of the wall.
	draw_rect(Rect2(left, -10.0, right - left, 4.0), Color(0.38, 0.36, 0.34))
	var rx := left
	while rx < right:
		draw_rect(Rect2(rx, -12.0, 6.0, 8.0), Color(0.3, 0.2, 0.12))
		rx += 22.0
	draw_rect(Rect2(left, -6.0, right - left, 10.0), t.treeline.darkened(0.35))


## A misty marsh: black water, drowned willows, an old crypt on the
## defenders' side and will-o'-wisps over the water.
func _draw_swamp_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	for layer in 2:
		var color := t.treeline.lightened(0.05 * layer)
		var base_y := -2.0 + layer * 2.0
		var ridge := PackedVector2Array([Vector2(left, base_y + 4.0)])
		var x := left
		var phase := rng.randf() * TAU
		while x <= right + 40.0:
			ridge.append(Vector2(x, base_y - maxf(36.0 - layer * 16.0 + sin(x * 0.007 + phase) * 10.0, 6.0)))
			x += 40.0
		ridge.append(Vector2(right + 40.0, base_y + 4.0))
		draw_colored_polygon(ridge, color)
	# A ruined crypt with a glowing doorway on the defenders' side.
	var crypt := Vector2(left + (right - left) * 0.2, -10.0)
	var stone := t.base_structure.darkened(0.3)
	draw_rect(Rect2(crypt.x - 46, crypt.y - 56, 92, 56), stone)
	draw_colored_polygon(PackedVector2Array([crypt + Vector2(-54, -56), crypt + Vector2(0, -88),
		crypt + Vector2(54, -56)]), stone.darkened(0.1))
	draw_rect(Rect2(crypt.x - 12, crypt.y - 36, 24, 36), Color(t.base_glow, 0.6))
	draw_line(crypt + Vector2(0, -88), crypt + Vector2(0, -112), stone, 4.0, true)
	draw_line(crypt + Vector2(-10, -102), crypt + Vector2(10, -102), stone, 4.0, true)
	# Drowned willows and dead trees.
	var dx := left + rng.randf_range(30.0, 80.0)
	while dx < right:
		if absf(dx - crypt.x) > 80.0:
			_dead_tree(Vector2(dx, -8.0), rng.randf_range(40.0, 80.0), t.treeline.darkened(0.4), rng)
		dx += rng.randf_range(60.0, 130.0)
	# Black water with reflections.
	draw_rect(Rect2(left, -16.0, right - left, 12.0), t.backdrop.lerp(t.treeline, 0.4))
	for i in 14:
		var y := -12.0 + rng.randf_range(-2, 3)
		var x0 := rng.randf_range(left, right)
		draw_line(Vector2(x0, y), Vector2(x0 + rng.randf_range(16, 40), y), Color(t.base_glow, 0.12), 1.5, true)
	# Mist banks and will-o'-wisps.
	for i in 8:
		var c := Vector2(rng.randf_range(left, right), rng.randf_range(-40.0, -10.0))
		draw_set_transform(c, 0.0, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, rng.randf_range(60.0, 110.0), Color(0.8, 0.85, 0.95, 0.07))
		draw_set_transform(Vector2.ZERO)
	for i in 7:
		var w := Vector2(rng.randf_range(left, right), rng.randf_range(-70.0, -25.0))
		draw_circle(w, 9.0, Color(t.accent_decoration_color, 0.18))
		draw_circle(w, 3.0, t.accent_decoration_color)
	draw_rect(Rect2(left, -6.0, right - left, 10.0), t.treeline.darkened(0.35))


## Glaciers under a polar sky with a curtain of aurora; frozen pines and
## orc war camps half-buried in snow.
func _draw_frost_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	# Aurora: wavy bands of light high in the sky.
	for band in 3:
		var color := t.accent_decoration_color.lerp(Color(0.5, 1.0, 0.7), band * 0.35)
		var x := left
		while x < right:
			var y := -230.0 + band * 18.0 + sin(x * 0.006 + band) * 22.0
			var h := 40.0 + 20.0 * sin(x * 0.011 + band * 2.0)
			draw_rect(Rect2(x, y, 22.0, h), Color(color, 0.05))
			draw_rect(Rect2(x, y + h * 0.3, 22.0, h * 0.4), Color(color, 0.06))
			x += 20.0
	# Two ranges of icy peaks.
	for layer in 2:
		var color := t.treeline.lightened(0.22 - 0.1 * layer)
		var x := left - 40.0
		while x < right + 40.0:
			var half := rng.randf_range(70.0, 130.0) - layer * 20.0
			var peak := Vector2(x, -rng.randf_range(130.0, 210.0) + layer * 50.0)
			var fl := Vector2(x - half, 2.0)
			var fr := Vector2(x + half, 2.0)
			draw_colored_polygon(PackedVector2Array([fl, peak, fr]), color)
			draw_colored_polygon(PackedVector2Array([peak, fr, Vector2(peak.x + half * 0.2, 2.0)]), color.darkened(0.12))
			draw_colored_polygon(PackedVector2Array([peak, peak.lerp(fr, 0.4), peak.lerp(fl, 0.25) + Vector2(10, 16),
				peak.lerp(fl, 0.4)]), Color(0.96, 0.98, 1.0, 0.9))
			x += half * rng.randf_range(1.0, 1.4)
	# Snowy pines.
	var px := left
	while px < right:
		var h := rng.randf_range(44.0, 80.0)
		var foot := Vector2(px, -2.0)
		_conifer(foot, h * 0.6, h, t.decoration_color.darkened(0.45), t.decoration_color.darkened(0.35))
		for tier in 3:
			var y := foot.y - h * (0.25 + tier * 0.27)
			draw_colored_polygon(K.ellipse(Vector2(px, y), Vector2(h * 0.22 * (1.0 - tier * 0.25), 3.5), 10),
				Color(0.95, 0.97, 1.0, 0.85))
		px += rng.randf_range(30.0, 60.0)
	# War camp fires on the orc side.
	for i in 3:
		var foot := Vector2(lerpf(left + (right - left) * 0.65, right - 40.0, i / 2.0), -8.0)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-22, 0), foot + Vector2(0, -30), foot + Vector2(22, 0)]),
			t.treeline.darkened(0.45))
		draw_circle(foot + Vector2(0, -4), 12.0, Color(t.enemy_glow, 0.3))
		draw_circle(foot + Vector2(0, -4), 4.0, t.enemy_glow)
	draw_rect(Rect2(left, -8.0, right - left, 12.0), Color(0.85, 0.9, 0.96))


## The walls of the orcs' black citadel: towers with spiked crenellations,
## blood-red banners and braziers, a great gate on the enemy side.
func _draw_citadel_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	var stone := t.treeline
	var wall_top := -110.0
	draw_rect(Rect2(left, wall_top, right - left, -wall_top + 2.0), stone)
	# Masonry courses.
	for k in 6:
		var y := wall_top + 14.0 + k * 17.0
		draw_line(Vector2(left, y), Vector2(right, y), stone.darkened(0.25), 1.5)
		var x := left + (k % 2) * 22.0
		while x < right:
			draw_line(Vector2(x, y), Vector2(x, y + 17.0), stone.darkened(0.25), 1.5)
			x += 44.0
	# Spiked crenellations.
	var cx := left
	while cx < right:
		draw_rect(Rect2(cx, wall_top - 16.0, 24.0, 16.0), stone.lightened(0.05))
		draw_colored_polygon(PackedVector2Array([Vector2(cx + 8, wall_top - 16), Vector2(cx + 12, wall_top - 28),
			Vector2(cx + 16, wall_top - 16)]), Color(0.35, 0.33, 0.33))
		cx += 40.0
	# Towers with banners and braziers.
	var tx := left + rng.randf_range(60.0, 120.0)
	while tx < right:
		var top := wall_top - rng.randf_range(70.0, 110.0)
		draw_rect(Rect2(tx - 30, top, 60, -top + 2.0), stone.lightened(0.08))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 38, top), Vector2(tx, top - 46), Vector2(tx + 38, top)]),
			stone.darkened(0.3))
		draw_rect(Rect2(tx - 6, top + 22, 12, 22), Color(t.enemy_glow, 0.8))
		var banner := PackedVector2Array([Vector2(tx - 14, top + 50), Vector2(tx + 14, top + 50),
			Vector2(tx + 14, top + 104), Vector2(tx, top + 94), Vector2(tx - 14, top + 104)])
		draw_colored_polygon(banner, t.accent_decoration_color.darkened(0.2))
		draw_circle(Vector2(tx, top + 72), 6.0, Color(0.1, 0.08, 0.08))
		tx += rng.randf_range(200.0, 300.0)
	# The great gate on the enemy side.
	var gate := Vector2(lerpf(left, right, 0.78), 0.0)
	var arch := K.ellipse(gate + Vector2(0, -52), Vector2(48, 52), 24).slice(12, 25)
	arch.append(gate + Vector2(48, 2))
	arch.append(gate + Vector2(-48, 2))
	draw_colored_polygon(arch, Color(0.06, 0.04, 0.04))
	for x in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		draw_line(gate + Vector2(x, -90 + absf(x) * 0.7), gate + Vector2(x, 0), Color(0.3, 0.28, 0.28), 3.0)
	draw_circle(gate + Vector2(0, -40), 40.0, Color(t.enemy_glow, 0.12))
	# Braziers along the wall foot.
	var bx := left + 50.0
	while bx < right:
		var foot := Vector2(bx, -6.0)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-10, 0), foot + Vector2(-14, -16),
			foot + Vector2(14, -16), foot + Vector2(10, 0)]), Color(0.2, 0.18, 0.18))
		draw_circle(foot + Vector2(0, -22), 16.0, Color(t.enemy_glow, 0.18))
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-8, -16), foot + Vector2(0, -36),
			foot + Vector2(8, -16)]), t.enemy_glow.lightened(0.2))
		bx += rng.randf_range(140.0, 200.0)
	draw_rect(Rect2(left, -8.0, right - left, 12.0), stone.darkened(0.35))


## Height of a hill ridge above its base; never below the base line, so the
## ridge polygon cannot fold over itself.
func _hill_height(x: float, layer: int, phase: float) -> float:
	return maxf(70.0 - layer * 20.0 + sin(x * 0.006 + phase) * 26.0 + sin(x * 0.017 + phase * 2.0) * 12.0, 10.0)


## Ash plains under a smoking volcano, with war forges glowing on the orc side.
func _draw_wasteland_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	# Volcano on the orc side with a lava glow and a smoke plume.
	var peak := Vector2(lerpf(left, right, 0.72), -200.0)
	var cone := PackedVector2Array([Vector2(peak.x - 260, 0), Vector2(peak.x - 34, peak.y),
		Vector2(peak.x + 34, peak.y), Vector2(peak.x + 280, 0)])
	draw_colored_polygon(cone, t.treeline.lightened(0.02))
	draw_colored_polygon(PackedVector2Array([Vector2(peak.x - 34, peak.y), Vector2(peak.x + 34, peak.y),
		Vector2(peak.x + 8, peak.y + 60), Vector2(peak.x - 14, peak.y + 90)]), Color(t.enemy_glow, 0.75))
	for k in 6:
		var p := peak + Vector2(k * 14.0 + sin(k * 1.7) * 10.0, -20.0 - k * 22.0)
		draw_circle(p, 16.0 + k * 6.0, Color(t.treeline.lightened(0.2), 0.32 - k * 0.04))
	draw_circle(peak + Vector2(0, -6), 22.0, Color(t.enemy_glow, 0.35))
	# Two layers of low ash dunes.
	for layer in 2:
		var color := t.treeline.lightened(0.06 + 0.05 * layer)
		var base_y := -4.0 + layer * 3.0
		var ridge := PackedVector2Array([Vector2(left, base_y + 4.0)])
		var x := left
		var phase := rng.randf() * TAU
		while x <= right + 40.0:
			ridge.append(Vector2(x, base_y - maxf(28.0 - layer * 10.0 + sin(x * 0.009 + phase) * 12.0, 6.0)))
			x += 40.0
		ridge.append(Vector2(right + 40.0, base_y + 4.0))
		draw_colored_polygon(ridge, color)
	# Charred stumps, and war forges with fire on the orc side.
	var x2 := left + 40.0
	while x2 < right:
		if x2 > lerpf(left, right, 0.62) and rng.randf() < 0.5:
			_forge(Vector2(x2, -6.0), t)
			x2 += rng.randf_range(120.0, 180.0)
		else:
			_dead_tree(Vector2(x2, -6.0), rng.randf_range(18.0, 34.0), t.treeline.darkened(0.45), rng)
			x2 += rng.randf_range(70.0, 140.0)
	draw_rect(Rect2(left, -8.0, right - left, 12.0), t.treeline.darkened(0.35))


## Farmland: soft rolling fields with hedgerows, windmills and haystacks on
## the kingdom's side, farmsteads burning on the orc side.
func _draw_plains_backdrop(left: float, right: float, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	for layer in 3:
		var color := t.treeline.lightened(0.06 * layer)
		var base_y := -4.0 + layer * 3.0
		var ridge := PackedVector2Array([Vector2(left, base_y + 4.0)])
		var x := left
		var phase := rng.randf() * TAU
		while x <= right + 40.0:
			ridge.append(Vector2(x, base_y - maxf(46.0 - layer * 14.0 + sin(x * 0.004 + phase) * 18.0
				+ sin(x * 0.011 + phase) * 6.0, 8.0)))
			x += 40.0
		ridge.append(Vector2(right + 40.0, base_y + 4.0))
		draw_colored_polygon(ridge, color)
		# Field strips on the far hills.
		if layer == 0:
			for i in range(1, ridge.size() - 2, 3):
				var a := ridge[i]
				var b := ridge[i + 1]
				draw_line(a + Vector2(0, 10), b + Vector2(0, 14), Color(0.86, 0.72, 0.36, 0.25), 6.0, true)
		draw_polyline(ridge.slice(1, ridge.size() - 1), color.lightened(0.1), 2.0, true)
	var split := lerpf(left, right, 0.6)
	var x2 := left + 30.0
	while x2 < right:
		var foot := Vector2(x2, -6.0)
		if x2 > split:
			_burning_farm(foot, t, rng)
			x2 += rng.randf_range(150.0, 220.0)
			continue
		var roll := rng.randf()
		if roll < 0.25:
			_windmill(foot, t.treeline.darkened(0.25))
		elif roll < 0.6:
			_haystack(foot, rng.randf_range(0.8, 1.2))
		else:
			_round_tree(foot, rng.randf_range(24.0, 36.0), t.treeline.lightened(0.12))
		x2 += rng.randf_range(80.0, 150.0)
	draw_rect(Rect2(left, -8.0, right - left, 12.0), t.treeline.darkened(0.3))


func _windmill(foot: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-14, 0), foot + Vector2(-8, -54),
		foot + Vector2(8, -54), foot + Vector2(14, 0)]), color)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-11, -54), foot + Vector2(0, -66),
		foot + Vector2(11, -54)]), color.darkened(0.2))
	var hub := foot + Vector2(0, -52)
	for i in 4:
		var dir := Vector2.from_angle(i * PI * 0.5 + 0.35)
		draw_line(hub, hub + dir * 36.0, color.lightened(0.15), 2.5, true)
		draw_colored_polygon(PackedVector2Array([hub + dir * 10.0, hub + dir * 36.0,
			hub + dir * 36.0 + dir.orthogonal() * 9.0, hub + dir * 10.0 + dir.orthogonal() * 9.0]),
			Color(color.lightened(0.35), 0.85))
	draw_circle(hub, 3.0, color.darkened(0.3))


func _haystack(foot: Vector2, s: float) -> void:
	var hay := Color(0.82, 0.66, 0.3)
	draw_colored_polygon(K.ellipse(foot + Vector2(0, -12) * s, Vector2(16, 14) * s, 16), hay.darkened(0.15))
	draw_colored_polygon(K.ellipse(foot + Vector2(-2, -15) * s, Vector2(12, 10) * s, 14), hay)
	for i in 4:
		draw_line(foot + Vector2(-10 + i * 6, -22) * s, foot + Vector2(-12 + i * 6, -4) * s, hay.darkened(0.3), 1.0, true)


func _round_tree(foot: Vector2, height: float, color: Color) -> void:
	draw_line(foot, foot + Vector2(0, -height * 0.5), color.darkened(0.5), 4.0, true)
	draw_circle(foot + Vector2(0, -height * 0.7), height * 0.42, color)
	draw_circle(foot + Vector2(-height * 0.18, -height * 0.82), height * 0.22, color.lightened(0.1))


## A farmhouse set on fire by the raiders, with flames and a smoke column.
func _burning_farm(foot: Vector2, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	var wall := t.treeline.darkened(0.35)
	draw_rect(Rect2(foot + Vector2(-26, -26), Vector2(52, 26)), wall)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-32, -26), foot + Vector2(-6, -48),
		foot + Vector2(10, -38), foot + Vector2(32, -26)]), wall.darkened(0.25))
	draw_rect(Rect2(foot + Vector2(-6, -16), Vector2(10, 16)), Color(t.enemy_glow, 0.8))
	for k in 4:
		var flame := foot + Vector2(-14 + k * 9 + rng.randf_range(-2, 2), -40 + absf(k - 1.5) * 4)
		draw_colored_polygon(PackedVector2Array([flame + Vector2(-6, 6), flame + Vector2(0, -14 - rng.randf() * 6),
			flame + Vector2(6, 6)]), Color(t.enemy_glow, 0.9))
		draw_colored_polygon(PackedVector2Array([flame + Vector2(-3, 6), flame + Vector2(0, -5),
			flame + Vector2(3, 6)]), Color(1.0, 0.85, 0.45, 0.9))
	for k in 6:
		var p := foot + Vector2(sin(k * 1.1) * 8.0 + k * 7.0, -60.0 - k * 24.0)
		draw_circle(p, 10.0 + k * 4.0, Color(t.treeline.lightened(0.3), 0.26 - k * 0.035))


func _forge(foot: Vector2, t: BattlefieldTheme) -> void:
	var body := t.treeline.darkened(0.4)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-26, 0), foot + Vector2(-22, -34),
		foot + Vector2(22, -34), foot + Vector2(26, 0)]), body)
	draw_rect(Rect2(foot + Vector2(6, -64), Vector2(12, 30)), body)
	draw_circle(foot + Vector2(0, -14), 10.0, Color(t.enemy_glow, 0.9))
	draw_circle(foot + Vector2(0, -14), 5.0, Color(1.0, 0.85, 0.45, 0.9))
	for k in 3:
		draw_circle(foot + Vector2(12 + k * 5, -72 - k * 12), 6.0 + k * 3.0, Color(t.treeline.lightened(0.2), 0.3 - k * 0.07))


func _dead_tree(foot: Vector2, height: float, color: Color, rng: RandomNumberGenerator) -> void:
	var top := foot + Vector2(rng.randf_range(-4, 4), -height)
	draw_line(foot, top, color, 4.0, true)
	for b in 3:
		var at := foot.lerp(top, 0.45 + b * 0.18)
		var dir := -1.0 if b % 2 == 0 else 1.0
		var tip := at + Vector2(dir * rng.randf_range(10, 18), -rng.randf_range(8, 16))
		draw_line(at, tip, color, 2.5 - b * 0.5, true)
		draw_line(tip, tip + Vector2(dir * 5, -6), color, 1.5, true)


func _totem(foot: Vector2, height: float, color: Color, glow: Color) -> void:
	draw_rect(Rect2(foot.x - 3.5, foot.y - height, 7, height), color)
	draw_colored_polygon(PackedVector2Array([Vector2(foot.x - 10, foot.y - height + 6),
		Vector2(foot.x, foot.y - height - 6), Vector2(foot.x + 10, foot.y - height + 6)]), color)
	draw_circle(Vector2(foot.x - 3, foot.y - height + 2), 1.6, Color(glow, 0.9))
	draw_circle(Vector2(foot.x + 3, foot.y - height + 2), 1.6, Color(glow, 0.9))


func _conifer(foot: Vector2, width: float, height: float, color: Color, light: Color) -> void:
	for tier in 3:
		var w := width * (1.0 - tier * 0.25)
		var bottom := foot.y - height * tier * 0.28
		var top := bottom - height * 0.5
		var shape := PackedVector2Array([Vector2(foot.x - w * 0.5, bottom), Vector2(foot.x, top),
			Vector2(foot.x + w * 0.5, bottom)])
		draw_colored_polygon(shape, color)
		draw_colored_polygon(PackedVector2Array([Vector2(foot.x - w * 0.5, bottom), Vector2(foot.x, top),
			Vector2(foot.x - w * 0.1, bottom)]), light)


# --- Grass lanes ------------------------------------------------------------------

func _draw_lanes(field: Vector2, t: BattlefieldTheme) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed * 31
	for row in rows:
		for column in columns:
			var rect := Rect2(Vector2(column, row) * cell_size, cell_size)
			# A gentle checker (half the theme's contrast) with a little
			# per-tile variation, so the grid reads without looking like a board.
			var mid := t.lane_light.lerp(t.lane_dark, 0.5)
			var base := mid.lerp(t.lane_light if (row + column) % 2 == 0 else t.lane_dark, 0.55)
			base = base.lightened(rng.randf_range(-0.03, 0.03)) if rng.randf() < 0.5 else base.darkened(rng.randf_range(0.0, 0.03))
			var tile := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0),
				rect.end, rect.position + Vector2(0, rect.size.y)])
			draw_polygon(tile, PackedColorArray([base.lightened(0.07), base.lightened(0.03),
				base.darkened(0.06), base.darkened(0.02)]))
			if t.terrain_style == "citadel":
				_draw_flagstones(rect, base, rng)
			elif t.terrain_style == "frost":
				for i in 8:
					var sp := rect.position + Vector2(rng.randf_range(6, rect.size.x - 6), rng.randf_range(6, rect.size.y - 6))
					draw_circle(sp, rng.randf_range(0.8, 1.6), Color(1, 1, 1, rng.randf_range(0.3, 0.8)))
			# Grass texture: short strokes and specks.
			for i in (4 if t.terrain_style in ["citadel", "frost"] else 14):
				var p := rect.position + Vector2(rng.randf_range(6, rect.size.x - 6), rng.randf_range(8, rect.size.y - 4))
				var shade := base.darkened(rng.randf_range(0.08, 0.2)) if rng.randf() < 0.6 \
					else base.lightened(rng.randf_range(0.06, 0.14))
				draw_line(p, p + Vector2(rng.randf_range(-2.5, 2.5), -rng.randf_range(3.0, 6.0)), shade, 1.5, true)
			# Grass clumps: three blades fanning out, lit on one side.
			if t.terrain_style in ["forest", "plains", "hills", "swamp"]:
				for i in 3:
					var foot := rect.position + Vector2(rng.randf_range(10, rect.size.x - 10), rng.randf_range(16, rect.size.y - 6))
					var dark := base.darkened(0.22)
					var lit := base.lightened(0.16)
					for b in 3:
						var lean := (b - 1) * 2.6 + rng.randf_range(-0.8, 0.8)
						var tip := foot + Vector2(lean, -rng.randf_range(5.0, 8.5))
						draw_line(foot, tip, dark if b == 0 else lit, 1.6, true)
			# Soft bevel: light along the top edge, shade along the bottom.
			draw_line(rect.position + Vector2(2, 1.5), rect.position + Vector2(rect.size.x - 2, 1.5),
				Color(1, 1, 1, 0.07), 2.0)
			draw_line(Vector2(rect.position.x + 2, rect.end.y - 2), rect.end - Vector2(2, 2), Color(0, 0, 0, 0.08), 3.0)
	# Large soft patches of lighter and darker ground break up the checker
	# pattern, worn trampled earth toward the enemy side.
	var patches := RandomNumberGenerator.new()
	patches.seed = t.decoration_seed * 53
	for i in 22:
		var c := Vector2(patches.randf_range(0, field.x), patches.randf_range(0, field.y))
		var r := patches.randf_range(40.0, 110.0)
		var tone := Color(1, 1, 1, 0.035) if patches.randf() < 0.5 else Color(0, 0, 0, 0.05)
		draw_set_transform(c, patches.randf_range(-0.4, 0.4), Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, r, tone)
		draw_circle(Vector2.ZERO, r * 0.6, tone)
		draw_set_transform(Vector2.ZERO)
	for row in rows:
		var y := (row + 0.62) * cell_size.y
		for k in 3:
			var c2 := Vector2(field.x - patches.randf_range(20.0, cell_size.x * 2.5), y + patches.randf_range(-14, 14))
			draw_set_transform(c2, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, patches.randf_range(30.0, 60.0), Color(t.path_ground, 0.16))
			draw_set_transform(Vector2.ZERO)
	# Lane edges: a dark crease with a light rim under it.
	for row in range(1, rows):
		var y := row * cell_size.y
		draw_line(Vector2(0, y), Vector2(field.x, y), t.lane_separator, 2.0)
		draw_line(Vector2(0, y + 2), Vector2(field.x, y + 2), Color(1, 1, 1, 0.05), 2.0)
	draw_rect(Rect2(Vector2.ZERO, field), t.lane_separator.darkened(0.3), false, 3.0)
	# Soft shade at the top of the field, under the tree line.
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(field.x, 0), Vector2(field.x, 26), Vector2(0, 26)]),
		PackedColorArray([Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))


## Worn flagstones of the citadel's courtyard.
func _draw_flagstones(rect: Rect2, base: Color, rng: RandomNumberGenerator) -> void:
	var rows := 3
	for r in rows:
		var y := rect.position.y + r * rect.size.y / rows
		var x := rect.position.x - (r % 2) * rect.size.x * 0.25
		while x < rect.end.x:
			var w := rect.size.x * rng.randf_range(0.4, 0.6)
			var stone := Rect2(Vector2(maxf(x, rect.position.x) + 1.5, y + 1.5),
				Vector2(minf(x + w, rect.end.x) - maxf(x, rect.position.x) - 3.0, rect.size.y / rows - 3.0))
			if stone.size.x > 4.0:
				draw_rect(stone, base.lightened(rng.randf_range(-0.05, 0.06)))
				draw_line(stone.position, stone.position + Vector2(stone.size.x, 0), Color(1, 1, 1, 0.06), 1.0)
			x += w
	draw_line(rect.position + Vector2(rng.randf_range(10, 40), rng.randf_range(10, 30)),
		rect.position + Vector2(rng.randf_range(50, 90), rng.randf_range(40, 80)), base.darkened(0.35), 1.0, true)


func _draw_decorations(field: Vector2, t: BattlefieldTheme) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed
	for i in t.decoration_count:
		# Decorations sit on tile edges so unit silhouettes stay readable.
		var column := rng.randi_range(0, columns)
		var row := rng.randi_range(0, rows - 1)
		var pos := Vector2(column * cell_size.x + rng.randf_range(-10, 10),
			row * cell_size.y + rng.randf_range(14, cell_size.y - 8))
		pos.x = clampf(pos.x, 8.0, field.x - 8.0)
		var roll := rng.randf()
		if t.terrain_style == "wasteland":
			if roll < 0.1:
				_draw_bones(pos, rng.randf_range(0.8, 1.1), rng)
			elif roll < 0.3:
				_draw_stone(pos, rng.randf_range(0.6, 1.0), Color(0.3, 0.29, 0.3), Color(0.42, 0.4, 0.4))
			elif roll < 0.45:
				_draw_ember_crack(pos, t.accent_decoration_color, rng)
			else:
				_draw_ash(pos, t.decoration_color, rng)
			continue
		if t.terrain_style == "plains":
			if roll < 0.12:
				_draw_poppies(pos, t.accent_decoration_color, rng)
			elif roll < 0.22:
				_draw_hay_tuft(pos, rng)
			elif roll < 0.3:
				_draw_stone(pos, rng.randf_range(0.5, 0.9), Color(0.55, 0.54, 0.5), t.decoration_color)
			elif roll < 0.36:
				_draw_bones(pos, rng.randf_range(0.7, 0.9), rng)
			else:
				_draw_grass(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.25)))
			continue
		if t.terrain_style == "mountains":
			if roll < 0.22:
				_draw_stone(pos, rng.randf_range(0.6, 1.1), Color(0.5, 0.51, 0.52), t.decoration_color)
			elif roll < 0.34:
				_draw_snow_patch(pos, rng)
			else:
				_draw_grass(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.25)))
			continue
		if t.terrain_style == "caves":
			if roll < 0.2:
				_draw_crystal(pos, t.accent_decoration_color, rng.randf_range(0.7, 1.1))
			elif roll < 0.34:
				_draw_mushroom(pos, t.decoration_color.lightened(0.3), rng.randf_range(0.6, 0.9))
			elif roll < 0.42:
				_draw_bones(pos, rng.randf_range(0.7, 0.9), rng)
			else:
				_draw_stone(pos, rng.randf_range(0.4, 0.8), Color(0.36, 0.33, 0.3), Color(0.42, 0.4, 0.36))
			continue
		if t.terrain_style == "frost":
			if roll < 0.3:
				_draw_snow_patch(pos, rng)
			elif roll < 0.42:
				_draw_crystal(pos, t.accent_decoration_color, rng.randf_range(0.6, 0.9))
			elif roll < 0.5:
				_draw_bones(pos, rng.randf_range(0.7, 0.9), rng)
			else:
				_draw_grass(pos, t.decoration_color.lightened(rng.randf_range(0.0, 0.2)))
			continue
		if t.terrain_style == "citadel":
			if roll < 0.2:
				_draw_stone(pos, rng.randf_range(0.5, 0.9), Color(0.32, 0.3, 0.3), Color(0.4, 0.36, 0.34))
			elif roll < 0.34:
				_draw_bones(pos, rng.randf_range(0.8, 1.1), rng)
			elif roll < 0.44:
				_draw_broken_spear(pos, rng)
			elif roll < 0.5:
				_draw_ember_crack(pos, t.enemy_glow, rng)
			continue
		if t.terrain_style == "swamp":
			if roll < 0.18:
				_draw_puddle(pos, t, rng)
			elif roll < 0.3:
				_draw_bones(pos, rng.randf_range(0.7, 1.0), rng)
			elif roll < 0.42:
				_draw_mushroom(pos, t.accent_decoration_color, rng.randf_range(0.6, 0.9))
			else:
				_draw_reeds(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.2)), rng)
			continue
		if t.terrain_style == "hills":
			if roll < 0.12:
				_draw_bones(pos, rng.randf_range(0.8, 1.1), rng)
			elif roll < 0.3:
				_draw_stone(pos, rng.randf_range(0.6, 1.1), Color(0.5, 0.36, 0.3), t.decoration_color)
			elif roll < 0.42:
				_draw_thorns(pos, t.accent_decoration_color, rng)
			else:
				_draw_grass(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.25)))
			continue
		if roll < 0.14:
			_draw_mushroom(pos, t.accent_decoration_color, rng.randf_range(0.7, 1.05))
		elif roll < 0.3:
			_draw_flowers(pos, rng)
		elif roll < 0.4:
			_draw_stone(pos, rng.randf_range(0.6, 1.0))
		else:
			_draw_grass(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.25)))


func _draw_broken_spear(pos: Vector2, rng: RandomNumberGenerator) -> void:
	var a := rng.randf_range(-0.6, 0.6)
	var dir := Vector2.from_angle(a)
	draw_line(pos - dir * 12.0, pos + dir * 10.0, Color(0.38, 0.26, 0.15), 2.2, true)
	var tip := pos + dir * 10.0
	draw_colored_polygon(PackedVector2Array([tip + dir.orthogonal() * 3.0, tip + dir * 7.0, tip - dir.orthogonal() * 3.0]),
		Color(0.55, 0.56, 0.6))


func _draw_snow_patch(pos: Vector2, rng: RandomNumberGenerator) -> void:
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, rng.randf_range(8.0, 14.0), Color(0.9, 0.93, 0.97, 0.8))
	draw_circle(Vector2(6, -3), rng.randf_range(4.0, 7.0), Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO)


func _draw_crystal(pos: Vector2, color: Color, s: float) -> void:
	draw_circle(pos + Vector2(0, -6) * s, 12.0 * s, Color(color, 0.14))
	for k in 3:
		var a := -0.45 + k * 0.45
		var tip := pos + Vector2(sin(a) * 9.0, -cos(a) * (14.0 - absf(a) * 5.0)) * s
		var shape := PackedVector2Array([pos + Vector2(-3, 0) * s, tip, pos + Vector2(3, 0) * s])
		draw_colored_polygon(shape, color.darkened(0.1 * k))
		draw_line(pos, tip, color.lightened(0.4), 1.0, true)


func _draw_puddle(pos: Vector2, t: BattlefieldTheme, rng: RandomNumberGenerator) -> void:
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, rng.randf_range(10.0, 16.0), t.lane_dark.darkened(0.45))
	draw_set_transform(Vector2.ZERO)
	draw_line(pos + Vector2(-6, -1), pos + Vector2(2, -1), Color(1, 1, 1, 0.18), 1.2, true)


func _draw_reeds(pos: Vector2, color: Color, rng: RandomNumberGenerator) -> void:
	for k in 4:
		var top := pos + Vector2(-6 + k * 4 + rng.randf_range(-2, 2), -rng.randf_range(12.0, 20.0))
		draw_line(pos + Vector2(-4 + k * 3, 0), top, color, 1.5, true)
		if k % 2 == 0:
			draw_colored_polygon(K.ellipse(top + Vector2(0, 4), Vector2(1.8, 4.0), 8), Color(0.35, 0.24, 0.14))


func _draw_poppies(pos: Vector2, color: Color, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var stem := pos + Vector2(rng.randf_range(-7, 7), 0)
		var head := stem + Vector2(rng.randf_range(-2, 2), -rng.randf_range(8, 13))
		draw_line(stem, head, Color(0.3, 0.5, 0.22), 1.3, true)
		draw_circle(head, 2.8, color)
		draw_circle(head, 1.0, Color(0.1, 0.06, 0.05))


func _draw_hay_tuft(pos: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 6:
		var a := deg_to_rad(rng.randf_range(-150, -30))
		draw_line(pos, pos + Vector2(cos(a), sin(a)) * rng.randf_range(6, 10), Color(0.88, 0.72, 0.36), 1.4, true)


func _draw_grass(pos: Vector2, color: Color) -> void:
	for blade in [-6.0, -2.0, 2.0, 6.0]:
		var tip := pos + Vector2(blade * 0.9, -9.0 - (6.0 - absf(blade)) * 0.8)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(blade * 0.4 - 1.3, 0), tip,
			pos + Vector2(blade * 0.4 + 1.3, 0)]), color)


func _draw_flowers(pos: Vector2, rng: RandomNumberGenerator) -> void:
	var colors := [Color(1, 0.95, 0.75), Color(0.75, 0.8, 1.0), Color(1, 0.72, 0.85)]
	var petal: Color = colors[rng.randi_range(0, colors.size() - 1)]
	for k in 3:
		var c := pos + Vector2(k * 6 - 6, -absf(k - 1) * 3.0 - 3.0)
		draw_line(c + Vector2(0, 5), c, Color(0.2, 0.42, 0.18), 1.2)
		for i in 5:
			draw_circle(c + Vector2.from_angle(i * TAU / 5.0) * 2.2, 1.8, petal)
		draw_circle(c, 1.4, Color(1, 0.8, 0.3))


func _draw_stone(pos: Vector2, s: float, color := Color(0.52, 0.53, 0.5), moss := Color(0.42, 0.62, 0.28)) -> void:
	var stone := K.ellipse(pos + Vector2(0, -3) * s, Vector2(8, 5) * s, 14)
	K.body(self, stone, color, 1.0, s * 0.6, pos.x + 2 * s)
	draw_line(pos + Vector2(-3, -7) * s, pos + Vector2(2, -7.5) * s, moss, 2.0 * s)


func _draw_bones(pos: Vector2, s: float, rng: RandomNumberGenerator) -> void:
	var bone := Color(0.9, 0.86, 0.74)
	var angle := rng.randf_range(-0.5, 0.5)
	var half := Vector2.from_angle(angle) * 7.0 * s
	var c := pos + Vector2(0, -3) * s
	draw_line(c - half, c + half, PlaceholderArt.OUTLINE, 4.0 * s, true)
	draw_line(c - half, c + half, bone, 2.4 * s, true)
	for end in [c - half, c + half]:
		draw_circle(end, 2.4 * s, PlaceholderArt.OUTLINE)
		draw_circle(end, 1.7 * s, bone)
	if rng.randf() < 0.4:  # a small skull
		var skull := pos + Vector2(9, -5) * s
		draw_circle(skull, 4.2 * s, PlaceholderArt.OUTLINE)
		draw_circle(skull, 3.4 * s, bone)
		draw_circle(skull + Vector2(-1.3, -0.3) * s, 0.9 * s, PlaceholderArt.OUTLINE)
		draw_circle(skull + Vector2(1.3, -0.3) * s, 0.9 * s, PlaceholderArt.OUTLINE)


func _draw_thorns(pos: Vector2, berry: Color, rng: RandomNumberGenerator) -> void:
	var stem := Color(0.28, 0.16, 0.12)
	for k in 3:
		var dir := Vector2.from_angle(-PI * 0.5 + (k - 1) * 0.6)
		var tip := pos + dir * rng.randf_range(9.0, 13.0)
		draw_line(pos, tip, stem, 1.6, true)
		draw_line(pos.lerp(tip, 0.5), pos.lerp(tip, 0.5) + dir.rotated(0.9) * 3.0, stem, 1.0, true)
		draw_circle(tip, 1.8, berry)


func _draw_ember_crack(pos: Vector2, glow: Color, rng: RandomNumberGenerator) -> void:
	var a := pos + Vector2(-8, rng.randf_range(-2, 2))
	var b := pos + Vector2(0, rng.randf_range(-4, 1))
	var c := pos + Vector2(8, rng.randf_range(-2, 2))
	draw_polyline(PackedVector2Array([a, b, c]), Color(0.1, 0.06, 0.05), 3.0, true)
	draw_polyline(PackedVector2Array([a, b, c]), Color(glow, 0.8), 1.2, true)


func _draw_ash(pos: Vector2, color: Color, rng: RandomNumberGenerator) -> void:
	for k in 3:
		var p := pos + Vector2(rng.randf_range(-7, 7), rng.randf_range(-3, 2))
		draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, rng.randf_range(3.0, 6.0), Color(color, 0.55))
		draw_set_transform(Vector2.ZERO)


## A ripe wheat field filling a fertile cell: golden ground, furrows and
## rows of ears, framed by a low wattle fence.
func _draw_wheat_field(cell: Vector2i, _t: BattlefieldTheme) -> void:
	var rect := Rect2(Vector2(cell) * cell_size, cell_size).grow(-5.0)
	var gold := Color(0.86, 0.68, 0.3)
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]), PackedColorArray([gold.lightened(0.1), gold.lightened(0.04),
		gold.darkened(0.12), gold.darkened(0.06)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = cell.x * 131 + cell.y * 17
	for row in 5:
		var y := rect.position.y + 14.0 + row * (rect.size.y - 20.0) / 4.0
		draw_line(Vector2(rect.position.x + 4, y + 3), Vector2(rect.end.x - 4, y + 3), gold.darkened(0.3), 1.5, true)
		var x := rect.position.x + 8.0 + (row % 2) * 5.0
		while x < rect.end.x - 6.0:
			var top := Vector2(x + rng.randf_range(-1.5, 1.5), y - rng.randf_range(9.0, 13.0))
			draw_line(Vector2(x, y), top, Color(0.7, 0.52, 0.2), 1.4, true)
			draw_colored_polygon(K.ellipse(top, Vector2(1.8, 3.6), 8), Color(0.98, 0.82, 0.42))
			x += rng.randf_range(9.0, 12.0)
	# Wattle fence at the bottom corners.
	for side in [rect.position.x + 2.0, rect.end.x - 2.0]:
		draw_line(Vector2(side, rect.end.y), Vector2(side, rect.end.y - 18.0), Color(0.42, 0.28, 0.15), 3.0, true)
	draw_line(Vector2(rect.position.x + 2, rect.end.y - 6), Vector2(rect.end.x - 2, rect.end.y - 6),
		Color(0.48, 0.32, 0.17), 2.0, true)


## A rich ore vein (fertile cell of the mountains): miners dig more here.
func _draw_ore_vein(cell: Vector2i, t: BattlefieldTheme) -> void:
	var rect := Rect2(Vector2(cell) * cell_size, cell_size).grow(-5.0)
	var rock := Color(0.42, 0.4, 0.4)
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]), PackedColorArray([rock.lightened(0.08), rock,
		rock.darkened(0.15), rock.darkened(0.06)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = cell.x * 151 + cell.y * 29
	# Seams of ore with nuggets.
	for seam in 2:
		var a := rect.position + Vector2(8, 16 + seam * 40)
		var b := Vector2(rect.end.x - 8, a.y + rng.randf_range(-14, 14))
		draw_line(a, b, rock.darkened(0.4), 5.0, true)
		draw_line(a, b, Color(0.95, 0.75, 0.3, 0.8), 2.0, true)
		for k in 4:
			var p := a.lerp(b, rng.randf_range(0.1, 0.9)) + Vector2(0, rng.randf_range(-3, 3))
			K.ball(self, p, rng.randf_range(3.0, 5.0), Color(0.98, 0.78, 0.3), 1.0, 0.6)
	# A pickaxe stuck in the rock.
	var foot := rect.end - Vector2(18, 10)
	draw_line(foot, foot + Vector2(-10, -26), Color(0.45, 0.3, 0.16), 3.0, true)
	draw_line(foot + Vector2(-20, -24), foot + Vector2(2, -30), Color(0.7, 0.72, 0.75), 3.5, true)
	if t.decoration_color.a > 0.0:
		draw_circle(rect.position + Vector2(10, 10), 2.0, Color(t.base_glow, 0.6))


## Old graves (fertile cell of the marsh): the gravediggers dig more souls here.
func _draw_grave_plot(cell: Vector2i, t: BattlefieldTheme) -> void:
	var rect := Rect2(Vector2(cell) * cell_size, cell_size).grow(-5.0)
	var soil := t.path_ground.darkened(0.1)
	draw_rect(rect, soil.darkened(0.15))
	var rng := RandomNumberGenerator.new()
	rng.seed = cell.x * 173 + cell.y * 41
	for k in 2:
		var mound := rect.position + Vector2(rect.size.x * (0.3 + 0.42 * k), rect.size.y * 0.7)
		draw_colored_polygon(K.ellipse(mound, Vector2(18, 9), 16), soil.lightened(0.08))
		var head := mound + Vector2(0, -20)
		var stone := Color(0.5, 0.5, 0.55).darkened(rng.randf_range(0.0, 0.2))
		var slab := PackedVector2Array([head + Vector2(-9, 10), head + Vector2(-9, -6), head + Vector2(-5, -12),
			head + Vector2(5, -12), head + Vector2(9, -6), head + Vector2(9, 10)])
		K.body(self, slab, stone, 1.0, 0.8, head.x + 4)
		draw_line(head + Vector2(0, -6), head + Vector2(0, 4), stone.darkened(0.4), 1.6, true)
		draw_line(head + Vector2(-4, -2), head + Vector2(4, -2), stone.darkened(0.4), 1.6, true)
	# A faint soul light hovering over the plot.
	var glow := rect.position + Vector2(rect.size.x * 0.5, 16)
	draw_circle(glow, 10.0, Color(t.accent_decoration_color, 0.18))
	draw_circle(glow, 3.0, t.accent_decoration_color)


## A big rocky outcrop filling a blocked cell: nothing can be placed there.
func _draw_boulder(cell: Vector2i, t: BattlefieldTheme) -> void:
	var center := (Vector2(cell) + Vector2(0.5, 0.62)) * cell_size
	var rock := Color(0.48, 0.49, 0.47)
	if t.terrain_style == "hills":
		rock = t.path_ground.lightened(0.18)
	elif t.terrain_style == "wasteland":
		rock = Color(0.27, 0.26, 0.28)  # basalt
	elif t.terrain_style == "caves":
		rock = Color(0.34, 0.31, 0.28)
	elif t.terrain_style == "frost":
		_draw_ice_block(cell, t)
		return
	elif t.terrain_style == "citadel":
		rock = Color(0.3, 0.28, 0.28)  # fallen masonry
	elif t.terrain_style == "swamp":
		_draw_crypt_stone(cell, t)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = cell.x * 97 + cell.y * 13 + t.decoration_seed
	draw_colored_polygon(K.ellipse(center + Vector2(4, 14), Vector2(44, 12), 20), Color(0, 0, 0, 0.3))
	# Back stone, big front stone, small stone at the side.
	var pieces := [[Vector2(-14, -8), Vector2(22, 24), 0.9], [Vector2(6, 2), Vector2(30, 26), 1.0],
		[Vector2(-26, 10), Vector2(14, 10), 0.85]]
	for piece: Array in pieces:
		var size: Vector2 = piece[1]
		var points := PackedVector2Array()
		for i in 9:
			var a := i * TAU / 9.0
			var r := 1.0 + rng.randf_range(-0.12, 0.12)
			points.append(center + piece[0] + Vector2(cos(a) * size.x, sin(a) * size.y * (0.8 if sin(a) > 0 else 1.0)) * r)
		K.body(self, points, rock.darkened(0.1 * (1.0 - piece[2])), 1.0, 1.6, center.x + piece[0].x + size.x * 0.4)
	# Cracks and a highlight.
	draw_line(center + Vector2(0, -14), center + Vector2(6, 0), rock.darkened(0.45), 1.6, true)
	draw_line(center + Vector2(6, 0), center + Vector2(2, 10), rock.darkened(0.45), 1.6, true)
	draw_line(center + Vector2(-8, -18), center + Vector2(10, -21), Color(1, 1, 1, 0.25), 2.5, true)
	if t.terrain_style == "wasteland":
		draw_line(center + Vector2(-4, 6), center + Vector2(10, 12), Color(t.accent_decoration_color, 0.9), 1.6, true)
	elif t.terrain_style == "hills":
		draw_circle(center + Vector2(-20, -20), 2.0, t.accent_decoration_color)
	elif t.terrain_style == "mountains":
		draw_colored_polygon(K.ellipse(center + Vector2(4, -22), Vector2(22, 6), 14), Color(0.92, 0.94, 0.98))
	elif t.terrain_style == "caves":
		_draw_crystal(center + Vector2(-12, -12), t.accent_decoration_color, 0.9)
	else:
		draw_line(center + Vector2(-16, -20), center + Vector2(-2, -24), t.decoration_color, 3.0, true)


## A block of blue glacier ice fills a frozen cell.
func _draw_ice_block(cell: Vector2i, t: BattlefieldTheme) -> void:
	var center := (Vector2(cell) + Vector2(0.5, 0.64)) * cell_size
	draw_colored_polygon(K.ellipse(center + Vector2(2, 14), Vector2(42, 11), 20), Color(0, 0, 0, 0.25))
	var ice := Color(0.62, 0.82, 0.95, 0.92)
	var shapes := [[Vector2(-30, 12), Vector2(-26, -20), Vector2(-6, -30), Vector2(4, 12)],
		[Vector2(-2, 12), Vector2(2, -40), Vector2(20, -46), Vector2(30, -16), Vector2(28, 12)]]
	for shape: Array in shapes:
		var pts := PackedVector2Array()
		for v: Vector2 in shape:
			pts.append(center + v)
		K.body(self, pts, ice, 1.0, 1.2, center.x + 18)
	draw_line(center + Vector2(6, -36), center + Vector2(10, 4), Color(1, 1, 1, 0.6), 2.0, true)
	draw_line(center + Vector2(-22, -16), center + Vector2(-16, 6), Color(1, 1, 1, 0.45), 1.6, true)
	draw_colored_polygon(K.ellipse(center + Vector2(8, -42), Vector2(16, 5), 12), Color(0.96, 0.98, 1.0))
	draw_circle(center + Vector2(-4, -10), 14.0, Color(t.accent_decoration_color, 0.1))


## A toppled crypt and a broken obelisk block a marsh cell.
func _draw_crypt_stone(cell: Vector2i, t: BattlefieldTheme) -> void:
	var center := (Vector2(cell) + Vector2(0.5, 0.66)) * cell_size
	var stone := Color(0.42, 0.42, 0.47)
	draw_colored_polygon(K.ellipse(center + Vector2(2, 12), Vector2(42, 11), 20), Color(0, 0, 0, 0.3))
	var tomb := PackedVector2Array([center + Vector2(-34, 10), center + Vector2(-34, -8), center + Vector2(10, -14),
		center + Vector2(16, 4), center + Vector2(14, 12)])
	K.body(self, tomb, stone, 1.0, 1.4, center.x + 2)
	var obelisk := PackedVector2Array([center + Vector2(14, 12), center + Vector2(16, -30), center + Vector2(22, -40),
		center + Vector2(30, -32), center + Vector2(32, 12)])
	K.body(self, obelisk, stone.darkened(0.12), 1.0, 1.4, center.x + 26)
	draw_line(center + Vector2(20, -20), center + Vector2(26, -8), stone.darkened(0.45), 1.6, true)
	draw_line(center + Vector2(-26, -4), center + Vector2(0, -8), t.decoration_color, 3.0, true)
	draw_circle(center + Vector2(23, -24), 2.5, t.accent_decoration_color)


func _draw_mushroom(pos: Vector2, color: Color, s: float) -> void:
	var stem := K.pts(pos, s, [Vector2(-2.2, 0), Vector2(2.2, 0), Vector2(1.8, -8), Vector2(-1.8, -8)])
	K.body(self, stem, Color(0.93, 0.88, 0.78), 1.0, s * 0.6)
	var cap := K.pts(pos, s, [Vector2(-8, -7), Vector2(-5, -13), Vector2(0, -15), Vector2(5, -13), Vector2(8, -7)])
	K.body(self, cap, color, 1.0, s * 0.6, pos.x + 3 * s)
	draw_circle(pos + Vector2(-3, -11) * s, 1.3 * s, Color(1, 1, 1, 0.85))
	draw_circle(pos + Vector2(2.5, -12.5) * s, 1.0 * s, Color(1, 1, 1, 0.85))


func _draw_bottom_edge(field: Vector2, t: BattlefieldTheme) -> void:
	# A hedge of bushes under the last lane frames the field.
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed * 13
	var x := -BASE_WIDTH
	while x < field.x + PATH_WIDTH:
		var r := rng.randf_range(10.0, 16.0)
		draw_circle(Vector2(x, field.y + 10 + r * 0.4), r, t.treeline.lightened(0.08))
		draw_circle(Vector2(x - r * 0.3, field.y + 6 + r * 0.4), r * 0.45, t.treeline.lightened(0.16))
		x += r * 1.3


# --- Orc warpath (right) ----------------------------------------------------------

func _draw_enemy_path(field: Vector2, t: BattlefieldTheme) -> void:
	var path_rect := Rect2(field.x, 0.0, PATH_WIDTH + SIDE_EXTENT, field.y)
	draw_polygon(PackedVector2Array([path_rect.position, Vector2(path_rect.end.x, 0), path_rect.end,
		Vector2(path_rect.position.x, path_rect.end.y)]), PackedColorArray([t.path_ground.lightened(0.05),
		t.path_ground.darkened(0.3), t.path_ground.darkened(0.35), t.path_ground]))
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed * 101
	# Ruts and pebbles along each lane hint where enemies will walk.
	for row in rows:
		var y := (row + 0.5) * cell_size.y
		for rut in [14.0, 26.0]:
			draw_line(Vector2(field.x, y + rut), Vector2(path_rect.end.x, y + rut), t.path_ground.darkened(0.3), 4.0)
		for i in 7:
			var p := Vector2(field.x + rng.randf_range(10, PATH_WIDTH + 200), y + rng.randf_range(-40, 46))
			draw_circle(p, rng.randf_range(1.5, 3.5), t.path_ground.lightened(rng.randf_range(0.1, 0.25)))
	# Bones scattered on the road.
	for i in 5:
		var p := Vector2(field.x + rng.randf_range(30, PATH_WIDTH - 20), rng.randf_range(20, field.y - 20))
		var dir := Vector2.from_angle(rng.randf_range(0, PI))
		draw_line(p - dir * 7, p + dir * 7, Color(0.9, 0.86, 0.75), 2.5, true)
		draw_circle(p - dir * 7, 2.2, Color(0.9, 0.86, 0.75))
		draw_circle(p + dir * 7, 2.2, Color(0.9, 0.86, 0.75))
	# Ominous glow from the enemy side.
	var glow_x := field.x + PATH_WIDTH
	for i in 5:
		draw_circle(Vector2(glow_x + 90.0, field.y * 0.5), 110.0 + i * 70.0, Color(t.enemy_glow, 0.045))
	# War banners and torches between the lanes.
	for row in range(0, rows + 1):
		var y := row * cell_size.y
		var x := field.x + PATH_WIDTH * 0.62 + (18.0 if row % 2 else -6.0)
		if row % 2 == 0:
			_draw_banner(Vector2(x, y + 8), t)
		else:
			_draw_torch(Vector2(x, y + 6), t)


func _draw_banner(foot: Vector2, t: BattlefieldTheme) -> void:
	K.stroke(self, foot, foot + Vector2(0, -74), 3.4, Color(0.35, 0.24, 0.15), 1.0, 1.0)
	var cloth := K.pts(foot, 1.0, [Vector2(1, -72), Vector2(26, -70), Vector2(22, -54), Vector2(27, -36),
		Vector2(13, -40), Vector2(1, -34)])
	K.body(self, cloth, t.enemy_glow.darkened(0.3), 1.0, 1.0, foot.x + 16)
	# Crude tusked-skull emblem.
	var c := foot + Vector2(13, -54)
	draw_circle(c, 5.5, Color(0.1, 0.08, 0.08))
	draw_circle(c + Vector2(-2, -1), 1.4, t.enemy_glow.lightened(0.3))
	draw_circle(c + Vector2(2, -1), 1.4, t.enemy_glow.lightened(0.3))
	draw_line(c + Vector2(-3, 4), c + Vector2(-4, 8), Color(0.95, 0.9, 0.8), 1.6)
	draw_line(c + Vector2(3, 4), c + Vector2(4, 8), Color(0.95, 0.9, 0.8), 1.6)
	K.ball(self, foot + Vector2(0, -75), 3.5, Color(0.85, 0.82, 0.7), 1.0, 0.8, false)


func _draw_torch(foot: Vector2, t: BattlefieldTheme) -> void:
	K.stroke(self, foot, foot + Vector2(0, -46), 3.6, Color(0.35, 0.24, 0.15), 1.0, 1.0)
	var bowl := K.pts(foot, 1.0, [Vector2(-7, -50), Vector2(7, -50), Vector2(4, -43), Vector2(-4, -43)])
	K.body(self, bowl, Color(0.3, 0.3, 0.33), 1.0, 1.0)
	var flame := foot + Vector2(0, -56)
	K.glow(self, flame, 34.0, Color(1.0, 0.5, 0.15), 1.0)
	draw_colored_polygon(PackedVector2Array([flame + Vector2(-7, 6), flame + Vector2(0, -14),
		flame + Vector2(7, 6)]), Color(1.0, 0.45, 0.1))
	draw_colored_polygon(PackedVector2Array([flame + Vector2(-3.5, 6), flame + Vector2(0, -6),
		flame + Vector2(3.5, 6)]), Color(1.0, 0.88, 0.4))


# --- Elven grove (left) -----------------------------------------------------------

func _draw_base(field: Vector2, t: BattlefieldTheme) -> void:
	var ground := Rect2(-BASE_WIDTH - SIDE_EXTENT, 0.0, BASE_WIDTH + SIDE_EXTENT, field.y)
	draw_polygon(PackedVector2Array([ground.position, Vector2(0, 0), Vector2(0, field.y),
		Vector2(ground.position.x, field.y)]), PackedColorArray([t.base_ground.darkened(0.3),
		t.base_ground.lightened(0.05), t.base_ground, t.base_ground.darkened(0.35)]))
	# Moss path the guardian spirits run along.
	for row in rows:
		var y := (row + 0.5) * cell_size.y + 22.0
		draw_line(Vector2(-BASE_WIDTH + 70, y), Vector2(-8, y), t.base_ground.lightened(0.1), 10.0, true)
	if base_style == &"castle":
		_draw_keep(field, t)
		_draw_castle_wall(field, t)
	elif base_style == &"fortress":
		_draw_mountain_gate(field, t)
		_draw_iron_rampart(field, t)
	elif base_style == &"warren":
		_draw_warren(field, t)
	elif base_style == &"crypt":
		_draw_crypt(field, t)
	else:
		_draw_ancient_tree(field, t)
		_draw_palisade(field, t)


# --- Human castle (left) ------------------------------------------------------------

const STONE := Color(0.6, 0.6, 0.62)
const KINGDOM_BLUE := Color(0.2, 0.36, 0.72)
const KINGDOM_GOLD := Color(0.95, 0.78, 0.3)


func _draw_keep(field: Vector2, _t: BattlefieldTheme) -> void:
	# A round keep tower filling the far left, with arrow slits and a banner.
	var x0 := -BASE_WIDTH - 20.0
	var tower := PackedVector2Array([Vector2(x0 - 40, -70), Vector2(x0 + 92, -70), Vector2(x0 + 92, field.y + 4),
		Vector2(x0 - 40, field.y + 4)])
	K.body(self, tower, STONE.darkened(0.1), 1.0, 1.0, x0 + 60.0, 0.1, 0.25)
	# Stone courses.
	var mortar := STONE.darkened(0.45)
	var y := -60.0
	var row := 0
	while y < field.y:
		draw_line(Vector2(x0 - 40, y), Vector2(x0 + 92, y), mortar, 1.5)
		var offset := 22.0 if row % 2 == 0 else 0.0
		var bx := x0 - 40.0 + offset
		while bx < x0 + 92.0:
			draw_line(Vector2(bx, y), Vector2(bx, y + 24.0), mortar, 1.2)
			bx += 44.0
		y += 24.0
		row += 1
	# Crenellations at the top.
	for i in 5:
		var merlon := Rect2(Vector2(x0 - 40 + i * 30.0, -92), Vector2(20, 24))
		draw_rect(merlon, STONE.darkened(0.05))
		draw_rect(merlon, K.INK, false, 1.5)
	# A lit arrow slit per lane.
	for lane in rows:
		var ly := (lane + 0.5) * cell_size.y
		var slit := Rect2(Vector2(x0 + 30, ly - 6), Vector2(8, 26))
		K.glow(self, slit.get_center(), 14.0, KINGDOM_GOLD, 0.7)
		draw_rect(slit, Color(0.12, 0.08, 0.05))
		draw_rect(Rect2(slit.position + Vector2(2, 4), Vector2(4, 18)), KINGDOM_GOLD.darkened(0.1))
	# Royal banner hanging from the top.
	var banner := PackedVector2Array([Vector2(x0 + 4, -60), Vector2(x0 + 52, -60), Vector2(x0 + 52, 60),
		Vector2(x0 + 28, 44), Vector2(x0 + 4, 60)])
	K.body(self, banner, KINGDOM_BLUE, 1.0, 1.0)
	draw_polyline(PackedVector2Array([Vector2(x0 + 4, 60), Vector2(x0 + 28, 44), Vector2(x0 + 52, 60)]),
		KINGDOM_GOLD, 3.0, true)
	_draw_crown(Vector2(x0 + 28, 0), 13.0)


func _draw_crown(center: Vector2, s: float) -> void:
	var crown := PackedVector2Array([center + Vector2(-s, s * 0.6), center + Vector2(-s, -s * 0.3),
		center + Vector2(-s * 0.5, s * 0.1), center + Vector2(0, -s * 0.8), center + Vector2(s * 0.5, s * 0.1),
		center + Vector2(s, -s * 0.3), center + Vector2(s, s * 0.6)])
	K.body(self, crown, KINGDOM_GOLD, 1.0, 0.8)
	for p in [center + Vector2(-s, -s * 0.3), center + Vector2(0, -s * 0.8), center + Vector2(s, -s * 0.3)]:
		draw_circle(p, s * 0.16, Color(0.95, 0.3, 0.3))


func _draw_castle_wall(field: Vector2, _t: BattlefieldTheme) -> void:
	# A low stone wall with merlons along the edge of the field, a gold-
	# trimmed blue pennant above each lane.
	var x := -30.0
	var wall := PackedVector2Array([Vector2(x - 12, -6), Vector2(x + 14, -6), Vector2(x + 14, field.y + 4),
		Vector2(x - 12, field.y + 4)])
	K.body(self, wall, STONE, 1.0, 1.0, x + 6.0, 0.12, 0.2)
	var y := 0.0
	while y < field.y:
		draw_line(Vector2(x - 12, y), Vector2(x + 14, y), STONE.darkened(0.4), 1.2)
		y += 18.0
	y = -14.0
	while y < field.y - 8.0:
		var merlon := Rect2(Vector2(x - 14, y), Vector2(30, 12))
		draw_rect(merlon, STONE.lightened(0.08))
		draw_rect(merlon, K.INK, false, 1.4)
		y += 36.0
	for lane in rows:
		var foot := Vector2(x - 44.0, (lane + 0.5) * cell_size.y + 30.0)
		K.stroke(self, foot, foot + Vector2(0, -58), 2.5, Color(0.5, 0.38, 0.25), 1.0, 0.8)
		var flag := PackedVector2Array([foot + Vector2(1, -58), foot + Vector2(26, -52), foot + Vector2(1, -44)])
		K.body(self, flag, KINGDOM_BLUE, 1.0, 0.7)
		draw_line(foot + Vector2(1, -51), foot + Vector2(20, -51), KINGDOM_GOLD, 1.6)


# --- Dwarf fortress (left) -----------------------------------------------------------

const GRANITE := Color(0.46, 0.44, 0.42)
const DWARF_BRONZE := Color(0.8, 0.52, 0.24)
const DWARF_RUNE := Color(0.45, 0.85, 1.0)


func _draw_mountain_gate(field: Vector2, _t: BattlefieldTheme) -> void:
	# A cliff face with a carved gate: square pillars, a lintel with runes,
	# braziers glowing on both sides.
	var x0 := -BASE_WIDTH - 40.0
	var cliff := PackedVector2Array([Vector2(x0 - 60, -120), Vector2(x0 + 70, -96), Vector2(x0 + 104, -40),
		Vector2(x0 + 110, field.y + 4), Vector2(x0 - 60, field.y + 4)])
	K.body(self, cliff, GRANITE.darkened(0.15), 1.0, 1.0, x0 + 70.0, 0.08, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for i in 14:
		var p := Vector2(x0 + rng.randf_range(-40, 90), rng.randf_range(-90, field.y - 10))
		draw_line(p, p + Vector2(rng.randf_range(-14, 14), rng.randf_range(8, 22)), GRANITE.darkened(0.45), 1.4, true)
	var mid := field.y * 0.5
	var gate := Rect2(Vector2(x0 + 4, mid - 90), Vector2(70, 180))
	draw_rect(gate, Color(0.08, 0.06, 0.05))
	for px in [gate.position.x - 14, gate.end.x]:
		var pillar := Rect2(Vector2(px, gate.position.y - 10), Vector2(14, gate.size.y + 10))
		draw_rect(pillar, GRANITE.lightened(0.08))
		draw_rect(pillar, K.INK, false, 1.4)
	var lintel := Rect2(Vector2(gate.position.x - 20, gate.position.y - 30), Vector2(gate.size.x + 40, 22))
	draw_rect(lintel, GRANITE.lightened(0.12))
	draw_rect(lintel, K.INK, false, 1.6)
	for i in 5:
		var c := lintel.position + Vector2(16 + i * 18, 11)
		draw_line(c + Vector2(0, -6), c + Vector2(0, 6), DWARF_RUNE, 2.0)
		draw_line(c + Vector2(-4, -2), c + Vector2(4, 3), DWARF_RUNE, 2.0)
	# Bronze doors, half open.
	for side in [0, 1]:
		var door := Rect2(Vector2(gate.position.x + side * 40, gate.position.y + 6), Vector2(30, gate.size.y - 6))
		draw_rect(door, DWARF_BRONZE.darkened(0.25))
		for y in range(int(door.position.y) + 14, int(door.end.y), 26):
			draw_line(Vector2(door.position.x, y), Vector2(door.end.x, y), DWARF_BRONZE.darkened(0.5), 2.0)
		draw_rect(door, K.INK, false, 1.4)
	for by in [gate.position.y - 50, gate.end.y + 20]:
		var brazier := Vector2(gate.end.x + 30, by)
		draw_rect(Rect2(brazier + Vector2(-8, 0), Vector2(16, 10)), Color(0.3, 0.28, 0.28))
		K.glow(self, brazier + Vector2(0, -6), 18.0, Color(1.0, 0.55, 0.2), 1.0)
		draw_colored_polygon(PackedVector2Array([brazier + Vector2(-6, 0), brazier + Vector2(0, -14),
			brazier + Vector2(6, 0)]), Color(1.0, 0.7, 0.3))


func _draw_iron_rampart(field: Vector2, _t: BattlefieldTheme) -> void:
	# An iron-plated rampart along the field edge, a bronze rune shield
	# above each lane.
	var x := -30.0
	var wall := PackedVector2Array([Vector2(x - 12, -6), Vector2(x + 14, -6), Vector2(x + 14, field.y + 4),
		Vector2(x - 12, field.y + 4)])
	K.body(self, wall, Color(0.4, 0.42, 0.46), 1.0, 1.0, x + 6.0, 0.25, 0.2)
	var y := 6.0
	while y < field.y:
		draw_line(Vector2(x - 12, y), Vector2(x + 14, y), Color(0.25, 0.26, 0.3), 1.4)
		draw_circle(Vector2(x - 6, y - 4), 1.6, Color(0.7, 0.72, 0.78))
		draw_circle(Vector2(x + 8, y - 4), 1.6, Color(0.7, 0.72, 0.78))
		y += 22.0
	for lane in rows:
		var c := Vector2(x - 48.0, (lane + 0.5) * cell_size.y - 4.0)
		var shield := PackedVector2Array([c + Vector2(-12, -14), c + Vector2(12, -14), c + Vector2(12, 4),
			c + Vector2(0, 14), c + Vector2(-12, 4)])
		K.body(self, shield, DWARF_BRONZE, 1.0, 0.8, c.x + 6.0)
		draw_line(c + Vector2(0, -9), c + Vector2(0, 7), DWARF_RUNE, 2.0)
		draw_line(c + Vector2(-5, -4), c + Vector2(5, 2), DWARF_RUNE, 2.0)


# --- Goblin warren (left) ---------------------------------------------------------

func _draw_warren(field: Vector2, _t: BattlefieldTheme) -> void:
	# A hillside burrow: a round tunnel mouth propped up with planks, junk
	# heaps, a crooked chimney, and a fence of scrap along the field edge.
	var x0 := -BASE_WIDTH - 30.0
	var hill := PackedVector2Array([Vector2(x0 - 60, -40), Vector2(x0 + 40, -90), Vector2(x0 + 110, -30),
		Vector2(x0 + 120, field.y + 4), Vector2(x0 - 60, field.y + 4)])
	K.body(self, hill, Color(0.42, 0.4, 0.22), 1.0, 1.0, x0 + 80.0, 0.1, 0.25)
	var mid := field.y * 0.5
	draw_circle(Vector2(x0 + 40, mid), 62.0, Color(0.3, 0.22, 0.12))
	draw_circle(Vector2(x0 + 40, mid), 52.0, Color(0.06, 0.04, 0.03))
	for i in 5:
		var a := PI * (0.9 + i * 0.3)
		var p := Vector2(x0 + 40, mid) + Vector2.from_angle(a) * 57.0
		draw_line(p - Vector2.from_angle(a + PI * 0.5) * 14.0, p + Vector2.from_angle(a + PI * 0.5) * 14.0,
			Color(0.55, 0.38, 0.2), 7.0)
	for eye in [Vector2(-12, -8), Vector2(10, 14), Vector2(-4, 30)]:
		var c := Vector2(x0 + 40, mid) + (eye as Vector2)
		draw_circle(c, 2.4, Color(1.0, 0.85, 0.2))
		draw_circle(c + Vector2(7, 0), 2.4, Color(1.0, 0.85, 0.2))
	draw_rect(Rect2(Vector2(x0 + 70, -70), Vector2(10, 40)), Color(0.4, 0.3, 0.25))
	for i in 3:
		draw_circle(Vector2(x0 + 76 + i * 6, -78 - i * 12), 6.0 + i * 3.0, Color(0.55, 0.55, 0.4, 0.45 - i * 0.1))
	var x := -30.0
	var y := -6.0
	var k := 0
	while y < field.y:
		var plank := Rect2(Vector2(x - 10 + (k % 2) * 4, y), Vector2(20, 26))
		draw_rect(plank, Color(0.5, 0.35, 0.2).darkened(0.08 * (k % 3)))
		draw_rect(plank, K.INK, false, 1.2)
		if k % 3 == 1:
			draw_circle(plank.get_center(), 3.0, Color(0.6, 0.38, 0.22))
		y += 24.0
		k += 1


# --- Undead crypt (left) ----------------------------------------------------------

func _draw_crypt(field: Vector2, _t: BattlefieldTheme) -> void:
	# A crumbling mausoleum with violet witch-light, and a row of leaning
	# gravestones along the field edge.
	var x0 := -BASE_WIDTH - 40.0
	var tomb := PackedVector2Array([Vector2(x0 - 50, -40), Vector2(x0 + 30, -110), Vector2(x0 + 110, -40),
		Vector2(x0 + 100, field.y + 4), Vector2(x0 - 50, field.y + 4)])
	K.body(self, tomb, Color(0.36, 0.34, 0.42), 1.0, 1.0, x0 + 70.0, 0.08, 0.3)
	var mid := field.y * 0.5
	var door := Rect2(Vector2(x0 + 4, mid - 80), Vector2(64, 160))
	draw_rect(door, Color(0.05, 0.03, 0.08))
	K.glow(self, door.get_center(), 60.0, Color(0.6, 0.3, 1.0), 0.8)
	for px in [door.position.x - 12, door.end.x]:
		draw_rect(Rect2(Vector2(px, door.position.y - 8), Vector2(12, door.size.y + 8)), Color(0.5, 0.48, 0.56))
	K.ball(self, Vector2(door.get_center().x, door.position.y - 24), 12.0, Color(0.88, 0.86, 0.8), 1.0, 1.0, true)
	for ex in [-4.5, 4.5]:
		draw_circle(Vector2(door.get_center().x + ex, door.position.y - 25), 3.0, Color(0.55, 1.0, 0.7))
	for lane in rows:
		var foot := Vector2(-34.0, (lane + 0.5) * cell_size.y + 30.0)
		var stone := PackedVector2Array([foot + Vector2(-10, 0), foot + Vector2(10, 0), foot + Vector2(10, -26),
			foot + Vector2(0, -34), foot + Vector2(-10, -26)])
		K.body(self, stone, Color(0.5, 0.5, 0.56), 1.0, 0.8, foot.x + 4.0)
		draw_line(foot + Vector2(0, -26), foot + Vector2(0, -12), Color(0.3, 0.3, 0.36), 2.0)
		draw_line(foot + Vector2(-5, -21), foot + Vector2(5, -21), Color(0.3, 0.3, 0.36), 2.0)


func _draw_ancient_tree(field: Vector2, t: BattlefieldTheme) -> void:
	var x0 := -BASE_WIDTH + 4.0
	var bark := t.base_structure.darkened(0.15)
	var trunk := PackedVector2Array([Vector2(x0 - 30, -60), Vector2(x0 + 64, -60), Vector2(x0 + 58, field.y * 0.3),
		Vector2(x0 + 66, field.y * 0.7), Vector2(x0 + 84, field.y + 4), Vector2(x0 - 30, field.y + 4)])
	K.body(self, trunk, bark, 1.0, 1.0, x0 + 40.0, 0.1, 0.2)
	var groove := bark.darkened(0.45)
	for gx in [x0 + 8.0, x0 + 26.0, x0 + 46.0]:
		var line := PackedVector2Array()
		for i in 12:
			var y := -60.0 + i * (field.y + 64.0) / 11.0
			line.append(Vector2(gx + sin(i * 1.3 + gx) * 4.0 + (y / field.y) * 8.0, y))
		draw_polyline(line, groove, 2.0, true)
	# Roots spreading over the ground.
	for root in [[Vector2(x0 + 60, field.y * 0.8), Vector2(x0 + 110, field.y - 6)],
			[Vector2(x0 + 70, field.y - 20), Vector2(x0 + 128, field.y + 4)]]:
		K.stroke(self, root[0], root[1], 9.0, bark, 1.0, 1.0)
	# A glowing rune for each lane.
	for row in rows:
		var y := (row + 0.5) * cell_size.y
		var rune := Vector2(x0 + 22.0, y + 34.0)
		K.glow(self, rune, 16.0, t.base_glow, 1.0)
		# Elven leaf rune: a stem with two pairs of branches.
		var rune_color := t.base_glow.lightened(0.3)
		draw_line(rune + Vector2(0, -9), rune + Vector2(0, 9), rune_color, 2.0, true)
		for branch_y in [-5.0, 1.0]:
			draw_line(rune + Vector2(0, branch_y + 3), rune + Vector2(-5, branch_y - 1), rune_color, 2.0, true)
			draw_line(rune + Vector2(0, branch_y + 3), rune + Vector2(5, branch_y - 1), rune_color, 2.0, true)
		draw_circle(rune + Vector2(0, -10), 1.8, rune_color)
	# Leafy canopy at the top.
	for c in [Vector2(x0 - 10, -40), Vector2(x0 + 30, -54), Vector2(x0 + 70, -36)]:
		draw_circle(c, 30.0, t.treeline.lightened(0.12))
		draw_circle(c + Vector2(-8, -8), 14.0, t.treeline.lightened(0.2))


func _draw_palisade(field: Vector2, t: BattlefieldTheme) -> void:
	# Living-wood stakes bound with vines guard the edge of the grove.
	var stake_x := -24.0
	const STAKE_HEIGHT := 44.0
	var y := 2.0
	var wood := t.base_structure.lightened(0.05)
	while y + STAKE_HEIGHT <= field.y + 4.0:
		var stake := K.pts(Vector2(stake_x, y), 1.0, [Vector2(-8, 44), Vector2(-8, 10), Vector2(0, -6),
			Vector2(8, 10), Vector2(8, 44)])
		K.body(self, stake, wood, 1.0, 0.8, stake_x + 3.0)
		y += 36.0
	# Vine with leaves winding down the palisade.
	var vine := PackedVector2Array()
	for i in 40:
		var vy := i * field.y / 39.0
		vine.append(Vector2(stake_x + sin(i * 0.9) * 7.0, vy))
	draw_polyline(vine, Color(0.18, 0.4, 0.2), 2.4, true)
	for i in range(1, 40, 3):
		var p := vine[i]
		var leaf := K.pts(p, 1.0, [Vector2(0, 0), Vector2(6, -4), Vector2(9, 1), Vector2(4, 3)])
		K.fill(self, leaf, Color(0.3, 0.6, 0.3))
