class_name StoneSkin
extends CombatantComponent
## Caps the damage of every hit the owner takes.

var data: StoneSkinData


func absorb_damage(amount: float) -> float:  # override
	return minf(amount, data.max_damage_per_hit)
