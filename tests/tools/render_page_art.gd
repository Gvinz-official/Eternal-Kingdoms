extends SceneTree
## Renders the itch.io page theme art:
## - banner_<locale>.png: emblem, title and subtitle on a transparent background;
## - page_background.png: the menu's night sky, fading into the page colour;
## - faction_<id>.png: the eight units of each playable kingdom in a row.
## godot --path . --rendering-driver opengl3 -s res://tests/tools/render_page_art.gd -- --out=res://build/itch/page

const PAGE_COLOR := Color("#120c1c")
const FACTIONS := ["elves", "humans", "dwarves", "goblins", "undead"]

var _out := "res://build/itch/page"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("AudioManager").silent = true
	root.get_node("ProgressionManager").configure("user://page_art_progress.cfg")
	root.get_node("ProgressionManager").reset_progress()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	root.transparent_bg = true
	# Native pixels: no stretching to the game's 1280x720 base.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for locale in ["en", "ru"]:
		await _banner(locale)
	await _background()
	for id in FACTIONS:
		await _faction(id)
	await root.get_node("AudioManager").shutdown()
	quit()


func _banner(locale: String) -> void:
	root.get_node("GameManager").set_locale(locale)
	root.size = Vector2i(1000, 300)
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for child in menu.get_children():
		child.visible = child.name == "Center"
	var items := menu.get_node("Center/Items")
	items.get_node("ButtonPanel").visible = false
	items.get_node("Spacer").visible = false
	await _save("banner_%s.png" % locale)
	menu.free()


func _background() -> void:
	root.size = Vector2i(1920, 1080)
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for child in menu.get_children():
		child.visible = child.name in ["Background", "Fireflies"]
	await _save("page_background.png", false)
	menu.free()


func _faction(id: String) -> void:
	var faction: FactionData = load("res://resources/factions/%s.tres" % id)
	root.size = Vector2i(1000, 230)
	var row := Node2D.new()
	root.add_child(row)
	var step := 920.0 / faction.units.size()
	for i in faction.units.size():
		var unit: UnitData = faction.units[i]
		var figure := PlaceholderFigure.new()
		figure.idle_animation = false
		figure.apply_stats(unit)
		var big := unit.placeholder_scale > 1.2
		figure.figure_scale = unit.placeholder_scale * (1.75 if big else 2.0)
		figure.position = Vector2(40.0 + step * (i + 0.5), 205)
		row.add_child(figure)
	await _save("faction_%s.png" % id)
	row.free()


func _save(file: String, transparent := true) -> void:
	root.transparent_bg = transparent
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_out + "/" + file))
	print("saved ", file, " ", image.get_size())
