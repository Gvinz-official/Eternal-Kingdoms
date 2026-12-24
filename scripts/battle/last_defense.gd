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
			boss.take_last_defense_hit()
	if combat.lane_x(self) > combat.get_projectile_limit_x():
		state = State.USED
		_bosses_hit.clear()
		hide()
		finished.emit(lane)


func _draw() -> void:
	# A small guardian spirit: glowing wisp body with a flame tail and eyes.
	draw_circle(Vector2(0, -6), 26.0, Color(color, 0.12))
	var body := PackedVector2Array([
		Vector2(0, -30), Vector2(13, -14), Vector2(14, 4), Vector2(6, 14),
		Vector2(-2, 8), Vector2(-8, 16), Vector2(-14, 2), Vector2(-13, -14),
	])
	draw_colored_polygon(body, Color(color, 0.85))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -22), Vector2(8, -10), Vector2(7, 2), Vector2(-7, 2), Vector2(-8, -10),
	]), Color(1, 1, 1, 0.55))
	draw_circle(Vector2(-4, -10), 2.2, Color(0.05, 0.1, 0.12))
	draw_circle(Vector2(4, -10), 2.2, Color(0.05, 0.1, 0.12))
