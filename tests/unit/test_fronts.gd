extends TestCase
## The first fronts of the dwarves, goblins and undead: their own battlefields,
## cell features and art.

const CAMPAIGN := "res://resources/territories/campaign.tres"


func test_each_new_race_has_its_own_front() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	assert_empty(campaign.validate())
	var fronts := {&"dwarves": &"stone_pass", &"goblins": &"sulfur_mines", &"undead": &"barrow_downs"}
	for faction: StringName in fronts:
		var home := campaign.get_home(faction)
		var front := campaign.get_territory(fronts[faction])
		assert_not_null(front, "%s front exists" % faction)
		assert_eq(home.linked_territories, [fronts[faction]] as Array[StringName], "%s home leads to its front" % faction)
		assert_eq(front.levels.size(), 5)
		assert_eq(front.levels[4].level_type, &"boss")
		for level: LevelData in front.levels:
			assert_empty(level.validate())
			for unit in level.unlock_units:
				assert_true(String(unit.resource_path).contains("/%s/" % faction), "%s unlocks only its own units" % level.level_id)
	# The forest edge no longer hands out the new races' units.
	for level: LevelData in campaign.get_territory(&"forest_edge").levels:
		for unit in level.unlock_units:
			assert_true(String(unit.resource_path).contains("/elves/"), "forest edge unlocks elves only")


func test_front_features() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	var pass_level: LevelData = campaign.get_territory(&"stone_pass").levels[2]
	assert_true(pass_level.blocked_cells.size() >= 3, "the narrows are choked with boulders")
	assert_false(pass_level.fertile_cells.is_empty(), "ore veins")
	assert_eq(pass_level.battlefield_theme.terrain_style, "mountains")
	var mines: LevelData = campaign.get_territory(&"sulfur_mines").levels[1]
	assert_false(mines.fissure_cells.is_empty(), "sulphur vents")
	assert_eq(mines.fissure_effect.effect_id, &"acid")
	assert_true(mines.fissure_color.g > mines.fissure_color.r, "the gas glows green")
	assert_eq(mines.battlefield_theme.terrain_style, "caves")
	var barrows: LevelData = campaign.get_territory(&"barrow_downs").levels[0]
	assert_false(barrows.fertile_cells.is_empty(), "graves")
	assert_eq(barrows.battlefield_theme.terrain_style, "swamp")


func test_graves_feed_the_gravediggers() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	var level: LevelData = campaign.get_territory(&"barrow_downs").levels[0]
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.faction = FactionManager.get_faction(&"undead")
	battle.level = level
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(2)
	var digger: UnitData = battle.faction.get_unit(&"gravedigger")
	var on_grave := battle.units.place_unit(digger, level.fertile_cells[0])
	var plain_cell := Vector2i(2, 0) if not level.fertile_cells.has(Vector2i(2, 0)) else Vector2i(3, 0)
	var off_grave := battle.units.place_unit(digger, plain_cell)
	var producer_on: ResourceProducer = on_grave.find_children("*", "ResourceProducer", true, false)[0]
	var producer_off: ResourceProducer = off_grave.find_children("*", "ResourceProducer", true, false)[0]
	assert_true(producer_on.get_current_yield() > producer_off.get_current_yield(), "a grave yields more souls")
	battle.free()


func test_sulphur_gas_erupts_green() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	var level: LevelData = campaign.get_territory(&"sulfur_mines").levels[0]
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.faction = FactionManager.get_faction(&"goblins")
	battle.level = level
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(2)
	assert_eq(battle.fissures.glow_color, level.fissure_color)
	assert_eq(battle.fissures.cells.size(), level.fissure_cells.size())
	battle.free()


# --- The fronts' bosses -------------------------------------------------------------

const ORCS := "res://resources/factions/orcs.tres"
var battle: Battle


func after_each() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(battle):
		battle.free()


func _start(faction_id: StringName, level: LevelData) -> void:
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.faction = FactionManager.get_faction(faction_id)
	battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	add_child(battle)
	battle.combat.rng.seed = 7
	battle.sky_drops.config = null
	await wait_frames(1)


func _spawn_at(id: StringName, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy((load(ORCS) as FactionData).get_enemy(id), lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


func _front_boss(territory: StringName) -> EnemyData:
	var campaign: CampaignData = load(CAMPAIGN)
	for wave in campaign.get_territory(territory).levels[4].waves:
		for entry in wave.entries:
			if entry.enemy is BossData:
				return entry.enemy
	return null


func test_every_front_has_a_new_boss_of_its_own() -> void:
	var seen := {}
	for territory in [&"stone_pass", &"sulfur_mines", &"barrow_downs"]:
		var boss := _front_boss(territory)
		assert_not_null(boss, "%s ends with a boss" % territory)
		assert_empty(boss.validate())
		seen[boss.enemy_id] = true
	assert_eq(seen.keys().size(), 3, "three different bosses")
	assert_true(seen.has(&"orc_rockbreaker") and seen.has(&"orc_fume_master") and seen.has(&"orc_barrow_reaver"))


func test_rockbreaker_hurls_boulders_at_the_back_row() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"dwarves", campaign.get_territory(&"stone_pass").levels[4])
	var dwarves := battle.faction
	var front := battle.units.place_unit(dwarves.get_unit(&"thunderer"), Vector2i(4, 2))
	var back := battle.units.place_unit(dwarves.get_unit(&"prospector"), Vector2i(0, 2))
	var boss := _spawn_at(&"orc_rockbreaker", 2, 7.0) as BossController
	var throws := []
	boss.threw.connect(func(target: Combatant) -> void: throws.append(target))
	await simulate(1.5)
	assert_true(throws.is_empty(), "no throw before the stage begins")
	boss.health.take_damage(boss.health.max_health * 0.3)
	assert_true(boss.is_throw_enabled())
	await simulate(1.5)
	assert_eq(throws.size(), 1)
	assert_true(throws[0] == back, "the rearmost defender, not the front one")
	assert_true(back.health.current_health < back.health.max_health)
	assert_true(back.status.has(&"slam_stun"), "stunned by the boulder")
	assert_eq(front.health.current_health, front.health.max_health)


func test_fume_master_burrows_under_the_blocking_defender() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"goblins", campaign.get_territory(&"sulfur_mines").levels[4])
	var goblins := battle.faction
	var wall := battle.units.place_unit(goblins.get_unit(&"junk_wall"), Vector2i(6, 1))
	var behind := battle.units.place_unit(goblins.get_unit(&"slinger"), Vector2i(4, 1))
	var boss := _spawn_at(&"orc_fume_master", 1, 7.0) as BossController
	var digs := []
	boss.burrowed.connect(func(from_x: float, hit: Array[Combatant]) -> void: digs.append([from_x, hit]))
	boss.health.take_damage(boss.health.max_health * 0.25)
	assert_true(boss.is_burrow_enabled())
	var elapsed := 0.0
	while digs.is_empty() and elapsed < 5.0:
		await simulate(0.1)
		elapsed += 0.1
	assert_eq(digs.size(), 1, "dug under the wall")
	assert_true(battle.combat.lane_x(boss) < battle.combat.lane_x(wall), "came up behind the wall")
	assert_true((digs[0][1] as Array).has(behind), "the gas burst hit the slinger behind it")
	assert_true(behind.status.has(&"acid"))
	assert_true(boss.status.has(&"slam_stun"), "dazed by the dig: the defenders get to strike back")


func test_fume_master_never_burrows_into_the_base() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"goblins", campaign.get_territory(&"sulfur_mines").levels[4])
	battle.units.place_unit(battle.faction.get_unit(&"junk_wall"), Vector2i(2, 3))
	var boss := _spawn_at(&"orc_fume_master", 3, 2.8) as BossController
	var digs := []
	boss.burrowed.connect(func(from_x: float, _hit: Array[Combatant]) -> void: digs.append(from_x))
	boss.health.take_damage(boss.health.max_health * 0.25)
	await simulate(3.0)
	assert_true(digs.is_empty(), "no room behind a wall in column 2")


func test_barrow_reaver_raises_the_fallen_orcs() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"undead", campaign.get_territory(&"barrow_downs").levels[4])
	var boss := _spawn_at(&"orc_barrow_reaver", 2, 8.0) as BossController
	var risen := []
	boss.raised.connect(func(orc: Enemy) -> void: risen.append(orc))
	var early := _spawn_at(&"orc_warrior", 2, 7.0)
	early.health.take_damage(early.health.max_health)
	await wait_frames(2)
	assert_true(risen.is_empty(), "no raising before the stage begins")
	boss.health.take_damage(boss.health.max_health * 0.3)
	assert_true(boss.is_raise_enabled())
	var near := _spawn_at(&"orc_warrior", 1, 7.0)
	near.health.take_damage(near.health.max_health)
	await wait_frames(2)
	assert_eq(risen.size(), 1, "an orc fell near the reaver and rose again")
	var orc: Enemy = risen[0]
	assert_true(orc.is_alive())
	assert_eq(orc.lane, 1)
	assert_true(orc.health.current_health <= orc.health.max_health * 0.51, "rises at half health")
	# Far away or a second one during the cooldown: no raising.
	var far := _spawn_at(&"orc_warrior", 2, 1.0)
	far.health.take_damage(far.health.max_health)
	var quick := _spawn_at(&"orc_warrior", 2, 7.0)
	quick.health.take_damage(quick.health.max_health)
	await wait_frames(2)
	assert_eq(risen.size(), 1)
	assert_eq(boss.get_raised_count(), 1)
