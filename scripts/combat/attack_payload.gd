class_name AttackPayload
extends RefCounted
## What one attack carries: captured when the attack is launched, so a
## projectile keeps its stats even if its shooter dies while it flies.

var damage: float = 0.0
var damage_type: StringName = &"physical"
var crit_chance: float = 0.0
var crit_multiplier: float = 1.5
var _source: WeakRef


static func from_stats(source: Node, stats: CombatantData) -> AttackPayload:
	var payload := AttackPayload.new()
	payload.damage = stats.damage
	payload.damage_type = stats.damage_type
	payload.crit_chance = stats.crit_chance
	payload.crit_multiplier = stats.crit_multiplier
	payload._source = weakref(source) if source != null else null
	return payload


## The attacker, or null if it no longer exists.
func get_source() -> Node:
	return _source.get_ref() as Node if _source != null else null
