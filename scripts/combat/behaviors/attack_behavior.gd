class_name AttackBehavior
extends CombatantComponent
## Base attack component. A combatant gets its attacks by having one or more
## AttackBehavior children, so attack logic never lives in the unit script.
##
## The behaviour rescans for a target every [member scan_interval] seconds
## (not every frame) and attacks whenever its cooldown allows.

signal attacked(target: Combatant)

## Seconds between target searches.
@export var scan_interval: float = 0.1
## Wind-up before the first attack on a newly found target.
@export var first_attack_delay: float = 0.0

var damage: float = 0.0
var attack_speed: float = 0.0
var range_cells: float = 0.0

var _stats: CombatantData
var _cooldown: float = 0.0
var _scan_timer: float = 0.0
var _target: Combatant
var _active := true


## Copies the stats this behaviour needs. Called by the owning combatant.
func configure(stats: CombatantData) -> void:  # override
	_stats = stats
	damage = stats.damage
	attack_speed = stats.attack_speed
	range_cells = stats.attack_range


func has_target() -> bool:
	return _target != null and is_instance_valid(_target) and _target.is_alive()


func get_target() -> Combatant:
	return _target if has_target() else null


## Permanently disables the behaviour (owner died or left the field).
func stop() -> void:  # override
	_active = false
	_target = null
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var owner_unit := get_combatant()
	if not _active or owner_unit == null or owner_unit.combat == null or not owner_unit.is_alive():
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_scan_timer -= delta
	if _scan_timer <= 0.0 or not has_target():
		_scan_timer = scan_interval
		var previous := get_target()
		_target = _find_target()
		if _target != null and _target != previous:
			_cooldown = maxf(_cooldown, first_attack_delay)
	var speed := get_effective_attack_speed()
	if has_target() and _cooldown <= 0.0 and speed > 0.0 and owner_unit.can_act():
		_cooldown = 1.0 / speed
		_perform_attack(_target)
		attacked.emit(_target)


## Attack speed after status effects (0 while stunned).
func get_effective_attack_speed() -> float:
	return attack_speed * get_combatant().get_stat_multiplier(&"attack_speed")


## Builds the payload for one attack: configured stats, damage effects and
## whatever the owner's ability components add (splash, on-hit effects).
func make_payload() -> AttackPayload:
	var unit := get_combatant()
	var payload := AttackPayload.from_stats(unit, _stats)
	payload.damage = damage * unit.get_stat_multiplier(&"damage")
	for component in unit.get_components():
		component.modify_payload(payload)
	return payload


## The team this attack hits.
func get_target_team() -> Combatant.Team:
	return Combatant.Team.ENEMIES if get_combatant().get_team() == Combatant.Team.DEFENDERS \
		else Combatant.Team.DEFENDERS


## Returns the target to attack now, or null. Implemented by subclasses.
func _find_target() -> Combatant:
	return null


## Executes one attack. Implemented by subclasses.
func _perform_attack(_target_unit: Combatant) -> void:
	pass
