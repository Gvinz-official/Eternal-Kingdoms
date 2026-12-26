class_name ResultBanner
extends Control
## Header art of the victory / defeat screen. Victory: golden rays slowly
## turning behind up to three stars, which pop in one after another
## (stars = how cleanly the battle was won). Defeat: a broken sword over a
## cracked shield in cold red light.

const STAR_GOLD := Color(1.0, 0.82, 0.3)
const STAR_EMPTY := Color(0.22, 0.18, 0.24)

var victory := true
var stars := 3
var _reveal := 0.0
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(320, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Shows the banner and plays its reveal.
func play(is_victory: bool, star_count: int) -> void:
	victory = is_victory
	stars = clampi(star_count, 0, 3)
	_reveal = 0.0
	_time = 0.0
	set_process(true)
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "_reveal", 1.0, 1.1).set_delay(0.2)
	queue_redraw()


func get_reveal() -> float:
	return _reveal


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.56)
	if victory:
		_draw_rays(center)
		for i in 3:
			var x := (i - 1) * 62.0
			var lift := -10.0 if i == 1 else 0.0
			var radius := 30.0 if i == 1 else 24.0
			var grow := clampf((_reveal * 3.0 - i) * 1.6, 0.0, 1.0)
			var pop := 1.0 + 0.25 * sin(grow * PI) if grow < 1.0 else 1.0
			_star(center + Vector2(x, lift), radius, STAR_EMPTY, 1.0)
			if i < stars and grow > 0.0:
				_star(center + Vector2(x, lift), radius * grow * pop, STAR_GOLD, 1.0)
	else:
		_draw_defeat(center)


func _draw_rays(center: Vector2) -> void:
	var count := 14
	var a := clampf(_reveal * 1.5, 0.0, 1.0)
	for i in count:
		var angle := _time * 0.25 + i * TAU / count
		var tip1 := center + Vector2.from_angle(angle - 0.09) * 170.0
		var tip2 := center + Vector2.from_angle(angle + 0.09) * 170.0
		draw_polygon(PackedVector2Array([center, tip1, tip2]),
			PackedColorArray([Color(1.0, 0.85, 0.45, 0.22 * a), Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.85, 0.45, 0.0)]))
	ArtKit.glow(self, center, 70.0, Color(1.0, 0.8, 0.4), 0.5 * a)


func _star(center: Vector2, radius: float, color: Color, alpha: float) -> void:
	if radius <= 0.5:
		return
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in 10:
		var r := radius if k % 2 == 0 else radius * 0.46
		var p := center + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * r
		outer.append(p)
		inner.append(center + (p - center) * 0.72)
	var dark := color.darkened(0.55)
	var ring := PackedVector2Array()
	for p in outer:
		ring.append(center + (p - center) * 1.16)
	draw_colored_polygon(ring, Color(0.06, 0.03, 0.05, alpha))
	draw_colored_polygon(outer, Color(dark, alpha))
	var colors := PackedColorArray()
	for p in inner:
		colors.append(color.lightened(0.25).lerp(color.darkened(0.15), clampf((p.y - center.y + radius) / (radius * 2.0), 0.0, 1.0)))
	draw_polygon(inner, colors)
	if color == STAR_GOLD:
		draw_circle(center + Vector2(-radius * 0.22, -radius * 0.3), radius * 0.14, Color(1, 1, 1, 0.75 * alpha))


func _draw_defeat(center: Vector2) -> void:
	var a := clampf(_reveal * 1.5, 0.0, 1.0)
	ArtKit.glow(self, center, 80.0, Color(0.9, 0.15, 0.12), 0.45 * a)
	# Cracked shield.
	var shield := PackedVector2Array([center + Vector2(-30, -34), center + Vector2(30, -34), center + Vector2(32, -4),
		center + Vector2(0, 38), center + Vector2(-32, -4)])
	ArtKit.body(self, shield, Color(0.35, 0.12, 0.13), a, 1.0, center.x + 10)
	draw_polyline(PackedVector2Array([center + Vector2(4, -34), center + Vector2(-4, -14), center + Vector2(8, 2),
		center + Vector2(-2, 22), center + Vector2(2, 36)]), Color(0.05, 0.02, 0.03, a), 3.0, true)
	# Broken sword, blade snapped in two.
	var drop := (1.0 - a) * -20.0
	var hilt := center + Vector2(-46, 26 + drop)
	draw_line(hilt, hilt + Vector2(22, -22), Color(0.4, 0.28, 0.16, a), 5.0, true)
	draw_line(hilt + Vector2(14, -22), hilt + Vector2(30, -6), Color(0.75, 0.6, 0.3, a), 4.0, true)
	draw_line(hilt + Vector2(22, -14), hilt + Vector2(46, -38), Color(0.75, 0.76, 0.8, a), 6.0, true)
	var piece := center + Vector2(34, 18 - drop)
	draw_line(piece, piece + Vector2(26, -8), Color(0.65, 0.66, 0.7, a), 6.0, true)
	draw_colored_polygon(PackedVector2Array([piece + Vector2(26, -11), piece + Vector2(36, -9), piece + Vector2(26, -5)]),
		Color(0.65, 0.66, 0.7, a))
