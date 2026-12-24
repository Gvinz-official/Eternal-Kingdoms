class_name Defender
extends Combatant
## A player unit standing on a grid cell.
##
## Placement is done by UnitManager; attacks come from behaviour components
## in the unit's scene (e.g. RangedAttack), so this script stays small.

var data: UnitData
var cell: Vector2i = GridManager.INVALID_CELL


## Must be called before the defender enters the scene tree.
func setup(unit_data: UnitData, grid_cell: Vector2i) -> void:
	data = unit_data
	cell = grid_cell
	lane = grid_cell.y
	name = "%s_%d_%d" % [unit_data.unit_id, grid_cell.x, grid_cell.y]


func get_stats() -> CombatantData:
	return data


func get_team() -> Team:
	return Team.DEFENDERS


func _ready() -> void:
	super()
	visual.play_spawn()
