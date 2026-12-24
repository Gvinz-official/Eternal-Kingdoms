extends SceneTree
## Renders key screens to PNG for visual review (needs a real renderer, e.g.
## xvfb-run godot --path . -s res://tests/tools/capture_screenshots.gd).
## Optional: -- --size=WxH to test other aspect ratios (also pass --resolution).
## Output: res://tests/output/screenshots/ (git-ignored).
## Autoloads are reached through the tree: their global names are not yet
## available when a -s script is compiled, so game classes stay untyped here.

const OUT_DIR := "res://tests/output/screenshots/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var size := Vector2i(1280, 720)
	var suffix := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			size = Vector2i(int(parts[0]), int(parts[1]))
			suffix = "_%dx%d" % [size.x, size.y]
	root.size = size

	for locale in ["ru", "en"]:
		root.get_node("GameManager").set_locale(locale)
		var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
		root.add_child(menu)
		await _save("main_menu_%s%s.png" % [locale, suffix])
		menu.free()

	root.get_node("GameManager").set_locale("ru")
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	root.add_child(battle)
	await _save("battle_empty%s.png" % suffix)

	var novice = battle.faction.units[0]
	for cell in [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 2), Vector2i(0, 4), Vector2i(3, 1)]:
		battle.select_unit(novice)
		battle.try_place_selected(cell)
	battle.select_unit(novice)
	battle.grid._update_hover(Vector2i(4, 3))
	await _save("battle_placement_preview%s.png" % suffix)
	battle.grid._update_hover(Vector2i(1, 2))
	battle.try_place_selected(Vector2i(1, 2))
	await _save("battle_occupied_cell%s.png" % suffix)
	battle.set_paused(true)
	await _save("battle_paused%s.png" % suffix)
	quit()


func _save(file_name: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + file_name))
	print("saved ", file_name, " ", image.get_size())
