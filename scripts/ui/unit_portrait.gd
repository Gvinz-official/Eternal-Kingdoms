@tool
class_name UnitPortrait
extends Control
## Card portrait: shows the unit icon, or a close-up of the original
## placeholder art (upper body, face visible) on a backdrop lit in the
## unit's colours.

## How much bigger than the portrait the figure is drawn (crops the legs).
const ZOOM := 1.5

## Close-up factor for this portrait (smaller shows more of the figure).
var zoom := ZOOM
## How far below the frame the feet stand, as a share of the figure height.
var feet_drop := 0.3

var unit: CombatantData:
	set(value):
		unit = value
		queue_redraw()


func _ready() -> void:
	# The close-up is larger than the frame: keep it inside.
	clip_contents = true
	if DrawingCache.is_enabled():
		# Untextured backdrop polygons pass through the shader unchanged.
		material = DrawingCache.material()
		FigureCache.notifier.ready.connect(func(_key: String) -> void: queue_redraw())


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if unit == null:
		draw_rect(rect, Color(0.08, 0.1, 0.09, 0.85))
		return
	# Backdrop: vertical gradient from the unit's accent to a dark base, with a soft light behind the head.
	var top := unit.placeholder_accent.darkened(0.55)
	var bottom := unit.placeholder_tint.darkened(0.75)
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, 0), rect.end, Vector2(0, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	ArtKit.glow(self, Vector2(size.x * 0.48, size.y * 0.42), size.y * 0.7, unit.placeholder_accent, 0.6)
	if unit.icon != null:
		draw_texture_rect(unit.icon, rect, false)
		return
	var figure_scale := snappedf(size.y * zoom / (PlaceholderArt.FIGURE_HEIGHT + 10.0), FigureCache.SCALE_STEP)
	var feet := Vector2(size.x * 0.44, size.y + PlaceholderArt.FIGURE_HEIGHT * figure_scale * feet_drop)
	var cached := FigureCache.fetch(unit.placeholder_style, unit.placeholder_tint, unit.placeholder_accent,
		figure_scale)
	if cached != null:
		draw_texture_rect(cached.texture, Rect2(feet + cached.rect.position, cached.rect.size), false)
	else:
		PlaceholderArt.draw_figure(self, unit.placeholder_style, feet, figure_scale,
			unit.placeholder_tint, unit.placeholder_accent)
	# Inner vignette at the bottom so the name below reads cleanly.
	draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.7), Vector2(size.x, size.y * 0.7), rect.end,
		Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.45),
		Color(0, 0, 0, 0.45)]))
