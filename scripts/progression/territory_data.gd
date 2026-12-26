class_name TerritoryData
extends Resource
## A land on the campaign map. It is captured by winning all of its levels
## in order; capturing it opens the territories linked to it.

enum Status { LOCKED, AVAILABLE, IN_PROGRESS, CAPTURED }

const TERRAINS: Array[StringName] = [&"forest", &"hills", &"mountains", &"swamp", &"plains", &"wasteland", &"kingdom", &"caves", &"glacier", &"fortress"]

@export var territory_id: StringName
## Localization keys.
@export var display_name: String
@export_multiline var description: String
## Faction that holds the land at the start (FactionData.faction_id).
@export var owner_faction: StringName
@export var terrain: StringName = &"forest"
@export_range(1, 5) var difficulty: int = 1
## Levels in the order they must be won.
@export var levels: Array[LevelData] = []
## Ids of neighbouring territories, opened when this one is captured.
@export var linked_territories: Array[StringName] = []

@export_group("Rewards")
@export var capture_reward_gold: int = 200
@export var capture_reward_marks: int = 2
## Paid once when every level of the territory has 3 stars.
@export var star_reward_gold: int = 150
@export var star_reward_marks: int = 3

@export_group("Campaign")
## A faction's home: captured from the start, has no levels.
@export var starts_captured: bool = false
## Faction whose campaign starts here (empty: any faction without a home of
## its own). Another faction's home is shown on the map but stays closed.
@export var home_faction: StringName
## Shown on the map, but its battles arrive in a later content update.
@export var coming_soon: bool = false
## Position on the map, in a 1280×720 reference space.
@export var map_position: Vector2 = Vector2(640, 360)


func is_home(faction_id: StringName) -> bool:
	return starts_captured and (home_faction == &"" or home_faction == faction_id)


func get_level_index(level: LevelData) -> int:
	return levels.find(level)


func validate() -> PackedStringArray:
	var label := String(territory_id) if territory_id != &"" else resource_path
	var errors := PackedStringArray()
	if territory_id == &"":
		errors.append("%s: territory_id is empty" % label)
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if owner_faction == &"":
		errors.append("%s: owner_faction is empty" % label)
	if not TERRAINS.has(terrain):
		errors.append("%s: unknown terrain '%s'" % [label, terrain])
	if levels.is_empty() and not starts_captured and not coming_soon:
		errors.append("%s: a territory to capture needs levels" % label)
	if home_faction != &"" and not starts_captured:
		errors.append("%s: only a starting territory can be a faction's home" % label)
	if capture_reward_gold < 0 or capture_reward_marks < 0:
		errors.append("%s: rewards must not be negative" % label)
	var seen := {}
	for level in levels:
		if level == null:
			errors.append("%s: empty level slot" % label)
			continue
		if seen.has(level.level_id):
			errors.append("%s: duplicate level '%s'" % [label, level.level_id])
		seen[level.level_id] = true
		errors.append_array(level.validate())
	return errors
