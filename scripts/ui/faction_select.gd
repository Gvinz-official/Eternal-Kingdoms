extends Control
## Faction screen: pick the race to play. Only factions whose content is
## finished can be chosen; the others are shown as the enemies they are.

const CARD_SCENE := preload("res://scenes/ui/faction_card.tscn")

@onready var _cards: HBoxContainer = %Cards
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	for faction in FactionManager.get_factions():
		var card := CARD_SCENE.instantiate() as FactionCard
		card.setup(faction)
		card.faction_chosen.connect(_on_faction_chosen)
		_cards.add_child(card)
	_back_button.pressed.connect(GameManager.goto_main_menu)
	var first := get_cards().filter(func(c: FactionCard) -> bool: return not c.disabled)
	if not first.is_empty():
		(first[0] as FactionCard).grab_focus()


func get_cards() -> Array[FactionCard]:
	var result: Array[FactionCard] = []
	for child in _cards.get_children():
		if child is FactionCard:
			result.append(child)
	return result


func _on_faction_chosen(faction: FactionData) -> void:
	GameManager.choose_faction(faction.faction_id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.goto_main_menu()
