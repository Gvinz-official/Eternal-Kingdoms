class_name BossController
extends Enemy
## Boss fight logic on top of the shared enemy system: walking, blocking and
## melee come from [Enemy] and its behaviours; the controller adds stages
## (reinforcements, rage, war cry), the ground slam and the way a boss
## survives a last defence. All numbers come from [BossData].

signal phase_changed(phase_index: int, phase: BossPhaseData)
signal slammed(hit: Array[Combatant])

## Number of stages entered so far (0 = opening stage).
var phase: int = 0

var _slam_enabled := false
var _slam_timer: float = 0.0
var _slam_payload: AttackPayload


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
	health.health_changed.connect(_on_health_changed)


func is_slam_enabled() -> bool:
	return _slam_enabled


## Reaction to a last defence: heavy damage and a throw back instead of death.
func take_last_defense_hit() -> void:
	var boss := get_boss_data()
	if combat == null or not is_alive():
		return
	var hit := AttackPayload.new()
	hit.damage = health.max_health * boss.last_defense_damage_ratio
	hit.damage_type = &"true"
	combat.deal_damage(self, hit)
	if is_alive():
		knock_back(combat.cells_to_pixels(boss.last_defense_knockback_cells))


func _physics_process(delta: float) -> void:
	super(delta)
	if not _slam_enabled or not is_alive() or not can_act() or combat == null:
		return
	if get_stat_multiplier(&"attack_speed") <= 0.0:
		return
	_slam_timer -= delta
	if _slam_timer <= 0.0 and not _slam_targets().is_empty():
		_slam_timer = get_boss_data().slam_interval
		_slam()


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
