extends Node
## UiMotion (autoload): small interface animations shared by every screen.
##
## * Screens fade in from black after each scene change (the change itself
##   stays immediate, so game logic never waits for an animation).
## * Every button grows slightly on hover/focus and dips when pressed; no
##   screen needs extra code (buttons are hooked as they enter the tree).
## * [method pop_in] lets overlays and panels appear with a short scale-in.
## All tweens ignore pause, so menus over a paused battle animate too.

const FADE_TIME := 0.28
const HOVER_SCALE := 1.04
const PRESS_SCALE := 0.96
const HOVER_TIME := 0.09
const POP_TIME := 0.18

var _fader: ColorRect
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fader = ColorRect.new()
	_fader.color = Color(0.02, 0.01, 0.04)
	_fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fader.modulate.a = 0.0
	_fader.visible = false
	layer.add_child(_fader)
	get_tree().node_added.connect(_on_node_added)


## Covers the screen and fades the new one in.
func fade_in() -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	_fader.visible = true
	_fader.modulate.a = 1.0
	_fade_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_fader, "modulate:a", 0.0, FADE_TIME).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_callback(_fader.hide)


func is_fading() -> bool:
	return _fader.visible


## Shows a control with a quick fade and scale-in (from its centre).
func pop_in(control: Control, scale_from := 0.9) -> void:
	if control == null:
		return
	control.show()
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * scale_from
	control.modulate.a = 0.0
	var tween := control.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	tween.tween_property(control, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, POP_TIME * 0.8)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta(&"no_motion"):
		var button := node as BaseButton
		button.mouse_entered.connect(_hover.bind(button, true))
		button.mouse_exited.connect(_hover.bind(button, false))
		button.focus_entered.connect(_hover.bind(button, true))
		button.focus_exited.connect(_hover.bind(button, false))
		button.button_down.connect(_scale_to.bind(button, PRESS_SCALE, HOVER_TIME * 0.6))
		button.button_up.connect(_hover.bind(button, true))


func _hover(button: BaseButton, on: bool) -> void:
	var hovered := on and not button.disabled
	_scale_to(button, HOVER_SCALE if hovered else 1.0, HOVER_TIME)


func _scale_to(button: BaseButton, target: float, time: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = button.size * 0.5
	if button.has_meta(&"motion_tween"):
		var old: Tween = button.get_meta(&"motion_tween")
		if old != null and old.is_valid():
			old.kill()
	var tween := button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(button, "scale", Vector2.ONE * target, time).set_ease(Tween.EASE_OUT)
	button.set_meta(&"motion_tween", tween)
