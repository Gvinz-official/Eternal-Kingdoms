class_name BossController
extends Enemy
## Boss fight logic on top of the shared enemy system: walking, blocking and
## melee come from [Enemy] and its behaviours; the controller adds stages
## (reinforcements, rage, war cry), signature attacks (the ground slam up
## close, the telegraphed blood rain from afar, the flame breath down its
## lane, the rush, the boulder throw at the back row, the burrow under the
## front line, raising fallen orcs) and the way a boss
## survives a last defence. All numbers come from [BossData], so each boss
## picks its own mix of stages and attacks.

signal phase_changed(phase_index: int, phase: BossPhaseData)
signal slammed(hit: Array[Combatant])
## A rune mark appeared where the blood rain will land.
signal rain_marked(center: Vector2)
signal rained(hit: Array[Combatant])
signal breathed(hit: Array[Combatant])
## The boss leapt from [param from_x] and struck [param target].
signal rushed(target: Combatant, from_x: float)
signal threw(target: Combatant)
## The boss dug under a defender from [param from_x] and came up behind it.
signal burrowed(from_x: float, hit: Array[Combatant])
signal raised(orc: Enemy)

## Number of stages entered so far (0 = opening stage).
var phase: int = 0

var _slam_enabled := false
var _slam_timer: float = 0.0
var _slam_payload: AttackPayload
var _rain_enabled := false
var _rain_timer: float = 0.0
## Seconds until a marked strike lands (< 0 = no strike pending).
var _rain_pending: float = -1.0
var _rain_lane: int = 0
var _rain_x: float = 0.0
var _rain_payload: AttackPayload
var _breath_enabled := false
var _breath_timer: float = 0.0
var _breath_payload: AttackPayload
var _rush_enabled := false
var _rush_timer: float = 0.0
var _rushing := false
var _rush_payload: AttackPayload
var _throw_enabled := false
var _throw_timer: float = 0.0
var _throw_payload: AttackPayload
var _burrow_enabled := false
var _burrow_timer: float = 0.0
var _burrow_payload: AttackPayload
var _raise_enabled := false
var _raise_cooldown: float = 0.0
var _raised_count: int = 0


func get_boss_data() -> BossData:
	return data as BossData


func _ready() -> void:
	super()
	assert(data is BossData, "BossController needs BossData")
	# The HUD shows the boss's health; no small bar over its head.
	var bar := get_node_or_null("HealthBar")
	if bar != null:
		bar.queue_free()
	_slam_payload = AttackPayload.new()
	_slam_payload.damage = get_boss_data().slam_damage
	_slam_payload.damage_type = &"physical"
	_slam_payload._source = weakref(self)
	if get_boss_data().slam_effect != null:
		_slam_payload.add_on_hit_effect(get_boss_data().slam_effect)
	_rain_payload = AttackPayload.new()
	_rain_payload.damage = get_boss_data().rain_damage
	_rain_payload.damage_type = &"magic"
	_rain_payload._source = weakref(self)
	if get_boss_data().rain_effect != null:
		_rain_payload.add_on_hit_effect(get_boss_data().rain_effect)
	_breath_payload = AttackPayload.new()
	_breath_payload.damage = get_boss_data().breath_damage
	_breath_payload.damage_type = &"magic"
	_breath_payload._source = weakref(self)
	if get_boss_data().breath_effect != null:
		_breath_payload.add_on_hit_effect(get_boss_data().breath_effect)
	_rush_payload = AttackPayload.new()
	_rush_payload.damage = get_boss_data().rush_damage
	_rush_payload.damage_type = &"physical"
	_rush_payload._source = weakref(self)
	if get_boss_data().rush_effect != null:
		_rush_payload.add_on_hit_effect(get_boss_data().rush_effect)
	_throw_payload = _make_payload(get_boss_data().throw_damage, &"physical", get_boss_data().throw_effect)
	_burrow_payload = _make_payload(get_boss_data().burrow_damage, &"physical", get_boss_data().burrow_effect)
	health.health_changed.connect(_on_health_changed)


func _make_payload(amount: float, kind: StringName, effect: StatusEffectData) -> AttackPayload:
	var payload := AttackPayload.new()
	payload.damage = amount
	payload.damage_type = kind
	payload._source = weakref(self)
	if effect != null:
		payload.add_on_hit_effect(effect)
	return payload


func is_throw_enabled() -> bool:
	return _throw_enabled


func is_burrow_enabled() -> bool:
	return _burrow_enabled


func is_raise_enabled() -> bool:
	return _raise_enabled


func get_raised_count() -> int:
	return _raised_count


func is_slam_enabled() -> bool:
	return _slam_enabled


func is_rain_enabled() -> bool:
	return _rain_enabled


func is_breath_enabled() -> bool:
	return _breath_enabled


func is_rush_enabled() -> bool:
	return _rush_enabled


func is_rushing() -> bool:
	return _rushing


func is_rain_pending() -> bool:
	return _rain_pending >= 0.0


## Reaction to a last defence: heavy damage and a throw back instead of death.
## [param bonus] is the extra fraction of max health from base upgrades.
func take_last_defense_hit(bonus := 0.0) -> void:
	var boss := get_boss_data()
	if combat == null or not is_alive():
		return
	var hit := AttackPayload.new()
	hit.damage = health.max_health * (boss.last_defense_damage_ratio + bonus)
	hit.damage_type = &"true"
	combat.deal_damage(self, hit)
	if is_alive():
		knock_back(combat.cells_to_pixels(boss.last_defense_knockback_cells))


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_alive() or combat == null:
		return
	# A marked strike always lands, even if the boss is stunned meanwhile:
	# the player saw the warning and had the chance to react.
	if _rain_pending >= 0.0:
		_rain_pending -= delta
		if _rain_pending < 0.0:
			_rain_strike()
	if not can_act() or get_stat_multiplier(&"attack_speed") <= 0.0:
		return
	if _slam_enabled:
		_slam_timer -= delta
		if _slam_timer <= 0.0 and not _slam_targets().is_empty():
			_slam_timer = get_boss_data().slam_interval
			_slam()
	if _breath_enabled:
		_breath_timer -= delta
		if _breath_timer <= 0.0 and not _breath_targets().is_empty():
			_breath_timer = get_boss_data().breath_interval
			_breathe()
	if _rush_enabled and not _rushing:
		_rush_timer -= delta
		if _rush_timer <= 0.0:
			var target := _rush_target()
			if target != null:
				_rush_timer = get_boss_data().rush_interval
				_rush(target)
	if _throw_enabled:
		_throw_timer -= delta
		if _throw_timer <= 0.0:
			var target := _throw_target()
			if target != null:
				_throw_timer = get_boss_data().throw_interval
				_throw(target)
	if _burrow_enabled and not _rushing:
		_burrow_timer -= delta
		if _burrow_timer <= 0.0 and _burrow():
			_burrow_timer = get_boss_data().burrow_interval
	if _raise_cooldown > 0.0:
		_raise_cooldown -= delta
	if _rain_enabled and _rain_pending < 0.0:
		_rain_timer -= delta
		if _rain_timer <= 0.0 and _mark_rain():
			_rain_timer = get_boss_data().rain_interval


func _on_health_changed(current: float, maximum: float) -> void:
	var phases := get_boss_data().phases
	while phase < phases.size() and current > 0.0 and current / maximum <= phases[phase].health_threshold:
		var entered := phases[phase]
		phase += 1
		_enter_phase(entered)
		phase_changed.emit(phase, entered)


func _enter_phase(stage: BossPhaseData) -> void:
	visual.play_attack()
	if combat != null:
		combat.spawn_effect(VisualEffect.Kind.ROAR, global_position + Vector2(-20, -110),
			data.placeholder_accent, 60.0)
	if stage.self_effect != null:
		status.apply(stage.self_effect, self)
	if stage.war_cry_effect != null and combat != null:
		for row in GridManager.ROWS:
			for orc in combat.get_combatants(Team.ENEMIES, row):
				if orc != self:
					combat.apply_effect(orc, stage.war_cry_effect, self)
	if stage.reinforcement != null and combat != null:
		var lanes := _reinforcement_lanes()
		var x := combat.lane_x(self) + combat.cells_to_pixels(get_boss_data().reinforcement_offset_cells)
		for i in stage.reinforcement_count:
			combat.summon_enemy(stage.reinforcement, lanes[i % lanes.size()], x + (i / lanes.size()) * 40.0)
	if stage.enables_slam and not _slam_enabled:
		_slam_enabled = true
		_slam_timer = 1.0
	if stage.enables_breath and not _breath_enabled:
		_breath_enabled = true
		_breath_timer = 1.0
	if stage.enables_rush and not _rush_enabled:
		_rush_enabled = true
		_rush_timer = 1.0
	if stage.enables_throw and not _throw_enabled:
		_throw_enabled = true
		_throw_timer = 1.0
	if stage.enables_burrow and not _burrow_enabled:
		_burrow_enabled = true
		_burrow_timer = 1.5
	if stage.enables_raise and not _raise_enabled and combat != null:
		_raise_enabled = true
		combat.combatant_died.connect(_on_combatant_died)
	if stage.enables_rain and not _rain_enabled:
		_rain_enabled = true
		_rain_timer = 1.5


# Neighbouring lanes first, then the boss's own lane.
func _reinforcement_lanes() -> Array[int]:
	var lanes: Array[int] = []
	for row in [lane - 1, lane + 1, lane]:
		if row >= 0 and row < GridManager.ROWS:
			lanes.append(row)
	return lanes


func _slam_targets() -> Array[Combatant]:
	var boss := get_boss_data()
	var reach := combat.cells_to_pixels(boss.slam_reach_cells)
	var x := combat.lane_x(self)
	var result: Array[Combatant] = []
	for defender in combat.find_in_area(Team.DEFENDERS, lane, boss.slam_lane_radius,
			x - reach * 0.5, reach * 0.5 + CombatManager.BODY_RADIUS):
		result.append(defender)
	return result


func _slam() -> void:
	var hit := _slam_targets()
	visual.play_attack()
	var reach := combat.cells_to_pixels(get_boss_data().slam_reach_cells)
	combat.spawn_effect(VisualEffect.Kind.SLAM, global_position + Vector2(-reach * 0.5, 30),
		Color(0.85, 0.6, 0.3), reach * 1.1)
	for defender in hit:
		combat.deal_damage(defender, _slam_payload)
	slammed.emit(hit)


# --- Blood rain ------------------------------------------------------------------

## Marks the spot with the most defenders (ties: the most total health) ahead
## of the boss. Returns false when there is nothing to strike.
func _mark_rain() -> bool:
	var boss := get_boss_data()
	var my_x := combat.lane_x(self)
	var best_count := 0
	var best_health := 0.0
	for row in GridManager.ROWS:
		for defender in combat.get_combatants(Team.DEFENDERS, row):
			var x := combat.lane_x(defender)
			if x >= my_x:
				continue
			var hit := _rain_targets(row, x)
			var total := 0.0
			for target in hit:
				total += target.health.current_health
			if hit.size() > best_count or (hit.size() == best_count and total > best_health):
				best_count = hit.size()
				best_health = total
				_rain_lane = row
				_rain_x = x
	if best_count == 0:
		return false
	visual.play_attack()
	_rain_pending = boss.rain_warning
	# One rune circle on every lane the strike will reach.
	for row in _rain_rows():
		combat.spawn_effect(VisualEffect.Kind.BLOOD_MARK, _rain_center(row), data.placeholder_accent,
			combat.cells_to_pixels(boss.rain_cell_radius), boss.rain_warning)
	rain_marked.emit(_rain_center(_rain_lane))
	return true


func _rain_rows() -> Array[int]:
	var rows: Array[int] = []
	var radius := get_boss_data().rain_lane_radius
	for row in range(maxi(_rain_lane - radius, 0), mini(_rain_lane + radius, GridManager.ROWS - 1) + 1):
		rows.append(row)
	return rows


func _rain_targets(row: int, x: float) -> Array[Combatant]:
	var boss := get_boss_data()
	var result: Array[Combatant] = []
	for defender in combat.find_in_area(Team.DEFENDERS, row, boss.rain_lane_radius, x,
			combat.cells_to_pixels(boss.rain_cell_radius)):
		result.append(defender)
	return result


## Global position of the marked spot on a lane (on the ground).
func _rain_center(row: int) -> Vector2:
	var size := combat.grid.cell_size
	return combat.grid.to_global(Vector2(_rain_x, (row + 0.8) * size.y))


func _rain_strike() -> void:
	_rain_pending = -1.0
	var boss := get_boss_data()
	var hit := _rain_targets(_rain_lane, _rain_x)
	for row in _rain_rows():
		combat.spawn_effect(VisualEffect.Kind.BLOOD_RAIN, _rain_center(row), data.placeholder_accent,
			combat.cells_to_pixels(boss.rain_cell_radius))
	var drained := 0.0
	for defender in hit:
		var info := combat.deal_damage(defender, _rain_payload)
		if info != null:
			drained += info.applied
	if boss.rain_lifesteal > 0.0 and drained > 0.0:
		combat.heal(self, drained * boss.rain_lifesteal, self)
	rained.emit(hit)


# --- Flame breath ------------------------------------------------------------------

## Defenders in the boss's lane within reach in front of it.
func _breath_targets() -> Array[Combatant]:
	var reach := combat.cells_to_pixels(get_boss_data().breath_reach_cells)
	var x := combat.lane_x(self)
	var result: Array[Combatant] = []
	for defender in combat.find_in_area(Team.DEFENDERS, lane, 0, x - reach * 0.5,
			reach * 0.5 + CombatManager.BODY_RADIUS):
		result.append(defender)
	return result


func _breathe() -> void:
	var hit := _breath_targets()
	visual.play_attack()
	var reach := combat.cells_to_pixels(get_boss_data().breath_reach_cells)
	combat.spawn_effect(VisualEffect.Kind.FLAME, global_position + Vector2(-40, -28),
		data.placeholder_accent, reach)
	for defender in hit:
		combat.deal_damage(defender, _breath_payload)
	breathed.emit(hit)


# --- Rush -------------------------------------------------------------------------

## Nearest defender ahead in the lane, beyond fighting distance but within
## reach; null when there is none or the boss is already fighting.
func _rush_target() -> Combatant:
	var boss := get_boss_data()
	var x := combat.lane_x(self)
	var nearest: Combatant = null
	var nearest_gap := INF
	for defender in combat.get_combatants(Team.DEFENDERS, lane):
		var gap := x - combat.lane_x(defender)
		if gap > 0.0 and gap < nearest_gap:
			nearest_gap = gap
			nearest = defender
	if nearest == null or nearest_gap < combat.cells_to_pixels(boss.rush_min_cells) \
			or nearest_gap > combat.cells_to_pixels(boss.rush_reach_cells):
		return null
	return nearest


## Leaps to the defender (movement held for the leap), then strikes it.
func _rush(target: Combatant) -> void:
	var boss := get_boss_data()
	var from_x := combat.lane_x(self)
	# Land where it would have stopped walking: at striking distance.
	var stop := combat.cells_to_pixels(boss.attack_range) + CombatManager.BODY_RADIUS * 2.0
	var landing := position.x - (from_x - combat.lane_x(target) - stop)
	_rushing = true
	movement_locked = true
	visual.play_attack()
	var tween := create_tween()
	tween.tween_property(self, ^"position:x", landing, boss.rush_duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.finished.connect(_finish_rush.bind(target, from_x))


func _finish_rush(target: Combatant, from_x: float) -> void:
	_rushing = false
	movement_locked = false
	if not is_alive() or combat == null:
		return
	combat.spawn_effect(VisualEffect.Kind.RUSH, global_position + Vector2(0, -20),
		data.placeholder_accent, from_x - combat.lane_x(self))
	if is_instance_valid(target) and target.is_alive():
		combat.deal_damage(target, _rush_payload)
	rushed.emit(target if is_instance_valid(target) else null, from_x)


# --- Boulder throw ------------------------------------------------------------------

## The defender of the boss's lane nearest the base (the back row).
func _throw_target() -> Combatant:
	var x := combat.lane_x(self)
	var target: Combatant = null
	for defender in combat.get_combatants(Team.DEFENDERS, lane):
		var dx := combat.lane_x(defender)
		if dx < x and (target == null or dx < combat.lane_x(target)):
			target = defender
	return target


func _throw(target: Combatant) -> void:
	visual.play_attack()
	combat.spawn_effect(VisualEffect.Kind.SLAM, target.global_position + Vector2(0, 20),
		Color(0.55, 0.5, 0.45), combat.cells_to_pixels(0.8))
	combat.deal_damage(target, _throw_payload)
	threw.emit(target)


# --- Burrow -------------------------------------------------------------------------

## Digs under the defender blocking the boss and comes up behind it. Returns
## false when nothing blocks it or there is no room behind the defender.
func _burrow() -> bool:
	var boss := get_boss_data()
	var blocker := combat.find_blocking_defender(self, boss.attack_range + 0.5)
	if blocker == null:
		return false
	var from_x := combat.lane_x(self)
	var exit_x := combat.lane_x(blocker) - combat.cells_to_pixels(boss.burrow_cells)
	if exit_x < combat.cells_to_pixels(boss.burrow_min_column):
		return false
	visual.play_attack()
	combat.spawn_effect(VisualEffect.Kind.SLAM, global_position + Vector2(0, 24), data.placeholder_accent,
		combat.cells_to_pixels(0.7))
	position.x -= from_x - exit_x
	var hit: Array[Combatant] = []
	for defender in combat.find_in_area(Team.DEFENDERS, lane, 0, exit_x,
			combat.cells_to_pixels(0.9)):
		hit.append(defender)
	combat.spawn_effect(VisualEffect.Kind.ERUPTION, global_position + Vector2(0, 24), data.placeholder_accent,
		combat.cells_to_pixels(0.9))
	for defender in hit:
		combat.deal_damage(defender, _burrow_payload)
	if boss.burrow_recovery != null:
		status.apply(boss.burrow_recovery, self)
	burrowed.emit(from_x, hit)
	return true


# --- Raise fallen -------------------------------------------------------------------

func _on_combatant_died(fallen: Combatant) -> void:
	var boss := get_boss_data()
	if not is_alive() or combat == null or fallen == self or not (fallen is Enemy) or fallen is BossController:
		return
	if _raised_count >= boss.raise_max or _raise_cooldown > 0.0:
		return
	if absi(fallen.lane - lane) > 1 or absf(combat.lane_x(fallen) - combat.lane_x(self)) \
			> combat.cells_to_pixels(boss.raise_radius_cells):
		return
	_raised_count += 1
	_raise_cooldown = boss.raise_cooldown
	# Deferred: the fallen orc is still being removed.
	_raise.call_deferred((fallen as Enemy).data, fallen.lane, combat.lane_x(fallen))


func _raise(enemy_data: EnemyData, row: int, x: float) -> void:
	if not is_alive() or combat == null:
		return
	var orc := combat.summon_enemy(enemy_data, row, x)
	if orc == null:
		return
	orc.health.current_health = orc.health.max_health * get_boss_data().raise_health_ratio
	orc.health.health_changed.emit(orc.health.current_health, orc.health.max_health)
	raised.emit(orc)
