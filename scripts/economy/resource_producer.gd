class_name ResourceProducer
extends CombatantComponent
## Makes its unit produce collectible resource on a timer (economy units such
## as the Forest Novice). Amount and timing come from the unit's [UnitData];
## a growing producer (the Tax Collector) gives more each time, up to a cap.
## It only announces production; UnitManager forwards it to the pickups.

signal resource_produced(amount: int, origin: Vector2)
## Like [signal resource_produced], for the faction's second resource.
signal secondary_produced(amount: int, origin: Vector2)

## Where the pickup appears, relative to the unit origin.
@export var spawn_offset: Vector2 = Vector2(0, -24)

var amount: int = 0
var interval: float = 0.0
## Added to the amount after each production, up to [member max_amount].
var growth: int = 0
var max_amount: int = 0
## Set by the cell the unit stands on (fertile fields produce more).
var multiplier: float = 1.0
var produces_secondary := false

var _timer: float = 0.0
var _active := true


func configure(stats: CombatantData) -> void:  # override
	var unit_data := stats as UnitData
	if unit_data == null:
		return
	amount = unit_data.production_amount
	interval = unit_data.production_interval
	growth = unit_data.production_growth
	max_amount = unit_data.production_max
	produces_secondary = unit_data.produces_secondary
	_timer = unit_data.first_production_delay


func stop() -> void:  # override
	_active = false
	set_physics_process(false)


## What the next production gives, the cell's bonus included.
func get_current_yield() -> int:
	return roundi(amount * multiplier)


## Seconds until the next production.
func get_time_to_next() -> float:
	return _timer


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if not _active or amount <= 0 or interval <= 0.0 or unit == null or not unit.is_alive():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer += interval
	unit.visual.play_attack()
	if produces_secondary:
		secondary_produced.emit(get_current_yield(), unit.global_position + spawn_offset)
	else:
		resource_produced.emit(get_current_yield(), unit.global_position + spawn_offset)
	if growth > 0:
		amount = mini(amount + growth, max_amount)
