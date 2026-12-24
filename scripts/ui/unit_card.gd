class_name UnitCard
extends Button
## A deployable unit card: portrait, name and cost.
## Availability and cooldown display are added with the economy (Stage 3).

signal card_pressed(unit: UnitData)

var unit: UnitData

@onready var _portrait: UnitPortrait = %Portrait
@onready var _name_label: Label = %NameLabel
@onready var _cost_label: Label = %CostLabel
@onready var _selection_frame: Panel = %SelectionFrame


func setup(unit_data: UnitData) -> void:
	unit = unit_data
	if is_node_ready():
		_refresh()


func _ready() -> void:
	pressed.connect(func() -> void: card_pressed.emit(unit))
	set_selected(false)
	_refresh()


func set_selected(selected: bool) -> void:
	_selection_frame.visible = selected


func is_selected() -> bool:
	return _selection_frame.visible


func _refresh() -> void:
	if unit == null:
		return
	_portrait.unit = unit
	_name_label.text = unit.display_name
	_cost_label.text = str(unit.resource_cost)
	tooltip_text = unit.description
