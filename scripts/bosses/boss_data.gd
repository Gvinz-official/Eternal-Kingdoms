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

@export_group("Blood rain")
## A telegraphed strike from afar on the densest group of defenders
## (0 damage = the boss has no rain).
@export var rain_damage: float = 0.0
@export var rain_interval: float = 9.0
## Seconds between the rune mark appearing and the strike landing: the
## player's window to see it coming.
@export var rain_warning: float = 1.2
## Lanes above and below the marked lane that the strike also hits.
@export_range(0, 2) var rain_lane_radius: int = 1
## Half-width of the struck area along the lane, in cells.
@export var rain_cell_radius: float = 1.0
## Applied to every defender hit (for example a curse that weakens).
@export var rain_effect: StatusEffectData
## Share of the damage dealt that heals the boss.
@export_range(0.0, 1.0) var rain_lifesteal: float = 0.0

@export_group("Flame breath")
## Fire rolling down the boss's own lane, hitting every defender within
## reach in front of it (0 damage = the boss does not breathe fire).
@export var breath_damage: float = 0.0
@export var breath_interval: float = 10.0
@export var breath_reach_cells: float = 3.0
## Applied to every defender hit (burning).
@export var breath_effect: StatusEffectData

@export_group("Rush")
## A leap at the nearest defender ahead in its lane, skipping the gap
## between them (0 damage = the boss does not rush).
@export var rush_damage: float = 0.0
@export var rush_interval: float = 8.0
## Furthest defender the boss rushes at, in cells.
@export var rush_reach_cells: float = 3.5
## Closer than this (in cells) the boss simply fights; no rush.
@export var rush_min_cells: float = 1.2
## Seconds the leap itself takes.
@export var rush_duration: float = 0.3
## Applied to the defender hit (stun).
@export var rush_effect: StatusEffectData

@export_group("Boulder throw")
## Hurls a boulder at the rearmost defender of its lane (economy and
## artillery in the back rows are not safe).
@export var throw_damage: float = 0.0
@export var throw_interval: float = 9.0
@export var throw_effect: StatusEffectData

@export_group("Burrow")
## When a defender blocks it, digs under and comes up [member burrow_cells]
## behind it, hurting the defenders around the exit.
@export var burrow_damage: float = 0.0
@export var burrow_interval: float = 12.0
@export var burrow_cells: float = 1.6
## Never comes up closer than this to the base (cells from the left edge).
@export var burrow_min_column: float = 2.0
@export var burrow_effect: StatusEffectData
## Put on the boss itself when it comes up (dazed by the dig): the
## defenders' chance to strike back.
@export var burrow_recovery: StatusEffectData

@export_group("Raise fallen")
## Orcs that fall within [member raise_radius_cells] of the boss rise again
## (at a share of their health), at most [member raise_max] per fight and
## one per [member raise_cooldown] seconds. Bosses never rise.
@export_range(0, 20) var raise_max: int = 0
@export var raise_radius_cells: float = 3.0
@export_range(0.05, 1.0) var raise_health_ratio: float = 0.5
@export var raise_cooldown: float = 2.0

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
	var uses_rain := false
	var uses_slam := false
	var uses_breath := false
	var uses_rush := false
	for phase in phases:
		if phase != null:
			uses_rush = uses_rush or phase.enables_rush
			uses_rain = uses_rain or phase.enables_rain
			uses_slam = uses_slam or phase.enables_slam
			uses_breath = uses_breath or phase.enables_breath
	if uses_breath and (breath_damage <= 0.0 or breath_interval <= 0.0 or breath_reach_cells <= 0.0):
		errors.append("%s: flame breath values are invalid" % label)
	if breath_effect != null:
		errors.append_array(breath_effect.validate(label))
	if uses_rain and (rain_damage <= 0.0 or rain_interval <= rain_warning or rain_warning <= 0.0
			or rain_cell_radius <= 0.0):
		errors.append("%s: blood rain values are invalid" % label)
	if uses_rush and (rush_damage <= 0.0 or rush_interval <= rush_duration or rush_duration <= 0.0
			or rush_reach_cells <= rush_min_cells or rush_min_cells <= 0.0):
		errors.append("%s: rush values are invalid" % label)
	if rush_effect != null:
		errors.append_array(rush_effect.validate(label))
	var uses_throw := false
	var uses_burrow := false
	var uses_raise := false
	for phase in phases:
		if phase != null:
			uses_throw = uses_throw or phase.enables_throw
			uses_burrow = uses_burrow or phase.enables_burrow
			uses_raise = uses_raise or phase.enables_raise
	if uses_throw and (throw_damage <= 0.0 or throw_interval <= 0.0):
		errors.append("%s: boulder throw values are invalid" % label)
	if uses_burrow and (burrow_damage <= 0.0 or burrow_interval <= 0.0 or burrow_cells <= 0.0):
		errors.append("%s: burrow values are invalid" % label)
	if uses_raise and (raise_max <= 0 or raise_radius_cells <= 0.0 or raise_cooldown < 0.0):
		errors.append("%s: raise values are invalid" % label)
	for effect in [throw_effect, burrow_effect, burrow_recovery]:
		if effect != null:
			errors.append_array((effect as StatusEffectData).validate(label))
	if uses_slam and slam_damage <= 0.0:
		errors.append("%s: a phase enables the slam but slam_damage is 0" % label)
	if rain_effect != null:
		errors.append_array(rain_effect.validate(label))
	return errors
