class_name FactionCard
extends Button
## A faction on the faction screen: colours, emblem, name, description and
## whether it can be played yet.

signal faction_chosen(faction: FactionData)

var faction: FactionData

@onready var _name_label: Label = $Margin/Items/Name
@onready var _desc_label: Label = $Margin/Items/Description
@onready var _status_label: Label = $Margin/Items/Status


func setup(faction_data: FactionData) -> void:
	faction = faction_data
	if is_node_ready():
		_refresh()


func _ready() -> void:
	pressed.connect(func() -> void: faction_chosen.emit(faction))
	_refresh()


func _refresh() -> void:
	if faction == null:
		return
	_name_label.text = faction.display_name
	_desc_label.text = faction.description
	disabled = not faction.is_playable
	_status_label.text = "FACTION_PLAYABLE" if faction.is_playable else "FACTION_ENEMY_ONLY"
	_status_label.add_theme_color_override(&"font_color",
		faction.accent_color if faction.is_playable else Color(0.7, 0.6, 0.6))
	modulate = Color.WHITE if faction.is_playable else Color(0.7, 0.7, 0.75)
	queue_redraw()


func _draw() -> void:
	if faction == null:
		return
	# Banner with the faction's colours above the text.
	var top := Rect2(Vector2(12, 12), Vector2(size.x - 24, 96))
	draw_rect(top, faction.primary_color.darkened(0.35))
	draw_rect(Rect2(top.position, Vector2(top.size.x, 8)), faction.secondary_color)
	var center := top.get_center() + Vector2(0, 4)
	draw_circle(center, 34.0, faction.primary_color)
	draw_arc(center, 34.0, 0.0, TAU, 36, faction.secondary_color, 4.0, true)
	draw_circle(center, 14.0, faction.accent_color)
