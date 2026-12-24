class_name CombatManager
extends Node
## CombatManager: coordinates all combat in a battle.
##
## Keeps per-lane registries of living combatants (so target searches only
## look at one lane, never at the whole field or the physics engine),
## resolves damage (armour, magic resistance, critical hits) and owns the
## projectile pools. All positions are measured along the lane in the
## grid's local space (x = 0 is the left edge of the field).

signal damage_dealt(target: Combatant, info: DamageInfo)
signal combatant_died(combatant: Combatant)

## Enemies become targetable this far past the right edge of the field.
const VISIBLE_MARGIN := 24.0
## Half the width of a combatant's body, used for contact and hit tests.
const BODY_RADIUS := 26.0
## Projectiles disappear this far past the right edge of the field.
const PROJECTILE_MARGIN := 120.0

@export var grid: GridManager
## Parent of the projectile pools (should share the grid's coordinates).
@export var projectile_layer: Node2D

## Random source for critical hits; seed it in tests for repeatable results.
var rng := RandomNumberGenerator.new()

var _lanes: Dictionary = {}  # Combatant.Team -> Array[Array[Combatant]]
var _pools: Dictionary = {}  # PackedScene -> ObjectPool


func _init() -> void:
	rng.randomize()
	for team in Combatant.Team.values():
		var lanes: Array = []
		for row in GridManager.ROWS:
			lanes.append([])
		_lanes[team] = lanes


# --- Registry ----------------------------------------------------------------

func register(combatant: Combatant) -> void:
	if combatant.lane < 0 or combatant.lane >= GridManager.ROWS:
		push_error("CombatManager: %s has invalid lane %d" % [combatant.name, combatant.lane])
		return
	var lane: Array = _lanes[combatant.get_team()][combatant.lane]
	if lane.has(combatant):
		return
	lane.append(combatant)
	combatant.died.connect(_on_combatant_died)
	combatant.tree_exiting.connect(unregister.bind(combatant))


func unregister(combatant: Combatant) -> void:
	for team in _lanes:
		for lane: Array in _lanes[team]:
			lane.erase(combatant)


## Living combatants of a team in one lane.
func get_combatants(team: Combatant.Team, lane: int) -> Array[Combatant]:
	var result: Array[Combatant] = []
	if lane < 0 or lane >= GridManager.ROWS:
		return result
	# Untyped loop variable: validity is checked before any typed use.
	for combatant in _lanes[team][lane]:
		if is_instance_valid(combatant) and combatant.is_alive():
			result.append(combatant)
	return result


# --- Geometry ----------------------------------------------------------------

## Position of a combatant along its lane (grid-local x).
func lane_x(node: Node2D) -> float:
	return grid.to_local(node.global_position).x


func cells_to_pixels(cells: float) -> float:
	return cells * grid.cell_size.x


func get_projectile_limit_x() -> float:
	return grid.get_field_size().x + PROJECTILE_MARGIN


# --- Target selection --------------------------------------------------------

## Nearest enemy in front of a defender, within range and already on the field.
func find_enemy_target(defender: Combatant, range_cells: float) -> Combatant:
	var x := lane_x(defender)
	var max_x := minf(x + cells_to_pixels(range_cells), grid.get_field_size().x + VISIBLE_MARGIN)
	var best: Combatant = null
	var best_x := INF
	for enemy in get_combatants(Combatant.Team.ENEMIES, defender.lane):
		var enemy_x := lane_x(enemy)
		if enemy_x >= x - BODY_RADIUS and enemy_x <= max_x and enemy_x < best_x:
			best = enemy
			best_x = enemy_x
	return best


## Defender directly in the way of an enemy walking left, or null.
## [param reach_cells] is the enemy's weapon reach beyond body contact.
func find_blocking_defender(enemy: Combatant, reach_cells: float) -> Combatant:
	var x := lane_x(enemy)
	var contact := BODY_RADIUS * 2.0 + cells_to_pixels(reach_cells)
	var best: Combatant = null
	var best_x := -INF
	for defender in get_combatants(Combatant.Team.DEFENDERS, enemy.lane):
		var distance := x - lane_x(defender)
		if distance >= -BODY_RADIUS and distance <= contact and lane_x(defender) > best_x:
			best = defender
			best_x = lane_x(defender)
	return best


## First enemy a projectile touches while moving from from_x to to_x.
func find_projectile_hit(lane: int, from_x: float, to_x: float) -> Combatant:
	var best: Combatant = null
	var best_x := INF
	for enemy in get_combatants(Combatant.Team.ENEMIES, lane):
		var enemy_x := lane_x(enemy)
		if enemy_x - BODY_RADIUS <= to_x and enemy_x + BODY_RADIUS >= from_x and enemy_x < best_x:
			best = enemy
			best_x = enemy_x
	return best


# --- Damage ------------------------------------------------------------------

## Damage left after armour (physical) or magic resistance (magic).
## "true" damage (last defences) ignores both.
static func mitigate(amount: float, damage_type: StringName, armor: float, magic_resist: float) -> float:
	if damage_type == &"true":
		return amount
	var defence := armor if damage_type == &"physical" else magic_resist
	defence = maxf(defence, 0.0)
	return amount * 100.0 / (100.0 + defence)


## Resolves one hit on a target. Returns null if the target cannot be hit.
func deal_damage(target: Combatant, payload: AttackPayload) -> DamageInfo:
	if target == null or not is_instance_valid(target) or not target.is_alive():
		return null
	var info := DamageInfo.new()
	info.damage_type = payload.damage_type
	info.is_critical = payload.crit_chance > 0.0 and rng.randf() < payload.crit_chance
	info.raw_amount = payload.damage * (payload.crit_multiplier if info.is_critical else 1.0)
	info.amount = mitigate(info.raw_amount, payload.damage_type,
		target.get_armor(), target.get_magic_resist())
	info.applied = target.health.take_damage(info.amount)
	info.killed = target.health.is_dead
	target.notify_damaged(info)
	damage_dealt.emit(target, info)
	return info


# --- Projectiles -------------------------------------------------------------

## Launches a pooled projectile along a lane from a global position.
func fire_projectile(scene: PackedScene, payload: AttackPayload, lane: int,
		start_global: Vector2, speed: float) -> Projectile:
	var projectile := _get_pool(scene).acquire() as Projectile
	projectile.launch(self, payload, lane, start_global, speed)
	return projectile


func get_pool(scene: PackedScene) -> ObjectPool:
	return _pools.get(scene) as ObjectPool


func _get_pool(scene: PackedScene) -> ObjectPool:
	if _pools.has(scene):
		return _pools[scene]
	var pool := ObjectPool.new()
	pool.scene = scene
	pool.name = "Pool_%s" % scene.resource_path.get_file().get_basename()
	(projectile_layer if projectile_layer != null else self).add_child(pool)
	_pools[scene] = pool
	return pool


func _on_combatant_died(combatant: Combatant) -> void:
	unregister(combatant)
	combatant_died.emit(combatant)
