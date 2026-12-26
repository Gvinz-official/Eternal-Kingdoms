class_name BossPhaseData
extends Resource
## One stage of a boss fight, entered when the boss's health drops to
## [member health_threshold]. Everything a stage does is described here.

## Share of maximum health at which the stage begins (0..1).
@export_range(0.01, 0.99) var health_threshold: float = 0.66
## Localization key of the banner shown when the stage begins.
@export var announcement: String

@export_group("Reinforcements")
@export var reinforcement: EnemyData
@export_range(0, 8) var reinforcement_count: int = 0

@export_group("Effects")
## Applied to the boss itself for the rest of the fight (rage).
@export var self_effect: StatusEffectData
## Applied to every other enemy on the field (war cry).
@export var war_cry_effect: StatusEffectData

@export_group("Attacks")
## From this stage on, the boss also uses its ground slam.
@export var enables_slam: bool = false
## From this stage on, the boss also calls down its blood rain.
@export var enables_rain: bool = false
## From this stage on, the boss also breathes fire down its lane.
@export var enables_breath: bool = false
## From this stage on, the boss also rushes at defenders ahead of it.
@export var enables_rush: bool = false
## Starts the boulder throw (see [member BossData.throw_damage]).
@export var enables_throw: bool = false
## Starts the burrow under blocking defenders (see [member BossData.burrow_damage]).
@export var enables_burrow: bool = false
## Starts raising fallen orcs (see [member BossData.raise_max]).
@export var enables_raise: bool = false


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if announcement.is_empty():
		errors.append("%s: phase announcement is empty" % label)
	if reinforcement_count > 0 and reinforcement == null:
		errors.append("%s: phase has reinforcements but no enemy" % label)
	for effect: StatusEffectData in [self_effect, war_cry_effect]:
		if effect != null:
			errors.append_array(effect.validate(label))
	return errors
