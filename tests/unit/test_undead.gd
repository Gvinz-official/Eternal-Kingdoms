extends TestCase
## The fifth playable faction, Undead (Kingdom of the Dead): necromancy,
## summoning and attrition. Souls come from every death on the field, their
## own included (GDD sections 3.6, 5 and 9).

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const SAVE := "user://test_undead.cfg"

var battle: Battle
var undead: FactionData
var orcs: FactionData


func before_each() -> void:
	undead = FactionManager.get_faction(&"undead")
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
	battle.faction = undead
	if level != null:
		battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	battle.deck_units = undead.units.duplicate()
	add_child(battle)
	battle.combat.rng.seed = 71
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(undead.get_unit(id), cell)


func _spawn_at(id: StringName, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(orcs.get_enemy(id), lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


func _hit(target: Combatant, amount: float) -> DamageInfo:
	var payload := AttackPayload.new()
	payload.damage = amount
	payload.damage_type = &"true"
	return battle.combat.deal_damage(target, payload)


# --- Faction ---------------------------------------------------------------------

func test_undead_are_a_valid_playable_faction() -> void:
	assert_not_null(undead)
	assert_empty(undead.validate())
	assert_true(FactionManager.get_playable_factions().has(undead))
	assert_eq(FactionManager.get_playable_factions().size(), 5, "elves, humans, dwarves, goblins, undead")
	assert_eq(undead.units.size(), 8)
	for unit in undead.units:
		for other in FactionManager.get_playable_factions():
			if other != undead:
				assert_false(other.units.has(unit), "%s is the undead's own" % unit.unit_id)
	assert_eq(undead.economy.resource_id, &"souls")
	assert_eq(undead.last_defense_style, &"last_curse")
	assert_eq(undead.base_style, &"crypt")
	assert_eq(undead.upgrades.size(), 13)


func test_souls_come_from_enemy_deaths_and_own_deaths() -> void:
	var before := battle.resources.get_amount()
	var orc := _spawn_at(&"orc_warrior", 2, 6.0)
	orc.kill()
	await wait_frames(2)
	var from_kill := roundi(orc.data.reward * undead.economy.kill_reward_multiplier)
	assert_true(from_kill > 0)
	assert_eq(battle.resources.get_amount(), before + from_kill)
	var ghoul := _place(&"ghoul", Vector2i(3, 1))
	before = battle.resources.get_amount()
	ghoul.kill()
	await wait_frames(2)
	assert_eq(battle.resources.get_amount(),
		before + roundi(ghoul.data.resource_cost * undead.economy.death_refund_ratio), "part of the cost back")


func test_other_factions_get_nothing_back_for_their_dead() -> void:
	assert_eq(FactionManager.get_faction(&"elves").economy.death_refund_ratio, 0.0)
	assert_eq(FactionManager.get_faction(&"humans").economy.death_refund_ratio, 0.0)


# --- Units -------------------------------------------------------------------------

func test_skeleton_warrior_reassembles_once() -> void:
	var skeleton := _place(&"skeleton_warrior", Vector2i(3, 2))
	_hit(skeleton, 10000.0)
	assert_true(skeleton.is_alive(), "the first killing blow leaves it standing")
	await wait_frames(2)
	assert_eq(skeleton.health.current_health, skeleton.health.max_health * 0.5, "back at half health")
	_hit(skeleton, 10000.0)
	assert_false(skeleton.is_alive(), "the second one is final")


func test_ghoul_heals_by_feeding() -> void:
	var ghoul := _place(&"ghoul", Vector2i(3, 2))
	_hit(ghoul, 300.0)
	var wounded := ghoul.health.current_health
	var orc := _spawn_at(&"orc_brute", 2, 3.9)
	orc.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(3.0)
	assert_true(orc.health.current_health < orc.health.max_health, "the ghoul bites")
	assert_true(ghoul.health.current_health > wounded, "and heals")


func test_necromancer_raises_fallen_orcs_where_they_fell() -> void:
	_place(&"necromancer", Vector2i(1, 2))
	var orc := _spawn_at(&"orc_warrior", 2, 3.5)
	var far := _spawn_at(&"orc_warrior", 0, 3.5)  # two lanes away
	orc.kill()
	far.kill()
	await wait_frames(3)
	var risen := battle.units.get_unit_at(Vector2i(4, 2))
	assert_not_null(risen, "a corpse rose where the orc fell")
	assert_eq(risen.data.unit_id, &"risen_skeleton")
	assert_null(battle.units.get_unit_at(Vector2i(4, 0)), "too far from the necromancer")
	# At most three at a time.
	for i in 5:
		var more := _spawn_at(&"orc_warrior", 1 + i % 3, 2.5 + i * 0.4)
		more.kill()
		await wait_frames(2)
	var count := 0
	for defender in battle.units.get_units():
		if defender.data.unit_id == &"risen_skeleton":
			count += 1
	assert_eq(count, 3)
	# A risen skeleton is destroyed and freed: the necromancer raises the next one.
	for defender in battle.units.get_units():
		if defender.data.unit_id == &"risen_skeleton":
			defender.kill()
			break
	await simulate(1.0)
	var another := _spawn_at(&"orc_warrior", 2, 1.6)
	another.kill()
	await wait_frames(3)
	count = 0
	for defender in battle.units.get_units():
		if defender.data.unit_id == &"risen_skeleton" and defender.is_alive():
			count += 1
	assert_eq(count, 3, "a fresh corpse took the fallen one's place")


func test_bosses_do_not_rise() -> void:
	_place(&"necromancer", Vector2i(1, 2))
	var boss := battle.enemies.spawn_enemy(orcs.get_enemy(&"orc_chieftain"), 2)
	boss.global_position.x = battle.grid.to_global(Vector2(4.5 * battle.grid.cell_size.x, 0)).x
	boss.kill()
	await wait_frames(3)
	for defender in battle.units.get_units():
		assert_ne(defender.data.unit_id, &"risen_skeleton")


func test_banshee_wail_weakens_and_slows_orcs_nearby() -> void:
	_place(&"banshee", Vector2i(2, 2))
	var near := _spawn_at(&"orc_warrior", 2, 4.0)
	var far := _spawn_at(&"orc_warrior", 2, 7.5)
	for orc in [near, far]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.2)
	assert_true(near.status.has(&"wail"))
	assert_eq(near.get_stat_multiplier(&"damage"), 0.7)
	assert_false(far.status.has(&"wail"))


func test_bone_golem_mends_itself() -> void:
	var golem := _place(&"bone_golem", Vector2i(3, 2))
	_hit(golem, 500.0)
	var hp := golem.health.current_health
	await simulate(2.0)
	assert_true(golem.health.current_health > hp + 10.0)


# --- Campaign ---------------------------------------------------------------------

func test_undead_start_in_the_dead_bog() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	assert_empty(campaign.validate())
	assert_eq(campaign.get_home(&"undead").territory_id, &"dead_bog")
	SaveManager.new(SAVE).delete()
	var progression: Node = load("res://scripts/progression/progression_manager.gd").new()
	progression.configure(SAVE)
	add_child(progression)
	progression.set_faction(&"undead")
	var world: Node = load("res://scripts/progression/world_map_manager.gd").new()
	world.progression = progression
	world.campaign = campaign
	add_child(world)
	assert_eq(world.get_status(campaign.get_territory(&"dead_bog")), TerritoryData.Status.CAPTURED)
	assert_eq(world.get_status(campaign.get_territory(&"barrow_downs")), TerritoryData.Status.AVAILABLE)
	assert_eq(world.get_status(campaign.get_territory(&"forest_edge")), TerritoryData.Status.LOCKED, "own front first")
	for home in [&"heartwood", &"crown_vale", &"ironhold", &"rust_warrens"]:
		assert_eq(world.get_status(campaign.get_territory(home)), TerritoryData.Status.LOCKED, "%s is foreign" % home)
	for level in campaign.get_territory(&"barrow_downs").levels:
		progression.complete_level(level, campaign, undead)
	assert_eq(progression.get_unlocked_units(undead).size(), 8, "the barrow downs open every undead unit")
	assert_eq(world.get_status(campaign.get_territory(&"forest_edge")), TerritoryData.Status.AVAILABLE)
	world.free()
	progression.free()


func test_undead_can_win_the_chieftain_level_with_a_full_defence() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(campaign.get_territory(&"forest_edge").levels[4])
	battle.waves.rng.seed = 21
	battle.combat.rng.seed = 21
	var columns := [&"lich", &"skeleton_archer", &"skeleton_archer", &"necromancer", &"skeleton_archer",
		&"banshee", &"ghoul", &"bone_golem"]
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


func test_all_six_faction_cards_fit_on_screen() -> void:
	var screen: Control = load("res://scenes/menus/faction_select.tscn").instantiate()
	add_child(screen)
	await wait_frames(3)
	assert_eq(screen.get_cards().size(), 6)
	var needed: Vector2 = screen.get_node("Center/Items").get_combined_minimum_size()
	assert_true(needed.x <= 1280.0 and needed.y <= 720.0, "the faction screen needs %s" % needed)
	screen.free()
