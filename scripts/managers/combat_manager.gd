class_name CombatManager
extends Node
## CombatManager: coordinates all combat in a battle.
##
## Keeps per-lane registries of living combatants (so target searches only
## look at one lane, never at the whole field or the physics engine),
## resolves damage (armour, magic resistance, critical hits, shields, splash,
## on-hit effects), healing and status effects, summons, and owns the pools of
## projectiles and visual effects. All positions are measured along the lane in the
## grid's local space (x = 0 is the left edge of the field).

signal damage_dealt(target: Combatant, info: DamageInfo)
signal healed(target: Combatant, amount: float)
signal combatant_died(combatant: Combatant)
## A visual effect started (sound and other feedback listen to this).
signal effect_spawned(kind: VisualEffect.Kind, global_pos: Vector2)

## Enemies become targetable this far past the right edge of the field.
const VISIBLE_MARGIN := 24.0
## Half the width of a combatant's body, used for contact and hit tests.
const BODY_RADIUS := 26.0
## Projectiles disappear this far past the right edge of the field.
const PROJECTILE_MARGIN := 120.0
## Cap on simultaneous visual effects (keeps weak devices smooth).
const MAX_ACTIVE_EFFECTS := 48
## Effect limit with the "low" graphics quality (weak devices).
const MAX_ACTIVE_EFFECTS_LOW := 14
const EFFECT_SCENE := preload("res://scenes/effects/visual_effect.tscn")

@export var grid: GridManager
## Parent of the projectile pools (should share the grid's coordinates).
@export var projectile_layer: Node2D
## Parent of the pooled visual effects.
@export var effect_layer: Node2D
## Used to summon defenders (spirits) and enemies (boss reinforcements).
@export var units: UnitManager
@export var enemies: EnemyManager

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


## Nearest defender in front of (to the left of) an enemy, within range.
## Used by ranged enemies, which stop and shoot from a distance. An enemy only
## shoots once it stands on the field, so it can always be hit back.
func find_defender_target(enemy: Combatant, range_cells: float) -> Combatant:
	var x := lane_x(enemy)
	if x > grid.get_field_size().x - BODY_RADIUS:
		return null
	var min_x := x - cells_to_pixels(range_cells)
	var best: Combatant = null
	var best_x := -INF
	for defender in get_combatants(Combatant.Team.DEFENDERS, enemy.lane):
		if defender.is_concealed():
			continue
		var defender_x := lane_x(defender)
		if defender_x <= x + BODY_RADIUS and defender_x >= min_x and defender_x > best_x:
			best = defender
			best_x = defender_x
	return best


## Living combatants of a team in lanes lane ± lane_radius whose x lies
## within radius_px of center_x.
func find_in_area(team: Combatant.Team, lane: int, lane_radius: int, center_x: float,
		radius_px: float) -> Array[Combatant]:
	var result: Array[Combatant] = []
	for row in range(maxi(lane - lane_radius, 0), mini(lane + lane_radius, GridManager.ROWS - 1) + 1):
		for combatant in get_combatants(team, row):
			if absf(lane_x(combatant) - center_x) <= radius_px:
				result.append(combatant)
	return result


## Defender directly in the way of an enemy walking left, or null.
## [param reach_cells] is the enemy's weapon reach beyond body contact.
func find_blocking_defender(enemy: Combatant, reach_cells: float) -> Combatant:
	var x := lane_x(enemy)
	var contact := BODY_RADIUS * 2.0 + cells_to_pixels(reach_cells)
	var best: Combatant = null
	var best_x := -INF
	for defender in get_combatants(Combatant.Team.DEFENDERS, enemy.lane):
		if defender.is_concealed():
			continue  # enemies walk over traps
		var distance := x - lane_x(defender)
		if distance >= -BODY_RADIUS and distance <= contact and lane_x(defender) > best_x:
			best = defender
			best_x = lane_x(defender)
	return best


## First combatant of [param team] a projectile touches while moving from
## from_x to to_x (either direction).
func find_projectile_hit(lane: int, from_x: float, to_x: float,
		team: Combatant.Team = Combatant.Team.ENEMIES, exclude: Array[Combatant] = []) -> Combatant:
	var low := minf(from_x, to_x)
	var high := maxf(from_x, to_x)
	var direction := signf(to_x - from_x) if to_x != from_x else 1.0
	var best: Combatant = null
	var best_key := INF
	for target in get_combatants(team, lane):
		if exclude.has(target) or target.is_concealed():
			continue
		var target_x := lane_x(target)
		if target_x - BODY_RADIUS <= high and target_x + BODY_RADIUS >= low:
			var key := target_x * direction  # first along the flight direction
			if key < best_key:
				best = target
				best_key = key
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
	info.source = payload.get_source()
	info.is_critical = payload.crit_chance > 0.0 and rng.randf() < payload.crit_chance
	info.raw_amount = payload.damage * (payload.crit_multiplier if info.is_critical else 1.0)
	info.amount = mitigate(info.raw_amount, payload.damage_type,
		target.get_armor(), target.get_magic_resist())
	var remaining := target.absorb_damage(info.amount)
	info.absorbed = info.amount - remaining
	info.applied = target.health.take_damage(remaining)
	info.killed = target.health.is_dead
	if not info.killed:
		for entry: Array in payload.on_hit_effects:
			if entry[1] >= 1.0 or rng.randf() < entry[1]:
				apply_effect(target, entry[0], payload.get_source())
	target.notify_damaged(info)
	damage_dealt.emit(target, info)
	return info


## A hit with everything the payload carries: the main target plus splash
## damage to the other combatants of its team around the impact.
func resolve_hit(target: Combatant, payload: AttackPayload) -> DamageInfo:
	if target == null or not is_instance_valid(target) or not target.is_alive():
		return null
	var impact_x := lane_x(target)
	var impact_global := target.global_position
	var team := target.get_team()
	var lane := target.lane
	var info := deal_damage(target, payload)
	if payload.splash_radius_cells > 0.0 and payload.splash_ratio > 0.0:
		var splash := payload.make_splash_copy()
		for other in find_in_area(team, lane, 0, impact_x, cells_to_pixels(payload.splash_radius_cells)):
			if other != target:
				deal_damage(other, splash)
		spawn_effect(VisualEffect.Kind.SPLASH, impact_global + Vector2(0, -24), Color(0.8, 0.82, 1.0),
			cells_to_pixels(payload.splash_radius_cells))
	return info


## Heals a living combatant; returns the health restored.
func heal(target: Combatant, amount: float, _source: Node = null) -> float:
	if target == null or not is_instance_valid(target) or not target.is_alive():
		return 0.0
	var restored := target.health.heal(amount)
	if restored > 0.0:
		spawn_effect(VisualEffect.Kind.HEAL, target.global_position + Vector2(0, -30),
			Color(0.6, 1.0, 0.5))
		healed.emit(target, restored)
	return restored


## Applies a status effect to a living combatant.
func apply_effect(target: Combatant, effect: StatusEffectData, source: Node = null) -> bool:
	if effect == null or target == null or not is_instance_valid(target) or not target.is_alive():
		return false
	return target.status.apply(effect, source)


# --- Summons -----------------------------------------------------------------

## Places a temporary defender (a spirit) on a free cell. Null if impossible.
func summon_defender(data: UnitData, cell: Vector2i) -> Defender:
	if units == null or units.can_place(data, cell) != UnitManager.PlacementResult.OK:
		return null
	return units.place_unit(data, cell)


## Spawns an enemy at a grid-local x of a lane (boss reinforcements).
func summon_enemy(data: EnemyData, lane: int, x: float) -> Enemy:
	if enemies == null or lane < 0 or lane >= GridManager.ROWS:
		return null
	var enemy := enemies.spawn_enemy(data, lane)
	if enemy != null:
		enemy.global_position.x = grid.to_global(Vector2(x, 0)).x
		spawn_effect(VisualEffect.Kind.SUMMON, enemy.global_position, Color(0.9, 0.3, 0.2))
	return enemy


# --- Visual effects ----------------------------------------------------------

func get_effect_limit() -> int:
	# Looked up by path: CombatManager is a class that tools compile before
	# autoloads exist, so it must not name an autoload directly.
	var progression := get_node_or_null(^"/root/ProgressionManager")
	if progression != null and progression.is_low_quality():
		return MAX_ACTIVE_EFFECTS_LOW
	return MAX_ACTIVE_EFFECTS


## Plays a pooled visual effect. Skipped when too many are already playing.
func spawn_effect(kind: VisualEffect.Kind, global_pos: Vector2, color: Color,
		size: float = 40.0, duration := -1.0) -> VisualEffect:
	if effect_layer == null:
		return null
	var pool := _get_pool(EFFECT_SCENE, effect_layer)
	if pool.get_active_count() >= get_effect_limit():
		return null
	var effect := pool.acquire() as VisualEffect
	effect.play(kind, global_pos, color, size, duration)
	effect_spawned.emit(kind, global_pos)
	return effect


# --- Projectiles -------------------------------------------------------------

## Launches a pooled projectile along a lane from a global position. It flies
## right towards enemies, or left when [param target_team] is DEFENDERS.
func fire_projectile(scene: PackedScene, payload: AttackPayload, lane: int,
		start_global: Vector2, speed: float,
		target_team: Combatant.Team = Combatant.Team.ENEMIES) -> Projectile:
	var projectile := _get_pool(scene).acquire() as Projectile
	projectile.launch(self, payload, lane, start_global, speed, target_team)
	return projectile


func get_pool(scene: PackedScene) -> ObjectPool:
	return _pools.get(scene) as ObjectPool


func _get_pool(scene: PackedScene, parent: Node = null) -> ObjectPool:
	if _pools.has(scene):
		return _pools[scene]
	var pool := ObjectPool.new()
	pool.scene = scene
	pool.name = "Pool_%s" % scene.resource_path.get_file().get_basename()
	if parent == null:
		parent = projectile_layer if projectile_layer != null else self
	parent.add_child(pool)
	_pools[scene] = pool
	return pool


func _on_combatant_died(combatant: Combatant) -> void:
	unregister(combatant)
	combatant_died.emit(combatant)
