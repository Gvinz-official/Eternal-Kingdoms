class_name Battle
extends Node2D
## Battle scene controller: wires the grid, unit manager and HUD together and
## owns the player's current card selection and the pause state.
## Game rules live in the managers; this script only coordinates them.

## Space reserved at the top of the screen for the card bar.
const HUD_TOP_HEIGHT := 128.0
const BOTTOM_MARGIN := 16.0

## Faction played in this battle. Defaults to the one chosen in FactionManager.
var faction: FactionData
var selected_unit: UnitData

@onready var field: Node2D = $Field
@onready var background: BattlefieldBackground = $Field/Background
@onready var grid: GridManager = $Field/Grid
@onready var overlay: GridOverlay = $Field/Grid/Overlay
@onready var units: UnitManager = $Field/Units
@onready var enemies: EnemyManager = $Field/Enemies
@onready var combat: CombatManager = $Combat
@onready var resources: ResourceManager = $Economy/Resources
@onready var deck: CardDeck = $Economy/Deck
@onready var deployment: Deployment = $Economy/Deployment
@onready var sky_drops: ResourceDropSpawner = $Economy/SkyDrops
@onready var pickups: PickupManager = $Field/Pickups
@onready var debug_spawner: DebugSpawner = get_node_or_null("DebugSpawner")
@onready var hud: BattleHud = $HUD


func _ready() -> void:
	if faction == null:
		faction = FactionManager.get_selected_faction()
	assert(faction != null, "Battle: no faction selected")
	background.cell_size = grid.cell_size

	var economy := faction.economy
	resources.amount_changed.connect(hud.set_resource_amount)
	resources.setup(economy)
	hud.set_resource_amount(resources.get_amount())
	pickups.config = economy
	pickups.collect_target_provider = hud.get_resource_anchor_global
	sky_drops.setup(economy)
	units.resource_produced.connect(_on_resource_produced)
	enemies.enemy_killed.connect(_on_enemy_killed)
	deployment.deployment_failed.connect(_on_deployment_failed)

	hud.setup(faction.units, deployment, economy)
	hud.card_pressed.connect(_on_card_pressed)
	hud.pause_requested.connect(set_paused.bind(true))
	hud.resume_requested.connect(set_paused.bind(false))
	hud.main_menu_requested.connect(GameManager.goto_main_menu)
	grid.cell_pressed.connect(_on_cell_pressed)
	units.placement_failed.connect(_on_placement_failed)
	enemies.enemy_reached_base.connect(_on_enemy_reached_base)
	hud.set_debug_hint_visible(debug_spawner != null and debug_spawner.is_enabled())

	get_viewport().size_changed.connect(_layout)
	_layout()


func select_unit(unit: UnitData) -> void:
	selected_unit = unit
	overlay.preview_unit = unit
	hud.set_selected_unit(unit)


func set_paused(paused: bool) -> void:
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_requested()


# Esc / Android back: first drop the selection, then toggle the pause menu.
func _on_back_requested() -> void:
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


# Stage 2 placeholder rule until the last defence (BaseManager) and the
# defeat screen arrive: the base absorbs the enemy and the player is warned.
func _on_enemy_reached_base(enemy: Enemy) -> void:
	hud.show_message("ENEMY_REACHED_BASE")
	enemies.remove_enemy(enemy)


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
