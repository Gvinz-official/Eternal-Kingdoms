class_name Projectile
extends Node2D
## A pooled projectile flying along a lane: right towards enemies or left
## towards defenders. Hit detection is a swept lane test through
## CombatManager, so fast projectiles never tunnel and no physics is needed.

signal finished(projectile: Projectile)

enum Look { ORB, AXE, SHARD }

@export var look: Look = Look.ORB
@export var color: Color = Color(0.45, 1.0, 0.88)
@export var radius: float = 7.0
## Spin in radians per second (thrown axes).
@export var spin: float = 0.0

var _combat: CombatManager
var _payload: AttackPayload
var _lane: int = -1
var _speed: float = 0.0
var _target_team: Combatant.Team = Combatant.Team.ENEMIES
var _active := false


func launch(combat: CombatManager, payload: AttackPayload, lane: int,
		start_global: Vector2, speed: float,
		target_team: Combatant.Team = Combatant.Team.ENEMIES) -> void:
	_combat = combat
	_payload = payload
	_lane = lane
	_speed = speed
	_target_team = target_team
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
	var hit := _combat.find_projectile_hit(_lane, from_x, to_x, _target_team)
	if hit != null:
		_combat.resolve_hit(hit, _payload)
		_finish()
	elif to_x > _combat.get_projectile_limit_x() or to_x < -CombatManager.PROJECTILE_MARGIN:
		_finish()


func _finish() -> void:
	_active = false
	set_physics_process(false)
	finished.emit(self)


func _draw() -> void:
	match look:
		Look.AXE:
			_draw_axe()
		Look.SHARD:
			_draw_shard()
		_:
			_draw_orb()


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
