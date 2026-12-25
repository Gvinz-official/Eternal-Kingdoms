class_name LastDefense
extends Node2D
## The one-use defence of one lane (the elves' Guardian Spirit). When an
## enemy reaches the base it sweeps along the lane and destroys every enemy
## on it, then is gone for the rest of the level. A boss is not destroyed:
## it takes a heavy hit once and is thrown back.

signal activated(lane: int)
signal finished(lane: int)

enum State { READY, ACTIVE, USED }

var lane: int = 0
var speed: float = 480.0
var color: Color = Color(0.45, 1.0, 0.88):
	set(value):
		color = value
		queue_redraw()
var combat: CombatManager
var state: State = State.READY
## Extra fraction of a boss's max health this defence takes (base upgrade).
var boss_damage_bonus: float = 0.0

var _payload: AttackPayload
var _idle_tween: Tween
var _bosses_hit: Array[BossController] = []


func _ready() -> void:
	_payload = AttackPayload.new()
	_payload.damage = 1.0e9
	_payload.damage_type = &"true"
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(self, "scale", Vector2(1.06, 0.94), 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(self, "scale", Vector2.ONE, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func is_ready() -> bool:
	return state == State.READY


## Grid-local x of the sweep front.
func get_front_x() -> float:
	return combat.lane_x(self) + CombatManager.BODY_RADIUS


## Starts the sweep. Returns false if the defence was already used.
func activate() -> bool:
	if state != State.READY:
		return false
	state = State.ACTIVE
	_idle_tween.kill()
	scale = Vector2(1.3, 1.3)
	activated.emit(lane)
	return true


func _physics_process(delta: float) -> void:
	if state != State.ACTIVE:
		return
	position.x += speed * delta
	var front := get_front_x()
	for enemy in combat.get_combatants(Combatant.Team.ENEMIES, lane):
		if combat.lane_x(enemy) > front:
			continue
		var boss := enemy as BossController
		if boss == null:
			combat.deal_damage(enemy, _payload)
		elif not _bosses_hit.has(boss):
			_bosses_hit.append(boss)
			boss.take_last_defense_hit(boss_damage_bonus)
	if combat.lane_x(self) > combat.get_projectile_limit_x():
		state = State.USED
		_bosses_hit.clear()
		hide()
		finished.emit(lane)


func _draw() -> void:
	# A guardian spirit of the grove: a glowing wisp with leaf ears, big
	# friendly eyes and a flame tail.
	ArtKit.glow(self, Vector2(0, -6), 34.0, color, 1.0)
	for side in [-1.0, 1.0]:
		var ear := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(side * 6, -24), Vector2(side * 18, -38), Vector2(side * 14, -20)])
		ArtKit.body(self, ear, Color(0.45, 0.85, 0.55), 1.0, 0.8)
	var body := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(0, -30), Vector2(10, -27), Vector2(15, -14), Vector2(15, 2),
		Vector2(9, 12), Vector2(4, 8), Vector2(0, 18), Vector2(-5, 9), Vector2(-11, 15), Vector2(-15, 2),
		Vector2(-15, -14), Vector2(-10, -27)])
	ArtKit.gradient(self, body, Color(color.lightened(0.45), 0.95), Color(color, 0.65))
	ArtKit.outline(self, body, 0.8, 0.7)
	ArtKit.eye(self, Vector2(-5, -12), 4.6, Color(0.1, 0.55, 0.5), Vector2(0.5, 0.1), 1.0, 0.8)
	ArtKit.eye(self, Vector2(6, -12), 4.6, Color(0.1, 0.55, 0.5), Vector2(0.5, 0.1), 1.0, 0.8)
	ArtKit.mouth(self, Vector2(1, -3), 5.0, 1.6, 1.0, 0.8)
	draw_circle(Vector2(-10, -5), 2.2, Color(1, 0.6, 0.7, 0.4))
	draw_circle(Vector2(12, -5), 2.2, Color(1, 0.6, 0.7, 0.4))
	ArtKit.sparkle(self, Vector2(17, -26), 3.5, Color(1, 1, 1, 0.9), 1.0)
