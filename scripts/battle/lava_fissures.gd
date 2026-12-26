class_name LavaFissures
extends Node2D
## Lava fissures of a level: cracks in the ground that glow as a warning and
## then erupt, burning everyone standing on that cell, defenders and orcs
## alike. Units may be placed on a fissure (a risk), and a fissure can serve
## as a trap for the orcs walking over it. Timing and damage come from the
## level ([member LevelData.fissure_cells] and the fissure settings).

signal warned(cell: Vector2i)
signal erupted(cell: Vector2i, hit: Array[Combatant])

const CRACK := Color(0.12, 0.07, 0.06)

## Colours of the cracks, from the level (lava by default).
var glow_color := Color(1.0, 0.45, 0.12)
var core_color := Color(1.0, 0.85, 0.4)

@export var grid: GridManager
@export var combat: CombatManager

var cells: Array[Vector2i] = []
var interval: float = 14.0
var warning: float = 1.5
var damage: float = 60.0
var effect: StatusEffectData
var _timers: Array[float] = []
var _eruption_glow: Array[float] = []
var _time: float = 0.0


## Starts the fissures of a level; staggers them so they do not all erupt
## at once. Does nothing for a level without fissures.
func setup(level: LevelData) -> void:
	cells = level.fissure_cells.duplicate()
	interval = level.fissure_interval
	warning = level.fissure_warning
	damage = level.fissure_damage
	effect = level.fissure_effect
	glow_color = level.fissure_color
	core_color = level.fissure_color.lerp(Color(1.0, 0.95, 0.75), 0.6)
	_timers.clear()
	_eruption_glow.clear()
	for i in cells.size():
		# First eruptions come after a full interval, then spread evenly.
		_timers.append(interval + interval * float(i) / maxf(cells.size(), 1.0))
		_eruption_glow.append(0.0)
	set_physics_process(not cells.is_empty())
	set_process(not cells.is_empty())
	queue_redraw()


func is_warning(cell: Vector2i) -> bool:
	var i := cells.find(cell)
	return i >= 0 and _timers[i] <= warning


## Seconds until a fissure erupts (INF for a cell without one).
func get_time_left(cell: Vector2i) -> float:
	var i := cells.find(cell)
	return _timers[i] if i >= 0 else INF


func _physics_process(delta: float) -> void:
	for i in cells.size():
		var before := _timers[i]
		_timers[i] -= delta
		if before > warning and _timers[i] <= warning:
			warned.emit(cells[i])
		if _timers[i] <= 0.0:
			_timers[i] += interval
			_erupt(i)


func _process(delta: float) -> void:
	_time += delta
	for i in _eruption_glow.size():
		_eruption_glow[i] = maxf(_eruption_glow[i] - delta * 1.6, 0.0)
	queue_redraw()


func _erupt(index: int) -> void:
	var cell := cells[index]
	_eruption_glow[index] = 1.0
	var hit: Array[Combatant] = []
	if combat != null:
		var center_x := (cell.x + 0.5) * grid.cell_size.x
		var radius := grid.cell_size.x * 0.5
		for team in [Combatant.Team.DEFENDERS, Combatant.Team.ENEMIES]:
			for target in combat.find_in_area(team, cell.y, 0, center_x, radius):
				hit.append(target)
		var payload := AttackPayload.new()
		payload.damage = damage
		payload.damage_type = &"true"
		if effect != null:
			payload.add_on_hit_effect(effect)
		for target in hit:
			combat.deal_damage(target, payload)
		combat.spawn_effect(VisualEffect.Kind.ERUPTION, grid.to_global(_cell_ground(cell)), glow_color,
			grid.cell_size.x * 0.5)
	erupted.emit(cell, hit)


func _cell_ground(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * grid.cell_size.x, (cell.y + 0.72) * grid.cell_size.y)


func _draw() -> void:
	if grid == null:
		return
	for i in cells.size():
		var center := _cell_ground(cells[i])
		var heat := 0.25 + 0.15 * sin(_time * 2.0 + i)
		if _timers[i] <= warning:
			# Warning: the crack brightens and pulses quickly.
			var t := 1.0 - _timers[i] / warning
			heat = 0.5 + 0.5 * t * (0.6 + 0.4 * sin(_time * 22.0))
		heat = maxf(heat, _eruption_glow[i])
		_draw_fissure(center, heat, i)


func _draw_fissure(center: Vector2, heat: float, seed_index: int) -> void:
	var w := grid.cell_size.x * 0.42
	# Scorched halo.
	draw_set_transform(center, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, w * 1.05, Color(0.1, 0.06, 0.05, 0.35))
	draw_circle(Vector2.ZERO, w * 0.8, Color(glow_color, 0.12 + 0.35 * heat))
	draw_set_transform(Vector2.ZERO)
	# Zig-zag crack with branches.
	var points := PackedVector2Array()
	for k in 7:
		var x := lerpf(-w, w, k / 6.0)
		var y := (4.0 if k % 2 == 0 else -4.0) * (1.0 + 0.3 * sin(seed_index * 1.7 + k))
		points.append(center + Vector2(x, y))
	draw_polyline(points, CRACK, 7.0, true)
	draw_polyline(points, glow_color.lerp(core_color, heat), 3.0 + 2.0 * heat, true)
	draw_line(points[2], points[2] + Vector2(-6, -9), CRACK, 4.0, true)
	draw_line(points[2], points[2] + Vector2(-6, -9), Color(glow_color, 0.6 + 0.4 * heat), 1.8, true)
	draw_line(points[4], points[4] + Vector2(7, 8), CRACK, 4.0, true)
	draw_line(points[4], points[4] + Vector2(7, 8), Color(glow_color, 0.6 + 0.4 * heat), 1.8, true)
	if heat > 0.55:
		for k in 3:
			var p := center + Vector2((k - 1) * w * 0.5, -6.0 - fmod(_time * 30.0 + k * 13.0, 26.0))
			draw_circle(p, 2.0, Color(core_color, heat))
