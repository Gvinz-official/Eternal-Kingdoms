class_name BaseBonuses
extends RefCounted
## What the bought base upgrades add outside the battle economy: extra deck
## slots and a stronger last defence. Built by [method UpgradeData.base_bonuses].

## Card slots added to the faction's deck size.
var extra_deck_slots: int = 0
## Extra fraction of a boss's max health the last defence takes on its hit.
var last_defense_boss_damage: float = 0.0
