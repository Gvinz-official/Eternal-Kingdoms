class_name BossData
extends EnemyData
## A boss: an enemy with stages, a signature area attack and resistance to
## the last defence. Values live in res://resources/enemies/*/bosses.

## Stages in the order they are entered (thresholds strictly decreasing).
@export var phases: Array[BossPhaseData] = []

@export_group("Ground slam")
@export var slam_damage: float = 150.0
@export var slam_interval: float = 8.0
## Lanes above and below the boss's own lane that the slam reaches.
@export_range(0, 2) var slam_lane_radius: int = 1
## Reach in front of the boss, in cells.
@export var slam_reach_cells: float = 1.6
## Applied to every defender hit (stun).
@export var slam_effect: StatusEffectData

@export_group("Last defence")
## Share of maximum health a last defence takes away (instead of a kill).
@export_range(0.0, 1.0) var last_defense_damage_ratio: float = 0.3
## How far the last defence throws the boss back, in cells.
@export var last_defense_knockback_cells: float = 2.0

@export_group("Reinforcements")
## Reinforcements appear this many cells behind the boss.
@export var reinforcement_offset_cells: float = 1.0


func validate() -> PackedStringArray:
	var label := String(enemy_id) if enemy_id != &"" else resource_path
	var errors := super()
	if phases.is_empty():
		errors.append("%s: a boss needs at least one phase" % label)
	var previous := 1.0
	for phase in phases:
		if phase == null:
			errors.append("%s: empty phase slot" % label)
			continue
		if phase.health_threshold >= previous:
			errors.append("%s: phase thresholds must decrease" % label)
		previous = phase.health_threshold
		errors.append_array(phase.validate(label))
	if slam_damage < 0.0 or slam_interval <= 0.0 or slam_reach_cells <= 0.0:
		errors.append("%s: slam values are invalid" % label)
	if slam_effect != null:
		errors.append_array(slam_effect.validate(label))
	return errors
