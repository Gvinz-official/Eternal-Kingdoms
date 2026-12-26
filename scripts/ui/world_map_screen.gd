extends Control
## Campaign map screen: territories with their status, roads between them,
## the player's gold and marks, and a panel with the selected territory's
## details and levels. Rules come from WorldMapManager / ProgressionManager;
## this script only displays them and forwards the player's choice.

const LEVEL_TYPE_KEYS := {
	&"normal": "LEVEL_TYPE_NORMAL", &"challenge": "LEVEL_TYPE_CHALLENGE",
	&"assault": "LEVEL_TYPE_ASSAULT", &"boss": "LEVEL_TYPE_BOSS",
}
const STATUS_KEYS := {
	TerritoryData.Status.LOCKED: "TERRITORY_STATUS_LOCKED",
	TerritoryData.Status.AVAILABLE: "TERRITORY_STATUS_AVAILABLE",
	TerritoryData.Status.IN_PROGRESS: "TERRITORY_STATUS_IN_PROGRESS",
	TerritoryData.Status.CAPTURED: "TERRITORY_STATUS_CAPTURED",
}

const PANEL_WIDTH := 570.0
const PANEL_MARGIN := 16.0

var selected: TerritoryData

@onready var _background: MapBackground = %MapBackground
@onready var _nodes: Control = %Nodes
@onready var _gold_label: Label = %GoldLabel
@onready var _marks_label: Label = %MarksLabel
@onready var _back_button: Button = %BackButton
@onready var _upgrades_button: Button = %UpgradesButton
@onready var _panel: Control = %TerritoryPanel
@onready var _panel_name: Label = %PanelName
@onready var _panel_info: Label = %PanelInfo
@onready var _panel_description: Label = %PanelDescription
@onready var _levels: VBoxContainer = %Levels
@onready var _panel_rewards: Label = %PanelRewards
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_back_button.pressed.connect(GameManager.goto_main_menu)
	_upgrades_button.pressed.connect(GameManager.goto_upgrades)
	_close_button.pressed.connect(close_panel)
	resized.connect(_layout_nodes)
	ProgressionManager.progress_changed.connect(refresh)
	refresh()
	close_panel()
	var focus := GameManager.current_territory
	if focus == null or not WorldMapManager.can_enter(focus):
		focus = _first_open_territory()
	if focus != null:
		select_territory(focus)


func refresh() -> void:
	_gold_label.text = tr("MAP_GOLD") % ProgressionManager.get_gold()
	_marks_label.text = tr("MAP_MARKS") % ProgressionManager.get_marks()
	for child in _nodes.get_children():
		child.queue_free()
	var links: Array = []
	var drawn := {}
	for territory in WorldMapManager.get_territories():
		var status := WorldMapManager.get_status(territory)
		var node := TerritoryNode.new()
		node.name = String(territory.territory_id)
		var owner := FactionManager.get_faction(territory.owner_faction)
		node.setup(territory, status, owner.primary_color if owner != null else Color.GRAY, _progress_text(territory, status))
		node.territory_pressed.connect(select_territory)
		_nodes.add_child(node)
		for link in territory.linked_territories:
			var other := WorldMapManager.get_territory(link)
			var key := [String(territory.territory_id), String(link)]
			key.sort()
			if other == null or drawn.has(str(key)):
				continue
			drawn[str(key)] = true
			var open := status != TerritoryData.Status.LOCKED and WorldMapManager.get_status(other) != TerritoryData.Status.LOCKED
			links.append([territory.map_position, other.map_position, open])
	_background.links = links
	_layout_nodes()
	if selected != null and _panel.visible:
		select_territory(selected)


func get_territory_node(territory_id: StringName) -> TerritoryNode:
	return _nodes.get_node_or_null(String(territory_id)) as TerritoryNode


func select_territory(territory: TerritoryData) -> void:
	selected = territory
	var status := WorldMapManager.get_status(territory)
	var owner := FactionManager.get_faction(territory.owner_faction)
	_panel_name.text = tr(territory.display_name)
	_panel_info.text = tr("TERRITORY_INFO") % [
		tr(owner.display_name) if owner != null else "?",
		tr("TERRAIN_" + String(territory.terrain).to_upper()),
		"★".repeat(territory.difficulty), tr(STATUS_KEYS[status])]
	_panel_description.text = tr(territory.description)
	for child in _levels.get_children():
		child.queue_free()
	if territory.coming_soon:
		_add_note(tr("TERRITORY_COMING_SOON"))
	elif WorldMapManager.is_foreign_home(territory):
		_add_note(tr("TERRITORY_FOREIGN_HOME_HINT") % (tr(owner.display_name) if owner != null else "?"))
	elif status == TerritoryData.Status.LOCKED:
		_add_note(tr("TERRITORY_LOCKED_HINT"))
	elif territory.levels.is_empty():
		_add_note(tr("TERRITORY_HOME_HINT"))
	for i in territory.levels.size():
		_add_level_button(territory, i)
	if territory.levels.is_empty() or territory.starts_captured:
		_panel_rewards.text = ""
	else:
		_panel_rewards.text = tr("TERRITORY_CAPTURE_REWARD") % [territory.capture_reward_gold, territory.capture_reward_marks]
		_panel_rewards.text += "\n" + tr("TERRITORY_STARS") % [ProgressionManager.get_territory_stars(territory),
			territory.levels.size() * 3]
		if ProgressionManager.is_star_reward_claimed(territory.territory_id):
			_panel_rewards.text += "  ·  " + tr("TERRITORY_STAR_REWARD_DONE")
		else:
			_panel_rewards.text += "  ·  " + tr("TERRITORY_STAR_REWARD") % [territory.star_reward_gold,
				territory.star_reward_marks]
	_place_panel(territory)
	if not _panel.visible:
		UiMotion.pop_in(_panel, 0.94)
	var next := _levels.get_children().filter(func(c: Node) -> bool: return c is Button and not c.disabled)
	if not next.is_empty():
		(next[next.size() - 1] as Button).grab_focus.call_deferred()


## The panel opens on the side away from the territory, so the territory
## stays visible next to it.
func _place_panel(territory: TerritoryData) -> void:
	var on_left := territory.map_position.x > MapBackground.REFERENCE.x * 0.5
	var width := PANEL_WIDTH
	_panel.anchor_left = 0.0 if on_left else 1.0
	_panel.anchor_right = _panel.anchor_left
	_panel.offset_left = PANEL_MARGIN if on_left else -PANEL_MARGIN - width
	_panel.offset_right = _panel.offset_left + width
	_panel.grow_horizontal = Control.GROW_DIRECTION_END if on_left else Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_END  # never over the top bar


func is_panel_on_left() -> bool:
	return _panel.anchor_left < 0.5


func close_panel() -> void:
	_panel.hide()


func is_panel_open() -> bool:
	return _panel.visible


## Level buttons of the open panel, in order.
func get_level_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child in _levels.get_children():
		if child is Button and not child.is_queued_for_deletion():
			result.append(child)
	return result


func _add_level_button(territory: TerritoryData, index: int) -> void:
	var level := territory.levels[index]
	var button := Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override(&"font_size", 17)
	# Long level names are cut with an ellipsis instead of widening the panel.
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = tr(level.display_name)
	var state := ""
	if WorldMapManager.is_level_completed(level):
		pass  # the stars on the right say it is won
	elif not WorldMapManager.is_level_available(territory, index):
		state = tr("LEVEL_STATE_LOCKED")
	button.text = "%d. %s — %s%s" % [index + 1, tr(level.display_name), tr(LEVEL_TYPE_KEYS[level.level_type]),
		("  (%s)" % state) if not state.is_empty() else ""]
	if WorldMapManager.is_level_completed(level):
		# Best stars on the right of the button; a won level from an old save has none yet.
		var stars := ProgressionManager.get_level_stars(level.level_id)
		var stars_label := Label.new()
		stars_label.name = "Stars"
		stars_label.text = stars_text(stars)
		stars_label.add_theme_font_size_override(&"font_size", 18)
		stars_label.add_theme_color_override(&"font_color", Color(1.0, 0.82, 0.3))
		stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(stars_label)
		stars_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
		button.add_theme_constant_override(&"h_separation", 0)
		button.add_theme_stylebox_override(&"normal", _padded(button, &"normal"))
		button.add_theme_stylebox_override(&"hover", _padded(button, &"hover"))
		button.add_theme_stylebox_override(&"pressed", _padded(button, &"pressed"))
	button.disabled = not WorldMapManager.is_level_available(territory, index)
	button.pressed.connect(GameManager.open_level.bind(territory, level))
	_levels.add_child(button)


## "★★☆" for 2 of 3 stars.
static func stars_text(stars: int) -> String:
	return "★".repeat(clampi(stars, 0, 3)) + "☆".repeat(3 - clampi(stars, 0, 3))


## The theme style with room on the right for the stars.
func _padded(button: Button, state: StringName) -> StyleBox:
	var style := button.get_theme_stylebox(state).duplicate() as StyleBox
	style.content_margin_right = 76.0
	return style


func _add_note(text: String) -> void:
	var note := Label.new()
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	note.text = text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override(&"font_color", Color(0.85, 0.8, 0.7))
	_levels.add_child(note)


func _progress_text(territory: TerritoryData, status: TerritoryData.Status) -> String:
	if territory.coming_soon:
		return tr("TERRITORY_SOON_SHORT")
	if WorldMapManager.is_foreign_home(territory):
		return tr("TERRITORY_FOREIGN_SHORT")
	if territory.levels.is_empty() or status == TerritoryData.Status.LOCKED:
		return tr(STATUS_KEYS[status])
	var won := 0
	for level in territory.levels:
		if WorldMapManager.is_level_completed(level):
			won += 1
	var stars := ProgressionManager.get_territory_stars(territory)
	return "%d/%d" % [won, territory.levels.size()] + ("  ★%d" % stars if stars > 0 else "")


func _first_open_territory() -> TerritoryData:
	for territory in WorldMapManager.get_territories():
		var status := WorldMapManager.get_status(territory)
		if WorldMapManager.can_enter(territory) and status != TerritoryData.Status.CAPTURED:
			return territory
	return null


func _layout_nodes() -> void:
	for node in _nodes.get_children():
		var territory_node := node as TerritoryNode
		if territory_node != null and territory_node.territory != null:
			territory_node.position = _background.to_map(territory_node.territory.map_position) \
				- Vector2(TerritoryNode.SIZE.x * 0.5, 46)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_panel_open():
			close_panel()
		else:
			GameManager.goto_main_menu()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()
