class_name AbilityData
extends Resource
## Base for special abilities described in data. A combatant's
## [member CombatantData.abilities] are turned into [CombatantComponent]s when
## it spawns, so new abilities never touch the unit or enemy scripts.


## Creates the component that runs this ability. Implemented by subclasses.
func create_component() -> CombatantComponent:
	return null


## Returns human-readable problems; empty means valid.
func validate(_label: String) -> PackedStringArray:
	return PackedStringArray()
