class_name BattleHud
extends CanvasLayer
## Battle interface: unit card bar, short feedback messages and pause menu.
## Emits intents; the Battle controller decides what they mean.

signal card_pressed(unit: UnitData)
signal pause_requested
signal resume_requested
signal main_menu_requested

const UNIT_CARD_SCENE := preload("res://scenes/ui/unit_card.tscn")
const MESSAGE_SECONDS := 1.6

var _cards: Array[UnitCard] = []
var _message_tween: Tween

@onready var _card_bar: HBoxContainer = %CardBar
@onready var _message_label: Label = %MessageLabel
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _menu_button: Button = %MenuButton
@onready var _resume_button: Button = %ResumeButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _debug_hint: Label = %DebugHint


func _ready() -> void:
	_menu_button.pressed.connect(pause_requested.emit)
	_resume_button.pressed.connect(resume_requested.emit)
	_main_menu_button.pressed.connect(main_menu_requested.emit)
	_pause_overlay.hide()
	_message_label.modulate.a = 0.0


## Builds one card per unit, in order.
func setup(units: Array[UnitData]) -> void:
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
