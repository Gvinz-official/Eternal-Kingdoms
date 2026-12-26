class_name AmbientParticles
extends Node2D
## Weather and life over the battlefield, chosen by the battlefield's terrain:
## falling leaves and fireflies in the forest, embers over the ash plains,
## snow in the mountains, glowing spores in the caves, mist and wisps over the
## marsh. Every particle's position is a function of time (no per-particle
## state), so it is cheap; the count halves and the mist goes with the "low"
## graphics quality.

## Area covered, in the field's coordinates (a margin around the grid).
@export var area: Rect2 = Rect2(-150, -140, 1300, 760)
@export var battlefield_theme: BattlefieldTheme:
	set(value):
		battlefield_theme = value
		_build()

enum Kind { LEAF, FIREFLY, EMBER, ASH, SNOW, SPORE, MOTE, MIST, POLLEN }

var _layers: Array = []  # [kind, count, color]
var _seeds: PackedFloat32Array = []
var _time := 0.0
var _low := false


func _ready() -> void:
	z_index = 6
	var progression := get_node_or_null(^"/root/ProgressionManager")
	if progression != null:
		progression.settings_changed.connect(_apply_quality)
		_apply_quality()
	_build()


func _apply_quality() -> void:
	var progression := get_node_or_null(^"/root/ProgressionManager")
	_low = progression != null and progression.is_low_quality()


## Layers for the current theme (kind, count, colour).
static func layers_for(theme: BattlefieldTheme) -> Array:
	if theme == null:
		return []
	var accent := theme.accent_decoration_color
	match theme.terrain_style:
		"forest":
			return [[Kind.LEAF, 14, theme.decoration_color.lerp(Color(0.9, 0.7, 0.3), 0.4)],
				[Kind.FIREFLY, 16, Color(0.75, 1.0, 0.6)], [Kind.MIST, 5, Color(0.8, 0.95, 0.9)]]
		"plains":
			return [[Kind.POLLEN, 30, Color(1.0, 0.95, 0.7)], [Kind.LEAF, 6, Color(0.85, 0.7, 0.35)]]
		"hills":
			return [[Kind.ASH, 30, Color(0.75, 0.55, 0.5)], [Kind.EMBER, 8, theme.enemy_glow]]
		"wasteland":
			return [[Kind.EMBER, 34, Color(1.0, 0.55, 0.2)], [Kind.ASH, 24, Color(0.55, 0.52, 0.52)]]
		"mountains":
			return [[Kind.SNOW, 46, Color(0.95, 0.97, 1.0)], [Kind.MIST, 4, Color(0.9, 0.93, 1.0)]]
		"caves":
			return [[Kind.MOTE, 30, Color(0.95, 0.85, 0.6)], [Kind.SPORE, 16, accent]]
		"swamp":
			return [[Kind.MIST, 9, Color(0.75, 0.82, 0.9)], [Kind.FIREFLY, 14, accent], [Kind.SPORE, 8, Color(0.7, 0.9, 0.6)]]
		"frost":
			return [[Kind.SNOW, 80, Color(0.95, 0.98, 1.0)], [Kind.MIST, 6, Color(0.85, 0.92, 1.0)]]
		"citadel":
			return [[Kind.EMBER, 30, theme.enemy_glow.lightened(0.2)], [Kind.ASH, 30, Color(0.5, 0.47, 0.47)]]
	return []


func _build() -> void:
	_layers = layers_for(battlefield_theme)
	var total := 0
	for layer: Array in _layers:
		total += int(layer[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + (battlefield_theme.decoration_seed if battlefield_theme != null else 0)
	_seeds.resize(total * 4)
	for i in _seeds.size():
		_seeds[i] = rng.randf()
	set_process(not _layers.is_empty())
	queue_redraw()


func get_particle_count() -> int:
	return _seeds.size() / 4


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var index := 0
	for layer: Array in _layers:
		var kind: int = layer[0]
		var count: int = layer[1]
		var color: Color = layer[2]
		for i in count:
			var base := (index + i) * 4
			if _low and i % 2 == 1:
				continue
			if _low and kind == Kind.MIST:
				continue
			_draw_particle(kind, color, _seeds[base], _seeds[base + 1], _seeds[base + 2], _seeds[base + 3])
		index += count


func _draw_particle(kind: int, color: Color, sx: float, sy: float, sp: float, ph: float) -> void:
	var w := area.size.x
	var h := area.size.y
	var o := area.position
	var t := _time
	match kind:
		Kind.LEAF:
			var speed := 18.0 + sp * 22.0
			var p := o + Vector2(fposmod(sx * w + t * (14.0 + sp * 10.0) + sin(t * 0.9 + ph * TAU) * 30.0, w),
				fposmod(sy * h + t * speed, h))
			var angle := t * (1.5 + sp * 2.0) + ph * TAU
			draw_set_transform(p, angle, Vector2(1.0, 0.45 + 0.4 * absf(sin(angle))))
			draw_circle(Vector2.ZERO, 4.0, Color(color, 0.75))
			draw_line(Vector2(-4, 0), Vector2(4, 0), Color(color.darkened(0.4), 0.7), 1.0)
			draw_set_transform(Vector2.ZERO)
		Kind.FIREFLY:
			var p := o + Vector2(fposmod(sx * w + sin(t * (0.3 + sp * 0.4) + ph * TAU) * 60.0, w),
				sy * h * 0.9 + h * 0.05 + cos(t * (0.4 + sp * 0.3) + ph * TAU) * 30.0)
			var pulse := 0.5 + 0.5 * sin(t * (1.6 + sp * 2.5) + ph * TAU)
			draw_circle(p, 9.0, Color(color, 0.06 * pulse))
			draw_circle(p, 4.0, Color(color, 0.22 * pulse))
			draw_circle(p, 1.6, Color(1, 1, 1, 0.5 + 0.5 * pulse))
		Kind.EMBER:
			var rise := 22.0 + sp * 40.0
			var y := h - fposmod(sy * h + t * rise, h)
			var p := o + Vector2(fposmod(sx * w + sin(t * 1.3 + ph * TAU) * 16.0 + t * 6.0, w), y)
			var life := y / h
			var a := clampf(life * 1.4, 0.0, 1.0) * (0.6 + 0.4 * sin(t * 6.0 + ph * 20.0))
			draw_circle(p, 4.0, Color(color, 0.12 * a))
			draw_circle(p, 1.6 + sp, Color(color.lightened(0.3), 0.85 * a))
		Kind.ASH:
			var p := o + Vector2(fposmod(sx * w + t * (20.0 + sp * 18.0), w),
				fposmod(sy * h + t * (8.0 + sp * 8.0) + sin(t + ph * TAU) * 10.0, h))
			draw_rect(Rect2(p, Vector2(2.2, 1.6) * (0.8 + sp)), Color(color, 0.45))
		Kind.SNOW:
			var fall := 30.0 + sp * 45.0
			var p := o + Vector2(fposmod(sx * w + t * (18.0 + sp * 20.0) + sin(t * 1.1 + ph * TAU) * 14.0, w),
				fposmod(sy * h + t * fall, h))
			draw_circle(p, 1.2 + sp * 2.0, Color(color, 0.55 + 0.35 * sp))
		Kind.SPORE:
			var p := o + Vector2(fposmod(sx * w + sin(t * 0.25 + ph * TAU) * 40.0, w),
				h - fposmod(sy * h + t * (6.0 + sp * 8.0), h) + o.y * 0.0)
			var pulse := 0.5 + 0.5 * sin(t * 2.0 + ph * TAU)
			draw_circle(p, 6.0, Color(color, 0.08 * pulse))
			draw_circle(p, 2.0, Color(color, 0.7 * pulse))
		Kind.MOTE:
			var p := o + Vector2(fposmod(sx * w + sin(t * 0.2 + ph * TAU) * 50.0 + t * 3.0, w),
				fposmod(sy * h + cos(t * 0.17 + ph * TAU) * 40.0, h))
			draw_circle(p, 1.1 + sp, Color(color, 0.25 + 0.25 * sin(t + ph * TAU)))
		Kind.MIST:
			var p := o + Vector2(fposmod(sx * w + t * (6.0 + sp * 8.0), w + 400.0) - 200.0, sy * h)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.28))
			draw_circle(Vector2.ZERO, 120.0 + sp * 90.0, Color(color, 0.045))
			draw_circle(Vector2.ZERO, 70.0 + sp * 50.0, Color(color, 0.04))
			draw_set_transform(Vector2.ZERO)
		Kind.POLLEN:
			var p := o + Vector2(fposmod(sx * w + t * (10.0 + sp * 12.0) + sin(t * 0.7 + ph * TAU) * 24.0, w),
				fposmod(sy * h + sin(t * 0.5 + ph * TAU) * 30.0 - t * 4.0, h))
			draw_circle(p, 1.4 + sp, Color(color, 0.5 + 0.3 * sin(t * 2.0 + ph * TAU)))
