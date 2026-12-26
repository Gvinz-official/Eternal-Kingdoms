extends Node
## ProgressionManager (autoload): the player's permanent progress between
## battles — chosen faction, won levels, captured territories, unlocked units,
## gold and faction marks, and saved settings. Every change is saved at once
## through [SaveManager]; battle resources are never kept here (they reset
## with each battle).

signal progress_changed
signal unit_unlocked(unit: UnitData)
signal territory_captured(territory: TerritoryData)
signal upgrade_bought(upgrade: UpgradeData, level: int)
signal settings_changed

## Why an upgrade can or cannot be bought now.
enum UpgradeState { OK, MAXED, UNIT_LOCKED, NOT_ENOUGH_GOLD, NOT_ENOUGH_MARKS }

## Share of a level's gold given again for replaying an already won level.
const REPLAY_GOLD_SHARE := 0.2

var _save: SaveManager
var _data: Dictionary = SaveManager.default_data()


func _ready() -> void:
	if _save == null:  # tests configure their own file before adding the node
		configure(SaveManager.DEFAULT_PATH)


## Uses a save file (tests use their own) and loads it.
func configure(save_path: String) -> void:
	_save = SaveManager.new(save_path)
	_data = _save.load_data()
	progress_changed.emit()


func get_save_path() -> String:
	return _save.path


## True if the last load found a damaged save (it was replaced by defaults).
func was_save_corrupt() -> bool:
	return _save.last_load_was_corrupt


## Starts over: deletes the save, keeps the settings.
func reset_progress() -> void:
	var kept := {}
	for key in ["locale", "music_volume", "sfx_volume", "quality", "fullscreen"]:
		kept[key] = _data[key]
	_save.delete()
	_data = SaveManager.default_data()
	_data.merge(kept, true)
	_commit()


# --- Faction -------------------------------------------------------------------

func get_faction_id() -> StringName:
	return StringName(_data.faction)


func has_chosen_faction() -> bool:
	return not String(_data.faction).is_empty()


## Makes a faction the played one. Each faction has its own campaign
## progress: the current one is put aside and the chosen one's is restored
## (a new faction starts fresh). Settings are shared.
func set_faction(faction_id: StringName) -> void:
	var current := String(_data.faction)
	var chosen := String(faction_id)
	if current == chosen:
		_commit()
		return
	var others: Dictionary = _data.faction_progress
	if not current.is_empty():
		var kept := {}
		for key in SaveManager.PROGRESS_KEYS:
			kept[key] = _data[key]
		others[current] = kept
	# A first choice keeps whatever progress exists (an old save without a
	# faction); switching to a faction restores its own or starts fresh.
	if not current.is_empty() or others.has(chosen):
		var restored: Dictionary = others.get(chosen, SaveManager.default_progress())
		for key in SaveManager.PROGRESS_KEYS:
			_data[key] = restored[key]
	others.erase(chosen)
	_data.faction = chosen
	_commit()


## Won levels of a faction's campaign (the played one or one put aside).
func get_faction_completed_count(faction_id: StringName) -> int:
	if String(faction_id) == String(_data.faction):
		return get_completed_level_count()
	var progress: Dictionary = (_data.faction_progress as Dictionary).get(String(faction_id), {})
	return (progress.get("completed_levels", PackedStringArray()) as PackedStringArray).size()


# --- Currencies ----------------------------------------------------------------

func get_gold() -> int:
	return _data.gold


func get_marks() -> int:
	return _data.marks


# --- Levels and territories ----------------------------------------------------

func is_level_completed(level_id: StringName) -> bool:
	return (_data.completed_levels as PackedStringArray).has(String(level_id))


## Best stars of a won level (0 if never rated).
func get_level_stars(level_id: StringName) -> int:
	return int((_data.level_stars as Dictionary).get(String(level_id), 0))


func is_star_reward_claimed(territory_id: StringName) -> bool:
	return (_data.star_territories as PackedStringArray).has(String(territory_id))


## Best stars summed over a territory's levels.
func get_territory_stars(territory: TerritoryData) -> int:
	var total := 0
	for level in territory.levels:
		if level != null:
			total += get_level_stars(level.level_id)
	return total


func get_completed_level_count() -> int:
	return (_data.completed_levels as PackedStringArray).size()


func is_territory_captured(territory_id: StringName) -> bool:
	return (_data.captured_territories as PackedStringArray).has(String(territory_id))


## Records a victory and grants its rewards: full rewards and unlocks for the
## first victory, a share of the gold for replays, and the capture reward when
## the last level of the territory falls.
##
## A level lists unlocks for every faction; only units of [param faction] (the
## selected faction when null) are unlocked.
func complete_level(level: LevelData, campaign: CampaignData, faction: FactionData = null,
		stars := 0) -> RewardResult:
	var result := RewardResult.new()
	if level == null:
		return result
	result.stars = clampi(stars, 0, 3)
	if result.stars > get_level_stars(level.level_id):
		result.new_best_stars = true
		var best: Dictionary = _data.level_stars
		best[String(level.level_id)] = result.stars
		_data.level_stars = best
	if faction == null:
		var factions := get_node_or_null(^"/root/FactionManager")
		faction = factions.get_selected_faction() if factions != null else null
	var territory := campaign.find_territory_of(level) if campaign != null else null
	result.first_victory = not is_level_completed(level.level_id)
	if result.first_victory:
		_append(&"completed_levels", level.level_id)
		result.gold = level.reward_gold
		result.marks = level.reward_marks
		for unit in level.unlock_units:
			if unit != null and (faction == null or faction.units.has(unit)) \
					and not (_data.unlocked_units as PackedStringArray).has(String(unit.unit_id)):
				_append(&"unlocked_units", unit.unit_id)
				result.unlocked_units.append(unit)
	else:
		result.gold = int(level.reward_gold * REPLAY_GOLD_SHARE)
	if territory != null and not is_territory_captured(territory.territory_id) and _all_won(territory):
		_append(&"captured_territories", territory.territory_id)
		result.captured_territory = territory
		result.gold += territory.capture_reward_gold
		result.marks += territory.capture_reward_marks
		for link in territory.linked_territories:
			var neighbour := campaign.get_territory(link)
			if neighbour != null and not neighbour.starts_captured and not is_territory_captured(link):
				result.opened_territories.append(neighbour)
	if territory != null and not is_star_reward_claimed(territory.territory_id) \
			and get_territory_stars(territory) >= territory.levels.size() * 3:
		_append(&"star_territories", territory.territory_id)
		result.star_reward_territory = territory
		result.gold += territory.star_reward_gold
		result.marks += territory.star_reward_marks
	_data.gold += result.gold
	_data.marks += result.marks
	_commit()
	for unit in result.unlocked_units:
		unit_unlocked.emit(unit)
	if result.captured_territory != null:
		territory_captured.emit(result.captured_territory)
	return result


# --- Units ---------------------------------------------------------------------

## Units of a faction the player may take into battle, in roster order.
func get_unlocked_units(faction: FactionData) -> Array[UnitData]:
	var result: Array[UnitData] = []
	if faction == null:
		return result
	for unit in faction.units:
		if is_unit_unlocked(faction, unit):
			result.append(unit)
	return result


func is_unit_unlocked(faction: FactionData, unit: UnitData) -> bool:
	if unit == null:
		return false
	return faction.starting_units.has(unit) \
		or (_data.unlocked_units as PackedStringArray).has(String(unit.unit_id))


# --- Upgrades ------------------------------------------------------------------

func get_upgrade_level(upgrade: UpgradeData) -> int:
	if upgrade == null:
		return 0
	return mini(int((_data.upgrades as Dictionary).get(String(upgrade.upgrade_id), 0)), upgrade.get_max_level())


func get_upgrade_state(faction: FactionData, upgrade: UpgradeData) -> UpgradeState:
	var level := get_upgrade_level(upgrade)
	if level >= upgrade.get_max_level():
		return UpgradeState.MAXED
	if upgrade.unit != null and not is_unit_unlocked(faction, upgrade.unit):
		return UpgradeState.UNIT_LOCKED
	if get_gold() < upgrade.get_gold_cost(level):
		return UpgradeState.NOT_ENOUGH_GOLD
	if get_marks() < upgrade.get_mark_cost(level):
		return UpgradeState.NOT_ENOUGH_MARKS
	return UpgradeState.OK


## Buys the next level of an upgrade. Pays only when the purchase succeeds.
func buy_upgrade(faction: FactionData, upgrade: UpgradeData) -> bool:
	if upgrade == null or not faction.upgrades.has(upgrade):
		return false
	if get_upgrade_state(faction, upgrade) != UpgradeState.OK:
		return false
	var level := get_upgrade_level(upgrade)
	_data.gold -= upgrade.get_gold_cost(level)
	_data.marks -= upgrade.get_mark_cost(level)
	var levels: Dictionary = _data.upgrades
	levels[String(upgrade.upgrade_id)] = level + 1
	_commit()
	upgrade_bought.emit(upgrade, level + 1)
	return true


## Battle copies of units with the bought upgrades applied.
func get_upgraded_units(faction: FactionData, units: Array[UnitData]) -> Array[UnitData]:
	var result: Array[UnitData] = []
	for unit in units:
		result.append(UpgradeData.upgraded_unit(unit, faction.upgrades, _data.upgrades))
	return result


## The faction's battle economy with the bought upgrades applied.
func get_upgraded_economy(faction: FactionData) -> EconomyConfig:
	return UpgradeData.upgraded_economy(faction.economy, faction.upgrades, _data.upgrades)


## Deck slots and last-defence power from the bought base upgrades.
func get_base_bonuses(faction: FactionData) -> BaseBonuses:
	return UpgradeData.base_bonuses(faction.upgrades, _data.upgrades)


## Cards the player may take into a battle: the faction's deck size plus the
## bought slots, never more than the faction has units.
func get_deck_size(faction: FactionData) -> int:
	return mini(faction.deck_size + get_base_bonuses(faction).extra_deck_slots, faction.units.size())


# --- Settings ------------------------------------------------------------------

## Saved language ("" until the player picks one).
func get_locale() -> String:
	return _data.locale


func set_locale(locale: String) -> void:
	if _data.locale == locale:
		return
	_data.locale = locale
	_commit()


func get_music_volume() -> float:
	return _data.music_volume


func get_sfx_volume() -> float:
	return _data.sfx_volume


func get_quality() -> String:
	return _data.quality


func is_low_quality() -> bool:
	return _data.quality == "low"


func is_fullscreen() -> bool:
	return _data.fullscreen


## Changes a setting ("music_volume", "sfx_volume", "quality", "fullscreen")
## and saves it.
func set_setting(key: String, value: Variant) -> void:
	match key:
		"music_volume", "sfx_volume":
			value = clampf(float(value), 0.0, 1.0)
		"quality":
			if not SaveManager.QUALITY_LEVELS.has(String(value)):
				return
			value = String(value)
		"fullscreen":
			value = bool(value)
		_:
			push_warning("ProgressionManager: unknown setting '%s'" % key)
			return
	if _data[key] == value:
		return
	_data[key] = value
	_commit()
	settings_changed.emit()


func _all_won(territory: TerritoryData) -> bool:
	for level in territory.levels:
		if level != null and not is_level_completed(level.level_id):
			return false
	return not territory.levels.is_empty()


func _append(key: StringName, id: StringName) -> void:
	var list: PackedStringArray = _data[key]
	if not list.has(String(id)):
		list.append(String(id))
	_data[key] = list


func _commit() -> void:
	_save.save_data(_data)
	progress_changed.emit()
