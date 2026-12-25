class_name Deployment
extends Node
## The deployment rule of the battle: a card can be used when it is recharged
## and affordable; the unit is placed first, and only a successful placement
## spends the resource and starts the card's recharge.

signal deployed(defender: Defender, unit: UnitData, cell: Vector2i)
signal deployment_failed(result: Result, unit: UnitData, cell: Vector2i)

enum Result {
	OK,
	NO_UNIT,
	ON_COOLDOWN,
	NOT_ENOUGH_RESOURCE,
	## UnitManager refused the cell; it reports the exact reason itself.
	PLACEMENT_REFUSED,
}

@export var units: UnitManager
@export var resources: ResourceManager
@export var deck: CardDeck


## Whether a card can be used right now (ignores the target cell).
func get_card_state(unit: UnitData) -> Result:
	if unit == null:
		return Result.NO_UNIT
	if not deck.is_ready(unit):
		return Result.ON_COOLDOWN
	if not resources.can_afford(unit.resource_cost, unit.secondary_cost):
		return Result.NOT_ENOUGH_RESOURCE
	return Result.OK


## Deploys a unit on a cell. Returns the defender, or null on failure.
func deploy(unit: UnitData, cell: Vector2i) -> Defender:
	var state := get_card_state(unit)
	if state != Result.OK:
		deployment_failed.emit(state, unit, cell)
		return null
	var defender := units.place_unit(unit, cell)
	if defender == null:
		deployment_failed.emit(Result.PLACEMENT_REFUSED, unit, cell)
		return null
	var spent := resources.try_spend(unit.resource_cost, unit.secondary_cost)
	assert(spent, "affordability was checked before placement")
	deck.start_cooldown(unit)
	deployed.emit(defender, unit, cell)
	return defender
