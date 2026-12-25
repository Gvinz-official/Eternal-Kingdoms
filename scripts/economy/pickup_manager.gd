class_name PickupManager
extends Node2D
## PickupManager: spawns resource pickups (from the sky or from producing
## units), lets the player collect them by tapping and credits the
## ResourceManager exactly once per pickup. Pickups are pooled.

signal pickup_collected(amount: int)

## Tap tolerance around a pickup; generous for touch screens.
const PICK_RADIUS := 42.0
## Pickups appear this far above the field when falling from the sky.
const SKY_START_HEIGHT := 90.0

@export var pickup_scene: PackedScene
@export var grid: GridManager
@export var resources: ResourceManager

var config: EconomyConfig
var input_enabled: bool = true
## Returns the global position pickups fly to when collected (HUD counter).
var collect_target_provider: Callable
## Same for the second resource's counter.
var collect_secondary_target_provider: Callable
var rng := RandomNumberGenerator.new()

var _pool: ObjectPool


func _ready() -> void:
	rng.randomize()
	_pool = ObjectPool.new()
	_pool.name = "Pool"
	_pool.scene = pickup_scene
	add_child(_pool)


## A pickup falls from the sky onto a random lane of the given column.
func spawn_sky_drop(value: int, column: int) -> ResourcePickup:
	var row := rng.randi_range(0, GridManager.ROWS - 1)
	var rest := grid.cell_to_global(Vector2i(column, row)) + Vector2(rng.randf_range(-20, 20), 10)
	var start := grid.to_global(Vector2(grid.to_local(rest).x, -SKY_START_HEIGHT))
	var pickup := _acquire()
	pickup.spawn_falling(value, start, rest, config.sky_drop_fall_speed)
	return pickup


## A pickup pops out of a producing unit standing at [param origin].
func spawn_produced(value: int, origin: Vector2, secondary := false) -> ResourcePickup:
	var rest := origin + Vector2(rng.randf_range(-26, 26), rng.randf_range(18, 30))
	var pickup := _acquire()
	if secondary:
		pickup.secondary = true
		pickup.color = config.secondary_color
		pickup.style = config.secondary_style
	pickup.spawn_popping(value, origin, rest)
	return pickup


## Collects a pickup: credits its amount once and plays the fly-away.
func collect(pickup: ResourcePickup) -> bool:
	if pickup == null or not pickup.is_collectable():
		return false
	var gained := resources.add_secondary(pickup.amount) if pickup.secondary else resources.add(pickup.amount)
	var target := pickup.global_position + Vector2(0, -400)
	var provider := collect_secondary_target_provider if pickup.secondary else collect_target_provider
	if provider.is_valid():
		target = provider.call()
	pickup.fly_to(target)
	pickup_collected.emit(gained)
	return true


func get_active_pickups() -> Array[ResourcePickup]:
	var result: Array[ResourcePickup] = []
	if _pool == null:
		return result
	for child in _pool.get_children():
		var pickup := child as ResourcePickup
		if pickup != null and pickup.is_collectable():
			result.append(pickup)
	return result


## Collectable pickup closest to a global position within PICK_RADIUS.
func find_pickup_at(global_pos: Vector2) -> ResourcePickup:
	var best: ResourcePickup = null
	var best_distance := PICK_RADIUS
	for pickup in get_active_pickups():
		var distance := pickup.global_position.distance_to(global_pos)
		if distance <= best_distance:
			best = pickup
			best_distance = distance
	return best


# Runs before the grid (later sibling), so tapping a pickup never places a unit.
func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	var pickup := find_pickup_at(to_global(make_input_local(button).position))
	if pickup != null and collect(pickup):
		get_viewport().set_input_as_handled()


func _acquire() -> ResourcePickup:
	var pickup := _pool.acquire() as ResourcePickup
	pickup.lifetime = config.pickup_lifetime
	pickup.color = config.pickup_color
	pickup.style = config.pickup_style
	pickup.secondary = false
	return pickup
