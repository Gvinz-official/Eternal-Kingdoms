class_name FigureCache
extends RefCounted
## Cached pictures of combatant figures (see [DrawingCache]): every distinct
## look (style, colours, scale, broken gear) is drawn once into a texture,
## shadow included, and then shown as a single sprite. Figures keep animating
## through their transform, so the cache never changes while they move.

## Space around the feet that the art may use, in figure units (scale 1).
const MARGIN_SIDE := 74.0
const MARGIN_TOP := 132.0
const MARGIN_BOTTOM := 22.0
## Scales are rounded to this step so similar sizes share a texture.
const SCALE_STEP := 0.05


class Entry:
	var texture: Texture2D
	## Top-left of the texture relative to the feet, and its size, in the
	## figure's local units.
	var rect: Rect2


## Emits ready(key) when a picture has been rendered.
class Notifier:
	extends RefCounted
	signal ready(key: String)


static var notifier := Notifier.new()
static var _entries: Dictionary = {}  # key -> Entry
static var _pending: Dictionary = {}


static func key_of(style: StringName, tint: Color, accent: Color, figure_scale: float, gear_broken: bool) -> String:
	return "%s|%s|%s|%.2f|%d" % [style, tint.to_html(), accent.to_html(), snappedf(figure_scale, SCALE_STEP),
		int(gear_broken)]


## The cached picture, or null while it is being rendered (draw directly
## meanwhile and redraw on [signal Notifier.ready]).
static func fetch(style: StringName, tint: Color, accent: Color, figure_scale: float, gear_broken := false) -> Entry:
	if not DrawingCache.is_enabled():
		return null
	var key := key_of(style, tint, accent, figure_scale, gear_broken)
	if _entries.has(key):
		return _entries[key]
	if not _pending.has(key):
		_pending[key] = true
		_render(key, style, tint, accent, snappedf(figure_scale, SCALE_STEP), gear_broken)
	return null


static func get_cached_count() -> int:
	return _entries.size()


static func clear() -> void:
	_entries.clear()


static func _render(key: String, style: StringName, tint: Color, accent: Color, figure_scale: float,
		gear_broken: bool) -> void:
	var side := maxf(MARGIN_SIDE, PlaceholderArt.shadow_radius(style) * 1.7)
	var rect := Rect2(Vector2(-side, -MARGIN_TOP) * figure_scale,
		Vector2(side * 2.0, MARGIN_TOP + MARGIN_BOTTOM) * figure_scale)
	var supersample := DrawingCache.screen_scale()
	var painter := Painter.new()
	painter.style = style
	painter.tint = tint
	painter.accent = accent
	painter.figure_scale = figure_scale
	painter.gear_broken = gear_broken
	painter.position = -rect.position * supersample
	painter.scale = Vector2.ONE * supersample
	var pixels := Vector2i((rect.size * supersample).ceil())
	DrawingCache.render(painter, pixels, true, func(texture: Texture2D) -> void:
		_pending.erase(key)
		if texture == null:
			return
		var entry := Entry.new()
		entry.texture = texture
		entry.rect = rect
		_entries[key] = entry
		notifier.ready.emit(key))


## Draws one figure with its shadow at the origin (the feet).
class Painter:
	extends Node2D
	var style: StringName
	var tint: Color
	var accent: Color
	var figure_scale := 1.0
	var gear_broken := false

	func _draw() -> void:
		PlaceholderArt.draw_shadow(self, Vector2.ZERO, PlaceholderArt.shadow_radius(style) * figure_scale, 0.35)
		PlaceholderArt.draw_figure(self, style, Vector2.ZERO, figure_scale, tint, accent, 1.0, gear_broken)
