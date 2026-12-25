extends SceneTree
## Renders every placeholder figure large on one sheet for art review:
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tests/tools/art_sheet.gd
## Output: res://tests/output/screenshots/art_sheet_*.png (git-ignored).

const OUT := "res://tests/output/screenshots/"
const UNITS := "res://resources/units/elves/"
const ENEMIES := "res://resources/enemies/orcs/"


class Sheet extends Control:
	var entries: Array = []
	var figure_scale := 2.0
	var columns := 5

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.55, 0.3))
		var cell := Vector2(size.x / columns, size.y / ceili(entries.size() / float(columns)))
		for i in entries.size():
			var data = entries[i]
			var feet := Vector2((i % columns + 0.5) * cell.x, (i / columns + 1) * cell.y - 14)
			PlaceholderArt.draw_shadow(self, feet, PlaceholderArt.shadow_radius(data.placeholder_style) * figure_scale)
			PlaceholderArt.draw_figure(self, data.placeholder_style, feet, figure_scale,
				data.placeholder_tint, data.placeholder_accent)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("AudioManager").silent = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1280, 720)
	var elves := []
	for id in ["forest_novice", "rune_sorcerer", "frost_seer", "sun_priestess", "grove_guardian",
			"spirit_summoner", "moon_seer", "high_archmage", "summons/spirit_wolf"]:
		elves.append(load(UNITS + id + ".tres"))
	var orcs := []
	for id in ["orc_warrior", "orc_shieldbearer", "orc_wolf_rider", "orc_berserker", "orc_shaman",
			"orc_axe_thrower", "orc_drummer", "orc_brute", "bosses/orc_chieftain"]:
		orcs.append(load(ENEMIES + id + ".tres"))
	for pair in [["elves", elves], ["orcs", orcs]]:
		var sheet := Sheet.new()
		sheet.entries = pair[1]
		sheet.size = Vector2(1280, 720)
		root.add_child(sheet)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "art_sheet_%s.png" % pair[0]))
		print("saved art_sheet_", pair[0])
		sheet.free()
	await root.get_node("AudioManager").shutdown()
	quit()
