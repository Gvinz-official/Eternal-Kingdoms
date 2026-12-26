extends TestCase
## The fourth playable faction, Goblins (Underground Clans): traps that
## enemies walk into, alchemy, cheap fast units, loot from every kill, the
## Blast Trap and the Rust Warrens (GDD sections 3.5, 5 and 9).

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const SAVE := "user://test_goblins.cfg"

var battle: Battle
var goblins: FactionData
var orcs: FactionData


func before_each() -> void:
	goblins = FactionManager.get_faction(&"goblins")
	orcs = load(ORCS)
	await _start(null)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()
	SaveManager.new(SAVE).delete()


func _start(level: LevelData) -> void:
	if is_instance_valid(battle):
		battle.free()
	battle = load(BATTLE).instantiate()
	battle.faction = goblins
	if level != null:
		battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	battle.deck_units = goblins.units.duplicate()
	add_child(battle)
	battle.combat.rng.seed = 61
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(goblins.get_unit(id), cell)


func _spawn_at(id: StringName, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(orcs.get_enemy(id), lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


func _trap(unit: Node) -> Trap:
	for child in unit.get_children():
		if child is Trap:
			return child
	return null


func _column_of(enemy: Enemy) -> float:
	return battle.combat.lane_x(enemy) / battle.grid.cell_size.x


# --- Faction ---------------------------------------------------------------------

func test_goblins_are_a_valid_playable_faction_with_traps() -> void:
	assert_not_null(goblins)
	assert_empty(goblins.validate())
	assert_true(FactionManager.get_playable_factions().has(goblins))
	assert_eq(goblins.units.size(), 8)
	var traps := goblins.units.filter(func(u: UnitData) -> bool: return u.unit_role == &"trap")
	assert_eq(traps.size(), 3, "snare, spike pit and powder keg")
	for unit in goblins.units:
		for other in FactionManager.get_playable_factions():
			if other != goblins:
				assert_false(other.units.has(unit), "%s is the goblins' own" % unit.unit_id)
	assert_eq(goblins.economy.resource_id, &"loot")
	assert_eq(goblins.last_defense_style, &"blast_trap")
	assert_eq(goblins.base_style, &"warren")
	assert_eq(goblins.upgrades.size(), 13)


func test_every_kill_brings_loot() -> void:
	var before := battle.resources.get_amount()
	var orc := _spawn_at(&"orc_warrior", 2, 6.0)
	orc.kill()
	await wait_frames(2)
	var expected := roundi(orc.data.reward * goblins.economy.kill_reward_multiplier)
	assert_true(expected > 0)
	assert_eq(battle.resources.get_amount(), before + expected)


# --- Traps -----------------------------------------------------------------------

func test_enemies_walk_over_a_trap_instead_of_stopping() -> void:
	var trap := _place(&"spike_pit", Vector2i(4, 2))
	assert_true(trap.is_concealed())
	var orc := _spawn_at(&"orc_warrior", 2, 5.2)
	await simulate(15.0)
	assert_true(is_instance_valid(orc) and orc.is_alive())
	assert_true(_column_of(orc) < 3.6, "walked past the pit, now at %.1f" % _column_of(orc))
	assert_null(battle.combat.find_blocking_defender(orc, 0.5), "nothing to stop at")


func test_snap_trap_arms_then_bites_once_and_stuns() -> void:
	var trap := _place(&"snap_trap", Vector2i(4, 2))
	var component := _trap(trap)
	assert_false(component.is_armed(), "still being set")
	# An orc crossing while it arms walks on unharmed.
	var early := _spawn_at(&"orc_warrior", 2, 3.9)
	await simulate(1.0)
	assert_eq(early.health.current_health, early.health.max_health)
	early.kill()
	await simulate(6.0)
	assert_true(component.is_armed())
	var orc := _spawn_at(&"orc_brute", 2, 4.1)
	var before := orc.health.current_health
	await simulate(0.6)
	assert_true(orc.health.current_health < before, "bitten")
	assert_true(orc.status.has(&"stunned"))
	assert_false(is_instance_valid(trap) and trap.is_alive(), "single use: gone")
	assert_null(battle.units.get_unit_at(Vector2i(4, 2)), "the cell is free again")


func test_spike_pit_keeps_hurting_and_slowing() -> void:
	var pit := _place(&"spike_pit", Vector2i(4, 2))
	await simulate(2.5)
	var orc := _spawn_at(&"orc_warrior", 2, 3.9)
	orc.process_mode = Node.PROCESS_MODE_DISABLED  # stands on the pit
	var hp := orc.health.current_health
	await simulate(1.2)
	orc.process_mode = Node.PROCESS_MODE_INHERIT
	await simulate(0.1)
	assert_true(orc.health.current_health < hp - 20.0, "several hits")
	assert_true(orc.status.has(&"spiked"), "slowed")
	assert_true(pit.is_alive(), "the pit stays")


func test_powder_keg_blows_up_three_lanes_by_itself() -> void:
	var near := _spawn_at(&"orc_warrior", 2, 4.8)
	var side := _spawn_at(&"orc_warrior", 3, 4.0)
	var far_lane := _spawn_at(&"orc_warrior", 0, 4.0)
	var far := _spawn_at(&"orc_warrior", 2, 8.0)
	for orc in [near, side, far_lane, far]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	var keg := _place(&"powder_keg", Vector2i(4, 2))
	await simulate(2.0)
	assert_false(is_instance_valid(keg) and keg.is_alive(), "the keg is gone")
	assert_false(is_instance_valid(near) and near.is_alive(), "blown up")
	assert_false(is_instance_valid(side) and side.is_alive(), "neighbouring lane too")
	assert_eq(far_lane.health.current_health, far_lane.health.max_health, "two lanes away")
	assert_eq(far.health.current_health, far.health.max_health, "out of the blast")


func test_enemy_shooters_ignore_traps() -> void:
	_place(&"spike_pit", Vector2i(3, 2))
	var thrower := _spawn_at(&"orc_axe_thrower", 2, 6.0)
	assert_null(battle.combat.find_defender_target(thrower, 9.0), "a hidden trap is no target")
	var slinger := _place(&"slinger", Vector2i(1, 2))
	assert_true(battle.combat.find_defender_target(thrower, 9.0) == slinger)


func test_damage_upgrades_reach_traps() -> void:
	var trap := _place(&"snap_trap", Vector2i(4, 2))
	trap.data = trap.data.duplicate()
	trap.data.damage = 2.0
	await simulate(6.5)
	var orc := _spawn_at(&"orc_brute", 2, 4.1)
	var before := orc.health.current_health
	await simulate(1.0)
	var dealt := before - orc.health.current_health
	var single := CombatManager.mitigate(450.0, &"physical", orc.get_armor(), 0.0)
	assert_true(dealt > single * 1.5, "doubled damage stat doubles the bite (%.0f vs %.0f)" % [dealt, single])


# --- Other units -------------------------------------------------------------------

func test_tinker_sets_snap_traps_ahead() -> void:
	_place(&"tinker", Vector2i(1, 2))
	await simulate(20.0)
	var traps := 0
	for column in range(2, 6):
		var unit := battle.units.get_unit_at(Vector2i(column, 2))
		if unit != null and unit.data.unit_id == &"snap_trap":
			traps += 1
	assert_eq(traps, 2, "two snares at most")


func test_alchemist_acid_eats_armour() -> void:
	_place(&"alchemist", Vector2i(1, 2))
	var orc := _spawn_at(&"orc_shieldbearer", 2, 6.0)
	orc.process_mode = Node.PROCESS_MODE_DISABLED
	var armor := orc.get_armor()
	var elapsed := 0.0
	while not orc.status.has(&"acid") and elapsed < 6.0:
		await simulate(0.2)
		elapsed += 0.2
	assert_true(orc.status.has(&"acid"))
	assert_eq(orc.get_armor(), maxf(armor - 20.0, 0.0))


# --- Campaign ---------------------------------------------------------------------

func test_every_terrain_on_the_map_is_translated() -> void:
	for terrain in TerritoryData.TERRAINS:
		var key := "TERRAIN_" + String(terrain).to_upper()
		for locale in ["ru", "en"]:
			TranslationServer.set_locale(locale)
			assert_ne(tr(key), key, "%s in %s" % [key, locale])
	TranslationServer.set_locale("ru")


func test_goblins_start_in_the_rust_warrens() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	assert_empty(campaign.validate())
	assert_eq(campaign.get_home(&"goblins").territory_id, &"rust_warrens")
	SaveManager.new(SAVE).delete()
	var progression: Node = load("res://scripts/progression/progression_manager.gd").new()
	progression.configure(SAVE)
	add_child(progression)
	progression.set_faction(&"goblins")
	var world: Node = load("res://scripts/progression/world_map_manager.gd").new()
	world.progression = progression
	world.campaign = campaign
	add_child(world)
	assert_eq(world.get_status(campaign.get_territory(&"rust_warrens")), TerritoryData.Status.CAPTURED)
	assert_eq(world.get_status(campaign.get_territory(&"sulfur_mines")), TerritoryData.Status.AVAILABLE)
	assert_eq(world.get_status(campaign.get_territory(&"forest_edge")), TerritoryData.Status.LOCKED, "own front first")
	for level in campaign.get_territory(&"sulfur_mines").levels:
		progression.complete_level(level, campaign, goblins)
	assert_eq(progression.get_unlocked_units(goblins).size(), 8, "the sulphur mines open every goblin unit")
	assert_eq(world.get_status(campaign.get_territory(&"blood_hills")), TerritoryData.Status.AVAILABLE)
	world.free()
	progression.free()


func test_goblins_can_win_the_chieftain_level_with_a_full_defence() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(campaign.get_territory(&"forest_edge").levels[4])
	battle.waves.rng.seed = 21
	battle.combat.rng.seed = 21
	var columns := [&"alchemist", &"slinger", &"alchemist", &"slinger", &"slinger", &"slinger",
		&"spike_pit", &"junk_wall"]
	for lane in GridManager.ROWS:
		for column in columns.size():
			var cell := Vector2i(column, lane)
			if not battle.grid.is_blocked(cell):
				_place(columns[column], cell)
	var elapsed := 0.0
	battle.waves.start(battle.level)
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 700.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left" % [
		elapsed, battle.base.get_ready_count()])
