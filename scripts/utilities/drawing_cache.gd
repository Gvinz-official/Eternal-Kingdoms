class_name DrawingCache
extends RefCounted
## Renders static procedural art once into a texture, so a picture made of
## thousands of polygons costs one draw call per frame afterwards (a full
## battlefield went from ~13 000 draw calls to a few hundred).
##
## The caller passes a ready-made painter node (usually another instance of
## its own script with caching off); it is drawn into a short-lived
## SubViewport, read back into an ImageTexture and freed. Transparent
## renders store premultiplied colours: draw them with [method material].
## Caching is off in headless runs (tests, tools) and in the editor, where
## nothing is rendered: callers then draw directly.

const SHADER := preload("res://assets/shaders/unpremultiply.gdshader")
## Largest texture side; also within limits of older mobile GPUs.
const MAX_TEXTURE_SIDE := 4096

static var _material: ShaderMaterial
static var _host: Node


## Static setting for tests that must compare cached and direct drawing.
static var force_disabled := false


static func is_enabled() -> bool:
	return not force_disabled and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless"


## Material that draws transparent cached textures with correct colours.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Drops shared objects held in static variables (called on exit).
static func release() -> void:
	_material = null
	_host = null


## How much sharper than the base 1280×720 canvas to render, so cached art
## stays crisp on large and high-density screens.
static func screen_scale() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 1.0
	var window := Vector2(DisplayServer.window_get_size())
	var base := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1280),
		ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	return clampf(minf(window.x / base.x, window.y / base.y), 1.0, 2.5)


## Renders [param painter] into a texture of [param pixel_size] and calls
## [param done] with it (or with null if rendering failed). The painter is
## freed afterwards.
static func render(painter: CanvasItem, pixel_size: Vector2i, transparent: bool, done: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if _host == null or not is_instance_valid(_host):
		_host = Node.new()
		_host.name = "DrawingCacheHost"
		_host.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_host)
		await tree.process_frame
	var viewport := SubViewport.new()
	viewport.size = Vector2i(clampi(pixel_size.x, 1, MAX_TEXTURE_SIDE), clampi(pixel_size.y, 1, MAX_TEXTURE_SIDE))
	viewport.transparent_bg = transparent
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.add_child(painter)
	_host.add_child(viewport)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var texture: ImageTexture = null
	if is_instance_valid(viewport):
		var image := viewport.get_texture().get_image()
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
		viewport.queue_free()
	if done.is_valid():
		done.call(texture)
