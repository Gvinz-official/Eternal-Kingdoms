class_name UnitCard
extends Button
## A deployable unit card: portrait, name, cost, availability and recharge.

signal card_pressed(unit: UnitData)

const COST_COLOR := Color(0.55, 0.95, 0.75)
const COST_COLOR_UNAFFORDABLE := Color(1.0, 0.42, 0.38)
const UNAVAILABLE_TINT := Color(0.55, 0.55, 0.6)

var unit: UnitData

var _affordable := true
var _cooldown_ratio := 0.0

const NAME_FONT_SIZES: Array[int] = [11, 10, 9]
const NAME_WIDTH := 80.0

@onready var _portrait: UnitPortrait = %Portrait
@onready var _name_label: Label = %NameLabel
@onready var _cost_label: Label = %CostLabel
@onready var _selection_frame: Panel = %SelectionFrame
@onready var _cooldown_shade: CooldownShade = %CooldownShade
@onready var _cost_icon: ResourceIcon = %CostIcon


func setup(unit_data: UnitData) -> void:
	unit = unit_data
	if is_node_ready():
		_refresh()


func _ready() -> void:
	pressed.connect(func() -> void: card_pressed.emit(unit))
	set_selected(false)
	_refresh()


## Updates the availability display: dimmed when the unit cannot be bought,
## with a shrinking curtain while the card recharges.
func set_availability(affordable: bool, cooldown_ratio: float) -> void:
	if affordable == _affordable and is_equal_approx(cooldown_ratio, _cooldown_ratio):
		return
	_affordable = affordable
	_cooldown_ratio = cooldown_ratio
	_cooldown_shade.ratio = cooldown_ratio
	_cost_label.add_theme_color_override(&"font_color",
		COST_COLOR if affordable else COST_COLOR_UNAFFORDABLE)
	modulate = Color.WHITE if is_available() else UNAVAILABLE_TINT


func is_available() -> bool:
	return _affordable and _cooldown_ratio <= 0.0


func set_selected(selected: bool) -> void:
	_selection_frame.visible = selected


## Colour of the faction's battle resource, shown next to the cost.
func set_resource_color(color: Color, style: StringName = &"gem") -> void:
	_cost_icon.color = color
	_cost_icon.style = style


func is_selected() -> bool:
	return _selection_frame.visible


func _refresh() -> void:
	if unit == null:
		return
	_portrait.unit = unit
	_name_label.text = unit.display_name
	_cost_label.text = str(unit.resource_cost)
	tooltip_text = unit.description
	_fit_name()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fit_name()


# Long names (three words in Russian) get a smaller font so they stay on two lines.
func _fit_name() -> void:
	var text := tr(unit.display_name) if unit != null else ""
	var font := _name_label.get_theme_font(&"font")
	var width := maxf(_name_label.size.x, NAME_WIDTH)
	for font_size in NAME_FONT_SIZES:
		var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width,
			font_size).y / font.get_height(font_size)
		if roundi(lines) <= 2 or font_size == NAME_FONT_SIZES[-1]:
			_name_label.add_theme_font_size_override(&"font_size", font_size)
			return
