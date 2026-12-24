class_name Defender
extends Node2D
## A player unit standing on a grid cell.
##
## The defender only holds its state (data, cell, health) and presentation.
## Placement is done by UnitManager; combat behaviours are separate child
## components added in later stages, so this script stays small.

signal died(defender: Defender)

var data: UnitData
var cell: Vector2i = GridManager.INVALID_CELL

@onready var health: HealthComponent = $HealthComponent
@onready var visual: PlaceholderFigure = $Visual


## Must be called before the defender enters the scene tree.
func setup(unit_data: UnitData, grid_cell: Vector2i) -> void:
	data = unit_data
	cell = grid_cell
	name = "%s_%d_%d" % [unit_data.unit_id, grid_cell.x, grid_cell.y]


func _ready() -> void:
	assert(data != null, "Defender.setup() must be called before adding to the tree")
	health.reset(data.health)
	health.died.connect(_on_health_died)
	visual.tint = data.placeholder_tint
	visual.play_spawn()


func is_alive() -> bool:
	return is_inside_tree() and not health.is_dead


func _on_health_died() -> void:
	died.emit(self)
	queue_free()
