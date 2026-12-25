class_name Projectile
extends Node2D
## A pooled projectile flying along a lane: right towards enemies or left
## towards defenders. Hit detection is a swept lane test through
## CombatManager, so fast projectiles never tunnel and no physics is needed.

signal finished(projectile: Projectile)

enum Look { ORB, AXE, SHARD, ARROW, BOLT, BALL }

@export var look: Look = Look.ORB
@export var color: Color = Color(0.45, 1.0, 0.88)
@export var radius: float = 7.0
## Spin in radians per second (thrown axes).
@export var spin: float = 0.0
## Extra targets a projectile passes through (crossbow bolts); 0 stops at the first.
@export_range(0, 8) var pierce: int = 0
## Damage kept on each target after the first (piercing projectiles).
@export_range(0.1, 1.0) var pierce_damage_ratio: float = 0.75

var _combat: CombatManager
var _payload: AttackPayload
var _lane: int = -1
var _speed: float = 0.0
var _target_team: Combatant.Team = Combatant.Team.ENEMIES
var _active := false
var _hit: Array[Combatant] = []


func launch(combat: CombatManager, payload: AttackPayload, lane: int,
		start_global: Vector2, speed: float,
		target_team: Combatant.Team = Combatant.Team.ENEMIES) -> void:
	_combat = combat
	_payload = payload
	_lane = lane
	_speed = speed
	_target_team = target_team
	_hit.clear()
	global_position = start_global
	rotation = 0.0
	scale.x = 1.0 if target_team == Combatant.Team.ENEMIES else -1.0
	_active = true
	set_physics_process(true)


func is_active() -> bool:
	return _active


func _physics_process(delta: float) -> void:
	if not _active:
		return
	var direction := 1.0 if _target_team == Combatant.Team.ENEMIES else -1.0
	var from_x := _combat.lane_x(self)
	position.x += _speed * delta * direction
	if spin != 0.0:
		rotation += spin * delta * direction
	var to_x := _combat.lane_x(self)
	var hit := _combat.find_projectile_hit(_lane, from_x, to_x, _target_team, _hit)
	while hit != null:
		var payload := _payload
		if not _hit.is_empty():
			payload = _payload.make_pierce_copy(pow(pierce_damage_ratio, _hit.size()))
		_combat.resolve_hit(hit, payload)
		_hit.append(hit)
		if _hit.size() > pierce:
			_finish()
			return
		hit = _combat.find_projectile_hit(_lane, from_x, to_x, _target_team, _hit)
	if to_x > _combat.get_projectile_limit_x() or to_x < -CombatManager.PROJECTILE_MARGIN:
		_finish()


func _finish() -> void:
	_active = false
	_hit.clear()
	set_physics_process(false)
	finished.emit(self)


func _draw() -> void:
	match look:
		Look.AXE:
			_draw_axe()
		Look.SHARD:
			_draw_shard()
		Look.ARROW:
			_draw_arrow(1.0)
		Look.BOLT:
			_draw_arrow(0.7)
		Look.BALL:
			_draw_ball()
		_:
			_draw_orb()


## An iron cannonball with a smoke trail.
func _draw_ball() -> void:
	for i in 3:
		draw_circle(Vector2(-10.0 - i * 9.0, -1.0 * i), radius * (0.8 - i * 0.18), Color(0.7, 0.68, 0.64, 0.35 - i * 0.1))
	draw_circle(Vector2.ZERO, radius + 1.5, Color(0.08, 0.07, 0.07))
	draw_circle(Vector2.ZERO, radius, Color(0.28, 0.28, 0.3))
	draw_circle(Vector2(-radius * 0.3, -radius * 0.35), radius * 0.35, Color(0.62, 0.62, 0.66))


func _draw_orb() -> void:
	# Comet: fading trail, soft halo, bright core with a white heart.
	for i in 5:
		var t := i / 5.0
		draw_circle(Vector2(-6.0 - i * 5.0, 0), radius * (0.85 - t * 0.6), Color(color, 0.4 - t * 0.32))
	ArtKit.glow(self, Vector2.ZERO, radius * 2.2, color, 1.0)
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.6, color.lightened(0.45))
	draw_circle(Vector2(-radius * 0.25, -radius * 0.3), radius * 0.3, Color(1, 1, 1, 0.95))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(color.darkened(0.4), 0.8), 1.2, true)


## Arrow (long, fletched) or crossbow bolt (short and heavy, glinting head).
func _draw_arrow(length: float) -> void:
	var tail := -radius * 3.2 * length
	var head := radius * 1.6
	for i in 3:
		draw_line(Vector2(tail - 6.0 - i * 6.0, 0), Vector2(tail - i * 6.0, 0), Color(1, 1, 1, 0.22 - i * 0.06), 2.0)
	ArtKit.stroke(self, Vector2(tail, 0), Vector2(head * 0.4, 0), 2.6 if length < 1.0 else 2.0,
		PlaceholderArt.WOOD, 1.0, 0.8)
	var tip := PackedVector2Array([Vector2(head, 0), Vector2(head * 0.25, -radius * 0.55),
		Vector2(head * 0.4, 0), Vector2(head * 0.25, radius * 0.55)])
	ArtKit.body(self, tip, PlaceholderArt.STEEL, 1.0, 0.7, INF, 0.3, 0.15)
	if length < 1.0:
		ArtKit.glow(self, Vector2(head * 0.6, 0), radius * 1.1, color, 0.5)
	for side in [-1.0, 1.0]:
		var fletch := PackedVector2Array([Vector2(tail, 0), Vector2(tail - radius * 0.9, side * radius * 0.65),
			Vector2(tail + radius * 0.9, side * radius * 0.1)])
		draw_colored_polygon(fletch, color)
		ArtKit.outline(self, fletch, 0.6, 0.6)


func _draw_shard() -> void:
	for i in 4:
		draw_circle(Vector2(-8.0 - i * 5.0, 0), radius * (0.6 - i * 0.12), Color(color, 0.35 - i * 0.07))
	ArtKit.glow(self, Vector2.ZERO, radius * 1.8, color, 0.8)
	var shard := PackedVector2Array([Vector2(radius * 1.7, 0), Vector2(radius * 0.2, -radius * 0.75),
		Vector2(-radius * 1.2, 0), Vector2(radius * 0.2, radius * 0.75)])
	ArtKit.gradient(self, shard, Color.WHITE, color)
	draw_colored_polygon(PackedVector2Array([Vector2(radius * 1.7, 0), Vector2(radius * 0.2, -radius * 0.75),
		Vector2(radius * 0.2, 0)]), Color(1, 1, 1, 0.6))
	ArtKit.outline(self, shard, 0.7, 0.8)


func _draw_axe() -> void:
	ArtKit.stroke(self, Vector2(0, radius), Vector2(0, -radius), 3.0, PlaceholderArt.WOOD, 1.0, 1.0)
	var blade := PackedVector2Array([
		Vector2(0, -radius), Vector2(-radius, -radius * 1.4),
		Vector2(-radius * 1.35, -radius * 0.4), Vector2(0, -radius * 0.3),
	])
	ArtKit.body(self, blade, PlaceholderArt.STEEL, 1.0, 0.8, INF, 0.3, 0.15)
	draw_line(Vector2(-radius * 0.95, -radius * 1.3), Vector2(-radius * 1.25, -radius * 0.45), Color(1, 1, 1, 0.8), 1.2)
