class_name CampaignData
extends Resource
## The campaign map: every territory and how they connect.

@export var territories: Array[TerritoryData] = []


func get_territory(territory_id: StringName) -> TerritoryData:
	for territory in territories:
		if territory != null and territory.territory_id == territory_id:
			return territory
	return null


## Where a faction's campaign starts: its own home, otherwise the first
## starting territory (also used before any faction is chosen).
func get_home(faction_id: StringName) -> TerritoryData:
	var fallback: TerritoryData = null
	for territory in territories:
		if territory == null or not territory.starts_captured:
			continue
		if faction_id != &"" and territory.home_faction == faction_id:
			return territory
		if fallback == null:
			fallback = territory
	return fallback


## The territory a level belongs to, or null.
func find_territory_of(level: LevelData) -> TerritoryData:
	for territory in territories:
		if territory != null and territory.levels.has(level):
			return territory
	return null


func find_level(level_id: StringName) -> LevelData:
	for territory in territories:
		if territory == null:
			continue
		for level in territory.levels:
			if level != null and level.level_id == level_id:
				return level
	return null


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if territories.is_empty():
		errors.append("campaign: no territories")
	var ids := {}
	var levels := {}
	var has_start := false
	for territory in territories:
		if territory == null:
			errors.append("campaign: empty territory slot")
			continue
		errors.append_array(territory.validate())
		if ids.has(territory.territory_id):
			errors.append("campaign: duplicate territory '%s'" % territory.territory_id)
		ids[territory.territory_id] = true
		has_start = has_start or territory.starts_captured
		for level in territory.levels:
			if level != null:
				if levels.has(level.level_id):
					errors.append("campaign: level '%s' is used twice" % level.level_id)
				levels[level.level_id] = true
	if not has_start:
		errors.append("campaign: no starting territory")
	var homes := {}
	for territory in territories:
		if territory != null and territory.starts_captured:
			if homes.has(territory.home_faction):
				errors.append("campaign: two homes for faction '%s'" % territory.home_faction)
			homes[territory.home_faction] = true
	for territory in territories:
		if territory == null:
			continue
		for link in territory.linked_territories:
			if not ids.has(link):
				errors.append("campaign: %s links to unknown '%s'" % [territory.territory_id, link])
	return errors
