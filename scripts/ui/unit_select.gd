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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.goto_world_map()
