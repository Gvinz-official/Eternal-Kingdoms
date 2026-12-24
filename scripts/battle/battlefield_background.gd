@tool
class_name BattlefieldBackground
extends Node2D
## Draws the battlefield terrain around and under the grid from a
## [BattlefieldTheme]: lanes, the defender base on the left, the enemy path on
## the right and deterministic decorations. Drawn once, not every frame.
## Shares its origin with the GridManager (top-left of cell (0, 0)).

const BASE_WIDTH := 150.0
const PATH_WIDTH := 190.0
const BACKDROP_EXTENT := 3000.0

@export var battlefield_theme: BattlefieldTheme:
	set(value):
		battlefield_theme = value
		queue_redraw()
@export var columns: int = GridManager.COLUMNS
@export var rows: int = GridManager.ROWS
@export var cell_size: Vector2 = Vector2(104, 112):
	set(value):
		cell_size = value
		queue_redraw()


func _draw() -> void:
	if battlefield_theme == null:
		return
	var t := battlefield_theme
	var field := Vector2(columns * cell_size.x, rows * cell_size.y)

	# Backdrop covering any screen aspect ratio.
	draw_rect(Rect2(Vector2.ONE * -BACKDROP_EXTENT, Vector2.ONE * BACKDROP_EXTENT * 2.0), t.backdrop)
	_draw_treeline(field, t)
	_draw_enemy_path(field, t)
	_draw_lanes(field, t)
	_draw_base(field, t)
	_draw_decorations(field, t)


func _draw_treeline(field: Vector2, t: BattlefieldTheme) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed * 7919
	var x := -BASE_WIDTH - 200.0
	while x < field.x + PATH_WIDTH + 200.0:
		var height := rng.randf_range(70.0, 150.0)
		var width := rng.randf_range(50.0, 90.0)
		var color := t.treeline.lightened(rng.randf_range(0.0, 0.08))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - width * 0.5, 6), Vector2(x, -height), Vector2(x + width * 0.5, 6),
		]), color)
		x += width * 0.55
	draw_rect(Rect2(-BASE_WIDTH - 200.0, -4.0, field.x + BASE_WIDTH + PATH_WIDTH + 400.0, 10.0),
		t.treeline.darkened(0.3))


func _draw_enemy_path(field: Vector2, t: BattlefieldTheme) -> void:
	var path_rect := Rect2(field.x, 0.0, PATH_WIDTH + 400.0, field.y)
	draw_rect(path_rect, t.path_ground)
	# Ruts along each lane hint where enemies will walk.
	for row in rows:
		var y := (row + 0.5) * cell_size.y
		draw_line(Vector2(field.x, y + 18), Vector2(field.x + PATH_WIDTH + 400.0, y + 18),
			t.path_ground.darkened(0.25), 6.0)
	# Ominous glow from the enemy side.
	var glow_x := field.x + PATH_WIDTH
	for i in 4:
		draw_circle(Vector2(glow_x + 60.0, field.y * 0.5), 120.0 + i * 70.0,
			Color(t.enemy_glow, 0.05))


func _draw_lanes(field: Vector2, t: BattlefieldTheme) -> void:
	for row in rows:
		for column in columns:
			var rect := Rect2(Vector2(column, row) * cell_size, cell_size)
			var color := t.lane_light if (row + column) % 2 == 0 else t.lane_dark
			draw_rect(rect, color)
			# Soft top highlight gives each tile a little volume.
			draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), Color(1, 1, 1, 0.04))
	for row in range(1, rows):
		var y := row * cell_size.y
		draw_line(Vector2(0, y), Vector2(field.x, y), t.lane_separator, 2.0)
	draw_rect(Rect2(Vector2.ZERO, field), t.lane_separator, false, 3.0)


func _draw_base(field: Vector2, t: BattlefieldTheme) -> void:
	draw_rect(Rect2(-BASE_WIDTH - 400.0, 0.0, BASE_WIDTH + 400.0, field.y), t.base_ground)
	# Living-wood palisade guarding the grove.
	var stake_x := -26.0
	const STAKE_HEIGHT := 42.0
	var y := 4.0
	while y + STAKE_HEIGHT <= field.y:
		var top := Vector2(stake_x, y - 10.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(stake_x - 8, y + 26), top, Vector2(stake_x + 8, y + 26),
		]), t.base_structure.lightened(0.1))
		draw_rect(Rect2(stake_x - 8, y + 24, 16, 18), t.base_structure)
		y += 38.0
	# Ancient tree trunk with glowing runes.
	var trunk := Rect2(-BASE_WIDTH + 6.0, -40.0, 62.0, field.y + 40.0)
	draw_rect(trunk, t.base_structure.darkened(0.25))
	draw_rect(Rect2(trunk.position + Vector2(10, 0), Vector2(10, trunk.size.y)),
		t.base_structure.darkened(0.1))
	for row in rows:
		var rune := Vector2(trunk.get_center().x, (row + 0.5) * cell_size.y)
		draw_circle(rune, 14.0, Color(t.base_glow, 0.18))
		draw_colored_polygon(PackedVector2Array([
			rune + Vector2(0, -8), rune + Vector2(5, 0), rune + Vector2(0, 8), rune + Vector2(-5, 0),
		]), t.base_glow)


func _draw_decorations(field: Vector2, t: BattlefieldTheme) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.decoration_seed
	for i in t.decoration_count:
		# Decorations sit on tile edges so unit silhouettes stay readable.
		var column := rng.randi_range(0, columns)
		var row := rng.randi_range(0, rows - 1)
		var pos := Vector2(column * cell_size.x + rng.randf_range(-10, 10),
			row * cell_size.y + rng.randf_range(12, cell_size.y - 12))
		pos.x = clampf(pos.x, 6.0, field.x - 6.0)
		if rng.randf() < 0.18:
			_draw_mushroom(pos, t.accent_decoration_color, rng.randf_range(0.7, 1.1))
		else:
			_draw_grass(pos, t.decoration_color.darkened(rng.randf_range(0.0, 0.3)))


func _draw_grass(pos: Vector2, color: Color) -> void:
	for blade in [-5.0, 0.0, 5.0]:
		draw_line(pos, pos + Vector2(blade * 0.8, -9.0 - absf(blade)), color, 2.0, true)


func _draw_mushroom(pos: Vector2, color: Color, s: float) -> void:
	draw_rect(Rect2(pos + Vector2(-2, -8) * s, Vector2(4, 8) * s), Color(0.9, 0.85, 0.75))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-8, -7) * s, pos + Vector2(0, -15) * s, pos + Vector2(8, -7) * s,
	]), color)
	draw_circle(pos + Vector2(-2, -10) * s, 1.4 * s, Color(1, 1, 1, 0.8))
