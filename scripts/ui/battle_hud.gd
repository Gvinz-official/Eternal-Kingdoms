class_name BattleHud
extends CanvasLayer
## Battle interface: resource counter, unit card bar, short feedback
## messages and pause menu. Emits intents; the Battle controller decides what
## they mean. Card availability is read (never changed) from [Deployment].

signal card_pressed(unit: UnitData)
signal pause_requested
signal resume_requested
signal main_menu_requested

const UNIT_CARD_SCENE := preload("res://scenes/ui/unit_card.tscn")
const MESSAGE_SECONDS := 1.6

var _cards: Array[UnitCard] = []
var _message_tween: Tween
var _deployment: Deployment
var _resource_tween: Tween

@onready var _card_bar: HBoxContainer = %CardBar
@onready var _message_label: Label = %MessageLabel
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _menu_button: Button = %MenuButton
@onready var _resume_button: Button = %ResumeButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _debug_hint: Label = %DebugHint
@onready var _resource_panel: Control = %ResourcePanel
@onready var _resource_icon: ResourceIcon = %ResourceIcon
@onready var _resource_label: Label = %ResourceLabel


func _ready() -> void:
	_menu_button.pressed.connect(pause_requested.emit)
	_resume_button.pressed.connect(resume_requested.emit)
	_main_menu_button.pressed.connect(main_menu_requested.emit)
	_pause_overlay.hide()
	_message_label.modulate.a = 0.0


## Builds one card per unit, in order. [param deployment] (optional) is used
## to show which cards can be used right now.
func setup(units: Array[UnitData], deployment: Deployment = null,
		economy: EconomyConfig = null) -> void:
	_deployment = deployment
	if economy != null:
		_resource_icon.color = economy.pickup_color
		_resource_panel.tooltip_text = economy.display_name
	for card in _cards:
		card.queue_free()
	_cards.clear()
	for unit in units:
		var card := UNIT_CARD_SCENE.instantiate() as UnitCard
		card.setup(unit)
		card.card_pressed.connect(card_pressed.emit)
		_card_bar.add_child(card)
		_cards.append(card)


func get_cards() -> Array[UnitCard]:
	return _cards


func set_resource_amount(amount: int) -> void:
	var previous := _resource_label.text
	_resource_label.text = str(amount)
	if previous != _resource_label.text and is_inside_tree():
		if _resource_tween != null:
			_resource_tween.kill()
		_resource_label.pivot_offset = _resource_label.size * 0.5
		_resource_label.scale = Vector2(1.18, 1.18)
		_resource_tween = create_tween()
		_resource_tween.tween_property(_resource_label, "scale", Vector2.ONE, 0.2)


func get_resource_amount_text() -> String:
	return _resource_label.text


## Global position of the resource counter (collected pickups fly there).
func get_resource_anchor_global() -> Vector2:
	return _resource_icon.get_global_rect().get_center()


func _process(_delta: float) -> void:
	if _deployment == null:
		return
	for card in _cards:
		card.set_availability(_deployment.resources.can_afford(card.unit.resource_cost),
			_deployment.deck.get_cooldown_ratio(card.unit))


func set_selected_unit(unit: UnitData) -> void:
	for card in _cards:
		card.set_selected(unit != null and card.unit == unit)


## Shows a short localized message (takes a translation key).
func show_message(key: String) -> void:
	_message_label.text = key
	if _message_tween != null:
		_message_tween.kill()
	_message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_SECONDS)
	_message_tween.tween_property(_message_label, "modulate:a", 0.0, 0.4)


func set_debug_hint_visible(visible_now: bool) -> void:
	_debug_hint.visible = visible_now


func set_pause_menu_visible(visible_now: bool) -> void:
	_pause_overlay.visible = visible_now
	if visible_now:
		_resume_button.grab_focus()
