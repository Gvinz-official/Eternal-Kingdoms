class_name OnHitEffectAbility
extends CombatantComponent
## Adds an on-hit status effect to every attack payload of its owner.

var data: OnHitEffectData


func modify_payload(payload: AttackPayload) -> void:  # override
	payload.add_on_hit_effect(data.effect, data.chance)
