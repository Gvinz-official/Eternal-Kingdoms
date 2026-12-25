class_name DamageInfo
extends RefCounted
## Result of one resolved hit, reported by CombatManager.damage_dealt.

## Damage before armour/resistance (critical multiplier included).
var raw_amount: float = 0.0
## Damage after armour/resistance.
var amount: float = 0.0
## Damage taken by a shield instead of health.
var absorbed: float = 0.0
## Health actually removed (lower than amount when the target had less left).
var applied: float = 0.0
var damage_type: StringName = &"physical"
var is_critical: bool = false
var killed: bool = false
## Who dealt the hit (null for the last defence and effects without a source).
var source: Node
