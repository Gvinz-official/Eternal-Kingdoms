class_name InputActions
extends RefCounted
## Game-specific input actions, registered in code so they stay readable
## and versionable. Built-in actions (ui_cancel etc.) are used where suitable.

## Drops the currently selected unit card (right mouse button).
const DESELECT := &"ek_deselect"


static func register() -> void:
	_add_action(DESELECT, [_mouse_button(MOUSE_BUTTON_RIGHT)])


static func _add_action(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for event in events:
		InputMap.action_add_event(action, event)


static func _mouse_button(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event
