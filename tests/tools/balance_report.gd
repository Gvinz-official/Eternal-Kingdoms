extends SceneTree
## Plays every campaign level with the AutoPlayer (real economy, deck from
## the units unlocked by then) and prints a balance report:
## godot --headless --path . -s res://tests/tools/balance_report.gd [-- --level=3 --runs=3]
## Uses its own save file; never touches the player's progress.

const LEVELS := "res://resources/levels/forest_edge/forest_edge_%d.tres"
const BATTLE := "res://scenes/battle/battle.tscn"
const BOT := "res://tests/tools/auto_player.gd"
const TIME_SCALE := 8.0
const TIME_LIMIT := 900.0
static var VERBOSE := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("ProgressionManager").configure("user://balance_progress.cfg")
	root.get_node("ProgressionManager").reset_progress()
	var only := 0
	var runs := 1
	var reaction := 1.2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			only = int(arg.trim_prefix("--level="))
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		if arg == "--verbose":
			VERBOSE = true
		if arg.begins_with("--reaction="):
			reaction = float(arg.trim_prefix("--reaction="))
	var faction = root.get_node("FactionManager").get_faction(&"elves")
	root.get_node("FactionManager").select_faction(&"elves")
	var unlocked: Array = faction.starting_units.duplicate()
	for index in range(1, 6):
		var level = load(LEVELS % index)
		var deck := _deck(faction, unlocked)
		if only == 0 or only == index:
			for run in runs:
				var result := await _play(level, deck, reaction, run)
				print("L%d run%d: %s" % [index, run + 1, result])
		for unit in level.unlock_units:
			if not unlocked.has(unit):
				unlocked.append(unit)
	await root.get_node("AudioManager").shutdown()
	quit()


## The bot's deck: economy, then attackers and specialists, up to 6 cards.
func _deck(faction, unlocked: Array) -> Array[UnitData]:
	var priority := [&"forest_novice", &"rune_sorcerer", &"frost_seer", &"grove_guardian", &"moon_seer",
		&"high_archmage", &"sun_priestess", &"spirit_summoner"]
	var deck: Array[UnitData] = []
	for id in priority:
		var unit = faction.get_unit(id)
		if unlocked.has(unit) and deck.size() < faction.deck_size:
			deck.append(unit)
	return deck


func _play(level, deck: Array[UnitData], reaction: float, seed_offset: int) -> String:
	var battle = load(BATTLE).instantiate()
	battle.level = level
	battle.deck_units = deck
	battle.record_progress = false
	battle.apply_upgrades = false
	root.add_child(battle)
	if battle.debug_spawner != null:
		battle.debug_spawner.queue_free()
	var bot = load(BOT).new()
	bot.reaction_time = reaction + seed_offset * 0.3
	root.add_child(bot)
	bot.attach(battle)
	var log := []
	var clock := [0.0]
	battle.enemies.enemy_reached_base.connect(func(enemy) -> void:
		var lane_units := []
		for d in battle.units.get_units():
			if d.cell.y == enemy.lane:
				lane_units.append("%s@%d" % [d.data.unit_id, d.cell.x])
		log.append("  t~%ds lane %d breached by %s; lane has %s; wave %d" % [int(clock[0]), enemy.lane,
			enemy.data.enemy_id, lane_units, battle.waves.get_wave_number()]))
	battle.deployment.deployed.connect(func(defender, unit, cell) -> void:
		if VERBOSE:
			var xs := []
			for e in battle.combat.get_combatants(1, cell.y):
				xs.append(int(battle.combat.lane_x(e)))
			log.append("  t~%ds placed %s at %s (energy now %d, enemies x=%s)" % [int(clock[0]), unit.unit_id, cell,
				battle.resources.get_amount(), xs]))
	battle.units.unit_removed.connect(func(defender, cell) -> void:
		if VERBOSE:
			log.append("  t~%ds lost %s at %s" % [int(clock[0]), defender.data.unit_id, cell]))
	Engine.time_scale = TIME_SCALE
	var elapsed := 0.0
	while battle.outcome == 0 and elapsed < TIME_LIMIT:
		await create_timer(5.0, true, true).timeout
		elapsed += 5.0
		clock[0] = elapsed
	Engine.time_scale = 1.0
	paused = false
	var outcome: String = ["TIMEOUT", "VICTORY", "DEFEAT"][battle.outcome]
	var defenses_used: int = 5 - battle.base.get_ready_count()
	var line := "%s t=%ds defenses_used=%d energy_left=%d collected=%d placed=%s" % [outcome, int(elapsed),
		defenses_used, battle.resources.get_amount(), bot.collected, bot.placed]
	bot.free()
	battle.free()
	return line + "\n" + "\n".join(log)
