class_name EffectAuraData
extends AreaAbilityData
## Keeps a status effect on every combatant in the area (war drums buff
## allies; could also curse enemies). Use a short effect duration with
## ends_with_source so the effect fades when the source leaves or dies.

@export var effect: StatusEffectData
## True: affects the owner's allies. False: affects its enemies.
@export var affects_allies: bool = true
@export var include_self: bool = false


func create_component() -> CombatantComponent:
	var component := EffectAura.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := validate_area(label)
	if effect == null:
		errors.append("%s: aura has no effect" % label)
	else:
		errors.append_array(effect.validate(label))
	return errors
