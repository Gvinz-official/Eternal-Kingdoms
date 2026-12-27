extends TestCase
## Economy checks from GDD section 17 ("Экономика").

const BATTLE := "res://scenes/battle/battle.tscn"
const ELVES := "res://resources/factions/elves.tres"
const NOVICE := "res://resources/units/elves/forest_novice.tres"
const SORCERER := "res://resources/units/elves/rune_sorcerer.tres"
const ORC := "res://resources/enemies/orcs/orc_warrior.tres"

var battle: Battle
var economy: EconomyConfig
var novice: UnitData
var sorcerer: UnitData


func before_each() -> void:
	novice = load(NOVICE)
	sorcerer = load(SORCERER)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()


## Starts a battle with a private copy of the elf economy (sky drops off
## unless asked), so tests never modify the shared resource.
func _start_battle(sky_drops := false, kill_multiplier := 0.0) -> void:
	var faction := (load(ELVES) as FactionData).duplicate() as FactionData
	economy = faction.economy.duplicate() as EconomyConfig
	economy.sky_drops_enabled = sky_drops
	economy.kill_reward_multiplier = kill_multiplier
	faction.economy = economy
	battle = load(BATTLE).instantiate()
	battle.faction = faction
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(1)


# --- ResourceManager ---------------------------------------------------------

func test_resource_manager_spend_and_add_rules() -> void:
	var config := EconomyConfig.new()
	config.starting_amount = 100
	config.max_amount = 200
	var resources := ResourceManager.new()
	add_child(resources)
	resources.setup(config)
	assert_eq(resources.get_amount(), 100)
	assert_false(resources.try_spend(150), "cannot spend more than owned")
	assert_eq(resources.get_amount(), 100, "failed spend changes nothing")
	assert_false(resources.try_spend(-10), "negative cost refused")
	assert_true(resources.try_spend(100))
	assert_eq(resources.get_amount(), 0)
	assert_eq(resources.add(-5), 0, "negative income ignored")
	assert_eq(resources.add(250), 200, "capped at max")
	assert_eq(resources.get_amount(), 200)
	resources.reset()
	assert_eq(resources.get_amount(), 100)
	resources.free()


func test_battle_starts_with_the_configured_amount() -> void:
	await _start_battle()
	assert_eq(battle.resources.get_amount(), 150, "GDD prototype: 150 nature energy")
	assert_eq(battle.hud.get_resource_amount_text(), "150", "HUD shows the amount")


func test_resource_resets_for_every_battle() -> void:
	await _start_battle()
	battle.deployment.deploy(novice, Vector2i(0, 0))
	assert_eq(battle.resources.get_amount(), 100)
	battle.free()
	await _start_battle()
	assert_eq(battle.resources.get_amount(), 150, "new battle, fresh resource")


# --- Deployment --------------------------------------------------------------

func test_cannot_buy_a_unit_without_enough_resource() -> void:
	await _start_battle()
	battle.resources.try_spend(100)  # 50 left, sorcerer costs 100
	var failures: Array = []
	battle.deployment.deployment_failed.connect(
		func(r: int, _u: UnitData, _c: Vector2i) -> void: failures.append(r))
	assert_eq(battle.deployment.get_card_state(sorcerer), Deployment.Result.NOT_ENOUGH_RESOURCE)
	assert_null(battle.deployment.deploy(sorcerer, Vector2i(1, 1)))
	assert_null(battle.units.get_unit_at(Vector2i(1, 1)), "nothing placed")
	assert_eq(battle.resources.get_amount(), 50, "nothing spent")
	assert_eq(failures, [Deployment.Result.NOT_ENOUGH_RESOURCE])


func test_cost_is_deducted_exactly_once() -> void:
	await _start_battle()
	var spent: Array = []
	battle.resources.resource_spent.connect(func(a: int) -> void: spent.append(a))
	assert_not_null(battle.deployment.deploy(novice, Vector2i(2, 2)))
	assert_eq(battle.resources.get_amount(), 100)
	assert_eq(spent, [50], "one deduction of the unit cost")


func test_failed_placement_spends_nothing_and_keeps_the_card_ready() -> void:
	await _start_battle()
	battle.units.place_unit(novice, Vector2i(4, 4))  # occupy the cell for free
	assert_null(battle.deployment.deploy(novice, Vector2i(4, 4)))
	assert_eq(battle.resources.get_amount(), 150, "resource only spent after successful placement")
	assert_true(battle.deck.is_ready(novice), "no cooldown after a failed placement")
	assert_null(battle.deployment.deploy(novice, Vector2i(-1, 0)))
	assert_eq(battle.resources.get_amount(), 150)


func test_card_cooldown_blocks_and_then_releases_the_card() -> void:
	await _start_battle()
	battle.resources.add(500)
	assert_not_null(battle.deployment.deploy(novice, Vector2i(0, 0)))
	assert_false(battle.deck.is_ready(novice))
	assert_almost_eq(battle.deck.get_cooldown_ratio(novice), 1.0, 0.01)
	assert_eq(battle.deployment.get_card_state(novice), Deployment.Result.ON_COOLDOWN)
	assert_null(battle.deployment.deploy(novice, Vector2i(1, 0)), "recharging card refused")
	assert_true(battle.deck.is_ready(sorcerer), "other cards are independent")
	await simulate(novice.cooldown * 0.5)
	assert_almost_eq(battle.deck.get_cooldown_ratio(novice), 0.5, 0.1)
	await simulate(novice.cooldown * 0.5 + 0.3)
	assert_true(battle.deck.is_ready(novice))
	assert_not_null(battle.deployment.deploy(novice, Vector2i(1, 0)))


func test_cards_show_availability() -> void:
	await _start_battle()
	await wait_frames(1)
	var cards := battle.hud.get_cards()
	assert_true(cards[0].is_available() and cards[1].is_available(), "150 affords both")
	battle.deployment.deploy(novice, Vector2i(0, 0))  # 100 left, novice recharging
	battle.resources.try_spend(60)  # 40 left
	await wait_frames(1)
	assert_false(cards[0].is_available(), "novice recharging")
	assert_false(cards[1].is_available(), "sorcerer unaffordable")


func test_player_flow_spends_resource_and_rejects_unaffordable_card() -> void:
	await _start_battle()
	var sorcerer_card := battle.hud.get_cards()[1]
	sorcerer_card.pressed.emit()
	battle.grid.cell_pressed.emit(Vector2i(0, 1))
	assert_eq(battle.resources.get_amount(), 50)
	sorcerer_card.pressed.emit()
	assert_null(battle.selected_unit, "unaffordable card cannot be selected")


func test_paused_battle_does_not_recharge_cards() -> void:
	await _start_battle()
	battle.deployment.deploy(novice, Vector2i(0, 0))
	battle.set_paused(true)
	await simulate(novice.cooldown + 1.0)
	assert_false(battle.deck.is_ready(novice))
	battle.set_paused(false)


# --- Production and pickups --------------------------------------------------

func test_novice_produces_on_schedule_without_duplicates() -> void:
	await _start_battle()
	var produced: Array = []
	battle.units.resource_produced.connect(func(a: int, _o: Vector2) -> void: produced.append(a))
	battle.deployment.deploy(novice, Vector2i(0, 2))
	# First at 7 s, then every 24 s: 7 and 31 within 35 s.
	await simulate(novice.first_production_delay + novice.production_interval + 4.0, 16.0)
	assert_eq(produced, [25, 25], "exactly two productions of +25")


func test_dead_producer_stops_producing() -> void:
	await _start_battle()
	var produced: Array = []
	battle.units.resource_produced.connect(func(a: int, _o: Vector2) -> void: produced.append(a))
	var defender := battle.deployment.deploy(novice, Vector2i(0, 2))
	defender.health.take_damage(10000.0)
	await simulate(novice.first_production_delay + 2.0)
	assert_eq(produced.size(), 0)


func test_collecting_a_pickup_credits_it_once() -> void:
	await _start_battle()
	var pickup := battle.pickups.spawn_produced(25, battle.grid.cell_to_global(Vector2i(3, 2)))
	assert_true(battle.pickups.collect(pickup))
	assert_eq(battle.resources.get_amount(), 175)
	assert_false(battle.pickups.collect(pickup), "second collect refused")
	assert_eq(battle.resources.get_amount(), 175, "no double credit")
	await simulate(1.0)
	assert_eq(battle.pickups.get_active_pickups().size(), 0)


func test_uncollected_pickup_expires_without_credit() -> void:
	await _start_battle()
	battle.pickups.spawn_produced(25, battle.grid.cell_to_global(Vector2i(3, 2)))
	await simulate(economy.pickup_lifetime + 1.5)
	assert_eq(battle.pickups.get_active_pickups().size(), 0, "faded away")
	assert_eq(battle.resources.get_amount(), 150)


func test_tapping_a_pickup_collects_it_instead_of_placing_a_unit() -> void:
	await _start_battle()
	var cell := Vector2i(5, 1)
	var pickup := battle.pickups.spawn_produced(25, battle.grid.cell_to_global(cell))
	await simulate(1.0)  # let it land
	battle.select_unit(novice)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = battle.get_viewport().get_canvas_transform() * pickup.global_position
	battle.get_viewport().push_input(click, true)
	await wait_frames(1)
	assert_eq(battle.resources.get_amount(), 175, "pickup collected")
	assert_eq(battle.units.get_units().size(), 0, "no unit placed by that tap")
	assert_eq(battle.selected_unit, novice, "card stays selected")


func test_sky_drops_fall_on_schedule() -> void:
	await _start_battle(true)
	var drops: Array = []
	battle.sky_drops.dropped.connect(func(p: ResourcePickup) -> void: drops.append(p))
	await simulate(economy.first_sky_drop_delay - 1.0)
	assert_eq(drops.size(), 0, "nothing before the first delay")
	await simulate(2.0)
	assert_eq(drops.size(), 1, "first drop")
	var pickup: ResourcePickup = drops[0]
	assert_eq(pickup.amount, economy.sky_drop_amount)
	await simulate(economy.sky_drop_interval_max + 0.5)
	assert_eq(drops.size(), 2, "next drop within the configured interval")


func test_kill_rewards_follow_the_faction_multiplier() -> void:
	var orc: EnemyData = load(ORC)
	await _start_battle(false, 0.0)
	var enemy := battle.enemies.spawn_enemy(orc, 0)
	await wait_frames(1)
	enemy.health.take_damage(10000.0)
	assert_eq(battle.resources.get_amount(), 150, "elves earn nothing from kills")
	battle.free()
	await _start_battle(false, 1.0)
	enemy = battle.enemies.spawn_enemy(orc, 0)
	await wait_frames(1)
	enemy.health.take_damage(10000.0)
	assert_eq(battle.resources.get_amount(), 150 + orc.reward, "multiplier 1 grants the reward")


func test_economy_data_is_valid() -> void:
	var faction := load(ELVES) as FactionData
	assert_not_null(faction.economy)
	assert_empty(faction.economy.validate())
	assert_eq(faction.economy.sky_drop_amount, 25, "GDD: nature orb +25")
	assert_eq(novice.production_amount, 25, "GDD: novice produces +25")


func test_card_lights_up_again_once_recharged_and_affordable() -> void:
	await _start_battle()
	await wait_frames(1)
	var card := battle.hud.get_cards()[0]
	battle.deployment.deploy(novice, Vector2i(0, 0))
	await wait_frames(1)
	assert_false(card.is_available(), "not usable while recharging")
	assert_eq(card.get_countdown_text(), str(ceili(novice.cooldown)), "seconds left shown on the card")
	assert_eq(card.modulate, Color.WHITE, "the card is not greyed out just for recharging")
	await simulate(novice.cooldown + 0.5)
	await wait_frames(2)
	assert_true(card.is_available())
	assert_eq(card.get_countdown_text(), "", "no countdown once ready")
	battle.resources.try_spend(battle.resources.get_amount() - 10)
	await wait_frames(1)
	assert_ne(card.modulate, Color.WHITE, "greyed out when the resource is short")


func test_countdown_disappears_even_after_a_tiny_last_remainder() -> void:
	await _start_battle()
	await wait_frames(1)
	var card := battle.hud.get_cards()[0]
	card.set_availability(true, 0.000004)
	assert_eq(card.get_countdown_text(), "1")
	card.set_availability(true, 0.0)
	assert_eq(card.get_countdown_text(), "", "the last second is cleared at zero")
	assert_true(card.is_available())
