class_name AttackPayload
extends RefCounted
## What one attack carries: captured when the attack is launched, so a
## projectile keeps its stats even if its shooter dies while it flies.

var damage: float = 0.0
var damage_type: StringName = &"physical"
var crit_chance: float = 0.0
var crit_multiplier: float = 1.5
## Splash around the impact (0 = single target), in cells, and its share.
var splash_radius_cells: float = 0.0
var splash_ratio: float = 0.0
## Status effects applied to whoever is hit: [[StatusEffectData, chance], ...].
var on_hit_effects: Array = []
var _source: WeakRef


static func from_stats(source: Node, stats: CombatantData) -> AttackPayload:
	var payload := AttackPayload.new()
	payload.damage = stats.damage
	payload.damage_type = stats.damage_type
	payload.crit_chance = stats.crit_chance
	payload.crit_multiplier = stats.crit_multiplier
	payload._source = weakref(source) if source != null else null
	return payload


func add_on_hit_effect(effect: StatusEffectData, chance: float = 1.0) -> void:
	on_hit_effects.append([effect, chance])


## Copy for secondary hits (splash): no further splash, same effects.
func make_splash_copy() -> AttackPayload:
	var copy := AttackPayload.new()
	copy.damage = damage * splash_ratio
	copy.damage_type = damage_type
	copy.on_hit_effects = on_hit_effects
	copy._source = _source
	return copy


## Copy for the next target of a piercing projectile: weaker, same effects,
## no splash.
func make_pierce_copy(ratio: float) -> AttackPayload:
	var copy := AttackPayload.new()
	copy.damage = damage * ratio
	copy.damage_type = damage_type
	copy.crit_chance = crit_chance
	copy.crit_multiplier = crit_multiplier
	copy.on_hit_effects = on_hit_effects
	copy._source = _source
	return copy


## The attacker, or null if it no longer exists.
func get_source() -> Node:
	return _source.get_ref() as Node if _source != null else null
