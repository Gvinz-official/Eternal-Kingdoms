class_name Combatant
extends Node2D
## Base for everything that fights on the field (defenders and enemies).
##
## Holds lane, health and presentation, registers itself with the
## CombatManager and hosts behaviour components ([CombatantComponent] children).
## Combat rules live in CombatManager and in the behaviours, not here.

signal died(combatant: Combatant)
signal damaged(info: DamageInfo)

enum Team { DEFENDERS, ENEMIES }

const DEATH_DURATION := 0.35

## Lane (grid row) the combatant fights in.
var lane: int = -1
## Injected by the manager that spawns the combatant; may be null in tests.
var combat: CombatManager

var _dying := false

@onready var health: HealthComponent = $HealthComponent
@onready var visual: PlaceholderFigure = $Visual


## Static stats of this combatant. Implemented by subclasses.
func get_stats() -> CombatantData:
	return null


func get_team() -> Team:
	return Team.DEFENDERS


func get_armor() -> float:
	return get_stats().armor


func get_magic_resist() -> float:
	return get_stats().magic_resist


func is_alive() -> bool:
	return is_inside_tree() and not _dying and not health.is_dead


func get_components() -> Array[CombatantComponent]:
	var result: Array[CombatantComponent] = []
	for child in get_children():
		if child is CombatantComponent:
			result.append(child)
	return result


func get_behaviors() -> Array[AttackBehavior]:
	var result: Array[AttackBehavior] = []
	for child in get_children():
		if child is AttackBehavior:
			result.append(child)
	return result


func _ready() -> void:
	var stats := get_stats()
	assert(stats != null, "%s: setup() must be called before adding to the tree" % name)
	health.reset(stats.health)
	health.died.connect(_on_health_died)
	visual.apply_stats(stats)
	var bar := get_node_or_null("HealthBar") as HealthBar
	if bar != null:
		bar.bind(health)
	for component in get_components():
		component.configure(stats)
	if combat != null:
		combat.register(self)


## Called by CombatManager after a hit was applied.
func notify_damaged(info: DamageInfo) -> void:
	damaged.emit(info)
	if not info.killed:
		visual.play_hit()


func _on_health_died() -> void:
	_dying = true
	for component in get_components():
		component.stop()
	died.emit(self)
	# The combatant is already out of the fight; the fade is only cosmetic.
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(visual, "modulate:a", 0.0, DEATH_DURATION)
	tween.tween_property(visual, "scale", Vector2(1.25, 0.2), DEATH_DURATION) \
		.set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
