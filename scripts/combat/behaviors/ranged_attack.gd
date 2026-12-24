class_name RangedAttack
extends AttackBehavior
## Shoots pooled projectiles along the lane at the nearest opponent in range.
## Defenders shoot right at enemies; enemies (axe throwers) shoot left and
## stop walking while they have a target.

@export var projectile_scene: PackedScene
## Projectile speed in pixels per second.
@export var projectile_speed: float = 520.0
## Launch point relative to the combatant origin.
@export var muzzle_offset: Vector2 = Vector2(28, -44)


func _find_target() -> Combatant:
	var unit := get_combatant()
	if unit.get_team() == Combatant.Team.DEFENDERS:
		return unit.combat.find_enemy_target(unit, range_cells)
	return unit.combat.find_defender_target(unit, range_cells)


func _perform_attack(_target_unit: Combatant) -> void:
	var unit := get_combatant()
	unit.combat.fire_projectile(projectile_scene, make_payload(), unit.lane,
		unit.global_position + muzzle_offset, projectile_speed, get_target_team())
	unit.visual.play_attack()
