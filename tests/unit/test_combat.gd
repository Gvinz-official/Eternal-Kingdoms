extends TestCase
## Combat checks from GDD section 17 ("Бой") on the real battle scene.

const BATTLE := "res://scenes/battle/battle.tscn"
const ORC := "res://resources/enemies/orcs/orc_warrior.tres"
const NOVICE := "res://resources/units/elves/forest_novice.tres"
const SORCERER := "res://resources/units/elves/rune_sorcerer.tres"

var battle: Battle
var orc: EnemyData
var novice: UnitData
var sorcerer: UnitData


func before_each() -> void:
	orc = load(ORC)
	novice = load(NOVICE)
	sorcerer = load(SORCERER)
	battle = load(BATTLE).instantiate()
	battle.auto_start_waves = false
	add_child(battle)
	battle.combat.rng.seed = 12345
	await wait_frames(1)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	battle.free()


func test_mitigation_formula() -> void:
	assert_almost_eq(CombatManager.mitigate(100.0, &"physical", 0.0, 50.0), 100.0)
	assert_almost_eq(CombatManager.mitigate(100.0, &"physical", 100.0, 0.0), 50.0)
	assert_almost_eq(CombatManager.mitigate(100.0, &"magic", 100.0, 25.0), 80.0)
	assert_almost_eq(CombatManager.mitigate(10.0, &"magic", 0.0, -50.0), 10.0, 0.0001,
		"negative resistance is ignored")
	assert_almost_eq(CombatManager.mitigate(10.0, &"true", 500.0, 500.0), 10.0, 0.0001,
		"true damage ignores defences")


func test_enemy_spawns_right_of_the_field_and_walks_left() -> void:
	var enemy := battle.enemies.spawn_enemy(orc, 2)
	await wait_frames(1)
	var start_x := battle.combat.lane_x(enemy)
	assert_true(start_x > battle.grid.get_field_size().x, "spawns beyond the right edge")
	assert_almost_eq(enemy.global_position.y, battle.grid.cell_to_global(Vector2i(0, 2)).y, 0.5,
		"walks along its lane")
	await simulate(2.0)
	var walked := start_x - battle.combat.lane_x(enemy)
	var expected := orc.move_speed * battle.grid.cell_size.x * 2.0
	assert_true(walked > 0.0, "moves left")
	assert_almost_eq(walked, expected, expected * 0.15, "moves at data speed")
	assert_eq(enemy.state, Enemy.State.WALKING)


func test_enemy_stops_in_front_of_a_defender_and_attacks_it() -> void:
	var defender := battle.units.place_unit(novice, Vector2i(6, 1))
	var enemy := battle.enemies.spawn_enemy(orc, 1)
	# ~330 px to walk at ~23 px/s ≈ 12 s.
	await simulate(14.0, 12.0)
	assert_eq(enemy.state, Enemy.State.ATTACKING)
	var gap := battle.combat.lane_x(enemy) - battle.combat.lane_x(defender)
	assert_true(gap > 0.0, "stays to the right of the defender (gap %.1f)" % gap)
	assert_true(gap <= CombatManager.BODY_RADIUS * 2.0 + battle.combat.cells_to_pixels(orc.attack_range) + 4.0,
		"stops at contact distance (gap %.1f)" % gap)
	assert_true(defender.health.current_health < novice.health, "defender is being hit")


func test_attacks_deal_the_configured_damage() -> void:
	var defender := battle.units.place_unit(novice, Vector2i(3, 0))
	var payload := AttackPayload.from_stats(null, orc)
	payload.crit_chance = 0.0
	var info := battle.combat.deal_damage(defender, payload)
	assert_almost_eq(info.amount, orc.damage, 0.001, "novice has no armour")
	assert_almost_eq(defender.health.current_health, novice.health - orc.damage)

	var enemy := battle.enemies.spawn_enemy(orc, 0)
	await wait_frames(1)
	var magic := AttackPayload.from_stats(null, sorcerer)
	magic.crit_chance = 0.0
	info = battle.combat.deal_damage(enemy, magic)
	assert_almost_eq(info.amount, CombatManager.mitigate(sorcerer.damage, &"magic", orc.armor, orc.magic_resist))
	var physical := AttackPayload.from_stats(null, orc)
	physical.crit_chance = 0.0
	info = battle.combat.deal_damage(enemy, physical)
	assert_true(info.amount < orc.damage, "orc armour reduces physical damage")


func test_critical_hits_multiply_damage() -> void:
	var defender := battle.units.place_unit(novice, Vector2i(3, 3))
	var payload := AttackPayload.from_stats(null, orc)
	payload.crit_chance = 1.0
	var info := battle.combat.deal_damage(defender, payload)
	assert_true(info.is_critical)
	assert_almost_eq(info.amount, orc.damage * orc.crit_multiplier)


func test_dead_targets_take_no_damage() -> void:
	var defender := battle.units.place_unit(novice, Vector2i(2, 2))
	defender.health.take_damage(10000.0)
	assert_null(battle.combat.deal_damage(defender, AttackPayload.from_stats(null, orc)))


func test_enemy_destroys_defender_then_walks_on() -> void:
	var defender := battle.units.place_unit(novice, Vector2i(7, 4))
	var enemy := battle.enemies.spawn_enemy(orc, 4)
	# ~7.5 s to arrive, 300 hp / ~25 dps ≈ 12 s to kill.
	await simulate(26.0, 12.0)
	assert_false(is_instance_valid(defender) and defender.is_alive(), "defender destroyed")
	assert_true(battle.grid.is_free(Vector2i(7, 4)), "its cell is free again")
	assert_eq(enemy.state, Enemy.State.WALKING, "enemy continues towards the base")
	assert_true(battle.combat.lane_x(enemy) < battle.grid.cell_to_local(Vector2i(7, 4)).x)


func test_ranged_defender_kills_an_enemy_in_its_lane() -> void:
	var killed: Array = []
	battle.enemies.enemy_killed.connect(func(e: Enemy) -> void: killed.append(e))
	battle.units.place_unit(sorcerer, Vector2i(0, 2))
	var enemy := battle.enemies.spawn_enemy(orc, 2)
	await simulate(20.0, 12.0)
	assert_eq(killed.size(), 1, "orc killed by rune bolts")
	await simulate(Combatant.DEATH_DURATION + 0.1)
	assert_false(is_instance_valid(enemy), "dead enemy removed from the scene")
	assert_eq(battle.enemies.get_enemies().size(), 0)
	assert_eq(battle.combat.get_combatants(Combatant.Team.ENEMIES, 2).size(), 0,
		"dead enemy removed from combat registry")


func test_ranged_defender_ignores_other_lanes_and_off_field_enemies() -> void:
	var defender := battle.units.place_unit(sorcerer, Vector2i(0, 0))
	var other_lane := battle.enemies.spawn_enemy(orc, 1)
	await wait_frames(1)
	assert_null(battle.combat.find_enemy_target(defender, sorcerer.attack_range),
		"no target: enemy is in another lane")
	var same_lane := battle.enemies.spawn_enemy(orc, 0)
	await wait_frames(1)
	assert_null(battle.combat.find_enemy_target(defender, sorcerer.attack_range),
		"no target while the enemy is still outside the field")
	await simulate(2.0)
	assert_eq(battle.combat.find_enemy_target(defender, sorcerer.attack_range), same_lane)
	assert_true(other_lane.health.current_health == orc.health, "other lane untouched")


func test_projectiles_are_pooled_and_returned() -> void:
	battle.units.place_unit(sorcerer, Vector2i(0, 3))
	battle.enemies.spawn_enemy(orc, 3)
	await simulate(20.0, 12.0)
	var probe := sorcerer.character_scene.instantiate()
	var bolt_scene: PackedScene = probe.get_node("RangedAttack").projectile_scene
	probe.free()
	var pool := battle.combat.get_pool(bolt_scene)
	assert_not_null(pool, "pool created on first shot")
	await simulate(2.0)
	assert_eq(pool.get_active_count(), 0, "every projectile returned to the pool")
	assert_true(pool.get_idle_count() >= 1)
	assert_true(pool.get_idle_count() <= 3, "a few instances were reused for ~10 shots")


func test_dead_defender_stops_attacking() -> void:
	var defender := battle.units.place_unit(sorcerer, Vector2i(0, 1))
	var shots := [0]
	(defender.get_node("RangedAttack") as AttackBehavior).attacked.connect(
		func(_t: Combatant) -> void: shots[0] += 1)
	battle.enemies.spawn_enemy(orc, 1)
	await simulate(3.0)
	assert_true(shots[0] > 0, "was shooting")
	defender.health.take_damage(10000.0)
	var after_death: int = shots[0]
	await simulate(3.0)
	assert_eq(shots[0], after_death, "no attacks after death")


func test_enemy_reaching_the_base_is_reported_and_stopped_by_last_defence() -> void:
	var reached: Array = []
	battle.enemies.enemy_reached_base.connect(func(e: Enemy) -> void: reached.append(e))
	var enemy := battle.enemies.spawn_enemy(orc, 0)
	# Shorten the walk: put it just right of the left edge.
	enemy.position.x = battle.enemies.to_local(battle.grid.to_global(Vector2(20, 0))).x
	# 30 px to the base line at ~23 px/s.
	await simulate(2.0)
	assert_eq(reached.size(), 1, "reported once")
	# Killed and already freed after its death animation.
	assert_false(is_instance_valid(enemy) and enemy.is_alive(), "the lane's last defence destroyed it")
	assert_eq(battle.outcome, Battle.Outcome.PLAYING, "no defeat while a defence was ready")


func test_enemy_data_is_valid_and_spawns_an_enemy() -> void:
	assert_empty(orc.validate())
	var instance := orc.character_scene.instantiate()
	assert_true(instance is Enemy)
	assert_not_null(instance.get_node_or_null("MeleeAttack"))
	instance.free()
