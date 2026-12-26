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

## Active status effects; created for every combatant on spawn.
var status: StatusEffects

var _dying := false

@onready var health: HealthComponent = $HealthComponent
@onready var visual: PlaceholderFigure = $Visual


## Static stats of this combatant. Implemented by subclasses.
func get_stats() -> CombatantData:
	return null


func get_team() -> Team:
	return Team.DEFENDERS


func get_armor() -> float:
	var bonus := status.get_armor_bonus() if status != null else 0.0
	return maxf(0.0, get_stats().armor + bonus)


## Combined multiplier of status effects for move_speed, attack_speed or damage.
func get_stat_multiplier(stat: StringName) -> float:
	return status.get_multiplier(stat) if status != null else 1.0


## False while the combatant is busy with something that forbids attacking
## (e.g. jumping). Stuns work through the attack_speed multiplier instead.
func can_act() -> bool:
	return is_alive()


## Lets components absorb damage (shields). Returns the damage that remains.
func absorb_damage(amount: float) -> float:
	var remaining := amount
	for component in get_components():
		remaining = component.absorb_damage(remaining)
		if remaining <= 0.0:
			return 0.0
	return remaining


## Ends the combatant without a hit (expired summons, dismissals).
## Hidden from enemies (a trap): they neither stop at it nor target it.
## Set by the Trap component.
var concealed := false


func is_concealed() -> bool:
	return concealed


func kill() -> void:
	if is_alive():
		health.take_damage(health.current_health)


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
		if stats.placeholder_scale != 1.0:
			bar.position.y = visual.position.y \
				- PlaceholderArt.FIGURE_HEIGHT * stats.placeholder_scale - 18.0
	status = StatusEffects.new()
	status.name = "StatusEffects"
	add_child(status)
	for ability in stats.abilities:
		var component := ability.create_component()
		if component != null:
			component.name = ability.get_script().get_global_name()
			add_child(component, true)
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
	visual.walking = false
	tween.tween_property(visual, "modulate:a", 0.0, DEATH_DURATION).set_ease(Tween.EASE_IN)
	if get_team() == Team.ENEMIES:
		# Orcs topple backwards and sink.
		tween.tween_property(visual, "rotation", 1.15, DEATH_DURATION * 0.7) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(visual, "position:y", visual.position.y + 8.0, DEATH_DURATION)
	else:
		tween.tween_property(visual, "scale", Vector2(1.25, 0.2), DEATH_DURATION) \
			.set_ease(Tween.EASE_IN)
	if combat != null:
		combat.spawn_effect(VisualEffect.Kind.BURST, global_position + Vector2(0, -10),
			Color(0.75, 0.7, 0.6), 26.0)
	tween.chain().tween_callback(queue_free)
