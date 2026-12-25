class_name ResourceManager
extends Node
## ResourceManager: the battle resource of the player's faction.
##
## One generic implementation for all factions; amounts and sources come from
## the faction's [EconomyConfig]. Lives in the battle scene, so the resource
## is reset for every battle (permanent rewards belong to progression).

signal amount_changed(amount: int)
signal resource_added(amount: int)
signal resource_spent(amount: int)
## The second resource (metal) changed; only factions that have one.
signal secondary_changed(amount: int)

var config: EconomyConfig

var _amount: int = 0
var _secondary: int = 0


func setup(economy: EconomyConfig) -> void:
	config = economy
	reset()


func reset() -> void:
	_set_amount(config.starting_amount if config != null else 0)
	_set_secondary(config.secondary_starting_amount if config != null and config.has_secondary() else 0)


func has_secondary() -> bool:
	return config != null and config.has_secondary()


func get_secondary() -> int:
	return _secondary


## Adds second resource up to its maximum. Returns the amount actually added.
func add_secondary(value: int) -> int:
	if value <= 0 or not has_secondary():
		return 0
	var before := _secondary
	_set_secondary(mini(_secondary + value, config.secondary_max_amount))
	return _secondary - before


func get_amount() -> int:
	return _amount


func can_afford(cost: int, secondary_cost := 0) -> bool:
	return cost >= 0 and cost <= _amount and secondary_cost >= 0 and secondary_cost <= _secondary


## Spends the cost if affordable. Returns false (and changes nothing) otherwise.
func try_spend(cost: int, secondary_cost := 0) -> bool:
	if not can_afford(cost, secondary_cost):
		return false
	_set_amount(_amount - cost)
	_set_secondary(_secondary - secondary_cost)
	resource_spent.emit(cost)
	return true


## Adds resource up to the maximum. Returns the amount actually added.
func add(value: int) -> int:
	if value <= 0:
		return 0
	var limit := config.max_amount if config != null else value + _amount
	var before := _amount
	_set_amount(mini(_amount + value, limit))
	var gained := _amount - before
	if gained > 0:
		resource_added.emit(gained)
	return gained


func _set_amount(value: int) -> void:
	if value == _amount:
		return
	_amount = value
	amount_changed.emit(_amount)


func _set_secondary(value: int) -> void:
	if value == _secondary:
		return
	_secondary = value
	secondary_changed.emit(_secondary)
