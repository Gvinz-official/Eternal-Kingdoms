class_name VisualEffect
extends Node2D
## Short procedural effect (pooled by CombatManager): bursts, heals, splash,
## arcane pillars, summons, boss slams and roars. Effects are translucent and
## brief so they never hide the field.

signal finished(effect: VisualEffect)

enum Kind { BURST, HEAL, SPLASH, PILLAR, SUMMON, SLAM, ROAR, BLOOD_MARK, BLOOD_RAIN, ERUPTION, FLAME, CHARGE, RUSH }

const DURATIONS := {
	Kind.BURST: 0.35, Kind.HEAL: 0.7, Kind.SPLASH: 0.35, Kind.PILLAR: 0.45,
	Kind.SUMMON: 0.55, Kind.SLAM: 0.5, Kind.ROAR: 0.8, Kind.BLOOD_MARK: 1.0, Kind.BLOOD_RAIN: 0.5, Kind.ERUPTION: 0.6, Kind.FLAME: 0.55, Kind.CHARGE: 0.45, Kind.RUSH: 0.5,
}

var kind: Kind = Kind.BURST
var color: Color = Color.WHITE
var size: float = 40.0
var _time: float = 0.0
var _duration: float = 0.4


## [param duration] overrides the kind's usual length (used by telegraphs
## that must last exactly as long as the attack's warning).
func play(effect_kind: Kind, global_pos: Vector2, effect_color: Color, effect_size: float,
		duration := -1.0) -> void:
	kind = effect_kind
	color = effect_color
	size = effect_size
	global_position = global_pos
	_time = 0.0
	_duration = duration if duration > 0.0 else DURATIONS[kind]
	z_index = 2 if kind in [Kind.SLAM, Kind.BLOOD_RAIN, Kind.ERUPTION, Kind.FLAME] else 0
	set_process(true)
	queue_redraw()


func get_progress() -> float:
	return clampf(_time / _duration, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	if _time >= _duration:
		set_process(false)
		finished.emit(self)
		return
	queue_redraw()


func _draw() -> void:
	var t := get_progress()
	var fade := 1.0 - t
	match kind:
		Kind.BURST:
			draw_arc(Vector2.ZERO, size * (0.3 + t * 0.7), 0.0, TAU, 28, Color(color, fade), 4.0 * fade + 1.0)
			for i in 6:
				var dir := Vector2.from_angle(i * TAU / 6.0)
				draw_line(dir * size * 0.3 * (1.0 + t), dir * size * (0.6 + t * 0.6), Color(color, fade), 2.0)
		Kind.HEAL:
			for i in 3:
				var p := Vector2((i - 1) * 14.0, -t * 34.0 - i * 6.0)
				var a := Color(color, fade)
				draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), a, 3.0)
				draw_line(p + Vector2(0, -5), p + Vector2(0, 5), a, 3.0)
		Kind.SPLASH:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, size * (0.4 + t * 0.6), Color(color, 0.35 * fade))
			draw_arc(Vector2.ZERO, size * (0.4 + t * 0.6), 0.0, TAU, 32, Color(color, fade), 3.0)
			draw_set_transform(Vector2.ZERO)
		Kind.PILLAR:
			var width := 22.0 * (1.0 - t * 0.6)
			draw_rect(Rect2(-width * 0.5, -150.0, width, 160.0), Color(color, 0.45 * fade))
			draw_rect(Rect2(-width * 0.18, -150.0, width * 0.36, 160.0), Color(1, 1, 1, 0.7 * fade))
			draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, 26.0 + t * 12.0, Color(color, 0.5 * fade))
			draw_set_transform(Vector2.ZERO)
		Kind.SUMMON:
			for i in 8:
				var angle := i * TAU / 8.0 + t * 2.0
				var p := Vector2.from_angle(angle) * size * (0.2 + t * 0.8) + Vector2(0, -20.0 - t * 20.0)
				draw_circle(p, 4.0 * fade + 1.0, Color(color, fade))
			draw_circle(Vector2(0, -20), size * 0.5 * fade, Color(color, 0.25 * fade))
		Kind.SLAM:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, size * (0.3 + t * 0.7), Color(color, 0.3 * fade))
			draw_arc(Vector2.ZERO, size * (0.3 + t * 0.7), 0.0, TAU, 40, Color(color, fade), 6.0)
			draw_set_transform(Vector2.ZERO)
			for i in 7:
				var x := (i - 3) * size * 0.28
				draw_line(Vector2(x, 0), Vector2(x * 1.2, -20.0 * fade - 6.0), Color(color.darkened(0.3), fade), 3.0)
		Kind.ROAR:
			for i in 3:
				var r := size * (0.3 + t + i * 0.25)
				draw_arc(Vector2.ZERO, r, -PI * 0.85, -PI * 0.15, 20, Color(color, fade * (1.0 - i * 0.25)), 4.0)
		Kind.BLOOD_MARK:
			# A rune circle that tightens and brightens until the strike lands.
			var pulse := 0.5 + 0.5 * sin(_time * 18.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, size, Color(color, 0.12 + 0.18 * t))
			draw_arc(Vector2.ZERO, size, 0.0, TAU, 40, Color(color, 0.5 + 0.4 * t), 3.0)
			draw_arc(Vector2.ZERO, size * (1.0 - 0.55 * t), 0.0, TAU, 32, Color(color.lightened(0.3), 0.4 + 0.5 * pulse), 2.0)
			for i in 6:
				var angle := i * TAU / 6.0 + _time * 1.5
				var p := Vector2.from_angle(angle) * size * 0.78
				draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color(color, 0.7), 2.0)
			draw_set_transform(Vector2.ZERO)
		Kind.BLOOD_RAIN:
			# Crimson bolts hammering down, then a splash on the ground.
			for i in 7:
				var x := (i - 3) * size * 0.26 + sin(i * 2.3) * 6.0
				var drop := minf(t * 2.2 - i * 0.05, 1.0)
				if drop > 0.0:
					var y := -160.0 + drop * 160.0
					draw_line(Vector2(x + 10, y - 34), Vector2(x, y), Color(color, fade), 4.0)
					draw_line(Vector2(x + 10, y - 34), Vector2(x, y), Color(1, 0.85, 0.8, 0.6 * fade), 1.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, size * (0.5 + t * 0.6), Color(color, 0.35 * fade))
			draw_arc(Vector2.ZERO, size * (0.5 + t * 0.6), 0.0, TAU, 36, Color(color, fade), 4.0)
			draw_set_transform(Vector2.ZERO)
		Kind.ERUPTION:
			# A fountain of lava from the ground, then falling embers.
			var height := 120.0 * sin(minf(t * 1.6, 1.0) * PI * 0.5)
			var width := size * (0.5 + 0.3 * t)
			draw_colored_polygon(PackedVector2Array([Vector2(-width, 0), Vector2(-width * 0.25, -height),
				Vector2(width * 0.25, -height), Vector2(width, 0)]), Color(color, 0.55 * fade))
			draw_colored_polygon(PackedVector2Array([Vector2(-width * 0.45, 0), Vector2(0, -height * 0.85),
				Vector2(width * 0.45, 0)]), Color(1.0, 0.85, 0.45, 0.7 * fade))
			for i in 6:
				var angle := -PI * 0.5 + (i - 2.5) * 0.35
				var p := Vector2.from_angle(angle) * (40.0 + t * 70.0) + Vector2(0, t * t * 90.0)
				draw_circle(p + Vector2(0, -height * 0.5), 3.5 * fade + 1.0, Color(color.lightened(0.3), fade))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, size * (0.6 + t * 0.5), Color(color, 0.3 * fade))
			draw_set_transform(Vector2.ZERO)
		Kind.CHARGE:
			# Lance charge streaking right along the lane: size = reach.
			var front := size * minf(t * 3.0, 1.0)
			for i in 4:
				var y := (i - 1.5) * 9.0
				draw_line(Vector2(front * 0.15, y), Vector2(front, y * 0.4), Color(color, 0.5 * fade), 5.0 - i * 0.6, true)
			draw_colored_polygon(PackedVector2Array([Vector2(front - 26.0, -12.0), Vector2(front + 14.0, 0),
				Vector2(front - 26.0, 12.0)]), Color(1.0, 0.95, 0.75, 0.85 * fade))
			draw_circle(Vector2(front, 0), 16.0 * fade + 4.0, Color(color, 0.35 * fade))
		Kind.RUSH:
			# Dust trail behind a leap to the left: size = distance covered.
			for i in 5:
				var k := i / 4.0
				var p := Vector2(size * k, sin(i * 2.1) * 6.0 + 10.0)
				draw_circle(p, (10.0 + 10.0 * k) * (0.6 + t * 0.6), Color(0.62, 0.52, 0.38, 0.5 * fade * (1.0 - k * 0.5)))
			for i in 3:
				var y := (i - 1) * 12.0 - 10.0
				draw_line(Vector2(20.0, y), Vector2(size * (0.6 + t * 0.4), y * 0.5), Color(color, 0.45 * fade), 4.0 - i, true)
			draw_circle(Vector2(-10, -10), 22.0 * fade + 6.0, Color(1.0, 0.95, 0.8, 0.35 * fade))
		Kind.FLAME:
			# Flame breath rolling left from the origin along the lane: size = reach.
			var reach := size * minf(t * 2.5, 1.0)
			for i in 9:
				var k := i / 8.0
				var x := -reach * k
				var r := 14.0 + 22.0 * k
				var wobble := sin(_time * 30.0 + i * 1.3) * 6.0
				draw_circle(Vector2(x, wobble - 10.0), r * (0.5 + 0.5 * fade) + 4.0, Color(color.darkened(0.15), 0.45 * fade))
				draw_circle(Vector2(x, wobble - 10.0), r * 0.7 * (0.5 + 0.5 * fade) + 3.0, Color(color, 0.7 * fade))
				draw_circle(Vector2(x, wobble - 12.0), r * 0.35 * (0.5 + 0.5 * fade) + 2.0, Color(1.0, 0.9, 0.55, 0.8 * fade))
