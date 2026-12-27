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
var _secondary_color := Color.TRANSPARENT
var _secondary_style: StringName = &"ingot"
var _secondary_icon: ResourceIcon
var _secondary_label: Label
## Seconds left while the card recharges, big over the portrait.
var _countdown: Label


func setup(unit_data: UnitData) -> void:
	unit = unit_data
	if is_node_ready():
		_refresh()


func _ready() -> void:
	pressed.connect(func() -> void: card_pressed.emit(unit))
	set_selected(false)
	_countdown = Label.new()
	_countdown.name = "Countdown"
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown.add_theme_font_size_override(&"font_size", 26)
	_countdown.add_theme_color_override(&"font_color", Color(1.0, 0.93, 0.7))
	_countdown.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	_countdown.add_theme_constant_override(&"outline_size", 6)
	_countdown.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_countdown.visible = false
	add_child(_countdown)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_countdown.offset_bottom = -26.0  # centred over the portrait, above the name and cost
	_refresh()


## Updates the availability display: dimmed when the unit cannot be bought,
## with a shrinking curtain while the card recharges.
func set_availability(affordable: bool, cooldown_ratio: float) -> void:
	# Exact comparison: reaching zero must always refresh, even from a tiny
	# remainder that is_equal_approx would treat as equal.
	if affordable == _affordable and cooldown_ratio == _cooldown_ratio:
		return
	_affordable = affordable
	_cooldown_ratio = cooldown_ratio
	_cooldown_shade.ratio = cooldown_ratio
	var recharging := cooldown_ratio > 0.0
	var cost_color := COST_COLOR if affordable else COST_COLOR_UNAFFORDABLE
	_cost_label.add_theme_color_override(&"font_color", cost_color.darkened(0.35) if recharging and affordable else cost_color)
	# The whole card dims only when the resource is short; while recharging the
	# curtain and the countdown show how long is left.
	modulate = Color.WHITE if affordable else UNAVAILABLE_TINT
	if _countdown != null:
		_countdown.visible = recharging
		if recharging and unit != null:
			_countdown.text = str(ceili(cooldown_ratio * unit.cooldown))




func get_countdown_text() -> String:
	return _countdown.text if _countdown != null and _countdown.visible else ""


func is_available() -> bool:
	return _affordable and _cooldown_ratio <= 0.0


func set_selected(selected: bool) -> void:
	_selection_frame.visible = selected


## Colour of the faction's battle resource, shown next to the cost.
func set_resource_color(color: Color, style: StringName = &"gem") -> void:
	_cost_icon.color = color
	_cost_icon.style = style


## The faction's second resource (metal); its cost appears when the unit has one.
func set_secondary_resource(color: Color, style: StringName) -> void:
	_secondary_color = color
	_secondary_style = style
	if is_node_ready():
		_refresh()


func get_secondary_cost_text() -> String:
	return _secondary_label.text if _secondary_label != null and _secondary_label.visible else ""


func is_selected() -> bool:
	return _selection_frame.visible


func _refresh() -> void:
	if unit == null:
		return
	_portrait.unit = unit
	_name_label.text = unit.display_name
	_cost_label.text = str(unit.resource_cost)
	var two_costs := unit.secondary_cost > 0 and _secondary_color.a > 0.0
	if two_costs and _secondary_label == null:
		_secondary_icon = ResourceIcon.new()
		_secondary_icon.custom_minimum_size = Vector2(13, 13)
		_secondary_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_secondary_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_secondary_label = Label.new()
		_secondary_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_cost_label.get_parent().add_child(_secondary_icon)
		_cost_label.get_parent().add_child(_secondary_label)
	if _secondary_label != null:
		_secondary_icon.visible = two_costs
		_secondary_label.visible = two_costs
		_secondary_icon.color = _secondary_color
		_secondary_icon.style = _secondary_style
		_secondary_label.text = str(unit.secondary_cost)
		_secondary_label.add_theme_font_size_override(&"font_size", 13)
		_secondary_label.add_theme_color_override(&"font_color", _secondary_color.lightened(0.35))
	_cost_label.add_theme_font_size_override(&"font_size", 13 if two_costs else 16)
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
