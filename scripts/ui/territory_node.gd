class_name TerritoryNode
extends Button
## A territory on the campaign map: banner in the owner's colours, a ring
## showing its status, name and progress underneath.

signal territory_pressed(territory: TerritoryData)

const SIZE := Vector2(170, 132)
const STATUS_COLORS := {
	TerritoryData.Status.LOCKED: Color(0.45, 0.42, 0.45),
	TerritoryData.Status.AVAILABLE: Color(0.98, 0.84, 0.42),
	TerritoryData.Status.IN_PROGRESS: Color(1.0, 0.6, 0.25),
	TerritoryData.Status.CAPTURED: Color(0.45, 1.0, 0.75),
}

var territory: TerritoryData
var status: TerritoryData.Status = TerritoryData.Status.LOCKED
var owner_color: Color = Color.GRAY
var progress_text: String = ""


func setup(data: TerritoryData, territory_status: TerritoryData.Status, color: Color, progress: String) -> void:
	territory = data
	status = territory_status
	owner_color = color
	progress_text = progress
	custom_minimum_size = SIZE
	size = SIZE
	flat = true
	text = ""
	tooltip_text = data.display_name
	queue_redraw()


func _ready() -> void:
	pressed.connect(func() -> void: territory_pressed.emit(territory))


func _draw() -> void:
	if territory == null:
		return
	var center := Vector2(size.x * 0.5, 46)
	var ring: Color = STATUS_COLORS[status]
	if has_focus() or is_hovered():
		draw_circle(center, 50.0, Color(ring, 0.25))
	draw_circle(center + Vector2(0, 4), 40.0, Color(0, 0, 0, 0.45))
	draw_circle(center, 38.0, owner_color.darkened(0.2) if status != TerritoryData.Status.LOCKED else owner_color.darkened(0.6))
	draw_arc(center, 38.0, 0.0, TAU, 40, ring, 5.0, true)
	_draw_terrain_icon(center)
	if status == TerritoryData.Status.LOCKED:
		draw_rect(Rect2(center + Vector2(-9, -2), Vector2(18, 14)), Color(0.85, 0.82, 0.75))
		draw_arc(center + Vector2(0, -2), 6.0, PI, TAU, 10, Color(0.85, 0.82, 0.75), 3.0, true)
	var font := get_theme_default_font()
	var name_text := tr(territory.display_name)
	draw_string_outline(font, Vector2(0, 104), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 6, Color(0, 0, 0, 0.9))
	draw_string(font, Vector2(0, 104), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color.WHITE)
	if not progress_text.is_empty():
		draw_string_outline(font, Vector2(0, 124), progress_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, 5, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(0, 124), progress_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, ring)


func _draw_terrain_icon(center: Vector2) -> void:
	var light := Color(1, 1, 1, 0.85)
	match territory.terrain:
		&"hills":
			draw_circle(center + Vector2(-10, 8), 13.0, Color(0.55, 0.32, 0.2))
			draw_circle(center + Vector2(10, 10), 11.0, Color(0.45, 0.26, 0.16))
		_:
			for offset in [Vector2(-12, 10), Vector2(0, 4), Vector2(12, 10)]:
				var base: Vector2 = center + offset
				draw_colored_polygon(PackedVector2Array([
					base + Vector2(-9, 8), base + Vector2(0, -16), base + Vector2(9, 8)]), Color(0.2, 0.55, 0.3))
	if territory.starts_captured:
		draw_circle(center + Vector2(0, -20), 5.0, light)
