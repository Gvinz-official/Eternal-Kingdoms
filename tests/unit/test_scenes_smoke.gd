extends TestCase
## Loads the real scenes and drives them like a player would (Stage 1
## readiness: a unit can be placed on the field and is displayed).

const MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const BATTLE := "res://scenes/battle/battle.tscn"


func after_each() -> void:
	get_tree().paused = false


func test_main_menu_opens() -> void:
	var menu: Control = load(MAIN_MENU).instantiate()
	add_child(menu)
	await wait_frames(2)
	assert_not_null(menu.get_node_or_null("%PlayButton"))
	assert_true(menu.get_node("%LanguageButton").text.length() > 0)
	menu.free()


func test_battle_builds_cards_from_the_faction() -> void:
	var battle := _spawn_battle()
	await wait_frames(2)
	var cards := battle.hud.get_cards()
	assert_eq(cards.size(), battle.faction.units.size())
	assert_eq(cards[0].unit.unit_id, &"forest_novice")
	battle.free()


func test_field_fits_inside_the_screen() -> void:
	var battle := _spawn_battle()
	await wait_frames(2)
	var view := battle.get_viewport_rect()
	var field_rect := Rect2(battle.grid.global_position, battle.grid.get_field_size())
	assert_true(view.encloses(field_rect), "field %s inside view %s" % [field_rect, view])
	assert_true(field_rect.position.y >= Battle.HUD_TOP_HEIGHT, "field below the card bar")
	var top_bar := battle.hud.get_node("Root/TopBar") as Control
	assert_true(top_bar.get_global_rect().end.y <= field_rect.position.y,
		"card bar (bottom %.0f) does not cover the field (top %.0f)" % [top_bar.get_global_rect().end.y, field_rect.position.y])
	battle.free()


func test_player_flow_select_card_and_place_unit() -> void:
	var battle := _spawn_battle()
	await wait_frames(2)
	var card := battle.hud.get_cards()[0]
	card.pressed.emit()
	assert_eq(battle.selected_unit, card.unit, "card press selects the unit")
	assert_true(card.is_selected())

	battle.grid.cell_pressed.emit(Vector2i(2, 3))
	var defender := battle.units.get_unit_at(Vector2i(2, 3))
	assert_not_null(defender, "unit placed where the player tapped")
	assert_null(battle.selected_unit, "selection is cleared after placement")
	assert_false(card.is_selected())
	assert_true(defender.visible and defender.is_inside_tree(), "unit is displayed")

	# Tapping again without a card does nothing.
	battle.grid.cell_pressed.emit(Vector2i(4, 3))
	assert_null(battle.units.get_unit_at(Vector2i(4, 3)))
	battle.free()


func test_pressing_the_selected_card_again_deselects_it() -> void:
	var battle := _spawn_battle()
	await wait_frames(1)
	var card := battle.hud.get_cards()[0]
	card.pressed.emit()
	card.pressed.emit()
	assert_null(battle.selected_unit)
	battle.free()


func test_simulated_mouse_click_places_unit() -> void:
	var battle := _spawn_battle()
	await wait_frames(2)
	battle.select_unit(battle.faction.units[0])
	var cell := Vector2i(6, 1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = battle.grid.get_global_transform_with_canvas() * battle.grid.cell_to_local(cell)
	# Viewport coordinates: headless window and viewport sizes differ.
	battle.get_viewport().push_input(click, true)
	await wait_frames(1)
	assert_not_null(battle.units.get_unit_at(cell), "real input event reached the grid")
	battle.free()


func test_pause_stops_the_field_but_not_the_menu() -> void:
	var battle := _spawn_battle()
	await wait_frames(1)
	battle.set_paused(true)
	assert_true(get_tree().paused)
	assert_false(battle.field.can_process())
	assert_true(battle.hud.can_process())
	assert_false(battle.grid.input_enabled)
	battle.set_paused(false)
	assert_true(battle.field.can_process())
	battle.free()


func _spawn_battle() -> Battle:
	var battle: Battle = load(BATTLE).instantiate()
	add_child(battle)
	return battle
