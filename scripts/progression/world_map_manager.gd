extends Node
## WorldMapManager (autoload): the campaign map — territories, their status
## (Locked / Available / InProgress / Captured) and which level of a
## territory may be played. Status is derived from ProgressionManager, never
## stored twice. The player picks territories; no armies move (not an RTS).

const CAMPAIGN_PATH := "res://resources/territories/campaign.tres"

var campaign: CampaignData
## Source of progress; the autoload by default, replaceable in tests.
var progression: Node


func _ready() -> void:
	if progression == null:
		progression = get_node_or_null(^"/root/ProgressionManager")
	if campaign == null:
		load_campaign(CAMPAIGN_PATH)


func load_campaign(path: String) -> bool:
	var data := load(path) as CampaignData
	if data == null:
		push_error("WorldMapManager: campaign not found at '%s'" % path)
		return false
	for error in data.validate():
		push_error("WorldMapManager: %s" % error)
	campaign = data
	return true


func get_territories() -> Array[TerritoryData]:
	return campaign.territories if campaign != null else ([] as Array[TerritoryData])


func get_territory(territory_id: StringName) -> TerritoryData:
	return campaign.get_territory(territory_id) if campaign != null else null


func get_status(territory: TerritoryData) -> TerritoryData.Status:
	if _is_captured(territory):
		return TerritoryData.Status.CAPTURED
	if territory.starts_captured:
		return TerritoryData.Status.LOCKED  # another faction's home
	for level in territory.levels:
		if level != null and progression.is_level_completed(level.level_id):
			return TerritoryData.Status.IN_PROGRESS
	return TerritoryData.Status.AVAILABLE if _is_reachable(territory) else TerritoryData.Status.LOCKED


## Where the played faction's campaign starts.
func get_home() -> TerritoryData:
	return campaign.get_home(progression.get_faction_id()) if campaign != null else null


## Another faction's home: visible, never entered or captured.
func is_foreign_home(territory: TerritoryData) -> bool:
	return territory.starts_captured and territory != get_home()


## A territory can be entered when it is open and has battles.
func can_enter(territory: TerritoryData) -> bool:
	return get_status(territory) != TerritoryData.Status.LOCKED and not territory.levels.is_empty() \
		and not territory.coming_soon


## Levels are played in order; won levels can be replayed.
func is_level_available(territory: TerritoryData, index: int) -> bool:
	if not can_enter(territory) or index < 0 or index >= territory.levels.size():
		return false
	return index == 0 or progression.is_level_completed(territory.levels[index - 1].level_id)


func is_level_completed(level: LevelData) -> bool:
	return progression.is_level_completed(level.level_id)


## First level not yet won (or the last one when all are won).
func get_next_level_index(territory: TerritoryData) -> int:
	for i in territory.levels.size():
		if not progression.is_level_completed(territory.levels[i].level_id):
			return i
	return territory.levels.size() - 1


func get_captured_count() -> int:
	var count := 0
	for territory in get_territories():
		if get_status(territory) == TerritoryData.Status.CAPTURED:
			count += 1
	return count


# Open when a captured territory links to it (links work both ways).
func _is_reachable(territory: TerritoryData) -> bool:
	for other in get_territories():
		if other == territory or not _is_captured(other):
			continue
		if other.linked_territories.has(territory.territory_id) \
				or territory.linked_territories.has(other.territory_id):
			return true
	return false


func _is_captured(territory: TerritoryData) -> bool:
	if territory.starts_captured:
		return territory == get_home()
	return progression.is_territory_captured(territory.territory_id)
