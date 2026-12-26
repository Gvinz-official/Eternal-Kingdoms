extends Control
## Army selection before a battle: the player takes up to the faction's
## deck size of unlocked units. Locked units are shown dimmed so the player
## sees what the campaign will bring.

const CARD_SCENE := preload("res://scenes/ui/unit_card.tscn")
## Cards are larger here than in battle: there is room, and faces read better.
const CARD_SIZE := Vector2(118, 150)

var faction: FactionData
var level: LevelData
var deck: Array[UnitData] = []

@onready var _title: Label = %Title
@onready var _hint: Label = %Hint
@onready var _cards: GridContainer = %Cards
@onready var _details: Label = %Details
@onready var _start_button: Button = %StartButton
@onready var _back_button: Button = %BackButton

var _info_portrait: UnitPortrait
var _info_name: Label
var _info_role: Label
var _info_stats: Label
var _enemy_row: HFlowContainer


func _ready() -> void:
	faction = FactionManager.get_selected_faction()
	level = GameManager.get_current_level()
	_title.text = tr(level.display_name)
	var unlocked := ProgressionManager.get_unlocked_units(faction)
	# Keep the previous deck when it is still valid, else take the first units.
	for unit in GameManager.current_deck:
		if unlocked.has(unit) and deck.size() < ProgressionManager.get_deck_size(faction):
			deck.append(unit)
	if deck.is_empty():
		deck = unlocked.slice(0, ProgressionManager.get_deck_size(faction))
	for unit in faction.units:
		var card := CARD_SCENE.instantiate() as UnitCard
		card.custom_minimum_size = CARD_SIZE
		card.setup(unit)
		_cards.add_child(card)
		card.set_resource_color(faction.economy.pickup_color, faction.economy.pickup_style)
		if faction.economy.has_secondary():
			card.set_secondary_resource(faction.economy.secondary_color, faction.economy.secondary_style)
		var is_unlocked := unlocked.has(unit)
		card.disabled = not is_unlocked
		if not is_unlocked:
			card.modulate = UnitCard.UNAVAILABLE_TINT.darkened(0.25)
		card.card_pressed.connect(toggle_unit)
		card.mouse_entered.connect(_show_details.bind(unit, is_unlocked))
		card.focus_entered.connect(_show_details.bind(unit, is_unlocked))
	_build_info_row()
	if not deck.is_empty():
		_show_details(deck[0], true)
	_start_button.pressed.connect(start_battle)
	_back_button.pressed.connect(GameManager.goto_world_map)
	_refresh()
	_start_button.grab_focus()


## Adds or removes a unit from the deck. Returns false if refused.
func toggle_unit(unit: UnitData) -> bool:
	if deck.has(unit):
		deck.erase(unit)
	elif not ProgressionManager.is_unit_unlocked(faction, unit) or deck.size() >= ProgressionManager.get_deck_size(faction):
		return false
	else:
		deck.append(unit)
	_refresh()
	return true


func start_battle() -> void:
	if deck.is_empty():
		return
	# Battle cards follow the roster order, whatever order they were picked in.
	var ordered: Array[UnitData] = []
	for unit in faction.units:
		if deck.has(unit):
			ordered.append(unit)
	GameManager.start_battle(level, ordered)


func get_cards() -> Array[UnitCard]:
	var result: Array[UnitCard] = []
	for child in _cards.get_children():
		if child is UnitCard:
			result.append(child)
	return result


func _refresh() -> void:
	for card in get_cards():
		card.set_selected(deck.has(card.unit))
	_hint.text = tr("UNIT_SELECT_HINT") % [deck.size(), ProgressionManager.get_deck_size(faction)]
	_start_button.disabled = deck.is_empty()


func _show_details(unit: UnitData, is_unlocked: bool) -> void:
	_details.text = "%s — %s" % [tr(unit.display_name), tr(unit.description)] if is_unlocked \
		else "%s — %s" % [tr(unit.display_name), tr("UNIT_LOCKED_HINT")]
	if _info_name == null:
		return
	_info_portrait.unit = unit
	_info_portrait.modulate = Color.WHITE if is_unlocked else Color(0.45, 0.45, 0.5)
	_info_name.text = tr(unit.display_name)
	_info_role.text = tr("ROLE_%s" % String(unit.unit_role).to_upper())
	_details.text = tr(unit.description) if is_unlocked else tr("UNIT_LOCKED_HINT")
	_info_stats.text = describe_stats(unit)


## One line of the unit's key numbers for the info panel.
static func describe_stats(unit: UnitData) -> String:
	var parts := PackedStringArray()
	parts.append(TranslationServer.translate("STAT_HEALTH") % roundi(unit.health))
	if unit.damage > 0.0:
		parts.append(TranslationServer.translate("STAT_DAMAGE") % roundi(unit.damage))
		parts.append(TranslationServer.translate("STAT_ATTACK_SPEED") % unit.attack_speed)
	if unit.armor > 0.0:
		parts.append(TranslationServer.translate("STAT_ARMOR") % roundi(unit.armor))
	parts.append(TranslationServer.translate("STAT_COOLDOWN") % unit.cooldown)
	return "  ·  ".join(parts)


## Enemy kinds of the level, in the order they first appear.
func get_level_enemies() -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	for wave in level.waves:
		for entry in wave.entries:
			if entry.enemy != null and not result.has(entry.enemy):
				result.append(entry.enemy)
	return result


## The info row under the cards: the hovered unit on the left (portrait,
## name, role, numbers, description), the orcs of this battle on the right.
func _build_info_row() -> void:
	var items := _details.get_parent()
	var row := HBoxContainer.new()
	row.name = "InfoRow"
	row.add_theme_constant_override(&"separation", 16)
	items.add_child(row)
	items.move_child(row, _details.get_index())
	var info := PanelContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_stylebox_override(&"panel", _box_style(Color(0.45, 0.9, 0.8)))
	row.add_child(info)
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override(&"separation", 14)
	info.add_child(info_row)
	_info_portrait = UnitPortrait.new()
	_info_portrait.custom_minimum_size = Vector2(96, 96)
	info_row.add_child(_info_portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 2)
	info_row.add_child(text)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	text.add_child(head)
	_info_name = Label.new()
	_info_name.add_theme_font_size_override(&"font_size", 22)
	_info_name.add_theme_color_override(&"font_color", Color(0.98, 0.86, 0.5))
	head.add_child(_info_name)
	_info_role = Label.new()
	_info_role.add_theme_font_size_override(&"font_size", 14)
	_info_role.add_theme_color_override(&"font_color", Color(0.5, 0.95, 0.85))
	_info_role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_info_role)
	_info_stats = Label.new()
	_info_stats.add_theme_font_size_override(&"font_size", 14)
	_info_stats.add_theme_color_override(&"font_color", Color(0.85, 0.82, 0.75))
	text.add_child(_info_stats)
	_details.reparent(text)
	_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_details.custom_minimum_size = Vector2(0, 40)
	var enemies := PanelContainer.new()
	enemies.custom_minimum_size = Vector2(330, 0)
	enemies.add_theme_stylebox_override(&"panel", _box_style(Color(0.95, 0.4, 0.3)))
	row.add_child(enemies)
	var enemy_column := VBoxContainer.new()
	enemy_column.add_theme_constant_override(&"separation", 6)
	enemies.add_child(enemy_column)
	var caption := Label.new()
	caption.text = tr("UNIT_SELECT_ENEMIES")
	caption.add_theme_font_size_override(&"font_size", 16)
	caption.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.5))
	enemy_column.add_child(caption)
	_enemy_row = HFlowContainer.new()
	_enemy_row.add_theme_constant_override(&"h_separation", 6)
	_enemy_row.add_theme_constant_override(&"v_separation", 6)
	enemy_column.add_child(_enemy_row)
	for enemy in get_level_enemies():
		var frame := PanelContainer.new()
		frame.tooltip_text = tr(enemy.display_name)
		var boss := enemy is BossData
		frame.add_theme_stylebox_override(&"panel", _box_style(Color(1.0, 0.35, 0.2) if boss else Color(0.5, 0.42, 0.38), 2))
		var portrait := UnitPortrait.new()
		portrait.custom_minimum_size = Vector2(52, 52) if boss else Vector2(40, 40)
		portrait.zoom = 0.8
		portrait.feet_drop = -0.05
		portrait.unit = enemy
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(portrait)
		_enemy_row.add_child(frame)


func get_enemy_preview_count() -> int:
	return _enemy_row.get_child_count() if _enemy_row != null else 0


static func _box_style(color: Color, margin := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.03, 0.07, 0.75)
	style.border_color = Color(color, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.goto_world_map()
