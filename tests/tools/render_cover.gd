extends SceneTree
## Renders the itch.io cover art: the menu's night sky and title over heroes
## of the five kingdoms facing the Orc Chieftain and his warriors.
## godot --path . --rendering-driver opengl3 -s res://tests/tools/render_cover.gd -- --out=build/itch

const SIZE := Vector2i(1260, 1000)
const GROUND := 900.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("AudioManager").silent = true
	root.get_node("ProgressionManager").configure("user://cover_progress.cfg")
	root.get_node("ProgressionManager").reset_progress()
	root.size = SIZE
	var out := "res://build/itch"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var locale := "en"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--locale="):
			locale = arg.trim_prefix("--locale=")
	root.get_node("GameManager").set_locale(locale)
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for child in menu.get_children():
		if child.name not in ["Background", "Fireflies", "Center"]:
			child.visible = false
	var items := menu.get_node("Center/Items")
	items.get_node("ButtonPanel").visible = false
	items.get_node("Spacer").visible = false
	var center: Control = menu.get_node("Center")
	center.anchor_bottom = 0.5
	center.offset_bottom = 0
	center.offset_top = 10

	var scene := Node2D.new()
	root.add_child(scene)
	var view := Vector2(root.get_visible_rect().size)
	var backdrop: Node2D = load("res://tests/tools/cover_backdrop.gd").new()
	backdrop.size = view
	backdrop.ground_y = view.y * 0.9
	scene.add_child(backdrop)
	var g := view.y * 0.9
	var k := view.x / 1260.0
	# Back row (darker, smaller), then the front line.
	_figure(scene, "res://resources/units/undead/lich.tres", Vector2(110, g - 64) * Vector2(k, 1), 2.4 * k, 0.7)
	_figure(scene, "res://resources/units/humans/paladin.tres", Vector2(560, g - 70) * Vector2(k, 1), 2.4 * k, 0.7)
	_figure(scene, "res://resources/enemies/orcs/orc_warrior.tres", Vector2(790, g - 70) * Vector2(k, 1), 2.5 * k, 0.68)
	_figure(scene, "res://resources/enemies/orcs/orc_shaman.tres", Vector2(1200, g - 66) * Vector2(k, 1), 2.5 * k, 0.68)
	_figure(scene, "res://resources/units/dwarves/thunderer.tres", Vector2(60, g + 10) * Vector2(k, 1), 3.0 * k)
	_figure(scene, "res://resources/units/goblins/alchemist.tres", Vector2(190, g + 18) * Vector2(k, 1), 3.2 * k)
	_figure(scene, "res://resources/units/elves/high_archmage.tres", Vector2(320, g + 4) * Vector2(k, 1), 3.1 * k)
	_figure(scene, "res://resources/units/humans/royal_knight.tres", Vector2(470, g + 16) * Vector2(k, 1), 3.2 * k)
	_figure(scene, "res://resources/enemies/orcs/orc_berserker.tres", Vector2(1160, g + 18) * Vector2(k, 1), 3.1 * k)
	_figure(scene, "res://resources/enemies/orcs/bosses/orc_chieftain.tres", Vector2(950, g + 14) * Vector2(k, 1), 2.55 * k)
	var clash: Node2D = load("res://tests/tools/cover_clash.gd").new()
	clash.position = Vector2(680 * k, g - 160)
	scene.add_child(clash)
	# Vignette over everything but the title.
	var shade := ColorRect.new()
	shade.size = view
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
void fragment() {
	vec2 c = UV - vec2(0.5, 0.45);
	float v = smoothstep(0.42, 0.85, length(c * vec2(1.0, 1.15)));
	COLOR = vec4(0.02, 0.01, 0.04, v * 0.75);
}"""
	shade.material = mat
	var layer := CanvasLayer.new()
	layer.layer = 5
	root.add_child(layer)
	layer.add_child(shade)
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var big := ProjectSettings.globalize_path(out + "/cover_1260x1000_%s.png" % locale)
	image.save_png(big)
	var small := image.duplicate()
	small.resize(630, 500, Image.INTERPOLATE_LANCZOS)
	small.save_png(ProjectSettings.globalize_path(out + "/cover_630x500_%s.png" % locale))
	print("cover saved ", image.get_size())
	await root.get_node("AudioManager").shutdown()
	quit()


func _figure(parent: Node, path: String, feet: Vector2, scale_factor: float, shade := 1.0) -> void:
	var data: CombatantData = load(path)
	var figure := PlaceholderFigure.new()
	figure.idle_animation = false
	figure.apply_stats(data)
	figure.figure_scale = data.placeholder_scale * scale_factor
	figure.position = feet
	figure.modulate = Color(shade, shade, shade * 1.06)
	parent.add_child(figure)
