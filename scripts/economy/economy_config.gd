class_name EconomyConfig
extends Resource
## Battle economy of one faction. Every faction uses the same economy code
## (ResourceManager, pickups, producers); only this configuration differs.
## The battle resource resets at the start of each battle.

@export var resource_id: StringName = &"nature_energy"
## Localization key of the resource name.
@export var display_name: String = "RESOURCE_NATURE_ENERGY"
@export var starting_amount: int = 150
@export var max_amount: int = 9990

@export_group("Sky drops")
## Whether collectible resource falls from the sky during battle.
@export var sky_drops_enabled: bool = true
@export var sky_drop_amount: int = 25
@export var first_sky_drop_delay: float = 5.0
@export var sky_drop_interval_min: float = 9.0
@export var sky_drop_interval_max: float = 12.0
## Falling speed in pixels per second.
@export var sky_drop_fall_speed: float = 70.0

@export_group("Pickups")
## Seconds a landed pickup waits to be collected before it fades away.
@export var pickup_lifetime: float = 9.0
@export var pickup_color: Color = Color(0.45, 0.95, 0.6)
## How the resource looks: "gem" (nature energy) or "coin" (gold).
@export var pickup_style: StringName = &"gem"

@export_group("Second resource")
## A second battle resource (the dwarves' metal); empty id = none. It is
## only produced by units (no sky drops, no kill rewards).
@export var secondary_resource_id: StringName
@export var secondary_display_name: String
@export var secondary_starting_amount: int = 0
@export var secondary_max_amount: int = 9990
@export var secondary_color: Color = Color(0.7, 0.75, 0.82)
@export var secondary_style: StringName = &"ingot"

@export_group("Kill rewards")
## Share of EnemyData.reward granted as battle resource per kill
## (0 = this faction earns nothing from kills).
@export var kill_reward_multiplier: float = 0.0
## Share of a fallen defender's cost returned as battle resource (the
## undead harvest souls from their own dead too). Summons cost nothing.
@export_range(0.0, 1.0) var death_refund_ratio: float = 0.0


func has_secondary() -> bool:
	return secondary_resource_id != &""


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var label := String(resource_id) if resource_id != &"" else resource_path
	if resource_id == &"":
		errors.append("%s: resource_id is empty" % label)
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if starting_amount < 0 or starting_amount > max_amount:
		errors.append("%s: starting_amount must be within 0..max_amount" % label)
	if sky_drops_enabled:
		if sky_drop_amount <= 0:
			errors.append("%s: sky_drop_amount must be positive" % label)
		if sky_drop_interval_min <= 0.0 or sky_drop_interval_max < sky_drop_interval_min:
			errors.append("%s: invalid sky drop interval" % label)
		if sky_drop_fall_speed <= 0.0:
			errors.append("%s: sky_drop_fall_speed must be positive" % label)
	if pickup_lifetime <= 0.0:
		errors.append("%s: pickup_lifetime must be positive" % label)
	if not ResourceArt.STYLES.has(pickup_style):
		errors.append("%s: unknown pickup_style '%s'" % [label, pickup_style])
	if has_secondary():
		if secondary_display_name.is_empty():
			errors.append("%s: the second resource needs a display name" % label)
		if secondary_starting_amount < 0 or secondary_starting_amount > secondary_max_amount:
			errors.append("%s: secondary_starting_amount must be within 0..secondary_max_amount" % label)
		if not ResourceArt.STYLES.has(secondary_style):
			errors.append("%s: unknown secondary_style '%s'" % [label, secondary_style])
	if kill_reward_multiplier < 0.0:
		errors.append("%s: kill_reward_multiplier must not be negative" % label)
	return errors
