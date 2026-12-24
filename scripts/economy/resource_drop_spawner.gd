class_name ResourceDropSpawner
extends Node
## Drops collectible resource from the sky at random intervals, as set in
## the faction's [EconomyConfig].

signal dropped(pickup: ResourcePickup)

@export var pickups: PickupManager

var config: EconomyConfig
var rng := RandomNumberGenerator.new()

var _timer: float = 0.0


func _ready() -> void:
	rng.randomize()


func setup(economy: EconomyConfig) -> void:
	config = economy
	_timer = economy.first_sky_drop_delay


## Seconds until the next drop.
func get_time_to_next_drop() -> float:
	return _timer


func _physics_process(delta: float) -> void:
	if config == null or not config.sky_drops_enabled or pickups == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer += rng.randf_range(config.sky_drop_interval_min, config.sky_drop_interval_max)
	var column := rng.randi_range(0, GridManager.COLUMNS - 1)
	dropped.emit(pickups.spawn_sky_drop(config.sky_drop_amount, column))
