extends TestCase
## The third playable faction, Dwarves (Mountain Kingdom): two battle
## resources (gold and metal), heavy armour, engineering and siege guns, the
## Iron Gates and the mountain fortress (GDD sections 3.3, 5 and 9).

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const SAVE := "user://test_dwarves.cfg"

var battle: Battle
var dwarves: FactionData
var orcs: FactionData


func before_each() -> void:
	dwarves = FactionManager.get_faction(&"dwarves")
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
	battle.faction = dwarves
	if level != null:
		battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	battle.deck_units = dwarves.units.duplicate()
	add_child(battle)
	battle.combat.rng.seed = 53
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(dwarves.get_unit(id), cell)


func _spawn_at(id: StringName, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(orcs.get_enemy(id), lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


func _component(unit: Node, type: Variant) -> Node:
	for child in unit.get_children():
		if is_instance_of(child, type):
			return child
	return null


# --- Faction ---------------------------------------------------------------------

func test_dwarves_are_a_valid_playable_faction_with_eight_units() -> void:
	assert_not_null(dwarves)
	assert_empty(dwarves.validate())
	assert_true(FactionManager.get_playable_factions().has(dwarves))
	assert_eq(dwarves.units.size(), 8)
	var roles := {}
	for unit in dwarves.units:
		roles[unit.unit_role] = true
		for other in FactionManager.get_playable_factions():
			if other != dwarves:
				assert_false(other.units.has(unit), "%s is the dwarves' own" % unit.unit_id)
	assert_true(roles.size() >= 6, "varied roles: %s" % [roles.keys()])
	assert_eq(dwarves.last_defense_style, &"iron_gates")
	assert_eq(dwarves.base_style, &"fortress")
	assert_eq(dwarves.upgrades.size(), 13)


func test_two_resources_gold_and_metal() -> void:
	var economy := dwarves.economy
	assert_true(economy.has_secondary())
	assert_eq(economy.secondary_resource_id, &"metal")
	assert_eq(battle.resources.get_amount(), economy.starting_amount)
	assert_eq(battle.resources.get_secondary(), economy.secondary_starting_amount)
	var metal_units := dwarves.units.filter(func(u: UnitData) -> bool: return u.secondary_cost > 0)
	assert_true(metal_units.size() >= 4, "guards, machines and guns cost metal")
	assert_false(FactionManager.get_faction(&"elves").economy.has_secondary(), "the elves have one resource")


func test_metal_units_need_both_resources_and_spend_both_once() -> void:
	var guard := dwarves.get_unit(&"ironbreaker")
	battle.resources.add(1000)
	battle.resources.add_secondary(-1)  # ignored
	var metal := battle.resources.get_secondary()
	assert_true(metal >= guard.secondary_cost)
	var gold_before := battle.resources.get_amount()
	assert_not_null(battle.deployment.deploy(guard, Vector2i(3, 2)))
	assert_eq(battle.resources.get_amount(), gold_before - guard.resource_cost)
	assert_eq(battle.resources.get_secondary(), metal - guard.secondary_cost)
	# Out of metal: the card is refused even with plenty of gold.
	battle.resources.try_spend(0, battle.resources.get_secondary())
	var engineer := dwarves.get_unit(&"engineer")
	assert_eq(battle.deployment.get_card_state(engineer), Deployment.Result.NOT_ENOUGH_RESOURCE)
	var gold := battle.resources.get_amount()
	assert_null(battle.deployment.deploy(engineer, Vector2i(1, 1)))
	assert_eq(battle.resources.get_amount(), gold, "nothing spent on a refusal")


func test_miner_digs_metal_that_is_credited_to_the_metal_counter() -> void:
	var miner := _place(&"miner", Vector2i(0, 2))
	var producer := _component(miner, ResourceProducer) as ResourceProducer
	assert_true(producer.produces_secondary)
	var before_gold := battle.resources.get_amount()
	var before_metal := battle.resources.get_secondary()
	producer._timer = 0.0
	producer._physics_process(0.016)
	var pickups := battle.pickups.get_active_pickups()
	await wait_frames(1)
	pickups = battle.pickups.get_active_pickups()
	assert_eq(pickups.size(), 1)
	assert_true(pickups[0].secondary)
	assert_eq(pickups[0].style, &"ingot")
	await simulate(1.0)
	assert_true(battle.pickups.collect(pickups[0]))
	assert_eq(battle.resources.get_secondary(), before_metal + dwarves.get_unit(&"miner").production_amount)
	assert_eq(battle.resources.get_amount(), before_gold, "metal is not gold")


func test_hud_shows_metal_and_cards_show_metal_cost() -> void:
	assert_true(battle.hud.has_secondary())
	assert_eq(battle.hud.get_secondary_amount_text(), str(battle.resources.get_secondary()))
	battle.resources.add_secondary(10)
	assert_eq(battle.hud.get_secondary_amount_text(), str(battle.resources.get_secondary()))
	for card in battle.hud.get_cards():
		var expected := str(card.unit.secondary_cost) if card.unit.secondary_cost > 0 else ""
		assert_eq(card.get_secondary_cost_text(), expected, String(card.unit.unit_id))


# --- Units -------------------------------------------------------------------------

func test_ironbreaker_stone_skin_caps_every_hit() -> void:
	var guard := _place(&"ironbreaker", Vector2i(3, 2))
	var hit := AttackPayload.new()
	hit.damage = 500.0
	hit.damage_type = &"true"
	var info := battle.combat.deal_damage(guard, hit)
	assert_eq(info.applied, 45.0, "a huge blow takes at most 45")
	hit.damage = 10.0
	info = battle.combat.deal_damage(guard, hit)
	assert_eq(info.applied, 10.0, "small blows go through")


func test_engineer_builds_a_barricade_ahead() -> void:
	_place(&"engineer", Vector2i(1, 2))
	await simulate(4.0)
	var barricade: Defender = battle.units.get_unit_at(Vector2i(2, 2))
	if barricade == null:
		barricade = battle.units.get_unit_at(Vector2i(3, 2))
	assert_not_null(barricade, "a barricade in front of the engineer")
	assert_eq(barricade.data.unit_id, &"iron_barricade")
	assert_true(barricade.get_armor() >= 40.0)


func test_runesmith_wards_allies_with_armour() -> void:
	var smith := _place(&"runesmith", Vector2i(2, 2))
	var near := _place(&"thunderer", Vector2i(3, 2))
	var other_lane := _place(&"thunderer", Vector2i(2, 1))
	var far := _place(&"thunderer", Vector2i(6, 2))
	await simulate(1.5)
	assert_true(near.status.has(&"rune_ward"))
	assert_true(other_lane.status.has(&"rune_ward"), "neighbouring lane")
	assert_true(smith.status.has(&"rune_ward"), "the smith wards himself")
	assert_false(far.status.has(&"rune_ward"), "out of reach")
	assert_eq(near.get_armor(), dwarves.get_unit(&"thunderer").armor + 25.0)


func test_flamethrower_burns_every_orc_close_ahead_only() -> void:
	_place(&"flamethrower", Vector2i(2, 2))
	var near := _spawn_at(&"orc_warrior", 2, 3.2)
	var near2 := _spawn_at(&"orc_warrior", 2, 4.2)
	var far := _spawn_at(&"orc_warrior", 2, 7.5)
	for orc in [near, near2, far]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.0)
	assert_true(near.health.current_health < near.health.max_health)
	assert_true(near2.health.current_health < near2.health.max_health, "the jet reaches the second orc too")
	assert_true(near.status.has(&"burning"), "set alight")
	assert_eq(far.health.current_health, far.health.max_health, "beyond 2.5 cells")


func test_cannon_ball_splashes_the_crowd() -> void:
	_place(&"dwarf_cannon", Vector2i(0, 2))
	var front := _spawn_at(&"orc_warrior", 2, 6.0)
	var behind := _spawn_at(&"orc_warrior", 2, 6.5)
	for orc in [front, behind]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	var elapsed := 0.0
	while front.health.current_health == front.health.max_health and elapsed < 6.0:
		await simulate(0.2)
		elapsed += 0.2
	await simulate(0.2)
	assert_true(front.health.current_health < front.health.max_health)
	assert_true(behind.health.current_health < behind.health.max_health, "splash")


# --- Campaign ---------------------------------------------------------------------

func test_dwarves_start_in_ironhold_next_to_the_stone_pass() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	assert_empty(campaign.validate())
	assert_eq(campaign.get_home(&"dwarves").territory_id, &"ironhold")
	SaveManager.new(SAVE).delete()
	var progression: Node = load("res://scripts/progression/progression_manager.gd").new()
	progression.configure(SAVE)
	add_child(progression)
	progression.set_faction(&"dwarves")
	var world: Node = load("res://scripts/progression/world_map_manager.gd").new()
	world.progression = progression
	world.campaign = campaign
	add_child(world)
	assert_eq(world.get_status(campaign.get_territory(&"ironhold")), TerritoryData.Status.CAPTURED)
	assert_eq(world.get_status(campaign.get_territory(&"stone_pass")), TerritoryData.Status.AVAILABLE)
	assert_eq(world.get_status(campaign.get_territory(&"forest_edge")), TerritoryData.Status.LOCKED, "own front first")
	assert_eq(world.get_status(campaign.get_territory(&"heartwood")), TerritoryData.Status.LOCKED)
	var front: TerritoryData = campaign.get_territory(&"stone_pass")
	var result: RewardResult = progression.complete_level(front.levels[0], campaign, dwarves)
	assert_eq(result.unlocked_units.size(), 1)
	assert_true(result.unlocked_units[0] == dwarves.get_unit(&"ironbreaker"))
	for level in front.levels:
		progression.complete_level(level, campaign, dwarves)
	assert_eq(progression.get_unlocked_units(dwarves).size(), 8, "the stone pass opens every dwarf unit")
	assert_eq(world.get_status(front), TerritoryData.Status.CAPTURED)
	assert_eq(world.get_status(campaign.get_territory(&"blood_hills")), TerritoryData.Status.AVAILABLE)
	world.free()
	progression.free()


func test_dwarves_can_win_the_chieftain_level_with_a_full_defence() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(campaign.get_territory(&"forest_edge").levels[4])
	battle.waves.rng.seed = 21
	battle.combat.rng.seed = 21
	var columns := [&"dwarf_cannon", &"thunderer", &"thunderer", &"runesmith", &"thunderer",
		&"flamethrower", &"ironbreaker", &"ironbreaker"]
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
