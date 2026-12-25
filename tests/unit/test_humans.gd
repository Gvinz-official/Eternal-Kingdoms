extends TestCase
## The second playable faction, Humans (Kingdom of Light): eight units with
## mechanics of their own, a gold economy fed by kills, the Royal Guard and
## the castle base (GDD sections 3.1, 4.3, 5 and 9).

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const SAVE := "user://test_humans.cfg"

var battle: Battle
var humans: FactionData
var elves: FactionData
var orcs: FactionData


func before_each() -> void:
	humans = FactionManager.get_faction(&"humans")
	elves = FactionManager.get_faction(&"elves")
	orcs = load(ORCS)
	await _start(humans, null)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()
	SaveManager.new(SAVE).delete()


func _start(faction: FactionData, level: LevelData) -> void:
	if is_instance_valid(battle):
		battle.free()
	battle = load(BATTLE).instantiate()
	battle.faction = faction
	if level != null:
		battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	add_child(battle)
	battle.combat.rng.seed = 77
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(humans.get_unit(id), cell)


func _spawn_at(id: StringName, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(orcs.get_enemy(id), lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


# --- Faction -------------------------------------------------------------------

func test_humans_are_a_valid_playable_faction_with_eight_units() -> void:
	assert_not_null(humans)
	assert_true(humans.is_playable)
	assert_eq(humans.validate(), PackedStringArray(), "faction data valid")
	assert_eq(humans.units.size(), 8)
	var ids := {}
	for unit in humans.units:
		assert_eq(unit.validate(), PackedStringArray(), "%s valid" % unit.unit_id)
		ids[unit.unit_id] = true
		assert_false(elves.units.has(unit), "no unit shared with the elves")
	assert_eq(ids.size(), 8, "unique ids")
	assert_true(FactionManager.get_playable_factions().has(humans), "humans are playable")
	assert_true(FactionManager.get_playable_factions().has(elves), "next to the elves")
	for upgrade in humans.upgrades:
		assert_eq(upgrade.validate(), PackedStringArray(), "%s valid" % upgrade.upgrade_id)
	assert_eq(humans.economy.pickup_style, &"coin")
	assert_true(humans.economy.kill_reward_multiplier > 0.0, "gold for kills")
	assert_eq(elves.economy.kill_reward_multiplier, 0.0, "elves earn nothing from kills")


func test_battle_uses_the_castle_coins_and_royal_guard() -> void:
	assert_eq(battle.background.base_style, &"castle")
	assert_eq(battle.base.get_defense(0).style, &"royal_guard")
	assert_eq(battle.resources.get_amount(), humans.economy.starting_amount)
	await _start(elves, null)
	assert_eq(battle.background.base_style, &"grove")
	assert_eq(battle.base.get_defense(0).style, &"spirit")


func test_kills_give_gold() -> void:
	var before := battle.resources.get_amount()
	var orc := _spawn_at(&"orc_warrior", 2, 6.0)
	orc.health.take_damage(orc.health.max_health + 10.0)
	await wait_frames(2)
	assert_eq(battle.resources.get_amount(), before + roundi(orc.data.reward * humans.economy.kill_reward_multiplier))


# --- Units -------------------------------------------------------------------------

func test_tax_collector_collects_more_each_time_up_to_a_cap() -> void:
	var collector := _place(&"tax_collector", Vector2i(0, 2))
	var producer: ResourceProducer = collector.find_children("*", "ResourceProducer", true, false)[0]
	var amounts: Array[int] = []
	producer.resource_produced.connect(func(amount: int, _origin: Vector2) -> void: amounts.append(amount))
	for i in 6:
		producer._timer = 0.0
		producer._physics_process(0.016)
	assert_eq(amounts, [20, 25, 30, 35, 35, 35] as Array[int], "20 growing by 5 up to 35")


func test_crossbow_bolt_pierces_three_orcs_and_arrow_stops_at_one() -> void:
	_place(&"crossbowman", Vector2i(0, 1))
	var first := _spawn_at(&"orc_brute", 1, 3.0)
	var second := _spawn_at(&"orc_brute", 1, 3.6)
	var third := _spawn_at(&"orc_brute", 1, 4.2)
	var fourth := _spawn_at(&"orc_brute", 1, 4.8)
	for orc in [first, second, third, fourth]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.4)
	var hurt := func(orc: Enemy) -> bool: return orc.health.current_health < orc.health.max_health
	assert_true(hurt.call(first) and hurt.call(second) and hurt.call(third), "three orcs hit by one bolt")
	assert_false(hurt.call(fourth), "the fourth is out of the bolt's reach")
	assert_true(first.health.max_health - first.health.current_health
		> third.health.max_health - third.health.current_health, "each pierce hits softer")

	_place(&"archer", Vector2i(0, 3))
	var front := _spawn_at(&"orc_brute", 3, 3.0)
	var behind := _spawn_at(&"orc_brute", 3, 3.5)
	front.process_mode = Node.PROCESS_MODE_DISABLED
	behind.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.4)
	assert_true(front.health.current_health < front.health.max_health)
	assert_eq(behind.health.current_health, behind.health.max_health, "arrows stop at the first orc")


func test_shieldbearer_hurts_orcs_that_strike_it_but_not_throwers() -> void:
	var shield := _place(&"shieldbearer", Vector2i(3, 2))
	var warrior := _spawn_at(&"orc_warrior", 2, 4.0)
	await simulate(3.0)
	assert_true(shield.health.current_health < shield.health.max_health, "the warrior hits the shield")
	assert_true(warrior.health.current_health < warrior.health.max_health, "and is hurt by the spikes")

	var shield2 := _place(&"shieldbearer", Vector2i(2, 0))
	var thrower := _spawn_at(&"orc_axe_thrower", 0, 7.0)
	await simulate(12.0)
	assert_true(battle.combat.lane_x(thrower) - battle.combat.lane_x(shield2) > battle.combat.cells_to_pixels(1.5),
		"the thrower stays at a distance")
	assert_true(shield2.health.current_health < shield2.health.max_health, "axes hit the shield")
	assert_eq(thrower.health.current_health, thrower.health.max_health, "a thrower far away is not hurt")


func test_swordsman_fights_in_melee() -> void:
	_place(&"swordsman", Vector2i(3, 4))
	var far := _spawn_at(&"orc_warrior", 4, 5.5)
	far.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.5)
	assert_eq(far.health.current_health, far.health.max_health, "no reach beyond its blade")
	far.process_mode = Node.PROCESS_MODE_INHERIT
	await simulate(20.0)
	assert_false(is_instance_valid(far) and far.is_alive(), "the warrior who came close was cut down")


func test_standard_bearer_makes_neighbours_hit_harder() -> void:
	var archer := _place(&"archer", Vector2i(1, 2))
	_place(&"standard_bearer", Vector2i(0, 2))
	await simulate(1.0)
	assert_true(archer.status.has(&"royal_banner"), "banner effect on the archer")
	assert_almost_eq(archer.get_stat_multiplier(&"damage"), 1.25, 0.001)
	var far_archer := _place(&"archer", Vector2i(5, 0))
	await simulate(1.0)
	assert_false(far_archer.status.has(&"royal_banner"), "out of the banner's reach")


func test_paladin_shields_heals_and_smites() -> void:
	var paladin := _place(&"paladin", Vector2i(3, 1))
	var ally := _place(&"archer", Vector2i(2, 1))
	ally.health.take_damage(120.0)
	var hp := ally.health.current_health
	var orc := _spawn_at(&"orc_warrior", 1, 4.0)
	await simulate(6.0)
	assert_true(ally.health.current_health > hp, "the paladin healed the archer")
	assert_true(not is_instance_valid(orc) or orc.health.current_health < orc.health.max_health, "holy hammer hits")
	assert_eq(paladin.health.current_health, paladin.health.max_health, "the shield of light took the blows")


func test_royal_knight_charges_stuns_and_throws_back() -> void:
	var knight := _place(&"royal_knight", Vector2i(2, 3))
	var strike: LaneStrike = knight.find_children("*", "LaneStrike", true, false)[0]
	var hits: Array = []
	strike.struck.connect(func(hit: Array[Combatant]) -> void: hits.append(hit.size()))
	await simulate(3.0)
	assert_true(hits.is_empty(), "no charge without an enemy within reach")
	var near := _spawn_at(&"orc_warrior", 3, 3.4)
	var also := _spawn_at(&"orc_shieldbearer", 3, 4.3)
	var out := _spawn_at(&"orc_warrior", 3, 6.5)
	for orc in [near, also, out]:
		orc.process_mode = Node.PROCESS_MODE_DISABLED
	var x_before := battle.combat.lane_x(also)
	strike._physics_process(0.016)
	assert_eq(hits.size(), 1, "charged once")
	assert_eq(hits[0], 2, "both orcs within reach were hit")
	assert_true(also.status.has(&"lance_stun"), "stunned")
	assert_true(battle.combat.lane_x(also) > x_before, "thrown back")
	assert_eq(out.health.current_health, out.health.max_health, "beyond the lance's reach")
	strike._physics_process(0.016)
	assert_eq(hits.size(), 1, "then waits for its cooldown")


# --- Campaign ----------------------------------------------------------------------

func test_levels_unlock_human_units_for_humans() -> void:
	SaveManager.new(SAVE).delete()
	var progression: Node = load("res://scripts/progression/progression_manager.gd").new()
	progression.configure(SAVE)
	add_child(progression)
	progression.set_faction(&"humans")
	var campaign: CampaignData = load(CAMPAIGN)
	var result: RewardResult = progression.complete_level(
		campaign.get_territory(&"border_marches").levels[0], campaign, humans)
	assert_eq(result.unlocked_units.size(), 1)
	assert_true(result.unlocked_units[0] == humans.get_unit(&"swordsman"), "the swordsman")
	for level in campaign.get_territory(&"border_marches").levels:
		progression.complete_level(level, campaign, humans)
	assert_eq(progression.get_unlocked_units(humans).size(), 8, "the first territory opens every human unit")
	# Elves' levels open elf units only: nothing new for the humans there.
	var elf_level: RewardResult = progression.complete_level(
		campaign.get_territory(&"forest_edge").levels[0], campaign, humans)
	assert_eq(elf_level.unlocked_units.size(), 0, "no frost seer for the humans")
	progression.free()


func test_humans_can_win_the_chieftain_level_with_a_full_defence() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(humans, campaign.get_territory(&"forest_edge").levels[4])
	battle.waves.rng.seed = 21
	battle.combat.rng.seed = 21
	var columns := [&"crossbowman", &"archer", &"crossbowman", &"standard_bearer", &"archer",
		&"paladin", &"royal_knight", &"shieldbearer"]
	for lane in GridManager.ROWS:
		for column in columns.size():
			var cell := Vector2i(column, lane)
			if not battle.grid.is_blocked(cell):
				_place(columns[column], cell)
	var breaches: Array[String] = []
	battle.base.base_breached.connect(func(e: Enemy) -> void:
		breaches.append("%s lane %d" % [e.data.enemy_id, e.lane]))
	var elapsed := 0.0
	battle.waves.start(battle.level)
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 700.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left %s" % [
		elapsed, battle.base.get_ready_count(), breaches])
