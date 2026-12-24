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
	battle.free()
	paused = false  # the previous capture left the tree paused

	# Combat: defenders vs orcs, captured mid-fight.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	var sorcerer = battle.faction.get_unit(&"rune_sorcerer")
	var orc = load("res://resources/enemies/orcs/orc_warrior.tres")
	for cell in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 3), Vector2i(1, 4)]:
		battle.units.place_unit(sorcerer, cell)
	battle.units.place_unit(novice, Vector2i(5, 2))
	battle.units.place_unit(novice, Vector2i(6, 0))
	for lane in [0, 1, 2, 3, 4]:
		battle.enemies.spawn_enemy(orc, lane)
	Engine.time_scale = 6.0
	await create_timer(3.0).timeout  # game seconds (the timer follows time_scale)
	Engine.time_scale = 1.0
	await _save("battle_combat%s.png" % suffix)
	Engine.time_scale = 6.0
	await create_timer(12.0).timeout
	Engine.time_scale = 1.0
	await _save("battle_combat_late%s.png" % suffix)
	battle.free()

	# Economy: resource counter, recharging/unaffordable cards, pickups.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	battle.deployment.deploy(novice, Vector2i(0, 1))
	battle.deployment.deploy(novice, Vector2i(0, 3))  # refused: still recharging
	battle.pickups.spawn_produced(25, battle.grid.cell_to_global(Vector2i(0, 1)))
	battle.pickups.spawn_sky_drop(25, 4)
	battle.pickups.spawn_sky_drop(25, 6)
	Engine.time_scale = 4.0
	await create_timer(2.0).timeout
	Engine.time_scale = 1.0
	await _save("battle_economy%s.png" % suffix)
	battle.free()

	# Waves: real level 1, wave indicator, last defence sweeping, results.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	for lane in [0, 1, 3, 4]:
		battle.units.place_unit(sorcerer, Vector2i(0, lane))
	battle.units.place_unit(novice, Vector2i(1, 2))
	Engine.time_scale = 10.0
	await create_timer(26.0).timeout
	Engine.time_scale = 1.0
	var runner = battle.enemies.spawn_enemy(orc, 2)
	runner.position.x = battle.enemies.to_local(battle.grid.to_global(Vector2(-12, 0))).x
	battle.enemies.spawn_enemy(orc, 2).position.x -= 380.0
	await create_timer(0.45).timeout
	await _save("battle_waves_last_defense%s.png" % suffix)
	battle._finish(battle.Outcome.VICTORY)
	await _save("battle_victory%s.png" % suffix)
	battle.free()
	paused = false
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	battle.hud.show_banner(tr("BIG_WAVE_WARNING"))
	await _save("battle_big_wave%s.png" % suffix)
	battle._finish(battle.Outcome.DEFEAT)
	await _save("battle_defeat%s.png" % suffix)
	quit()


func _save(file_name: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + file_name))
	print("saved ", file_name, " ", image.get_size())
