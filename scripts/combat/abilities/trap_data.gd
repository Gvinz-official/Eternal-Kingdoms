class_name TrapData
extends AbilityData
## Turns its owner into a trap (the goblins' snares, spike pits and powder
## kegs). A trap is concealed: enemies neither stop at it nor shoot it, they
## walk right over it, and an enemy stepping onto it sets it off. Area
## attacks (a boss slam) can still break it.
##
## Single-use traps disappear after going off. Others re-arm and keep
## hurting whatever walks over them.

## Seconds after placement before the trap can go off ("arming").
@export var arm_time: float = 0.0
## Goes off on its own as soon as it is armed (a powder keg), whether or not
## an enemy is near.
@export var trigger_on_arm: bool = false
## How close (in cells, either side of the trap) an enemy must be to set it off.
@export var trigger_reach_cells: float = 0.35
## Base damage; multiplied by the owner's damage stat (1.0 for a trap unit).
@export var damage: float = 100.0
@export var damage_type: StringName = &"physical"
## Lanes hit on each side of the trap's lane (0 = its own lane only).
@export_range(0, 2) var area_lane_radius: int = 0
## Radius of the blast along the lanes, in cells. 0 = only the enemy that
## set it off (a snare biting one leg).
@export var area_radius_cells: float = 0.0
## Status applied to everything hit (a stun or a slow), optional.
@export var effect: StatusEffectData
@export var single_use: bool = true
## Seconds between hits for a trap that re-arms.
@export var rearm_interval: float = 0.6


func create_component() -> CombatantComponent:
	var component := Trap.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if arm_time < 0.0 or trigger_reach_cells <= 0.0 or area_radius_cells < 0.0:
		errors.append("%s: trap timing and reach must be positive" % label)
	if damage <= 0.0:
		errors.append("%s: trap damage must be positive" % label)
	if not [&"physical", &"magic", &"true"].has(damage_type):
		errors.append("%s: trap damage_type must be physical, magic or true" % label)
	if not single_use and rearm_interval <= 0.0:
		errors.append("%s: a re-arming trap needs a positive rearm_interval" % label)
	if trigger_on_arm and not single_use:
		errors.append("%s: a trap that goes off by itself must be single-use" % label)
	if effect != null:
		errors.append_array(effect.validate(label))
	return errors
