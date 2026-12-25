extends Control
## Upgrades between battles: every upgrade of the player's faction with its
## level, next effect and price. Purchases go through ProgressionManager,
## which pays only when the purchase succeeds and saves at once.

const PORTRAIT_SIZE := Vector2(72, 72)
const ROW_WIDTH := 510.0

var faction: FactionData

var _rows: Dictionary = {}  # UpgradeData -> {button, level, effect, cost, pips}

@onready var _gold_label: Label = %GoldLabel
@onready var _marks_label: Label = %MarksLabel
@onready var _list: GridContainer = %List
@onready var _base_list: GridContainer = %BaseList
@onready var _message: Label = %Message
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	faction = FactionManager.get_selected_faction()
	# The base first, then the units.
	for upgrade in faction.upgrades:
		if upgrade.is_base_upgrade():
			_add_row(upgrade, _base_list)
	for upgrade in faction.upgrades:
		if not upgrade.is_base_upgrade():
			_add_row(upgrade, _list)
	_back_button.pressed.connect(GameManager.goto_world_map)
	ProgressionManager.progress_changed.connect(refresh)
	refresh()
	_back_button.grab_focus()


func refresh() -> void:
	_gold_label.text = tr("MAP_GOLD") % ProgressionManager.get_gold()
	_marks_label.text = tr("MAP_MARKS") % ProgressionManager.get_marks()
	for upgrade: UpgradeData in _rows:
		_refresh_row(upgrade)


## Buys the next level of an upgrade; used by the buttons and by tests.
func buy(upgrade: UpgradeData) -> bool:
	if not ProgressionManager.buy_upgrade(faction, upgrade):
		return false
	_message.text = tr("UPGRADE_BOUGHT") % tr(upgrade.display_name)
	AudioManager.play_sfx(&"upgrade")
	return true


func get_buy_button(upgrade: UpgradeData) -> Button:
	return _rows[upgrade].button if _rows.has(upgrade) else null


func _add_row(upgrade: UpgradeData, list: GridContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _row_style(upgrade))
	panel.custom_minimum_size = Vector2(ROW_WIDTH, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	panel.add_child(row)

	var icon: Control
	if upgrade.unit != null:
		var portrait := UnitPortrait.new()
		portrait.unit = upgrade.unit
		portrait.clip_contents = true
		icon = portrait
	else:
		var base_icon := BaseUpgradeIcon.new()
		base_icon.stat = upgrade.stat
		base_icon.color = faction.economy.pickup_color
		base_icon.resource_style = faction.economy.pickup_style
		icon = base_icon
	icon.custom_minimum_size = PORTRAIT_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(200, 0)
	text.add_theme_constant_override(&"separation", 2)
	row.add_child(text)
	var title := Label.new()
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.text = tr(upgrade.display_name)
	title.add_theme_font_size_override(&"font_size", 18)
	title.add_theme_color_override(&"font_color", Color(0.98, 0.86, 0.5))
	text.add_child(title)
	var subject := Label.new()
	subject.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	subject.text = tr(upgrade.unit.display_name) if upgrade.unit != null else tr("UPGRADE_BASE")
	subject.add_theme_font_size_override(&"font_size", 13)
	subject.add_theme_color_override(&"font_color", Color(0.72, 0.7, 0.66))
	text.add_child(subject)
	var effect := Label.new()
	effect.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	effect.add_theme_font_size_override(&"font_size", 14)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.custom_minimum_size = Vector2(200, 0)
	effect.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.82))
	text.add_child(effect)
	var pips := LevelPips.new()
	pips.custom_minimum_size = Vector2(0, 18)
	pips.max_level = upgrade.get_max_level()
	text.add_child(pips)

	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override(&"separation", 4)
	row.add_child(side)
	var cost := Label.new()
	cost.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.add_theme_font_size_override(&"font_size", 13)
	cost.custom_minimum_size = Vector2(132, 0)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(cost)
	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 38)
	button.add_theme_font_size_override(&"font_size", 17)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(buy.bind(upgrade))
	side.add_child(button)

	list.add_child(panel)
	_rows[upgrade] = {"button": button, "effect": effect, "cost": cost, "pips": pips}


func _row_style(upgrade: UpgradeData) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var tint := upgrade.unit.placeholder_tint if upgrade.unit != null else faction.economy.pickup_color
	style.bg_color = Color(0.1, 0.08, 0.12, 0.92).lerp(tint.darkened(0.6), 0.25)
	style.border_color = Color(0.85, 0.65, 0.25, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _refresh_row(upgrade: UpgradeData) -> void:
	var row: Dictionary = _rows[upgrade]
	var level := ProgressionManager.get_upgrade_level(upgrade)
	var state := ProgressionManager.get_upgrade_state(faction, upgrade)
	(row.pips as LevelPips).level = level
	var effect := upgrade.describe(level) if level > 0 else tr("UPGRADE_NONE_YET")
	if level < upgrade.get_max_level():
		effect += "  →  " + upgrade.describe(level + 1)
	(row.effect as Label).text = effect
	var cost_label := row.cost as Label
	var button := row.button as Button
	match state:
		ProgressionManager.UpgradeState.MAXED:
			cost_label.text = ""
			button.text = tr("UPGRADE_MAXED")
		ProgressionManager.UpgradeState.UNIT_LOCKED:
			cost_label.text = ""
			button.text = tr("UPGRADE_LOCKED")
		_:
			var parts := PackedStringArray([tr("UPGRADE_COST_GOLD") % upgrade.get_gold_cost(level)])
			if upgrade.get_mark_cost(level) > 0:
				parts.append(tr("UPGRADE_COST_MARKS") % upgrade.get_mark_cost(level))
			cost_label.text = " + ".join(parts)
			var affordable := state == ProgressionManager.UpgradeState.OK
			cost_label.add_theme_color_override(&"font_color",
				Color(0.98, 0.84, 0.42) if affordable else Color(0.95, 0.45, 0.4))
			button.text = tr("UPGRADE_BUY")
	button.disabled = state != ProgressionManager.UpgradeState.OK


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.goto_world_map()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()
