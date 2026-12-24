class_name SplashAbility
extends CombatantComponent
## Gives its owner's attacks splash damage (resolved by CombatManager).

var data: SplashData


func modify_payload(payload: AttackPayload) -> void:  # override
	payload.splash_radius_cells = data.radius_cells
	payload.splash_ratio = data.damage_ratio
