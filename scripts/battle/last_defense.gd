class_name LastDefense
extends Node2D
## The one-use defence of one lane (the elves' Guardian Spirit). When an
## enemy reaches the base it sweeps along the lane and destroys every enemy
## on it, then is gone for the rest of the level. A boss is not destroyed:
## it takes a heavy hit once and is thrown back.

signal activated(lane: int)
signal finished(lane: int)

enum State { READY, ACTIVE, USED }

const STYLES: Array[StringName] = [&"spirit", &"royal_guard", &"iron_gates", &"blast_trap", &"last_curse"]

var lane: int = 0
var speed: float = 480.0
var color: Color = Color(0.45, 1.0, 0.88):
	set(value):
		color = value
		queue_redraw()
var combat: CombatManager
var state: State = State.READY
var style: StringName = &"spirit":
	set(value):
		style = value
		queue_redraw()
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
	if style == &"royal_guard":
		_draw_royal_guard()
	elif style == &"iron_gates":
		_draw_iron_gates()
	elif style == &"blast_trap":
		_draw_blast_trap()
	elif style == &"last_curse":
		_draw_last_curse()
	else:
		_draw_spirit()


## The humans' Royal Guard: an armoured rider on a white charger, lance
## lowered, shield in the kingdom's blue and gold.
func _draw_royal_guard() -> void:
	ArtKit.glow(self, Vector2(0, -10), 34.0, color, 0.6)
	var horse := Color(0.92, 0.9, 0.86)
	var steel := Color(0.72, 0.76, 0.82)
	var blue := Color(0.2, 0.36, 0.72)
	var gold := Color(0.95, 0.78, 0.3)
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	# Legs (galloping).
	for leg in [[Vector2(-14, 2), Vector2(-22, 14)], [Vector2(-8, 2), Vector2(-4, 15)],
			[Vector2(10, 2), Vector2(18, 13)], [Vector2(15, 0), Vector2(25, 8)]]:
		ArtKit.stroke(self, leg[0], leg[1], 4.0, horse.darkened(0.1), 1.0, 0.8)
	# Barding: blue cloth with a gold hem over the horse.
	var barrel := ArtKit.ellipse(Vector2(0, -4), Vector2(22, 10))
	ArtKit.body(self, barrel, horse, 1.0, 0.8, 8.0)
	var cloth := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-20, -10), Vector2(16, -10), Vector2(18, 2), Vector2(8, 6),
		Vector2(-2, 2), Vector2(-12, 6), Vector2(-22, 2)])
	ArtKit.body(self, cloth, blue, 1.0, 0.8)
	draw_polyline(PackedVector2Array([Vector2(18, 2), Vector2(8, 6), Vector2(-2, 2), Vector2(-12, 6), Vector2(-22, 2)]),
		gold, 2.0, true)
	# Neck and head with a steel chanfron.
	var neck := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(14, -8), Vector2(22, -26), Vector2(30, -24), Vector2(24, -4)])
	ArtKit.body(self, neck, horse, 1.0, 0.8)
	var head := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(22, -28), Vector2(36, -22), Vector2(37, -16), Vector2(26, -18)])
	ArtKit.body(self, head, steel, 1.0, 0.8)
	draw_line(Vector2(20, -28), Vector2(14, -18), Color(0.85, 0.85, 0.8), 3.0, true)
	draw_circle(Vector2(29, -22), 1.4, Color(0.1, 0.1, 0.12))
	# Rider: helm with a plume, blue tabard, kite shield.
	var torso := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-8, -12), Vector2(4, -12), Vector2(5, -30), Vector2(-7, -30)])
	ArtKit.body(self, torso, blue, 1.0, 0.8)
	draw_line(Vector2(-1, -28), Vector2(-1, -14), gold, 2.0)
	var helm := ArtKit.ellipse(Vector2(-1, -37), Vector2(7, 8))
	ArtKit.body(self, helm, steel, 1.0, 0.8, 1.0)
	draw_line(Vector2(-4, -37), Vector2(5, -37), Color(0.08, 0.08, 0.1), 2.0)
	var plume := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-2, -44), Vector2(-14, -50), Vector2(-18, -42), Vector2(-6, -42)])
	ArtKit.body(self, plume, Color(0.9, 0.2, 0.2), 1.0, 0.7)
	var shield := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-16, -30), Vector2(-4, -30), Vector2(-4, -20), Vector2(-10, -12),
		Vector2(-16, -20)])
	ArtKit.body(self, shield, blue.lightened(0.1), 1.0, 0.8)
	draw_line(Vector2(-10, -28), Vector2(-10, -15), gold, 2.0)
	draw_line(Vector2(-14, -24), Vector2(-6, -24), gold, 2.0)
	# Lance lowered at the enemy, with a pennant.
	ArtKit.stroke(self, Vector2(-2, -22), Vector2(46, -30), 3.0, Color(0.6, 0.42, 0.25), 1.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(46, -33), Vector2(56, -30), Vector2(46, -27)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(36, -30), Vector2(30, -38), Vector2(26, -29)]), gold)
	ArtKit.sparkle(self, Vector2(52, -36), 3.5, Color(1, 1, 1, 0.9), 1.0)


## The dwarves' Iron Gates: a spiked iron ram-wall on wheels that rolls down
## the lane, runes blazing on its face.
func _draw_iron_gates() -> void:
	ArtKit.glow(self, Vector2(0, -16), 34.0, color, 0.5)
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	var iron := Color(0.42, 0.44, 0.48)
	var bronze := Color(0.8, 0.52, 0.24)
	var rune := Color(0.45, 0.85, 1.0)
	for wx in [-12.0, 12.0]:
		ArtKit.ball(self, Vector2(wx, 8), 7.0, Color(0.35, 0.24, 0.14), 1.0, 0.8, false)
		draw_arc(Vector2(wx, 8), 7.0, 0.0, TAU, 14, iron, 2.0, true)
	var plate := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-20, 4), Vector2(16, 4), Vector2(20, -44), Vector2(-16, -44)])
	ArtKit.body(self, plate, iron, 1.0, 0.8, 8.0, 0.25, 0.2)
	for y in [-34.0, -20.0, -6.0]:
		draw_line(Vector2(-18, y), Vector2(18, y), iron.darkened(0.35), 1.4)
	var trim := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(16, 4), Vector2(22, 4), Vector2(26, -44), Vector2(20, -44)])
	ArtKit.body(self, trim, bronze, 1.0, 0.8)
	for sy in [-38.0, -24.0, -10.0]:
		var spike := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(23, sy - 4), Vector2(36, sy), Vector2(23, sy + 4)])
		ArtKit.body(self, spike, Color(0.75, 0.78, 0.84), 1.0, 0.7)
	ArtKit.glow(self, Vector2(0, -22), 10.0, rune, 1.0)
	draw_line(Vector2(0, -32), Vector2(0, -12), rune.lightened(0.3), 2.4)
	draw_line(Vector2(-6, -26), Vector2(6, -18), rune.lightened(0.3), 2.4)


## The goblins' Blast Trap: a powder barrel on a little cart with a lit
## fuse that rolls down the lane.
func _draw_blast_trap() -> void:
	ArtKit.glow(self, Vector2(6, -40), 22.0, color, 0.8)
	draw_set_transform(Vector2(0, 12), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	var cart := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-18, 2), Vector2(18, 2), Vector2(16, -6), Vector2(-16, -6)])
	ArtKit.body(self, cart, Color(0.5, 0.33, 0.18), 1.0, 0.8)
	for wx in [-11.0, 11.0]:
		ArtKit.ball(self, Vector2(wx, 6), 5.0, Color(0.4, 0.4, 0.44), 1.0, 0.8, false)
	GoblinArt.draw_powder_keg(self, Vector2(0, -5), 0.95, Color(0.55, 0.36, 0.2), color, 1.0)


## The undead's Curse of the Last Line: a wall of green-violet ghost fire
## with a grinning skull.
func _draw_last_curse() -> void:
	ArtKit.glow(self, Vector2(0, -24), 40.0, color, 0.7)
	var flame := ArtKit.pts(Vector2.ZERO, 1.0, [Vector2(-16, 4), Vector2(16, 4), Vector2(20, -20), Vector2(10, -34),
		Vector2(12, -50), Vector2(0, -40), Vector2(-6, -58), Vector2(-12, -36), Vector2(-20, -22)])
	ArtKit.gradient(self, flame, color.lightened(0.4), color.darkened(0.2))
	ArtKit.outline(self, flame, 1.4)
	ArtKit.ball(self, Vector2(0, -20), 9.0, Color(0.92, 0.9, 0.84), 1.0, 0.8, false)
	for ex in [-3.5, 3.5]:
		draw_circle(Vector2(ex, -21), 2.6, Color(0.08, 0.04, 0.12))
		draw_circle(Vector2(ex, -21), 1.0, color.lightened(0.5))
	draw_line(Vector2(-4, -14), Vector2(4, -14), Color(0.08, 0.04, 0.12), 1.4)


func _draw_spirit() -> void:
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
