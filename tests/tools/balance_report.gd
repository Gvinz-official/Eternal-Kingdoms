extends SceneTree
## Plays every campaign level with the AutoPlayer (real economy, deck from
## the units unlocked by then) and prints a balance report:
## godot --headless --path . -s res://tests/tools/balance_report.gd [-- --territory=blood_hills --level=3 --runs=3]
## Uses its own save file; never touches the player's progress.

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
	var only_territory := ""
	var runs := 1
	var reaction := 1.2
	var faction_id := &"elves"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--territory="):
			only_territory = arg.trim_prefix("--territory=")
		if arg.begins_with("--level="):
			only = int(arg.trim_prefix("--level="))
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		if arg == "--verbose":
			VERBOSE = true
		if arg.begins_with("--faction="):
			faction_id = StringName(arg.trim_prefix("--faction="))
		if arg.begins_with("--reaction="):
			reaction = float(arg.trim_prefix("--reaction="))
	var faction = root.get_node("FactionManager").get_faction(faction_id)
	root.get_node("FactionManager").select_faction(faction_id)
	var unlocked: Array = faction.starting_units.duplicate()
	# Territories in the order the faction reaches them from its home; the
	# deck grows with the units unlocked.
	for territory in _route(root.get_node("WorldMapManager").campaign, faction_id):
		for index in territory.levels.size():
			var level = territory.levels[index]
			var deck := _deck(faction, unlocked)
			var wanted: bool = (only_territory.is_empty() or only_territory == String(territory.territory_id)) \
				and (only == 0 or only == index + 1)
			if wanted:
				for run in runs:
					var result := await _play(level, deck, reaction, run)
					print("%s %d run%d: %s" % [territory.territory_id, index + 1, run + 1, result])
			for unit in level.unlock_units:
				if faction.units.has(unit) and not unlocked.has(unit):
					unlocked.append(unit)
	await root.get_node("AudioManager").shutdown()
	quit()


## Territories with battles, breadth-first from the faction's home.
func _route(campaign: CampaignData, faction_id: StringName) -> Array[TerritoryData]:
	var home := campaign.get_home(faction_id)
	var order: Array[TerritoryData] = []
	var queue: Array[TerritoryData] = [home]
	var seen := {home.territory_id: true}
	while not queue.is_empty():
		var territory: TerritoryData = queue.pop_front()
		if not territory.levels.is_empty():
			order.append(territory)
		var links := territory.linked_territories.duplicate()
		for other in campaign.territories:
			if other.linked_territories.has(territory.territory_id) and not links.has(other.territory_id):
				links.append(other.territory_id)
		for link in links:
			var next := campaign.get_territory(link)
			if next != null and not seen.has(link) and not next.starts_captured:
				seen[link] = true
				queue.append(next)
	return order


## The bot's deck: economy, then attackers and specialists, up to 6 cards.
func _deck(faction, unlocked: Array) -> Array[UnitData]:
	var priority := [&"forest_novice", &"rune_sorcerer", &"frost_seer", &"grove_guardian", &"moon_seer",
		&"high_archmage", &"sun_priestess", &"spirit_summoner",
		&"tax_collector", &"archer", &"crossbowman", &"shieldbearer", &"royal_knight", &"standard_bearer",
		&"paladin", &"swordsman",
		&"prospector", &"miner", &"thunderer", &"ironbreaker", &"dwarf_cannon", &"flamethrower", &"runesmith", &"engineer",
		&"scavenger", &"slinger", &"alchemist", &"junk_wall", &"snap_trap", &"powder_keg", &"spike_pit", &"tinker",
		&"gravedigger", &"skeleton_archer", &"ghoul", &"lich", &"skeleton_warrior", &"necromancer", &"bone_golem", &"banshee"]
	var deck: Array[UnitData] = []
	for id in priority:
		var unit = faction.get_unit(id)
		if unit != null and unlocked.has(unit) and deck.size() < faction.deck_size:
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
		# A long fight: say who is still alive, to find stalemates.
		if VERBOSE and int(elapsed) % 60 == 0 and elapsed >= 360.0:
			var alive := []
			for row in GridManager.ROWS:
				for orc in battle.combat.get_combatants(Combatant.Team.ENEMIES, row):
					alive.append("%s@%d,%.1f(hp %d)" % [orc.data.enemy_id, row, battle.combat.lane_x(orc) / battle.grid.cell_size.x,
						int(orc.health.current_health)])
			log.append("  t~%ds orcs alive: %s" % [int(elapsed), alive])
	Engine.time_scale = 1.0
	paused = false
	var outcome: String = ["TIMEOUT", "VICTORY", "DEFEAT"][battle.outcome]
	if battle.outcome == 0:
		for orc in battle.enemies.get_enemies():
			log.append("  left: %s lane %d x=%.0f hp=%.0f/%.0f state=%d blocked=%s speed=%.1f effects=%s locked=%s" % [
				orc.data.enemy_id, orc.lane, battle.combat.lane_x(orc), orc.health.current_health,
				orc.health.max_health, orc.state, orc._is_blocked(), orc.get_move_speed(),
				orc.status.get_effect_ids(), orc.movement_locked])
	var defenses_used: int = 5 - battle.base.get_ready_count()
	var line := "%s t=%ds defenses_used=%d energy_left=%d collected=%d placed=%s" % [outcome, int(elapsed),
		defenses_used, battle.resources.get_amount(), bot.collected, bot.placed]
	bot.free()
	battle.free()
	return line + "\n" + "\n".join(log)
