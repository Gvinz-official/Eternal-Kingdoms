@tool
class_name ResourceIcon
extends Control
## Icon of the battle resource: a glowing faceted gem with a leaf-shaped
## heart (placeholder art matching the pickups).

@export var color: Color = Color(0.45, 0.95, 0.6):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.34
	if r > 10.0:
		ArtKit.glow(self, center, r * 1.6, color, 1.0)
	var gem := PackedVector2Array([center + Vector2(0, -r * 1.15), center + Vector2(r * 0.95, -r * 0.35),
		center + Vector2(r * 0.7, r * 0.8), center + Vector2(-r * 0.7, r * 0.8), center + Vector2(-r * 0.95, -r * 0.35)])
	ArtKit.gradient(self, gem, color.lightened(0.35), color.darkened(0.25))
	# Facets.
	var facet := Color(1, 1, 1, 0.28)
	draw_colored_polygon(PackedVector2Array([gem[0], gem[1], center + Vector2(0, -r * 0.1)]), facet)
	draw_colored_polygon(PackedVector2Array([gem[4], gem[0], center + Vector2(0, -r * 0.1)]), Color(1, 1, 1, 0.45))
	draw_colored_polygon(PackedVector2Array([gem[2], gem[3], center + Vector2(0, -r * 0.1)]), Color(0, 0, 0, 0.15))
	# Leaf heart.
	var leaf := PackedVector2Array([center + Vector2(0, -r * 0.55), center + Vector2(r * 0.32, -r * 0.05),
		center + Vector2(0, r * 0.45), center + Vector2(-r * 0.32, -r * 0.05)])
	draw_colored_polygon(leaf, color.lightened(0.6))
	draw_line(center + Vector2(0, -r * 0.45), center + Vector2(0, r * 0.4), color.darkened(0.2), maxf(1.0, r * 0.08))
	ArtKit.outline(self, gem, maxf(r / 14.0, 0.6))
