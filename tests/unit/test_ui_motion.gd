extends TestCase
## Interface animations (GDD section 16, stage 7 "Анимации интерфейса").


func test_screen_fades_in_without_blocking_input() -> void:
	UiMotion.fade_in()
	assert_true(UiMotion.is_fading(), "cover shown right after a scene change")
	assert_eq(UiMotion._fader.mouse_filter, Control.MOUSE_FILTER_IGNORE, "clicks pass through the fade")
	await get_tree().create_timer(UiMotion.FADE_TIME + 0.15, true, false, true).timeout
	assert_false(UiMotion.is_fading(), "cover gone after the fade")


func test_buttons_grow_on_hover_and_dip_when_pressed() -> void:
	var button := Button.new()
	button.size = Vector2(120, 40)
	add_child(button)
	button.mouse_entered.emit()
	await get_tree().create_timer(UiMotion.HOVER_TIME + 0.1, true, false, true).timeout
	assert_almost_eq(button.scale.x, UiMotion.HOVER_SCALE, 0.001, "hover grows")
	assert_eq(button.pivot_offset, button.size * 0.5, "scales from the centre")
	button.button_down.emit()
	await get_tree().create_timer(UiMotion.HOVER_TIME + 0.1, true, false, true).timeout
	assert_almost_eq(button.scale.x, UiMotion.PRESS_SCALE, 0.001, "press dips")
	button.disabled = true
	button.mouse_exited.emit()
	await get_tree().create_timer(UiMotion.HOVER_TIME + 0.1, true, false, true).timeout
	assert_almost_eq(button.scale.x, 1.0, 0.001, "back to normal")
	button.free()


func test_pop_in_ends_fully_visible_even_when_paused() -> void:
	var panel := PanelContainer.new()
	panel.size = Vector2(200, 100)
	panel.hide()
	add_child(panel)
	get_tree().paused = true
	UiMotion.pop_in(panel)
	assert_true(panel.visible)
	await get_tree().create_timer(UiMotion.POP_TIME + 0.15, true, false, true).timeout
	get_tree().paused = false
	assert_almost_eq(panel.scale.x, 1.0, 0.001)
	assert_almost_eq(panel.modulate.a, 1.0, 0.001)
	panel.free()
