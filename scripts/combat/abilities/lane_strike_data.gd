class_name LaneStrikeData
extends AbilityData
## Every few seconds, when an enemy comes close, the owner charges down its
## lane: every enemy within reach ahead is hit and thrown back (the Royal
## Knight's lance charge). Bosses are too heavy to be thrown back far.

@export var interval: float = 8.0
@export var first_delay: float = 1.5
## How far ahead the charge reaches, in cells.
@export var reach_cells: float = 2.5
@export var damage: float = 120.0
@export var damage_type: StringName = &"physical"
## How far enemies are thrown back, in cells (a quarter of it for bosses).
@export var knockback_cells: float = 0.6
## Status applied to every enemy hit (a stun), optional.
@export var effect: StatusEffectData


func create_component() -> CombatantComponent:
	var component := LaneStrike.new()
	component.data = self
	component.setup_pulse(first_delay, interval)
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if interval <= 0.0 or first_delay < 0.0:
		errors.append("%s: lane strike timing invalid" % label)
	if reach_cells <= 0.0 or damage <= 0.0 or knockback_cells < 0.0:
		errors.append("%s: lane strike reach and damage must be positive" % label)
	if not [&"physical", &"magic", &"true"].has(damage_type):
		errors.append("%s: lane strike damage_type must be physical, magic or true" % label)
	if effect != null:
		errors.append_array(effect.validate(label))
	return errors
