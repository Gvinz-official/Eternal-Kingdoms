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

var config: EconomyConfig

var _amount: int = 0


func setup(economy: EconomyConfig) -> void:
	config = economy
	reset()


func reset() -> void:
	_set_amount(config.starting_amount if config != null else 0)


func get_amount() -> int:
	return _amount


func can_afford(cost: int) -> bool:
	return cost >= 0 and cost <= _amount


## Spends the cost if affordable. Returns false (and changes nothing) otherwise.
func try_spend(cost: int) -> bool:
	if not can_afford(cost):
		return false
	_set_amount(_amount - cost)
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
