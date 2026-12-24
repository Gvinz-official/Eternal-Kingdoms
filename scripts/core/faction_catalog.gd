class_name FactionCatalog
extends Resource
## Ordered list of all factions known to the game.
##
## An explicit catalog (instead of scanning folders) keeps the order stable
## and works identically in the editor and in exported builds.

@export var factions: Array[FactionData] = []


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	for faction in factions:
		if faction == null:
			errors.append("faction catalog contains an empty entry")
			continue
		if seen.has(faction.faction_id):
			errors.append("duplicate faction '%s'" % faction.faction_id)
		seen[faction.faction_id] = true
		errors.append_array(faction.validate())
	return errors
