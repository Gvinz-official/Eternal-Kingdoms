extends TestCase
## The two lands beyond the Ashen Wastes: the Frost Fangs (ice geysers that
## slow, the Frost Chieftain) and the Black Citadel (fire pits, the Overlord),
## and the battlefield atmosphere (weather particles, colour grade, shake).

const CAMPAIGN := "res://resources/territories/campaign.tres"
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


func test_the_far_lands_continue_the_campaign() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	assert_empty(campaign.validate())
	var fangs := campaign.get_territory(&"frost_fangs")
	var citadel := campaign.get_territory(&"black_citadel")
	assert_not_null(fangs)
	assert_not_null(citadel)
	assert_true(campaign.get_territory(&"ashen_wastes").linked_territories.has(&"frost_fangs"))
	assert_true(fangs.linked_territories.has(&"black_citadel"), "the citadel lies beyond the glaciers")
	assert_eq(citadel.linked_territories, [&"frost_fangs"] as Array[StringName])
	assert_true(citadel.difficulty > fangs.difficulty and fangs.difficulty >= 3)
	for territory in [fangs, citadel]:
		assert_eq(territory.levels.size(), 5)
		assert_eq(territory.levels[4].level_type, &"boss")
		for level: LevelData in territory.levels:
			assert_empty(level.validate())
	assert_eq(fangs.levels[0].battlefield_theme.terrain_style, "frost")
	assert_eq(citadel.levels[0].battlefield_theme.terrain_style, "citadel")
	assert_eq(fangs.levels[1].fissure_effect.effect_id, &"frost_slow", "ice geysers freeze")
	assert_true(fangs.levels[1].fissure_color.b > fangs.levels[1].fissure_color.r, "and glow icy blue")
	assert_eq(citadel.levels[1].fissure_effect.effect_id, &"burning", "fire pits burn")


func test_each_far_land_ends_with_its_own_boss() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	var expected := {&"frost_fangs": &"orc_frost_chieftain", &"black_citadel": &"orc_overlord"}
	for territory: StringName in expected:
		var found: BossData = null
		for wave in campaign.get_territory(territory).levels[4].waves:
			for entry in wave.entries:
				if entry.enemy is BossData:
					found = entry.enemy
		assert_not_null(found)
		assert_eq(found.enemy_id, expected[territory])
		assert_empty(found.validate())
	var overlord: BossData = (load(ORCS) as FactionData).get_enemy(&"orc_overlord")
	assert_eq(overlord.phases.size(), 3, "the Overlord fights in three stages")


func test_frost_chieftain_breathes_slowing_frost_then_slams() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"frost_fangs").levels[4])
	var elves := battle.faction
	var defender := battle.units.place_unit(elves.get_unit(&"grove_guardian"), Vector2i(5, 2))
	var boss := _spawn_at(&"orc_frost_chieftain", 2, 6.6) as BossController
	await simulate(0.5)
	assert_false(boss.is_breath_enabled())
	boss.health.take_damage(boss.health.max_health * 0.3)
	assert_true(boss.is_breath_enabled())
	assert_false(boss.is_slam_enabled())
	await simulate(2.0)
	assert_true(defender.status.has(&"frost_slow"), "the frost mist slows the defender")
	boss.health.take_damage(boss.health.max_health * 0.4)
	assert_true(boss.is_slam_enabled(), "the second stage adds the ground slam")


func test_overlord_unlocks_slam_leap_and_boulders_stage_by_stage() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"humans", campaign.get_territory(&"black_citadel").levels[4])
	var boss := _spawn_at(&"orc_overlord", 2, 7.0) as BossController
	await simulate(0.3)
	assert_false(boss.is_slam_enabled() or boss.is_rush_enabled() or boss.is_throw_enabled())
	boss.health.take_damage(boss.health.max_health * 0.25)
	assert_true(boss.is_slam_enabled())
	assert_false(boss.is_rush_enabled())
	boss.health.take_damage(boss.health.max_health * 0.25)
	assert_true(boss.is_rush_enabled(), "the second stage adds the leap")
	assert_false(boss.is_throw_enabled())
	boss.health.take_damage(boss.health.max_health * 0.25)
	assert_true(boss.is_throw_enabled(), "the last stage adds boulders")


func test_battle_atmosphere_follows_the_terrain() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"frost_fangs").levels[0])
	assert_not_null(battle.ambient)
	assert_true(battle.ambient.get_particle_count() > 40, "snow over the glaciers")
	assert_not_null(battle.atmosphere)
	assert_true(battle.atmosphere.material is ShaderMaterial)
	assert_eq(battle.atmosphere.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the overlay never eats clicks")
	assert_true(battle.atmosphere.get_index() < battle.hud.get_index(), "drawn under the HUD")
	for style in ["forest", "plains", "hills", "wasteland", "mountains", "caves", "swamp", "frost", "citadel"]:
		var theme := BattlefieldTheme.new()
		theme.terrain_style = style
		assert_false(AmbientParticles.layers_for(theme).is_empty(), "%s has weather" % style)


func test_heavy_blows_shake_the_field_and_settle() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"black_citadel").levels[0])
	var rest := battle.field.position
	battle.shake(6.0)
	await wait_frames(2)
	assert_true(battle.field.position.distance_to(rest) > 0.0 or battle._shake > 0.0)
	await simulate(1.0)
	assert_eq(battle.field.position, rest, "the field comes back to rest")
	ProgressionManager.set_setting("quality", "low")
	battle.shake(6.0)
	assert_eq(battle._shake, 0.0, "no shake on low quality")
	ProgressionManager.set_setting("quality", "high")


func test_enemies_walk_with_a_step_and_stop_stepping_when_fighting() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"black_citadel").levels[0])
	var orc := _spawn_at(&"orc_warrior", 1, 7.0)
	await simulate(0.3)
	assert_true(orc.visual.walking, "walking orcs step")
	battle.units.place_unit(battle.faction.get_unit(&"grove_guardian"), Vector2i(6, 1))
	await simulate(3.0)
	assert_eq(orc.state, Enemy.State.ATTACKING)
	assert_false(orc.visual.walking, "a fighting orc stands still")


func test_sunlit_lands_get_light_and_cloud_shadows_dark_lands_do_not() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"frost_fangs").levels[0])
	assert_not_null(battle.light, "sun shafts over the glaciers")
	assert_eq(battle.light.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(battle.light.get_index() < battle.hud.get_index(), "light stays under the HUD")
	assert_true(float((battle.atmosphere.material as ShaderMaterial).get_shader_parameter("cloud_strength")) > 0.0)
	battle.free()
	await _start(&"elves", campaign.get_territory(&"black_citadel").levels[0])
	assert_eq(float((battle.light.material as ShaderMaterial).get_shader_parameter("ray_strength")), 0.0,
		"no sun shafts in the citadel, only the glow of its fires")
	battle.free()
	ProgressionManager.set_setting("quality", "low")
	await _start(&"elves", campaign.get_territory(&"frost_fangs").levels[0])
	assert_null(battle.light, "no extra light pass on low quality")
	var clouds: Variant = (battle.atmosphere.material as ShaderMaterial).get_shader_parameter("cloud_strength")
	assert_true(clouds == null or float(clouds) == 0.0, "no cloud shadows on low quality")
	ProgressionManager.set_setting("quality", "high")


func test_debug_hint_is_hidden_until_f3() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	await _start(&"elves", campaign.get_territory(&"frost_fangs").levels[0])
	assert_false(battle.hud.is_debug_hint_visible(), "battles look like the real game")
	if battle.debug_spawner != null and battle.debug_spawner.is_enabled():
		var key := InputEventKey.new()
		key.keycode = KEY_F3
		key.pressed = true
		battle._unhandled_input(key)
		assert_true(battle.hud.is_debug_hint_visible())
