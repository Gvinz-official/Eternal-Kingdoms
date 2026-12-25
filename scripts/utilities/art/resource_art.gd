class_name ResourceArt
extends RefCounted
## Draws a battle resource the same way everywhere (pickups, HUD, cards,
## upgrade icons): the elves' faceted nature gem or the humans' gold coin.

const STYLES: Array[StringName] = [&"gem", &"coin", &"ingot"]


static func draw(canvas: CanvasItem, center: Vector2, r: float, color: Color, style: StringName,
		glow := true) -> void:
	if glow and r > 10.0:
		ArtKit.glow(canvas, center, r * 1.6, color, 1.0)
	if style == &"coin":
		_coin(canvas, center, r, color)
	elif style == &"ingot":
		_ingot(canvas, center, r, color)
	else:
		_gem(canvas, center, r, color)


static func _gem(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var gem := PackedVector2Array([center + Vector2(0, -r * 1.15), center + Vector2(r * 0.95, -r * 0.35),
		center + Vector2(r * 0.7, r * 0.8), center + Vector2(-r * 0.7, r * 0.8), center + Vector2(-r * 0.95, -r * 0.35)])
	ArtKit.gradient(canvas, gem, color.lightened(0.35), color.darkened(0.25))
	canvas.draw_colored_polygon(PackedVector2Array([gem[0], gem[1], center + Vector2(0, -r * 0.1)]), Color(1, 1, 1, 0.28))
	canvas.draw_colored_polygon(PackedVector2Array([gem[4], gem[0], center + Vector2(0, -r * 0.1)]), Color(1, 1, 1, 0.45))
	canvas.draw_colored_polygon(PackedVector2Array([gem[2], gem[3], center + Vector2(0, -r * 0.1)]), Color(0, 0, 0, 0.15))
	var leaf := PackedVector2Array([center + Vector2(0, -r * 0.55), center + Vector2(r * 0.32, -r * 0.05),
		center + Vector2(0, r * 0.45), center + Vector2(-r * 0.32, -r * 0.05)])
	canvas.draw_colored_polygon(leaf, color.lightened(0.6))
	canvas.draw_line(center + Vector2(0, -r * 0.45), center + Vector2(0, r * 0.4), color.darkened(0.2), maxf(1.0, r * 0.08))
	ArtKit.outline(canvas, gem, maxf(r / 14.0, 0.6))


## A thick gold coin seen a little from the side, with a crown stamp.
static func _coin(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var rim := color.darkened(0.45)
	canvas.draw_set_transform(center + Vector2(0, r * 0.12), 0.0, Vector2(1.0, 0.92))
	canvas.draw_circle(Vector2.ZERO, r, rim)
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.92))
	canvas.draw_circle(Vector2.ZERO, r, color.darkened(0.15))
	canvas.draw_circle(Vector2.ZERO, r * 0.86, color)
	canvas.draw_circle(Vector2(-r * 0.12, -r * 0.14), r * 0.62, color.lightened(0.18))
	canvas.draw_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, 28, rim, maxf(1.0, r * 0.07), true)
	canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.18, 0.1, 0.02), maxf(0.8, r / 12.0), true)
	# Crown stamp.
	var w := r * 0.5
	var crown := PackedVector2Array([Vector2(-w, r * 0.28), Vector2(-w, -r * 0.08), Vector2(-w * 0.5, r * 0.08),
		Vector2(0, -r * 0.3), Vector2(w * 0.5, r * 0.08), Vector2(w, -r * 0.08), Vector2(w, r * 0.28)])
	canvas.draw_colored_polygon(crown, rim)
	canvas.draw_arc(Vector2(-r * 0.3, -r * 0.45), r * 0.22, PI * 1.1, PI * 1.6, 6, Color(1, 1, 0.9, 0.85),
		maxf(1.0, r * 0.08), true)
	canvas.draw_set_transform(Vector2.ZERO)


## A steel ingot (the dwarves' metal): a bevelled bar with a rune stamp.
static func _ingot(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var top := PackedVector2Array([center + Vector2(-r * 0.7, -r * 0.45), center + Vector2(r * 0.7, -r * 0.45),
		center + Vector2(r * 1.0, -r * 0.05), center + Vector2(-r * 1.0, -r * 0.05)])
	var front := PackedVector2Array([center + Vector2(-r * 1.0, -r * 0.05), center + Vector2(r * 1.0, -r * 0.05),
		center + Vector2(r * 0.9, r * 0.6), center + Vector2(-r * 0.9, r * 0.6)])
	ArtKit.gradient(canvas, front, color, color.darkened(0.35))
	ArtKit.gradient(canvas, top, color.lightened(0.45), color.lightened(0.15))
	canvas.draw_line(center + Vector2(-r * 0.55, -r * 0.33), center + Vector2(r * 0.2, -r * 0.33),
		Color(1, 1, 1, 0.7), maxf(1.0, r * 0.1), true)
	# Rune stamp on the front face.
	var w := maxf(1.0, r * 0.09)
	canvas.draw_line(center + Vector2(0, r * 0.08), center + Vector2(0, r * 0.48), color.darkened(0.55), w, true)
	canvas.draw_line(center + Vector2(-r * 0.2, r * 0.14), center + Vector2(r * 0.2, r * 0.42), color.darkened(0.55), w, true)
	var outline := PackedVector2Array([top[0], top[1], top[2], front[2], front[3], top[3]])
	ArtKit.outline(canvas, outline, maxf(r / 14.0, 0.6))
