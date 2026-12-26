class_name Enemy
extends Combatant
## An attacker walking from the right edge towards the base on the left.
## It stops while its attack behaviour has a target (a defender blocking the
## lane) and walks on once the way is clear.

signal reached_base(enemy: Enemy)

enum State { WALKING, ATTACKING, DEAD }

## Grid-local x at which an enemy counts as having crossed the whole lane.
const BASE_LINE_X := -10.0
const DEFAULT_CELL_WIDTH := 104.0

var data: EnemyData
var state: State = State.WALKING
## Set while an ability moves the enemy itself (a leap): no walking, no attacks.
var movement_locked := false

var _attacks: Array[AttackBehavior] = []
var _reached_base := false


## Must be called before the enemy enters the scene tree.
func setup(enemy_data: EnemyData, enemy_lane: int) -> void:
	data = enemy_data
	lane = enemy_lane


func get_stats() -> CombatantData:
	return data


func get_team() -> Team:
	return Team.ENEMIES


## Walking speed in pixels per second, after status effects.
func get_move_speed() -> float:
	var cell_width := combat.grid.cell_size.x if combat != null else DEFAULT_CELL_WIDTH
	return data.move_speed * cell_width * get_stat_multiplier(&"move_speed")


func can_act() -> bool:
	return super() and not movement_locked


## Pushes the enemy back towards the right (a last defence it survived).
## It may then reach the base again.
func knock_back(pixels: float) -> void:
	position.x += pixels
	_reached_base = false


func _ready() -> void:
	super()
	_attacks = get_behaviors()
	died.connect(func(_c: Combatant) -> void: state = State.DEAD)


func _physics_process(delta: float) -> void:
	if state == State.DEAD or _reached_base or movement_locked or not is_alive():
		return
	if _is_blocked():
		state = State.ATTACKING
		visual.walking = false
		return
	state = State.WALKING
	var speed := get_move_speed()
	visual.walking = speed > 0.0
	if speed > 0.0 and combat != null:
		visual.walk_rate = speed / combat.cells_to_pixels(1.0) * TAU * 1.6
	position.x -= speed * delta
	if combat != null and combat.lane_x(self) <= BASE_LINE_X:
		_reached_base = true
		reached_base.emit(self)


func _is_blocked() -> bool:
	for attack in _attacks:
		if attack.has_target():
			return true
	return false
