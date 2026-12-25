extends TestCase
## Stage 5 content: eight elves, eight orc types and the Orc Chieftain must
## differ mechanically (GDD sections 3, 4.3, 8, 15 and 17 "Бой").

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const BOSS := "res://resources/enemies/orcs/bosses/orc_chieftain.tres"
const LEVEL_DIR := "res://resources/levels/forest_edge/"

var battle: Battle
var elves: FactionData
var orcs: FactionData


func before_each() -> void:
	elves = FactionManager.get_faction(&"elves")
	orcs = load(ORCS)
	battle = load(BATTLE).instantiate()
	battle.auto_start_waves = false
	add_child(battle)
	battle.combat.rng.seed = 4242
	battle.sky_drops.config = null
	await wait_frames(1)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()


# --- Helpers -----------------------------------------------------------------

func _unit(id: StringName) -> UnitData:
	return elves.get_unit(id)


func _orc(id: StringName) -> EnemyData:
	return orcs.get_enemy(id)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(_unit(id), cell)


## Spawns an enemy standing at the centre of a column (0..8) of a lane.
func _spawn_at(data: EnemyData, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(data, lane)
	_move_to_column(enemy, column)
	return enemy


func _move_to_column(node: Node2D, column: float) -> void:
	node.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x


func _alive(node: Variant) -> bool:
	return is_instance_valid(node) and node.is_alive()


func _hurt(target: Combatant, amount: float) -> void:
	target.health.take_damage(amount)


# --- Rosters -----------------------------------------------------------------

func test_eight_elves_with_distinct_mechanics() -> void:
	assert_eq(elves.units.size(), 8, "eight elven units")
	var roles := {}
	var abilities := {}
	for unit in elves.units:
		assert_empty(unit.validate(), String(unit.unit_id))
		roles[unit.unit_role] = true
		abilities[unit.special_ability] = true
		assert_ne(unit.placeholder_style, &"", "own silhouette")
	assert_true(roles.size() >= 7, "at least seven roles among eight units: %s" % [roles.keys()])
	assert_eq(abilities.size(), 8, "every unit has its own signature ability")
	assert_null(elves.get_unit(&"spirit_wolf"), "summons are not cards")


func test_eight_orc_types_and_a_boss_for_every_orc_territory() -> void:
	var regular := 0
	var abilities := {}
	var bosses := 0
	for enemy in orcs.enemies:
		assert_empty(enemy.validate(), String(enemy.enemy_id))
		if enemy is BossData:
			bosses += 1
		else:
			regular += 1
			abilities[enemy.special_ability] = true
	assert_eq(regular, 8, "eight orc types")
	var orc_lands := 0
	for territory in WorldMapManager.get_territories():
		if territory.owner_faction == &"orcs" and not territory.levels.is_empty():
			orc_lands += 1
	assert_eq(bosses, orc_lands, "a boss for every orc territory")
	assert_true(abilities.size() >= 8, "each orc type plays differently: %s" % [abilities.keys()])


func test_every_status_effect_resource_is_valid() -> void:
	for file in ResourceLoader.list_directory("res://resources/effects/"):
		var effect := load("res://resources/effects/" + file) as StatusEffectData
		assert_not_null(effect, file)
		if effect != null:
			assert_empty(effect.validate(file))


func test_invalid_abilities_and_bosses_are_reported() -> void:
	var unit := (_unit(&"frost_seer").duplicate() as UnitData)
	unit.abilities = [OnHitEffectData.new()]
	assert_false(unit.validate().is_empty(), "on-hit ability without effect")
	var boss := (load(BOSS) as BossData).duplicate() as BossData
	boss.phases = []
	assert_false(boss.validate().is_empty(), "boss without phases")


# --- Status effects ----------------------------------------------------------

func test_frost_slows_and_wears_off() -> void:
	var seer := _place(&"frost_seer", Vector2i(0, 2))
	var orc := _spawn_at(_orc(&"orc_warrior"), 2, 7.0)
	var normal_speed := orc.get_move_speed()
	await simulate(2.5)
	assert_true(orc.status.has(&"frost_slow"), "hit by a frost shard")
	assert_almost_eq(orc.get_move_speed(), normal_speed * 0.5, 0.01, "half speed")
	assert_almost_eq(orc.get_stat_multiplier(&"attack_speed"), 0.7, 0.001, "slower blows")
	seer.kill()
	await simulate(5.0)  # shards already in flight still land
	assert_false(orc.status.has(&"frost_slow"), "slow ends after its duration")
	assert_almost_eq(orc.get_move_speed(), normal_speed, 0.01)


func test_effects_refresh_instead_of_stacking() -> void:
	var orc := _spawn_at(_orc(&"orc_warrior"), 1, 8.0)
	var frost: StatusEffectData = load("res://resources/effects/frost_slow.tres")
	battle.combat.apply_effect(orc, frost)
	battle.combat.apply_effect(orc, frost)
	assert_almost_eq(orc.get_stat_multiplier(&"move_speed"), 0.5, 0.001, "not 0.25")
	assert_eq(orc.status.get_effect_ids().size(), 1)


func test_aura_effect_ends_when_its_source_dies() -> void:
	var drummer := _spawn_at(_orc(&"orc_drummer"), 2, 8.0)
	var warrior := _spawn_at(_orc(&"orc_warrior"), 1, 8.0)
	var far := _spawn_at(_orc(&"orc_warrior"), 4, 8.0)
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED  # keep them in place
	drummer.status.process_mode = Node.PROCESS_MODE_ALWAYS
	for child in drummer.get_children():
		if child is EffectAura:
			child.process_mode = Node.PROCESS_MODE_ALWAYS
	warrior.status.process_mode = Node.PROCESS_MODE_ALWAYS
	await simulate(1.0)
	assert_true(warrior.status.has(&"war_drums"), "neighbour lane is buffed")
	assert_almost_eq(warrior.get_stat_multiplier(&"damage"), 1.25, 0.001)
	assert_false(far.status.has(&"war_drums"), "two lanes away is out of reach")
	assert_false(drummer.status.has(&"war_drums"), "the drummer does not buff itself")
	drummer.kill()
	await simulate(0.1)
	assert_false(warrior.status.has(&"war_drums"), "buff gone as soon as the drummer dies")


func test_brute_stuns_the_defender_it_hits() -> void:
	var sorcerer := _place(&"rune_sorcerer", Vector2i(5, 3))
	var brute := _spawn_at(_orc(&"orc_brute"), 3, 5.85)
	var shots := [0]
	sorcerer.get_behaviors()[0].attacked.connect(func(_t: Combatant) -> void: shots[0] += 1)
	await simulate(1.2)
	assert_true(_alive(brute))
	assert_true(sorcerer.status.has(&"stunned"), "stunned by the club")
	assert_almost_eq(sorcerer.get_behaviors()[0].get_effective_attack_speed(), 0.0, 0.0001)
	var during: int = shots[0]
	await simulate(0.8)
	assert_eq(shots[0], during, "no shots while stunned")


# --- Elves -------------------------------------------------------------------

func test_sun_priestess_heals_wounded_allies_nearby_only() -> void:
	var priestess := _place(&"sun_priestess", Vector2i(2, 2))
	var near := _place(&"grove_guardian", Vector2i(3, 1))
	var far := _place(&"rune_sorcerer", Vector2i(6, 2))
	for child in near.get_children():
		if child is Regeneration:
			child.set_physics_process(false)
	_hurt(near, 500.0)
	_hurt(far, 100.0)
	var orc := _spawn_at(_orc(&"orc_warrior"), 3, 8.4)
	_hurt(orc, 100.0)
	var orc_health := orc.health.current_health
	await simulate(2.5)
	assert_almost_eq(near.health.current_health, near.health.max_health - 500.0 + 45.0, 0.5,
		"heals 45 in the neighbouring lane")
	assert_almost_eq(far.health.current_health, far.health.max_health - 100.0, 0.5, "4 cells away: no heal")
	assert_true(orc.health.current_health <= orc_health, "never heals enemies")
	assert_true(_alive(priestess))


func test_grove_guardian_holds_and_regenerates() -> void:
	var guardian := _place(&"grove_guardian", Vector2i(4, 0))
	assert_true(guardian.health.max_health >= 1500.0, "a real wall")
	_hurt(guardian, 300.0)
	await simulate(5.0)
	assert_almost_eq(guardian.health.current_health, guardian.health.max_health - 300.0 + 30.0, 2.0,
		"6 health per second")


func test_spirit_summoner_calls_a_wolf_that_fights_and_leaves_with_her() -> void:
	var summoner := _place(&"spirit_summoner", Vector2i(1, 4))
	await simulate(3.5)
	var wolf := battle.units.get_unit_at(Vector2i(2, 4))
	assert_not_null(wolf, "wolf summoned into the next free cell")
	if wolf == null:
		return
	assert_eq(wolf.data.unit_id, &"spirit_wolf")
	var orc := _spawn_at(_orc(&"orc_warrior"), 4, 2.75)
	var orc_health := orc.health.current_health
	await simulate(1.5)
	assert_true(orc.health.current_health < orc_health, "the wolf bites the orc in front of it")
	await simulate(12.0)
	assert_eq(battle.units.get_units().filter(func(u: Defender) -> bool:
		return u.data.unit_id == &"spirit_wolf").size() <= 1, true, "never more than one wolf")
	summoner.kill()
	await wait_frames(2)
	for unit in battle.units.get_units():
		assert_false(unit.data.unit_id == &"spirit_wolf" and unit.is_alive(),
			"the spirit leaves with its summoner")
	assert_false(battle.grid.is_occupied(Vector2i(2, 4)), "and frees its cell")


func test_summoned_wolf_expires() -> void:
	_place(&"spirit_summoner", Vector2i(0, 0))
	await simulate(3.5)
	var wolf := battle.units.get_unit_at(Vector2i(1, 0))
	assert_not_null(wolf)
	await simulate(23.0)
	assert_false(_alive(wolf), "lifetime of 22 s")


func test_moon_seer_splash_hurts_neighbours() -> void:
	_place(&"moon_seer", Vector2i(0, 1))
	var first := _spawn_at(_orc(&"orc_warrior"), 1, 6.0)
	var second := _spawn_at(_orc(&"orc_warrior"), 1, 6.5)
	var distant := _spawn_at(_orc(&"orc_warrior"), 1, 8.5)
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(2.5)
	assert_true(first.health.current_health < first.health.max_health, "direct hit")
	assert_true(second.health.current_health < second.health.max_health, "splash")
	assert_true(second.health.current_health > first.health.current_health, "splash is weaker")
	assert_almost_eq(distant.health.current_health, distant.health.max_health, 0.01, "out of splash")


func test_high_archmage_strikes_three_lanes() -> void:
	_place(&"high_archmage", Vector2i(1, 2))
	var targets := [
		_spawn_at(_orc(&"orc_warrior"), 1, 5.0), _spawn_at(_orc(&"orc_warrior"), 2, 6.0),
		_spawn_at(_orc(&"orc_warrior"), 3, 4.0),
	]
	var outside := _spawn_at(_orc(&"orc_warrior"), 0, 5.0)
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	await simulate(1.0)
	for orc: Enemy in targets:
		assert_true(orc.health.current_health < orc.health.max_health, "lane %d struck" % orc.lane)
	assert_almost_eq(outside.health.current_health, outside.health.max_health, 0.01, "lane 0 untouched")


# --- Orcs --------------------------------------------------------------------

func test_shield_absorbs_damage_then_breaks_into_a_charge() -> void:
	var bearer := _spawn_at(_orc(&"orc_shieldbearer"), 0, 8.0)
	var shield: Shield = null
	for child in bearer.get_children():
		if child is Shield:
			shield = child
	assert_not_null(shield)
	var hit := AttackPayload.new()
	hit.damage = 200.0
	hit.damage_type = &"true"
	var info := battle.combat.deal_damage(bearer, hit)
	assert_almost_eq(info.absorbed, 200.0, 0.01, "shield takes it all")
	assert_almost_eq(bearer.health.current_health, bearer.health.max_health, 0.01)
	var speed_before := bearer.get_move_speed()
	info = battle.combat.deal_damage(bearer, hit)
	assert_almost_eq(info.absorbed, 100.0, 0.01, "the rest of the shield")
	assert_almost_eq(info.applied, 100.0, 0.01, "overflow reaches health")
	assert_false(shield.is_up())
	assert_true(bearer.visual.gear_broken, "the shield is gone from the figure")
	assert_almost_eq(bearer.get_move_speed(), speed_before * 1.4, 0.01, "charges without its shield")


func test_wolf_rider_leaps_over_the_first_defender_only() -> void:
	var first := _place(&"grove_guardian", Vector2i(6, 2))
	var second := _place(&"grove_guardian", Vector2i(3, 2))
	var rider := _spawn_at(_orc(&"orc_wolf_rider"), 2, 7.6)
	await simulate(3.0)
	assert_true(battle.combat.lane_x(rider) < battle.combat.lane_x(first), "landed past the first wall")
	assert_almost_eq(first.health.current_health, first.health.max_health, 1.0, "did not stop to bite it")
	await simulate(6.0)
	assert_true(battle.combat.lane_x(rider) > battle.combat.lane_x(second), "the second wall stops it")
	assert_eq(rider.state, Enemy.State.ATTACKING)


func test_berserker_enrages_when_wounded() -> void:
	var berserker := _spawn_at(_orc(&"orc_berserker"), 1, 8.0)
	var speed := berserker.get_move_speed()
	_hurt(berserker, berserker.health.max_health * 0.4)
	assert_false(berserker.status.has(&"berserk_rage"), "60% health: still calm")
	_hurt(berserker, berserker.health.max_health * 0.15)
	assert_true(berserker.status.has(&"berserk_rage"))
	assert_almost_eq(berserker.get_move_speed(), speed * 1.5, 0.01)
	assert_almost_eq(berserker.get_stat_multiplier(&"attack_speed"), 1.6, 0.001)


func test_shaman_heals_orcs() -> void:
	var shaman := _spawn_at(_orc(&"orc_shaman"), 3, 8.0)
	var warrior := _spawn_at(_orc(&"orc_warrior"), 4, 8.0)
	battle.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in [shaman.status, warrior.status]:
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	for child in shaman.get_children():
		if child is HealAura:
			child.process_mode = Node.PROCESS_MODE_ALWAYS
	_hurt(warrior, 100.0)
	await simulate(2.5)
	assert_almost_eq(warrior.health.current_health, warrior.health.max_health - 100.0 + 35.0, 0.5)


func test_axe_thrower_keeps_its_distance_and_hits_with_axes() -> void:
	var target := _place(&"grove_guardian", Vector2i(2, 1))
	var thrower := _spawn_at(_orc(&"orc_axe_thrower"), 1, 8.4)
	var hits := [0]
	battle.combat.damage_dealt.connect(func(t: Combatant, _i: DamageInfo) -> void:
		if t == target:
			hits[0] += 1)
	await simulate(26.0)
	var gap := battle.combat.lane_x(thrower) - battle.combat.lane_x(target)
	assert_true(gap > battle.grid.cell_size.x * 2.0, "stops about three cells away (%.0f px)" % gap)
	assert_eq(thrower.state, Enemy.State.ATTACKING)
	assert_true(hits[0] >= 2, "axes fly left and hit the defender")


func test_axe_thrower_never_shoots_from_outside_the_field() -> void:
	_place(&"rune_sorcerer", Vector2i(0, 0))
	_place(&"grove_guardian", Vector2i(6, 0))
	var thrower := battle.enemies.spawn_enemy(_orc(&"orc_axe_thrower"), 0)
	await simulate(8.0)
	assert_true(battle.combat.lane_x(thrower) <= battle.grid.get_field_size().x - CombatManager.BODY_RADIUS,
		"walked onto the field before stopping")
	assert_eq(thrower.state, Enemy.State.ATTACKING)
	assert_true(not _alive(thrower) or thrower.health.current_health < thrower.health.max_health,
		"defenders can hit it back")


# --- Boss --------------------------------------------------------------------

func test_boss_stages_reinforcements_and_rage() -> void:
	var boss := _spawn_at(load(BOSS), 2, 8.0) as BossController
	assert_not_null(boss, "the chieftain uses the BossController")
	assert_true(battle.hud.is_boss_bar_visible(), "boss health bar shown")
	var spawned: Array = []
	battle.enemies.enemy_spawned.connect(func(e: Enemy) -> void: spawned.append(e))
	_hurt(boss, boss.health.max_health * 0.25)
	assert_eq(boss.phase, 0, "75%: opening stage")
	_hurt(boss, boss.health.max_health * 0.06)
	assert_eq(boss.phase, 1, "below 70%: second stage")
	assert_eq(spawned.size(), 3, "three warriors called")
	var lanes := {}
	for orc: Enemy in spawned:
		lanes[orc.lane] = true
		assert_true(battle.combat.lane_x(orc) > battle.combat.lane_x(boss), "they appear behind him")
	assert_eq(lanes.size(), 3, "spread over his lane and both neighbours")
	assert_true(boss.is_slam_enabled())
	await wait_frames(1)
	assert_almost_eq(battle.hud.get_boss_bar_ratio(), 0.69, 0.02)
	var speed := boss.get_move_speed()
	_hurt(boss, boss.health.max_health * 0.36)
	assert_eq(boss.phase, 2, "below 35%: rage")
	assert_true(boss.status.has(&"chieftain_rage"))
	assert_almost_eq(boss.get_move_speed(), speed * 1.4, 0.01)
	assert_true((spawned[0] as Enemy).status.has(&"war_cry"), "war cry reaches the other orcs")
	boss.kill()
	await simulate(0.2)
	assert_false((spawned[0] as Enemy).status.has(&"war_cry"), "war cry ends with the chieftain")


func test_boss_slam_hurts_and_stuns_three_lanes() -> void:
	var defenders := [_place(&"grove_guardian", Vector2i(5, 1)), _place(&"grove_guardian", Vector2i(5, 2)),
		_place(&"grove_guardian", Vector2i(5, 3))]
	var safe := _place(&"grove_guardian", Vector2i(5, 4))
	var boss := _spawn_at(load(BOSS), 2, 6.0) as BossController
	_hurt(boss, boss.health.max_health * 0.32)  # stage 2: slam on
	for orc in battle.enemies.get_enemies():
		if orc != boss:
			orc.queue_free()
	var slams := [0]
	boss.slammed.connect(func(hit: Array[Combatant]) -> void: slams[0] += 1)
	await simulate(2.5)
	assert_eq(slams[0], 1, "one slam")
	for defender: Defender in defenders:
		assert_true(defender.health.current_health < defender.health.max_health, "lane %d hit" % defender.lane)
		assert_true(defender.status.has(&"slam_stun"), "and stunned")
	assert_almost_eq(safe.health.current_health, safe.health.max_health, 0.01, "two lanes away is safe")


func test_last_defence_wounds_and_throws_back_the_boss_then_defeat() -> void:
	var boss := _spawn_at(load(BOSS), 0, -0.45) as BossController
	await simulate(3.0)
	assert_true(_alive(boss), "a boss is not destroyed by the last defence")
	assert_almost_eq(boss.health.current_health, boss.health.max_health * 0.7, 1.0, "loses 30%")
	assert_true(battle.combat.lane_x(boss) > battle.grid.cell_size.x, "thrown back")
	assert_eq(battle.outcome, Battle.Outcome.PLAYING)
	assert_false(battle.base.is_defense_ready(0), "the lane's defence is spent")
	var walk := battle.combat.lane_x(boss) / boss.get_move_speed() + 2.0
	await simulate(walk, 20.0)
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT, "second arrival breaks through")


func test_wave_waits_for_boss_reinforcements() -> void:
	var level := LevelData.new()
	level.level_id = &"boss_test"
	level.display_name = "LEVEL_FOREST_EDGE_5"
	level.battlefield_theme = load("res://resources/battlefields/elven_glade.tres")
	var wave := WaveData.new()
	wave.delay_before = 0.2
	var entry := WaveSpawnEntry.new()
	entry.enemy = load(BOSS)
	entry.lanes = PackedInt32Array([2])
	wave.entries.append(entry)
	level.waves.append(wave)
	assert_true(battle.waves.start(level))
	await simulate(0.5)
	var boss := battle.enemies.get_enemies()[0] as BossController
	_hurt(boss, boss.health.max_health * 0.31)
	assert_eq(battle.waves.get_remaining_enemies(), 4, "the boss and three reinforcements")
	boss.kill()
	await wait_frames(2)
	assert_eq(battle.waves.state, WaveManager.State.FIGHTING, "not won while reinforcements live")
	for orc in battle.enemies.get_enemies():
		orc.kill()
	await wait_frames(2)
	assert_eq(battle.waves.state, WaveManager.State.COMPLETED)
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)


# --- Levels ------------------------------------------------------------------

func test_five_levels_with_the_boss_only_at_the_end() -> void:
	for n in range(1, 6):
		var level: LevelData = load(LEVEL_DIR + "forest_edge_%d.tres" % n)
		assert_empty(level.validate(), "level %d" % n)
		assert_eq(level.waves.size(), 5, "level %d has five waves" % n)
		for w in level.waves.size():
			for entry in level.waves[w].entries:
				var is_boss := entry.enemy is BossData
				if is_boss:
					assert_true(n == 5 and w == 4, "boss only in the final wave of level 5")
	var final: LevelData = load(LEVEL_DIR + "forest_edge_5.tres")
	var has_boss := false
	for entry in final.waves[4].entries:
		has_boss = has_boss or entry.enemy is BossData
	assert_true(has_boss, "level 5 ends with the Orc Chieftain")


func test_every_orc_type_appears_in_the_campaign() -> void:
	var seen := {}
	var forest_edge := {}
	for territory in WorldMapManager.campaign.territories:
		for level in territory.levels:
			for wave in level.waves:
				for entry in wave.entries:
					seen[entry.enemy.enemy_id] = true
					if territory.territory_id == &"forest_edge":
						forest_edge[entry.enemy.enemy_id] = true
	for enemy in orcs.enemies:
		assert_true(seen.has(enemy.enemy_id), "%s is used by a level" % enemy.enemy_id)
		if not enemy is BossData:
			assert_true(forest_edge.has(enemy.enemy_id), "%s is met in the first territory" % enemy.enemy_id)


func test_boss_level_can_be_won_by_a_full_defence() -> void:
	battle.free()
	battle = load(BATTLE).instantiate()
	battle.level = load(LEVEL_DIR + "forest_edge_5.tres")
	add_child(battle)
	battle.waves.rng.seed = 5
	battle.combat.rng.seed = 5
	battle.sky_drops.config = null
	await wait_frames(1)
	var columns := [&"high_archmage", &"moon_seer", &"rune_sorcerer", &"frost_seer", &"rune_sorcerer",
		&"sun_priestess", &"grove_guardian"]
	for lane in GridManager.ROWS:
		for column in columns.size():
			_place(columns[column], Vector2i(column, lane))
	var boss_seen := [false]
	battle.enemies.enemy_spawned.connect(func(e: Enemy) -> void:
		boss_seen[0] = boss_seen[0] or e is BossController)
	var elapsed := 0.0
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 600.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	if battle.outcome == Battle.Outcome.PLAYING:
		for orc in battle.enemies.get_enemies():
			fail("still on the field: %s at x=%.0f lane %d" % [orc.data.enemy_id, battle.combat.lane_x(orc), orc.lane])
	assert_true(boss_seen[0], "the chieftain came")
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left" % [
		elapsed, battle.base.get_ready_count()])
