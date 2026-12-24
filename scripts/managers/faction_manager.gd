extends Node
## FactionManager (autoload): loads the faction catalog and tracks the
## faction chosen by the player.

signal faction_selected(faction: FactionData)

const CATALOG_PATH := "res://resources/factions/faction_catalog.tres"
const DEFAULT_FACTION_ID := &"elves"

var _catalog: FactionCatalog
var _by_id: Dictionary = {}
var _selected: FactionData


func _ready() -> void:
	load_catalog(CATALOG_PATH)
	select_faction(DEFAULT_FACTION_ID)


## Loads and validates a catalog. Returns false if it cannot be used.
func load_catalog(path: String) -> bool:
	var catalog := load(path) as FactionCatalog
	if catalog == null:
		push_error("FactionManager: faction catalog not found at '%s'" % path)
		return false
	for error in catalog.validate():
		push_error("FactionManager: %s" % error)
	_catalog = catalog
	_by_id.clear()
	for faction in catalog.factions:
		if faction != null:
			_by_id[faction.faction_id] = faction
	return true


func get_factions() -> Array[FactionData]:
	var result: Array[FactionData] = []
	if _catalog != null:
		for faction in _catalog.factions:
			if faction != null:
				result.append(faction)
	return result


func get_playable_factions() -> Array[FactionData]:
	return get_factions().filter(func(f: FactionData) -> bool: return f.is_playable)


func get_faction(faction_id: StringName) -> FactionData:
	return _by_id.get(faction_id) as FactionData


func select_faction(faction_id: StringName) -> bool:
	var faction := get_faction(faction_id)
	if faction == null or not faction.is_playable:
		return false
	_selected = faction
	faction_selected.emit(faction)
	return true


func get_selected_faction() -> FactionData:
	return _selected
