extends SceneTree
## Renders key screens to PNG for visual review (needs a real renderer, e.g.
## xvfb-run godot --path . -s res://tests/tools/capture_screenshots.gd).
## Optional: -- --size=WxH to test other aspect ratios (also pass --resolution);
## -- --scenario=content renders only the Stage 5 content screens;
## -- --scenario=campaign renders the Stage 6 campaign screens;
## -- --scenario=hills renders the Blood Hills territory (field, boss, map);
## -- --scenario=wastes renders the Ashen Wastes territory;
## -- --scenario=humans renders the Humans faction (battle, cards, upgrades);
## -- --scenario=fronts renders the dwarf, goblin and undead fronts and bosses;
## -- --scenario=far renders the Frost Fangs and the Black Citadel.
## Output: res://tests/output/screenshots/ (git-ignored).
## Autoloads are reached through the tree: their global names are not yet
## available when a -s script is compiled, so game classes stay untyped here.

const OUT_DIR := "res://tests/output/screenshots/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("AudioManager").silent = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var size := Vector2i(1280, 720)
	var suffix := ""
	var content_only := false
	var campaign_only := false
	var hills_only := false
	var wastes_only := false
	var humans_only := false
	var marches_only := false
	var dwarves_only := false
	var goblins_only := false
	var undead_only := false
	var fronts_only := false
	var far_only := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--scenario=campaign":
			campaign_only = true
		if arg == "--scenario=content":
			content_only = true
		if arg == "--scenario=hills":
			hills_only = true
		if arg == "--scenario=wastes":
			wastes_only = true
		if arg == "--scenario=humans":
			humans_only = true
		if arg == "--scenario=marches":
			marches_only = true
		if arg == "--scenario=dwarves":
			dwarves_only = true
		if arg == "--scenario=goblins":
			goblins_only = true
		if arg == "--scenario=undead":
			undead_only = true
		if arg == "--scenario=fronts":
			fronts_only = true
		if arg == "--scenario=far":
			far_only = true
		if arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			size = Vector2i(int(parts[0]), int(parts[1]))
			suffix = "_%dx%d" % [size.x, size.y]
	root.size = size
	# Screens are captured against a throwaway save, never the player's own.
	root.get_node("ProgressionManager").configure("user://screenshot_progress.cfg")
	root.get_node("ProgressionManager").reset_progress()
	if undead_only:
		await _undead(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if far_only:
		await _fronts("_far")
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if fronts_only:
		await _fronts(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if goblins_only:
		await _goblins(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if dwarves_only:
		await _dwarves(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if marches_only:
		await _marches(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if humans_only:
		await _humans(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if wastes_only:
		await _wastes(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if hills_only:
		await _hills(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if campaign_only:
		await _campaign(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return
	if content_only:
		await _content(suffix)
		await root.get_node("AudioManager").shutdown()
		quit()
		return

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
	battle.free()
	paused = false
	await _content(suffix)
	await root.get_node("AudioManager").shutdown()
	quit()


# Stage 5: every elf and orc, a mixed fight and the boss.
func _content(suffix: String) -> void:
	root.get_node("GameManager").set_locale("ru")
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var units: Array = battle.faction.units
	for i in units.size():
		battle.units.place_unit(units[i], Vector2i(i % 2, i / 2))
	var orcs: Array = load("res://resources/factions/orcs.tres").enemies
	var spots := [Vector2(4, 0), Vector2(5, 0), Vector2(6, 0), Vector2(4, 1), Vector2(5, 1),
		Vector2(4, 3), Vector2(5, 3), Vector2(4, 4), Vector2(7, 2)]
	spots.append_array([Vector2(7, 0), Vector2(7, 4), Vector2(6, 2), Vector2(8, 1), Vector2(8, 3)])
	for i in mini(orcs.size(), spots.size()):
		var orc = battle.enemies.spawn_enemy(orcs[i], int(spots[i].y))
		orc.global_position.x = battle.grid.to_global(Vector2((spots[i].x + 0.5) * battle.grid.cell_size.x, 0)).x
	battle.combat.process_mode = Node.PROCESS_MODE_DISABLED
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle_figures(battle)
	battle.units.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(0.4).timeout
	await _save("content_roster%s.png" % suffix)
	battle.free()

	# Mixed fight: frost, heals, summons, splash and storm against an orc mix.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	var layout := {
		Vector2i(0, 0): &"moon_seer", Vector2i(1, 0): &"frost_seer", Vector2i(2, 0): &"grove_guardian",
		Vector2i(0, 1): &"sun_priestess", Vector2i(1, 1): &"high_archmage",
		Vector2i(0, 2): &"spirit_summoner", Vector2i(1, 2): &"rune_sorcerer",
		Vector2i(0, 3): &"frost_seer", Vector2i(2, 3): &"grove_guardian",
		Vector2i(0, 4): &"rune_sorcerer", Vector2i(1, 4): &"moon_seer",
	}
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	var o: Array = load("res://resources/factions/orcs.tres").enemies
	var mix := [[1, 0], [6, 1], [3, 1], [4, 2], [2, 3], [5, 3], [0, 4], [7, 4], [0, 0]]
	for i in mix.size():
		var e = battle.enemies.spawn_enemy(o[mix[i][0]], mix[i][1])
		e.position.x -= 120.0 + (i % 3) * 90.0
	Engine.time_scale = 4.0
	await create_timer(16.0).timeout
	Engine.time_scale = 1.0
	await create_timer(0.25).timeout
	await _save("content_fight%s.png" % suffix)
	battle.free()

	# Boss: second stage with reinforcements, slam and the HUD boss bar.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	for cell in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		battle.units.place_unit(f.get_unit(&"rune_sorcerer" if cell.x < 2 else &"grove_guardian"), cell)
	var boss = battle.enemies.spawn_enemy(load("res://resources/enemies/orcs/bosses/orc_chieftain.tres"), 2)
	boss.global_position.x = battle.grid.to_global(Vector2(4.6 * battle.grid.cell_size.x, 0)).x
	await create_timer(0.2).timeout
	boss.health.take_damage(boss.health.max_health * 0.4)
	Engine.time_scale = 3.0
	await create_timer(4.0).timeout
	Engine.time_scale = 1.0
	await create_timer(0.2).timeout
	await _save("content_boss%s.png" % suffix)
	battle.free()


func _campaign(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var game := root.get_node("GameManager")
	var world := root.get_node("WorldMapManager")
	game.set_locale("ru")
	var screen: Control = load("res://scenes/menus/faction_select.tscn").instantiate()
	root.add_child(screen)
	await _save("campaign_factions%s.png" % suffix)
	screen.free()
	progression.set_faction(&"elves")
	root.get_node("FactionManager").select_faction(&"elves")
	var edge = world.get_territory(&"forest_edge")
	for i in 2:
		progression.complete_level(edge.levels[i], world.campaign, null, 3 - i)
	screen = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	await _save("campaign_map_ru%s.png" % suffix)
	game.set_locale("en")
	await _save("campaign_map_en%s.png" % suffix)
	game.set_locale("ru")
	screen.free()
	game.current_level = edge.levels[2]
	screen = load("res://scenes/menus/unit_select.tscn").instantiate()
	root.add_child(screen)
	await _save("campaign_unit_select%s.png" % suffix)
	screen.free()
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = edge.levels[2]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	battle._finish(1)  # Battle.Outcome.VICTORY
	await _save("campaign_victory_rewards%s.png" % suffix)
	battle.free()
	paused = false
	for i in range(3, 5):
		progression.complete_level(edge.levels[i], world.campaign, null, i - 2)
	screen = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	screen.select_territory(edge)
	await _save("campaign_map_captured%s.png" % suffix)
	screen.free()
	var elves = root.get_node("FactionManager").get_faction(&"elves")
	for upgrade in elves.upgrades:
		if upgrade.upgrade_id in [&"sorcerer_runes", &"novice_growth", &"grove_blessing"]:
			progression.buy_upgrade(elves, upgrade)
	progression.buy_upgrade(elves, elves.upgrades[1])
	screen = load("res://scenes/menus/upgrades.tscn").instantiate()
	root.add_child(screen)
	await _save("campaign_upgrades%s.png" % suffix)
	screen.free()
	screen = load("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(screen)
	screen.open_settings()
	await _save("settings_menu%s.png" % suffix)
	screen.free()


func _hills(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	root.get_node("GameManager").set_locale("ru")
	progression.set_faction(&"elves")
	root.get_node("FactionManager").select_faction(&"elves")
	var hills = world.get_territory(&"blood_hills")

	# Rocky field of level 3 with a defence built around the boulders.
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = hills.levels[2]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	var layout := {
		Vector2i(0, 0): &"forest_novice", Vector2i(1, 0): &"rune_sorcerer", Vector2i(3, 0): &"grove_guardian",
		Vector2i(0, 1): &"forest_novice", Vector2i(1, 1): &"frost_seer", Vector2i(2, 1): &"rune_sorcerer",
		Vector2i(0, 2): &"sun_priestess", Vector2i(1, 2): &"moon_seer", Vector2i(3, 2): &"grove_guardian",
		Vector2i(0, 3): &"forest_novice", Vector2i(1, 3): &"high_archmage",
		Vector2i(0, 4): &"spirit_summoner", Vector2i(1, 4): &"rune_sorcerer",
	}
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	var o = load("res://resources/factions/orcs.tres")
	for pair in [[&"orc_brute", 0, 7.2], [&"orc_drummer", 1, 7.8], [&"orc_warrior", 2, 6.0],
			[&"orc_berserker", 3, 7.0], [&"orc_warrior", 4, 5.6]]:
		var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
		e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
	battle.combat.process_mode = Node.PROCESS_MODE_DISABLED
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle_figures(battle)
	battle.units.process_mode = Node.PROCESS_MODE_DISABLED
	battle.grid.hovered_cell = Vector2i(6, 1)
	await _save("hills_field%s.png" % suffix)
	battle.free()

	# Boss: the Blood Moon Warlock marks the defence and the rain falls.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = hills.levels[4]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	f = battle.faction
	for cell in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]:
		battle.units.place_unit(f.get_unit(&"rune_sorcerer"), cell)
	for cell in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)]:
		battle.units.place_unit(f.get_unit(&"grove_guardian"), cell)
	var boss = battle.enemies.spawn_enemy(o.get_enemy(&"orc_blood_warlock"), 2)
	boss.global_position.x = battle.grid.to_global(Vector2(7.4 * battle.grid.cell_size.x, 0)).x
	await create_timer(0.2).timeout
	boss.health.take_damage(boss.health.max_health * 0.3)
	while not boss.is_rain_pending():
		await process_frame
	await _save("hills_boss_mark%s.png" % suffix)
	while boss.is_rain_pending():
		await process_frame
	await _save("hills_boss_rain%s.png" % suffix)
	battle.free()

	# Campaign map with the Forest Edge captured and the hills under way.
	for level in world.get_territory(&"forest_edge").levels:
		progression.complete_level(level, world.campaign)
	progression.complete_level(hills.levels[0], world.campaign)
	var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	screen.select_territory(hills)
	await _save("hills_map%s.png" % suffix)
	screen.close_panel()
	await _save("hills_map_overview%s.png" % suffix)
	screen.free()


func _wastes(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	root.get_node("GameManager").set_locale("ru")
	progression.set_faction(&"elves")
	root.get_node("FactionManager").select_faction(&"elves")
	var wastes = world.get_territory(&"ashen_wastes")
	var o = load("res://resources/factions/orcs.tres")

	# Level 2: five fissures; one glowing, one erupting under an orc.
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = wastes.levels[1]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	var layout := {
		Vector2i(0, 0): &"forest_novice", Vector2i(1, 0): &"rune_sorcerer",
		Vector2i(0, 1): &"forest_novice", Vector2i(1, 1): &"frost_seer", Vector2i(3, 1): &"grove_guardian",
		Vector2i(0, 2): &"sun_priestess", Vector2i(1, 2): &"moon_seer", Vector2i(2, 2): &"rune_sorcerer",
		Vector2i(0, 3): &"forest_novice", Vector2i(1, 3): &"high_archmage", Vector2i(3, 3): &"grove_guardian",
		Vector2i(0, 4): &"spirit_summoner", Vector2i(1, 4): &"rune_sorcerer",
	}
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	for pair in [[&"orc_wolf_rider", 0, 6.6], [&"orc_warrior", 1, 6.0], [&"orc_brute", 2, 4.0],
			[&"orc_shieldbearer", 3, 7.2], [&"orc_berserker", 4, 5.5]]:
		var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
		e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle_figures(battle)
	battle.units.process_mode = Node.PROCESS_MODE_DISABLED
	var fissures = battle.fissures
	fissures._timers[fissures.cells.find(Vector2i(2, 0))] = 1.0  # glowing warning
	fissures._timers[fissures.cells.find(Vector2i(4, 2))] = 0.5  # erupting under the brute
	var erupted := [false]
	fissures.erupted.connect(func(_c, _h) -> void: erupted[0] = true)
	while not erupted[0]:
		await process_frame
	await create_timer(0.12).timeout
	await _save("wastes_field%s.png" % suffix, 2)
	battle.free()

	# Boss: forge armour on, flame breath down the middle lane.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = wastes.levels[4]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	f = battle.faction
	for cell in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 2), Vector2i(4, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		battle.units.place_unit(f.get_unit(&"rune_sorcerer" if cell.x != 4 else &"grove_guardian"), cell)
	var boss = battle.enemies.spawn_enemy(o.get_enemy(&"orc_forge_lord"), 2)
	boss.global_position.x = battle.grid.to_global(Vector2(6.4 * battle.grid.cell_size.x, 0)).x
	await create_timer(0.2).timeout
	boss.health.take_damage(boss.health.max_health * 0.4)
	var breathed := [0]
	boss.breathed.connect(func(_hit) -> void: breathed[0] += 1)
	Engine.time_scale = 3.0
	while breathed[0] < 1:
		await process_frame
	Engine.time_scale = 1.0
	breathed[0] = 0
	while breathed[0] < 1:
		await process_frame
	await create_timer(0.15).timeout
	await _save("wastes_boss%s.png" % suffix, 2)
	battle.free()

	# Campaign map with both earlier territories captured.
	for id in [&"forest_edge", &"blood_hills"]:
		for level in world.get_territory(id).levels:
			progression.complete_level(level, world.campaign)
	var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	screen.select_territory(wastes)
	await _save("wastes_map%s.png" % suffix)
	screen.close_panel()
	await _save("wastes_map_overview%s.png" % suffix)
	screen.free()


func _humans(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	var game := root.get_node("GameManager")
	game.set_locale("ru")
	progression.set_faction(&"humans")
	root.get_node("FactionManager").select_faction(&"humans")
	var o = load("res://resources/factions/orcs.tres")
	var edge = world.get_territory(&"forest_edge")

	# A full human line: every unit on the field against a mixed warband.
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = edge.levels[3]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	var layout := {
		Vector2i(0, 0): &"tax_collector", Vector2i(1, 0): &"archer", Vector2i(2, 0): &"archer",
		Vector2i(0, 1): &"tax_collector", Vector2i(1, 1): &"crossbowman", Vector2i(3, 1): &"shieldbearer",
		Vector2i(0, 2): &"standard_bearer", Vector2i(1, 2): &"crossbowman", Vector2i(2, 2): &"archer",
		Vector2i(4, 2): &"royal_knight",
		Vector2i(0, 3): &"tax_collector", Vector2i(1, 3): &"archer", Vector2i(4, 3): &"paladin",
		Vector2i(1, 4): &"archer", Vector2i(4, 4): &"swordsman",
	}
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	for pair in [[&"orc_warrior", 0, 6.4], [&"orc_shieldbearer", 1, 4.1], [&"orc_brute", 2, 5.3],
			[&"orc_berserker", 3, 5.1], [&"orc_warrior", 4, 5.1], [&"orc_wolf_rider", 1, 7.4]]:
		var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
		e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
	battle.pickups.spawn_sky_drop(25, 6)
	battle.pickups.spawn_produced(20, battle.grid.to_global(Vector2(52, 100)))
	await create_timer(1.6).timeout
	await _save("humans_battle%s.png" % suffix, 2)
	battle.free()

	# Faction screen with both playable factions, then cards and upgrades.
	var screen: Control = load("res://scenes/menus/faction_select.tscn").instantiate()
	root.add_child(screen)
	await _save("humans_factions%s.png" % suffix)
	screen.free()
	for i in 4:
		progression.complete_level(edge.levels[i], world.campaign)
	game.current_level = edge.levels[4]
	screen = load("res://scenes/menus/unit_select.tscn").instantiate()
	root.add_child(screen)
	await _save("humans_unit_select%s.png" % suffix)
	screen.free()
	screen = load("res://scenes/menus/upgrades.tscn").instantiate()
	root.add_child(screen)
	await _save("humans_upgrades%s.png" % suffix)
	screen.free()
	screen = load("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(screen)
	await _save("humans_main_menu%s.png" % suffix)
	screen.free()


func _save(file_name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + file_name))
	print("saved ", file_name, " ", image.get_size())


func _marches(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	root.get_node("GameManager").set_locale("ru")
	progression.set_faction(&"humans")
	root.get_node("FactionManager").select_faction(&"humans")
	var marches = world.get_territory(&"border_marches")
	var o = load("res://resources/factions/orcs.tres")

	# Level 3: wheat fields with collectors, a defended farmland.
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = marches.levels[2]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	var layout := {
		Vector2i(0, 2): &"tax_collector", Vector2i(1, 0): &"tax_collector", Vector2i(1, 4): &"tax_collector",
		Vector2i(1, 1): &"archer", Vector2i(1, 3): &"crossbowman", Vector2i(0, 0): &"archer",
		Vector2i(3, 2): &"standard_bearer", Vector2i(4, 2): &"swordsman", Vector2i(4, 1): &"shieldbearer",
		Vector2i(0, 4): &"archer", Vector2i(3, 3): &"archer",
	}
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	for pair in [[&"orc_wolf_rider", 0, 6.4], [&"orc_wolf_rider", 1, 5.2], [&"orc_warrior", 2, 5.0],
			[&"orc_drummer", 3, 7.4], [&"orc_wolf_rider", 4, 6.8]]:
		var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
		e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle_figures(battle)
	battle.units.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(0.3).timeout
	await _save("marches_field%s.png" % suffix, 2)
	battle.free()

	# Boss: the Warlord's rush at the front line.
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = marches.levels[4]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	f = battle.faction
	for cell in [Vector2i(0, 1), Vector2i(0, 3), Vector2i(1, 2), Vector2i(0, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		battle.units.place_unit(f.get_unit(&"archer" if cell.x != 0 else &"tax_collector"), cell)
	battle.units.place_unit(f.get_unit(&"shieldbearer"), Vector2i(4, 2))
	var boss = battle.enemies.spawn_enemy(o.get_enemy(&"orc_pack_warlord"), 2)
	boss.global_position.x = battle.grid.to_global(Vector2(7.6 * battle.grid.cell_size.x, 0)).x
	await create_timer(0.2).timeout
	boss.health.take_damage(boss.health.max_health * 0.3)
	var rushed := [0]
	boss.rushed.connect(func(_t, _x) -> void: rushed[0] += 1)
	while rushed[0] < 1:
		await process_frame
	await create_timer(0.08).timeout
	await _save("marches_boss%s.png" % suffix, 2)
	battle.free()

	# Campaign map of the humans: their home and the marches.
	var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	screen.select_territory(marches)
	await _save("marches_map%s.png" % suffix)
	screen.close_panel()
	await _save("marches_map_overview%s.png" % suffix)
	screen.free()


func _dwarves(suffix: String) -> void:
	await _faction_shots(suffix, &"dwarves", &"ironhold", {
		Vector2i(0, 0): &"prospector", Vector2i(1, 0): &"thunderer", Vector2i(3, 0): &"ironbreaker",
		Vector2i(0, 1): &"miner", Vector2i(1, 1): &"dwarf_cannon", Vector2i(2, 1): &"runesmith",
		Vector2i(3, 1): &"flamethrower",
		Vector2i(0, 2): &"prospector", Vector2i(1, 2): &"thunderer", Vector2i(2, 2): &"engineer",
		Vector2i(0, 3): &"miner", Vector2i(1, 3): &"thunderer", Vector2i(4, 3): &"ironbreaker",
		Vector2i(0, 4): &"prospector", Vector2i(2, 4): &"flamethrower",
	})


func _goblins(suffix: String) -> void:
	await _faction_shots(suffix, &"goblins", &"rust_warrens", {
		Vector2i(0, 0): &"scavenger", Vector2i(1, 0): &"slinger", Vector2i(2, 0): &"slinger",
		Vector2i(4, 0): &"spike_pit",
		Vector2i(0, 1): &"scavenger", Vector2i(1, 1): &"alchemist", Vector2i(3, 1): &"junk_wall",
		Vector2i(0, 2): &"tinker", Vector2i(1, 2): &"slinger", Vector2i(3, 2): &"snap_trap",
		Vector2i(5, 2): &"powder_keg",
		Vector2i(0, 3): &"scavenger", Vector2i(1, 3): &"alchemist", Vector2i(4, 3): &"junk_wall",
		Vector2i(0, 4): &"slinger", Vector2i(2, 4): &"spike_pit",
	})


func _undead(suffix: String) -> void:
	await _faction_shots(suffix, &"undead", &"dead_bog", {
		Vector2i(0, 0): &"gravedigger", Vector2i(1, 0): &"skeleton_archer", Vector2i(2, 0): &"skeleton_archer",
		Vector2i(4, 0): &"skeleton_warrior",
		Vector2i(0, 1): &"gravedigger", Vector2i(1, 1): &"lich", Vector2i(2, 1): &"banshee",
		Vector2i(3, 1): &"ghoul",
		Vector2i(0, 2): &"necromancer", Vector2i(1, 2): &"skeleton_archer", Vector2i(4, 2): &"bone_golem",
		Vector2i(0, 3): &"gravedigger", Vector2i(1, 3): &"lich", Vector2i(4, 3): &"skeleton_warrior",
		Vector2i(0, 4): &"skeleton_archer", Vector2i(2, 4): &"ghoul",
	})


func _faction_shots(suffix: String, faction_id: StringName, home_id: StringName, layout: Dictionary) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	var game := root.get_node("GameManager")
	var prefix := String(faction_id)
	game.set_locale("ru")
	progression.set_faction(faction_id)
	root.get_node("FactionManager").select_faction(faction_id)
	var o = load("res://resources/factions/orcs.tres")
	var edge = world.get_territory(&"forest_edge")

	# The whole host in front of its base against a mixed warband.
	var battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = edge.levels[3]
	battle.auto_start_waves = false
	root.add_child(battle)
	await process_frame
	var f = battle.faction
	for cell in layout:
		battle.units.place_unit(f.get_unit(layout[cell]), cell)
	for pair in [[&"orc_warrior", 0, 6.4], [&"orc_shieldbearer", 1, 4.6], [&"orc_brute", 2, 6.0],
			[&"orc_berserker", 3, 5.4], [&"orc_warrior", 4, 3.7], [&"orc_wolf_rider", 1, 7.4]]:
		var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
		e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
	battle.pickups.spawn_sky_drop(25, 6)
	if battle.resources.has_secondary():
		battle.pickups.spawn_produced(15, battle.grid.to_global(Vector2(52, 200)), true)
	await create_timer(4.2).timeout
	await _save("%s_battle%s.png" % [prefix, suffix], 2)
	battle.free()

	# The home on the campaign map, then factions, cards and upgrades.
	var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.select_territory(world.get_territory(home_id))
	await _save("%s_map%s.png" % [prefix, suffix])
	screen.free()
	screen = load("res://scenes/menus/faction_select.tscn").instantiate()
	root.add_child(screen)
	await _save("%s_factions%s.png" % [prefix, suffix])
	screen.free()
	for i in 4:
		progression.complete_level(edge.levels[i], world.campaign)
	game.current_level = edge.levels[4]
	screen = load("res://scenes/menus/unit_select.tscn").instantiate()
	root.add_child(screen)
	await _save("%s_unit_select%s.png" % [prefix, suffix])
	screen.free()
	screen = load("res://scenes/menus/upgrades.tscn").instantiate()
	root.add_child(screen)
	await _save("%s_upgrades%s.png" % [prefix, suffix])
	screen.free()


## Each new race's first front: its battlefield mid-fight with the boss and
## the territory on the campaign map.
func _fronts(suffix: String) -> void:
	var progression := root.get_node("ProgressionManager")
	var world := root.get_node("WorldMapManager")
	root.get_node("GameManager").set_locale("ru")
	var o = load("res://resources/factions/orcs.tres")
	var fronts := [
		[&"dwarves", &"stone_pass", &"orc_rockbreaker", 2, {Vector2i(0, 1): &"miner", Vector2i(1, 1): &"thunderer",
			Vector2i(0, 3): &"prospector", Vector2i(1, 3): &"dwarf_cannon", Vector2i(2, 2): &"runesmith",
			Vector2i(1, 2): &"thunderer", Vector2i(4, 2): &"ironbreaker", Vector2i(2, 0): &"flamethrower",
			Vector2i(1, 4): &"thunderer"}],
		[&"goblins", &"sulfur_mines", &"orc_fume_master", 1, {Vector2i(0, 0): &"scavenger", Vector2i(1, 0): &"slinger",
			Vector2i(0, 1): &"tinker", Vector2i(1, 1): &"alchemist", Vector2i(3, 1): &"junk_wall",
			Vector2i(0, 2): &"scavenger", Vector2i(1, 2): &"slinger", Vector2i(3, 3): &"spike_pit",
			Vector2i(0, 4): &"slinger", Vector2i(1, 3): &"alchemist"}],
		[&"undead", &"barrow_downs", &"orc_barrow_reaver", 2, {Vector2i(0, 0): &"gravedigger", Vector2i(1, 0): &"skeleton_archer",
			Vector2i(1, 1): &"lich", Vector2i(2, 1): &"banshee", Vector2i(0, 2): &"gravedigger",
			Vector2i(1, 2): &"necromancer", Vector2i(3, 2): &"bone_golem", Vector2i(1, 3): &"skeleton_archer",
			Vector2i(0, 4): &"gravedigger", Vector2i(2, 4): &"ghoul"}],
	]
	if suffix == "_far":
		fronts = [
			[&"elves", &"frost_fangs", &"orc_frost_chieftain", 4, {Vector2i(0, 0): &"forest_novice", Vector2i(1, 0): &"rune_sorcerer",
				Vector2i(0, 1): &"forest_novice", Vector2i(1, 1): &"frost_seer", Vector2i(0, 2): &"forest_novice",
				Vector2i(1, 2): &"rune_sorcerer", Vector2i(2, 2): &"sun_priestess", Vector2i(4, 2): &"grove_guardian",
				Vector2i(1, 3): &"moon_seer", Vector2i(1, 4): &"rune_sorcerer", Vector2i(0, 4): &"forest_novice"}],
			[&"humans", &"black_citadel", &"orc_overlord", 4, {Vector2i(0, 0): &"tax_collector", Vector2i(1, 0): &"archer",
				Vector2i(0, 1): &"tax_collector", Vector2i(1, 1): &"crossbowman", Vector2i(0, 2): &"tax_collector",
				Vector2i(1, 2): &"archer", Vector2i(2, 2): &"standard_bearer", Vector2i(4, 2): &"royal_knight",
				Vector2i(1, 3): &"paladin", Vector2i(1, 4): &"archer", Vector2i(0, 4): &"tax_collector"}],
		]
	for front in fronts:
		progression.set_faction(front[0])
		root.get_node("FactionManager").select_faction(front[0])
		var territory = world.get_territory(front[1])
		var battle = load("res://scenes/battle/battle.tscn").instantiate()
		battle.level = territory.levels[front[3]]
		battle.auto_start_waves = false
		root.add_child(battle)
		await process_frame
		for cell in front[4]:
			if not battle.grid.is_blocked(cell):
				battle.units.place_unit(battle.faction.get_unit(front[4][cell]), cell)
		var boss = battle.enemies.spawn_enemy(o.get_enemy(front[2]), 2)
		boss.global_position.x = battle.grid.to_global(Vector2(7.4 * battle.grid.cell_size.x, 0)).x
		for pair in [[&"orc_warrior", 0, 6.6], [&"orc_shieldbearer", 4, 5.8], [&"orc_berserker", 3, 7.6]]:
			var e = battle.enemies.spawn_enemy(o.get_enemy(pair[0]), pair[1])
			e.global_position.x = battle.grid.to_global(Vector2((pair[2] + 0.5) * battle.grid.cell_size.x, 0)).x
		await create_timer(2.5).timeout
		await _save("%s_battle%s.png" % [front[1], suffix], 2)
		battle.free()
		var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
		root.add_child(screen)
		await process_frame
		screen.select_territory(territory)
		await _save("%s_map%s.png" % [front[1], suffix])
		screen.free()


## Lets the placement "pop" of freshly placed defenders finish before the
## unit layer is frozen; otherwise they are captured squashed mid-animation.
func _settle_figures(battle) -> void:
	await create_timer(0.35).timeout
	for unit in battle.units.get_children():
		var figure = unit.get_node_or_null("Visual")
		if figure != null and figure is Node2D:
			figure.scale = Vector2.ONE
