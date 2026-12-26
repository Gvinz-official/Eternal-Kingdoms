class_name Battle
extends Node2D
## Battle scene controller: wires the managers and HUD together and owns the
## player's card selection, the pause state and the battle outcome.
## Game rules live in the managers; this script only coordinates them.

## Space reserved at the top of the screen for the card bar.
const HUD_TOP_HEIGHT := 128.0
const BOTTOM_MARGIN := 16.0

enum Outcome { PLAYING, VICTORY, DEFEAT }

## The battle ended (emitted once, before the result screen shows).
signal finished(result: Outcome)

## Faction played in this battle. Defaults to the one chosen in FactionManager.
var faction: FactionData
## Level played in this battle. Defaults to GameManager's current level.
var level: LevelData
## Cards of this battle. Defaults to the deck chosen before the battle, or the
## whole roster when the battle is opened directly (tests, debugging).
var deck_units: Array[UnitData] = []
## Victories of campaign levels are recorded in the player's progress.
var record_progress: bool = true
## What the victory earned (null until then).
var reward: RewardResult
## Tests switch this off to drive enemies by hand.
var auto_start_waves: bool = true
## Use the player's bought upgrades (unit copies and economy).
var apply_upgrades: bool = true
var selected_unit: UnitData
var outcome: Outcome = Outcome.PLAYING

const ATMOSPHERE_SHADER := preload("res://assets/shaders/atmosphere.gdshader")
const FIELD_LIGHT_SHADER := preload("res://assets/shaders/field_light.gdshader")

## Weather over the field and the colour grade over it (see _setup_atmosphere).
var ambient: AmbientParticles
var atmosphere: ColorRect
## Additive sun shafts (absent on low quality or in dark lands).
var light: ColorRect
var _field_origin := Vector2.ZERO
var _shake := 0.0

@onready var field: Node2D = $Field
@onready var background: BattlefieldBackground = $Field/Background
@onready var grid: GridManager = $Field/Grid
@onready var overlay: GridOverlay = $Field/Grid/Overlay
@onready var fissures: LavaFissures = $Field/Fissures
@onready var units: UnitManager = $Field/Units
@onready var enemies: EnemyManager = $Field/Enemies
@onready var combat: CombatManager = $Combat
@onready var resources: ResourceManager = $Economy/Resources
@onready var deck: CardDeck = $Economy/Deck
@onready var deployment: Deployment = $Economy/Deployment
@onready var sky_drops: ResourceDropSpawner = $Economy/SkyDrops
@onready var pickups: PickupManager = $Field/Pickups
@onready var base: BaseManager = $Field/Base
@onready var waves: WaveManager = $Waves
@onready var debug_spawner: DebugSpawner = get_node_or_null("DebugSpawner")
@onready var hud: BattleHud = $HUD


func _ready() -> void:
	if faction == null:
		faction = FactionManager.get_selected_faction()
	assert(faction != null, "Battle: no faction selected")
	if level == null:
		level = GameManager.get_current_level()
	assert(level != null, "Battle: no level to play")
	if deck_units.is_empty():
		deck_units = GameManager.current_deck.duplicate()
	if deck_units.is_empty():
		deck_units = faction.units.duplicate()
	var economy := faction.economy
	var base_bonuses: BaseBonuses = null
	if apply_upgrades:
		base_bonuses = ProgressionManager.get_base_bonuses(faction)
		deck_units = ProgressionManager.get_upgraded_units(faction, deck_units)
		economy = ProgressionManager.get_upgraded_economy(faction)
	background.cell_size = grid.cell_size
	background.battlefield_theme = level.battlefield_theme
	background.blocked_cells = level.blocked_cells
	background.base_style = faction.base_style
	for cell in level.blocked_cells:
		grid.set_blocked(cell, true)
	background.fertile_cells = level.fertile_cells
	for cell in level.fertile_cells:
		grid.set_fertile(cell, level.fertile_bonus)
	fissures.setup(level)
	_setup_atmosphere(level.battlefield_theme)

	resources.amount_changed.connect(hud.set_resource_amount)
	resources.setup(economy)
	hud.set_resource_amount(resources.get_amount())
	pickups.config = economy
	pickups.collect_target_provider = hud.get_resource_anchor_global
	sky_drops.setup(economy)
	units.resource_produced.connect(_on_resource_produced)
	units.secondary_produced.connect(func(amount: int, origin: Vector2) -> void:
		pickups.spawn_produced(amount, origin, true))
	if economy.has_secondary():
		resources.secondary_changed.connect(hud.set_secondary_amount)
		hud.show_secondary(economy)
		hud.set_secondary_amount(resources.get_secondary())
		pickups.collect_secondary_target_provider = hud.get_secondary_anchor_global
	enemies.enemy_killed.connect(_on_enemy_killed)
	combat.combatant_died.connect(_on_combatant_died)
	enemies.enemy_spawned.connect(_on_enemy_spawned)
	deployment.deployment_failed.connect(_on_deployment_failed)

	hud.setup(deck_units, deployment, economy)
	hud.card_pressed.connect(_on_card_pressed)
	hud.pause_requested.connect(set_paused.bind(true))
	hud.resume_requested.connect(set_paused.bind(false))
	hud.main_menu_requested.connect(GameManager.leave_battle)
	grid.cell_pressed.connect(_on_cell_pressed)
	units.placement_failed.connect(_on_placement_failed)
	enemies.enemy_reached_base.connect(_on_enemy_reached_base)
	base.setup(faction, base_bonuses)
	base.last_defense_activated.connect(_on_last_defense_activated)
	base.base_breached.connect(_on_base_breached)
	waves.big_wave_incoming.connect(_on_big_wave_incoming)
	waves.all_waves_completed.connect(_on_all_waves_completed)
	hud.setup_waves(waves, level)
	hud.retry_requested.connect(func() -> void: GameManager.start_battle(level))
	# The developer hint stays hidden until F3, so debug runs look like the game.
	hud.set_debug_hint_visible(false)
	if debug_spawner != null and debug_spawner.is_enabled():
		debug_spawner.selection_changed.connect(_update_debug_hint)
		_update_debug_hint(debug_spawner.enemy_data)

	get_viewport().size_changed.connect(_layout)
	_layout()
	set_process(false)
	if auto_start_waves:
		waves.start(level)


func select_unit(unit: UnitData) -> void:
	selected_unit = unit
	overlay.preview_unit = unit
	hud.set_selected_unit(unit)


func set_paused(paused: bool) -> void:
	if outcome != Outcome.PLAYING:
		return
	get_tree().paused = paused
	grid.input_enabled = not paused
	pickups.input_enabled = not paused
	hud.set_pause_menu_visible(paused)


## Tries to place the selected unit on a cell; used by input and tests.
func try_place_selected(cell: Vector2i) -> Defender:
	if selected_unit == null:
		hud.show_message("HINT_SELECT_CARD")
		return null
	var defender := deployment.deploy(selected_unit, cell)
	if defender != null:
		select_unit(null)
	return defender


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.DESELECT) and selected_unit != null:
		select_unit(null)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		_on_back_requested()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3 \
			and debug_spawner != null and debug_spawner.is_enabled():
		hud.set_debug_hint_visible(not hud.is_debug_hint_visible())
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_requested()


# Esc / Android back: first drop the selection, then toggle the pause menu.
func _on_back_requested() -> void:
	if outcome != Outcome.PLAYING:
		return
	if selected_unit != null and not get_tree().paused:
		select_unit(null)
	else:
		set_paused(not get_tree().paused)


func _on_card_pressed(unit: UnitData) -> void:
	if selected_unit == unit:
		select_unit(null)
		return
	var state := deployment.get_card_state(unit)
	if state != Deployment.Result.OK:
		_show_deployment_problem(state)
		return
	select_unit(unit)


func _on_deployment_failed(result: Deployment.Result, _unit: UnitData, _cell: Vector2i) -> void:
	# PLACEMENT_REFUSED is explained by UnitManager.placement_failed.
	if result != Deployment.Result.PLACEMENT_REFUSED:
		_show_deployment_problem(result)


func _show_deployment_problem(result: Deployment.Result) -> void:
	match result:
		Deployment.Result.ON_COOLDOWN:
			hud.show_message("CARD_RECHARGING")
		Deployment.Result.NOT_ENOUGH_RESOURCE:
			hud.show_message(tr("NOT_ENOUGH_RESOURCE") % tr(faction.economy.display_name))


func _on_resource_produced(amount: int, origin: Vector2) -> void:
	pickups.spawn_produced(amount, origin)


func _on_combatant_died(combatant: Combatant) -> void:
	var defender := combatant as Defender
	if defender == null or faction == null or faction.economy.death_refund_ratio <= 0.0:
		return
	var refund := roundi(defender.data.resource_cost * faction.economy.death_refund_ratio)
	if refund > 0:
		resources.add(refund)


func _on_enemy_killed(enemy: Enemy) -> void:
	var reward := roundi(enemy.data.reward * faction.economy.kill_reward_multiplier)
	if reward > 0:
		resources.add(reward)


func _on_cell_pressed(cell: Vector2i) -> void:
	try_place_selected(cell)


func _on_placement_failed(result: UnitManager.PlacementResult, _cell: Vector2i) -> void:
	match result:
		UnitManager.PlacementResult.CELL_OCCUPIED:
			hud.show_message("PLACE_FAIL_OCCUPIED")
		UnitManager.PlacementResult.CELL_BLOCKED:
			hud.show_message("PLACE_FAIL_BLOCKED")
		UnitManager.PlacementResult.OUT_OF_FIELD:
			hud.show_message("PLACE_FAIL_OUT_OF_FIELD")
		_:
			hud.show_message("PLACE_FAIL_INVALID")


func _on_enemy_reached_base(enemy: Enemy) -> void:
	if outcome == Outcome.PLAYING:
		base.handle_enemy_at_base(enemy)


func _on_last_defense_activated(_lane: int) -> void:
	shake(7.0)
	hud.show_banner(tr("LAST_DEFENSE_TRIGGERED") % tr(faction.last_defense_name),
		faction.last_defense_color)


func _on_big_wave_incoming(wave_index: int) -> void:
	var final := wave_index == waves.get_wave_count() - 1
	hud.show_banner(tr("FINAL_WAVE_WARNING") if final else tr("BIG_WAVE_WARNING"))


func _on_enemy_spawned(enemy: Enemy) -> void:
	var boss := enemy as BossController
	if boss == null:
		return
	hud.show_boss(boss)
	hud.show_banner(tr("BOSS_ARRIVES") % tr(boss.data.display_name))
	boss.phase_changed.connect(func(_index: int, phase: BossPhaseData) -> void:
		hud.show_banner(tr(phase.announcement)))


func _update_debug_hint(enemy_data: EnemyData) -> void:
	hud.set_debug_hint_text(tr("DEBUG_SPAWN_HINT") % tr(enemy_data.display_name))


func _on_all_waves_completed() -> void:
	_finish(Outcome.VICTORY)


func _on_base_breached(_enemy: Enemy) -> void:
	_finish(Outcome.DEFEAT)


# Ends the battle once: freezes the field and shows the result screen.
func _finish(result: Outcome) -> void:
	# A battle being torn down must never decide an outcome or pause the tree.
	if outcome != Outcome.PLAYING or not is_inside_tree() or is_queued_for_deletion():
		return
	outcome = result
	waves.stop()
	select_unit(null)
	grid.input_enabled = false
	pickups.input_enabled = false
	get_tree().paused = true
	if result == Outcome.VICTORY and record_progress and _is_campaign_level():
		reward = ProgressionManager.complete_level(level, WorldMapManager.campaign, null, get_victory_stars())
	finished.emit(result)
	hud.show_result(result == Outcome.VICTORY, reward, get_victory_stars())


## Weather particles over the field and the colour grade / vignette between
## the field and the HUD, both from the battlefield theme.
func _setup_atmosphere(theme: BattlefieldTheme) -> void:
	ambient = AmbientParticles.new()
	ambient.name = "Ambient"
	ambient.battlefield_theme = theme
	field.add_child(ambient)
	atmosphere = ColorRect.new()
	atmosphere.name = "Atmosphere"
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = ATMOSPHERE_SHADER
	if theme != null:
		material.set_shader_parameter("grade_color", theme.backdrop.lerp(theme.treeline, 0.5).lightened(0.15))
		material.set_shader_parameter("base_light", theme.base_glow)
		material.set_shader_parameter("enemy_light", theme.enemy_glow)
	var low := ProgressionManager.is_low_quality()
	if theme != null and not low:
		material.set_shader_parameter("cloud_strength", theme.cloud_shadow)
	atmosphere.material = material
	add_child(atmosphere)
	move_child(atmosphere, field.get_index() + 1)
	# Additive sunlight over the field, under the atmosphere's vignette.
	if theme != null and not low and (theme.sun_rays > 0.0 or theme.light_wash > 0.0):
		light = ColorRect.new()
		light.name = "Light"
		light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var light_material := ShaderMaterial.new()
		light_material.shader = FIELD_LIGHT_SHADER
		light_material.set_shader_parameter("light_color", theme.light_color)
		light_material.set_shader_parameter("ray_strength", theme.sun_rays)
		light_material.set_shader_parameter("glow_strength", theme.light_wash)
		light.material = light_material
		add_child(light)
		move_child(light, atmosphere.get_index())
	combat.effect_spawned.connect(_on_effect_for_shake)


## Shakes the field for a heavy blow (boss slams, explosions, last defences).
func shake(strength: float) -> void:
	if ProgressionManager.is_low_quality():
		return
	_shake = maxf(_shake, strength)
	set_process(true)


func _on_effect_for_shake(kind: VisualEffect.Kind, _position: Vector2) -> void:
	match kind:
		VisualEffect.Kind.SLAM, VisualEffect.Kind.RUSH:
			shake(5.0)
		VisualEffect.Kind.ERUPTION:
			shake(3.5)


func _process(delta: float) -> void:
	if _shake <= 0.05:
		_shake = 0.0
		field.position = _field_origin
		set_process(false)
		return
	_shake = maxf(_shake - delta * 18.0, 0.0)
	field.position = _field_origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


## Stars for a victory: 3 with every last defence intact, 2 with at most two
## used, 1 otherwise.
func get_victory_stars() -> int:
	var used := GridManager.ROWS - base.get_ready_count()
	if used == 0:
		return 3
	return 2 if used <= 2 else 1


func _is_campaign_level() -> bool:
	return WorldMapManager.campaign != null and WorldMapManager.campaign.find_level(level.level_id) == level


# Centres the field (with the base zone on the left and the enemy path on the
# right) in the area below the card bar, for any screen aspect ratio.
func _layout() -> void:
	var view := get_viewport_rect().size
	var field_size := grid.get_field_size()
	var total_width := BattlefieldBackground.BASE_WIDTH + field_size.x + BattlefieldBackground.PATH_WIDTH
	var x := (view.x - total_width) * 0.5 + BattlefieldBackground.BASE_WIDTH
	var free_height := view.y - HUD_TOP_HEIGHT - BOTTOM_MARGIN
	var y := HUD_TOP_HEIGHT + maxf(0.0, (free_height - field_size.y) * 0.5)
	field.position = Vector2(roundf(x), roundf(y))
	_field_origin = field.position
	if atmosphere != null:
		atmosphere.size = view
	if light != null:
		light.size = view
