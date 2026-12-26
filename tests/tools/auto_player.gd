class_name AutoPlayer
extends Node
## A scripted "average player" for balance checks: collects resource drops
## after a human-like delay and places units with a simple, sensible plan
## (economy first, a shooter in every attacked lane, walls in front of big
## threats, specialists when rich). Pays real costs and respects cooldowns
## through Deployment, exactly like a player clicking cards.
##
## Not part of the game: used by tests/tools/balance_report.gd and the
## balance regression test.

## Seconds a drop sits on the field before the bot collects it.
@export var reaction_time: float = 1.2
## Seconds between decisions (one placement at most per decision).
@export var think_interval: float = 0.6
## How many economy units the bot aims for.
@export var economy_target: int = 7

const ATTACK := ["ranged", "control", "area_damage"]
## Units that hold the front: walls and the fighters who meet orcs blade to blade.
const FRONT := ["tank", "melee"]

var battle: Battle
## Statistics for the report.
var placed: Dictionary = {}
var collected := 0
var missed := 0

var _seen: Dictionary = {}
var _think := 0.0


func attach(target: Battle) -> void:
	battle = target
	battle.pickups.pickup_collected.connect(func(_amount: int) -> void: pass)


func _physics_process(delta: float) -> void:
	if battle == null or battle.outcome != Battle.Outcome.PLAYING:
		return
	_collect(delta)
	_think += delta
	if _think >= think_interval:
		_think = 0.0
		_decide()


func _collect(delta: float) -> void:
	var alive := {}
	for pickup in battle.pickups.get_active_pickups():
		var id := pickup.get_instance_id()
		alive[id] = true
		_seen[id] = float(_seen.get(id, 0.0)) + delta
		if _seen[id] >= reaction_time and pickup.is_collectable():
			if battle.pickups.collect(pickup):
				collected += 1
	for id in _seen.keys():
		if not alive.has(id):
			_seen.erase(id)


# --- Decisions -----------------------------------------------------------------

func _decide() -> void:
	var threats := _lane_threats()
	var energy := battle.resources.get_amount()
	# 0. Opening: two economy units.
	if _count_role(-1, ["economy"]) < 2:
		if _place_economy([0]):
			return
	# 1. Every attacked lane needs at least one shooter; save up for it
	#    instead of spending on anything else.
	for lane in _lanes_by_threat(threats):
		if threats[lane] > 0.0 and _count_role(lane, ATTACK) == 0:
			if not _place_best(_attackers(), lane, [1, 2, 3, 0]):
				_emergency_block(lane)
			return
	# 1a. Traps (goblins): a keg under a crowd or a boss, a snare in the path
	#     of an approaching enemy, far enough ahead for it to arm.
	if _place_traps(threats):
		return
	# 1b. A leaping enemy is coming: give it a cheap decoy to jump over.
	for lane in GridManager.ROWS:
		if _leaper_far(lane) and not _has_unit_at_or_beyond(lane, 4):
			if _place_cheapest(lane, [5, 4]):
				return
	# 2. A wall in front of a lane that is about to be overrun.
	for lane in _lanes_by_threat(threats):
		if threats[lane] >= 450.0 and _count_role(lane, FRONT) == 0 and _enemy_close(lane, 4.5):
			if _place_best(_by_role(FRONT), lane, _ahead_of_enemy(lane, [5, 4, 6, 3])):
				return
			if _has_ready(_by_role(FRONT)):
				return  # wall card is ready: save up for it
	# 3. Economy.
	if _count_role(-1, ["economy"]) < economy_target:
		if _place_economy([0, 1]):
			return
	# 4. One shooter in every lane before the waves grow.
	for lane in [2, 1, 3, 0, 4]:
		if _count_role(lane, ATTACK) == 0:
			if _place_best(_attackers(), lane, [1, 2, 3]):
				return
	# 5. Strengthen lanes: more shooters where it is hot.
	for lane in _lanes_by_threat(threats):
		var wanted := 2 + int(threats[lane] / 500.0)
		if _count_role(lane, ATTACK) < mini(wanted, 4):
			if _place_best(_attackers(), lane, [2, 3, 1, 4]):
				return
	# 6. Support and summoners once the line holds.
	for lane in [2, 1, 3, 0, 4]:
		if _count_role(lane, ["support", "summoner"]) == 0 and _count_role(lane, ATTACK) >= 2:
			if _place_best(_supporters(), lane, [1, 3, 4]):
				return
	# 7. Don't sit on energy: walls everywhere, then a third shooter per lane.
	if energy >= 250:
		for lane in [2, 1, 3, 0, 4]:
			if _count_role(lane, ["trap"]) == 0 and _place_best(_by_unit_ids([&"spike_pit"]), lane, [5, 4]):
				return
		for lane in [2, 1, 3, 0, 4]:
			if _count_role(lane, FRONT) == 0 and _place_best(_by_role(FRONT), lane, [6, 5]):
				return
		for lane in [2, 1, 3, 0, 4]:
			if _count_role(lane, ATTACK) < 3 and _place_best(_attackers(), lane, [2, 3, 4, 1]):
				return


## Economy goes on wheat fields first (they produce more), then into the
## back columns of the lane with the fewest producers.
## Never in front of an orc that already broke through: it would only be
## eaten (and for the undead, refunded and placed again, forever).
func _place_economy(columns: Array) -> bool:
	var producers := _economy_pick()
	for cell in battle.level.fertile_cells:
		if _behind_all_enemies(cell.y, cell.x) and _place_best(producers, cell.y, [cell.x]):
			return true
	var lane := _lane_with_fewest(["economy"])
	var safe := columns.filter(func(c: int) -> bool: return _behind_all_enemies(lane, c))
	return not safe.is_empty() and _place_best(producers, lane, safe)


## True when every orc of the lane is at least a cell beyond [param column].
func _behind_all_enemies(lane: int, column: int) -> bool:
	for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
		if battle.combat.lane_x(enemy) < (column + 2) * battle.grid.cell_size.x:
			return false
	return true


## With two resources (dwarves), about a third of the producers dig the
## second one; otherwise any economy unit will do.
func _economy_pick() -> Array[UnitData]:
	var all := _by_role(["economy"])
	if not battle.resources.has_secondary():
		return all
	var second := 0
	var total := 0
	for defender in battle.units.get_units():
		if defender.data.unit_role == &"economy":
			total += 1
			if defender.data.produces_secondary:
				second += 1
	var want_second := total >= 2 and second * 3 < total
	var picked: Array[UnitData] = []
	for unit in all:
		if unit.produces_secondary == want_second:
			picked.append(unit)
	return picked if not picked.is_empty() else all


## Like a careful player, the bot does not build on lava fissures unless it
## must block an enemy right now.
func _place_best(candidates: Array[UnitData], lane: int, columns: Array, avoid_fissures := true) -> bool:
	# Most expensive affordable, ready unit first (the strongest pick).
	candidates.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.resource_cost > b.resource_cost)
	for unit in candidates:
		if battle.deployment.get_card_state(unit) != Deployment.Result.OK:
			continue
		for column in columns:
			var cell := Vector2i(int(column), lane)
			if avoid_fissures and battle.level.fissure_cells.has(cell):
				continue
			if battle.units.can_place(unit, cell) == UnitManager.PlacementResult.OK:
				if battle.deployment.deploy(unit, cell) != null:
					placed[unit.unit_id] = int(placed.get(unit.unit_id, 0)) + 1
					return true
	return false


## No shooter affordable: throw the cheapest unit in front of the enemy.
func _emergency_block(lane: int) -> void:
	var front := INF
	for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
		front = minf(front, battle.combat.lane_x(enemy))
	if front == INF:
		return
	var column := clampi(int(front / battle.grid.cell_size.x) - 1, 0, GridManager.COLUMNS - 1)
	var cheap := battle.deck_units.duplicate()
	cheap.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.resource_cost < b.resource_cost)
	var typed: Array[UnitData] = []
	typed.assign(cheap)
	if front < battle.combat.cells_to_pixels(3.0):
		_place_best(typed.slice(0, 1), lane, [column, column - 1], false)


## Only the columns in front of the lane's leading enemy: a wall behind
## an orc that already walked past it holds nothing.
func _ahead_of_enemy(lane: int, columns: Array) -> Array:
	var front := INF
	for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
		front = minf(front, battle.combat.lane_x(enemy))
	var limit := int(front / battle.grid.cell_size.x) if front != INF else GridManager.COLUMNS
	var result := columns.filter(func(c: int) -> bool: return c < limit)
	if result.is_empty() and limit > 1:
		result = [limit - 1]
	return result


func _place_traps(threats: Array[float]) -> bool:
	for lane in _lanes_by_threat(threats):
		var front := INF
		var boss := false
		for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
			front = minf(front, battle.combat.lane_x(enemy))
			boss = boss or enemy is BossController
		if front == INF or front > battle.grid.get_field_size().x:
			continue
		var column := int(front / battle.grid.cell_size.x)
		if (threats[lane] >= 600.0 or boss) and column <= 5:
			if _place_best(_by_unit_ids([&"powder_keg"]), lane, [column, column - 1], false):
				return true
		if column >= 3 and not _has_trap_between(lane, 1, column):
			if _place_best(_by_unit_ids([&"snap_trap"]), lane, [column - 2, column - 3], false):
				return true
	return false


func _has_trap_between(lane: int, from_column: int, to_column: int) -> bool:
	for defender in battle.units.get_units():
		if defender.cell.y == lane and defender.data.unit_role == &"trap" \
				and defender.cell.x >= from_column and defender.cell.x < to_column:
			return true
	return false


func _by_unit_ids(ids: Array) -> Array[UnitData]:
	var result: Array[UnitData] = []
	for unit in battle.deck_units:
		if ids.has(unit.unit_id):
			result.append(unit)
	return result


func _leaper_far(lane: int) -> bool:
	for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
		if (enemy as Enemy).data.special_ability == &"leap" \
				and battle.combat.lane_x(enemy) > battle.combat.cells_to_pixels(6.5):
			return true
	return false


func _has_unit_at_or_beyond(lane: int, column: int) -> bool:
	for defender in battle.units.get_units():
		if defender.cell.y == lane and defender.cell.x >= column:
			return true
	return false


func _place_cheapest(lane: int, columns: Array) -> bool:
	var cheapest: UnitData = null
	for unit in battle.deck_units:
		if cheapest == null or unit.resource_cost < cheapest.resource_cost:
			cheapest = unit
	var only: Array[UnitData] = [cheapest]
	return cheapest != null and _place_best(only, lane, columns)


func _has_ready(units: Array[UnitData]) -> bool:
	for unit in units:
		if battle.deck.is_ready(unit):
			return true
	return false


## Units that shoot (a control unit without an attack, like the banshee,
## supports the line instead).
func _attackers() -> Array[UnitData]:
	var result: Array[UnitData] = []
	for unit in _by_role(["ranged", "control", "area_damage"]):
		if unit.damage > 0.0 and unit.attack_speed > 0.0:
			result.append(unit)
	return result


func _supporters() -> Array[UnitData]:
	var result := _by_role(["support", "summoner"])
	for unit in _by_role(["control"]):
		if unit.damage <= 0.0:
			result.append(unit)
	return result


func _by_role(roles: Array) -> Array[UnitData]:
	var result: Array[UnitData] = []
	for unit in battle.deck_units:
		if roles.has(String(unit.unit_role)):
			result.append(unit)
	return result


func _count_role(lane: int, roles: Array) -> int:
	var count := 0
	for defender in battle.units.get_units():
		if (lane < 0 or defender.cell.y == lane) and roles.has(String(defender.data.unit_role)):
			count += 1
	return count


func _lane_with_fewest(roles: Array) -> int:
	var best := 2
	var best_count := 999
	for lane in [2, 1, 3, 0, 4]:
		var c := _count_role(lane, roles)
		if c < best_count:
			best = lane
			best_count = c
	return best


## Total enemy health per lane among enemies already on the field.
func _lane_threats() -> Array[float]:
	var threats: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var width := battle.grid.get_field_size().x
	for lane in GridManager.ROWS:
		for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
			if battle.combat.lane_x(enemy) < width + 40.0:
				threats[lane] += enemy.health.current_health
	return threats


func _lanes_by_threat(threats: Array[float]) -> Array:
	var lanes := [0, 1, 2, 3, 4]
	lanes.sort_custom(func(a: int, b: int) -> bool: return threats[a] > threats[b])
	return lanes


func _enemy_close(lane: int, cells: float) -> bool:
	var front := 0.0
	for defender in battle.units.get_units():
		if defender.cell.y == lane:
			front = maxf(front, battle.combat.lane_x(defender))
	for enemy in battle.combat.get_combatants(Combatant.Team.ENEMIES, lane):
		if battle.combat.lane_x(enemy) - front < battle.combat.cells_to_pixels(cells):
			return true
	return false
