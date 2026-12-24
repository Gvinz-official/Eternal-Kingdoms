class_name AreaAbilityData
extends AbilityData
## Shared settings of abilities that act on an area around their owner
## (healing, auras): neighbouring lanes and a distance along the lane.

## Interval between pulses, in seconds.
@export var interval: float = 3.0
## Delay before the first pulse.
@export var first_delay: float = 1.0
## How many lanes up and down are covered (0 = own lane only).
@export_range(0, 4) var lane_radius: int = 1
## Distance along the lane, in cells, in both directions.
@export var cell_radius: float = 1.5


func validate_area(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if interval <= 0.0:
		errors.append("%s: interval must be positive" % label)
	if first_delay < 0.0 or cell_radius < 0.0:
		errors.append("%s: area values must not be negative" % label)
	return errors
