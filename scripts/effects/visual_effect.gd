class_name VisualEffect
extends Node2D
## Short procedural effect (pooled by CombatManager): bursts, heals, splash,
## arcane pillars, summons, boss slams and roars. Effects are translucent and
## brief so they never hide the field.

signal finished(effect: VisualEffect)

enum Kind { BURST, HEAL, SPLASH, PILLAR, SUMMON, SLAM, ROAR, BLOOD_MARK, BLOOD_RAIN }

const DURATIONS := {
	Kind.BURST: 0.35, Kind.HEAL: 0.7, Kind.SPLASH: 0.35, Kind.PILLAR: 0.45,
	Kind.SUMMON: 0.55, Kind.SLAM: 0.5, Kind.ROAR: 0.8, Kind.BLOOD_MARK: 1.0, Kind.BLOOD_RAIN: 0.5,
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
	z_index = 2 if kind == Kind.SLAM or kind == Kind.BLOOD_RAIN else 0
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
