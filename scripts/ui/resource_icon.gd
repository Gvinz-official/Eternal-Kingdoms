@tool
class_name ResourceIcon
extends Control
## Icon of the battle resource (gem or coin, see [ResourceArt]), matching
## the pickups.

@export var color: Color = Color(0.45, 0.95, 0.6):
	set(value):
		color = value
		queue_redraw()
@export var style: StringName = &"gem":
	set(value):
		style = value
		queue_redraw()


func _draw() -> void:
	ResourceArt.draw(self, size * 0.5, minf(size.x, size.y) * 0.34, color, style)
