class_name BaseManager
extends Node2D
## BaseManager: the player's base and its one-use last defence per lane.
## An enemy reaching the base triggers that lane's defence; if it was already
## used, the base is breached (defeat).

signal last_defense_activated(lane: int)
signal base_breached(enemy: Enemy)

## Grid-local x where the last defences wait, inside the base zone.
const DEFENSE_X := -72.0

@export var grid: GridManager
@export var combat: CombatManager

var _defenses: Array[LastDefense] = []


## [param bonuses] carries the bought base upgrades (null: none).
func setup(faction: FactionData, bonuses: BaseBonuses = null) -> void:
	for defense in _defenses:
		defense.queue_free()
	_defenses.clear()
	for lane in GridManager.ROWS:
		var defense := LastDefense.new()
		defense.name = "LastDefense%d" % lane
		defense.lane = lane
		defense.speed = faction.last_defense_speed
		defense.color = faction.last_defense_color
		defense.style = faction.last_defense_style
		if bonuses != null:
			defense.boss_damage_bonus = bonuses.last_defense_boss_damage
		defense.combat = combat
		defense.position = to_local(grid.to_global(Vector2(DEFENSE_X, grid.get_lane_y(lane))))
		defense.activated.connect(last_defense_activated.emit)
		add_child(defense)
		_defenses.append(defense)


func get_defense(lane: int) -> LastDefense:
	return _defenses[lane] if lane >= 0 and lane < _defenses.size() else null


func is_defense_ready(lane: int) -> bool:
	var defense := get_defense(lane)
	return defense != null and defense.is_ready()


func get_ready_count() -> int:
	return _defenses.filter(func(d: LastDefense) -> bool: return d.is_ready()).size()


## Called when an enemy crosses the whole lane. Returns true if the lane's
## defence dealt with it, false if the base was breached.
func handle_enemy_at_base(enemy: Enemy) -> bool:
	var defense := get_defense(enemy.lane)
	if defense != null:
		match defense.state:
			LastDefense.State.READY:
				defense.activate()
				return true
			LastDefense.State.ACTIVE:
				# Still ahead of the sweep front: the defence will catch it.
				if combat.lane_x(enemy) > combat.lane_x(defense):
					return true
	base_breached.emit(enemy)
	return false
