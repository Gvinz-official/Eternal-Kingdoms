class_name RewardResult
extends RefCounted
## What one victory gave the player (shown on the victory screen).

var gold: int = 0
var marks: int = 0
var first_victory: bool = false
var unlocked_units: Array[UnitData] = []
## Set when this victory captured a territory.
var captured_territory: TerritoryData
## Territories opened by the capture.
var opened_territories: Array[TerritoryData] = []
## Stars of this victory (0 = not rated) and whether they beat the level's best.
var stars: int = 0
var new_best_stars: bool = false
## Set when this victory completed all 3-star results of its territory.
var star_reward_territory: TerritoryData = null


func is_empty() -> bool:
	return gold == 0 and marks == 0 and unlocked_units.is_empty() and captured_territory == null
