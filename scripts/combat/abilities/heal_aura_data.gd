class_name HealAuraData
extends AreaAbilityData
## Periodically heals the most wounded allies in the area.

@export var heal_amount: float = 40.0
## How many allies are healed per pulse (most wounded first).
@export_range(1, 10) var max_targets: int = 1


func create_component() -> CombatantComponent:
	var component := HealAura.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := validate_area(label)
	if heal_amount <= 0.0:
		errors.append("%s: heal_amount must be positive" % label)
	return errors
