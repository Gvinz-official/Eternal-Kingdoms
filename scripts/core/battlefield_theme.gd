class_name BattlefieldTheme
extends Resource
## Visual settings of a battlefield (terrain type and decorations).
##
## Each territory/level can reference its own theme, so the same grid logic
## supports forests, mountains, swamps and so on.

@export var theme_id: StringName
## Look of the surroundings: "forest" (conifers, mushrooms, flowers),
## "hills" (red hills, dead trees, bones and thorns) or "wasteland" (ash
## plains, a volcano, war forges, charred stumps) or "plains" (farmland:
## windmills and haystacks, burning farms on the orc side).
@export_enum("forest", "hills", "wasteland", "plains", "mountains", "caves", "swamp", "frost", "citadel") var terrain_style: String = "forest"

@export_group("Field")
@export var lane_light: Color = Color(0.29, 0.47, 0.24)
@export var lane_dark: Color = Color(0.24, 0.40, 0.20)
## Thin line drawn between lanes to keep rows readable.
@export var lane_separator: Color = Color(0.12, 0.2, 0.1, 0.55)

@export_group("Surroundings")
@export var backdrop: Color = Color(0.07, 0.09, 0.08)
@export var treeline: Color = Color(0.05, 0.12, 0.09)
@export var base_ground: Color = Color(0.16, 0.22, 0.14)
@export var base_structure: Color = Color(0.36, 0.25, 0.16)
@export var base_glow: Color = Color(0.37, 0.88, 0.78)
@export var path_ground: Color = Color(0.27, 0.21, 0.15)
@export var enemy_glow: Color = Color(0.85, 0.22, 0.12)

@export_group("Light")
## Darkness of the cloud shadows drifting over the field (0 = none).
@export_range(0.0, 0.4) var cloud_shadow: float = 0.0
## Brightness of the slanted sun shafts from the upper left (0 = none).
@export_range(0.0, 0.3) var sun_rays: float = 0.0
## Warm wash of light in the upper-left corner.
@export_range(0.0, 0.3) var light_wash: float = 0.0
@export var light_color: Color = Color(1.0, 0.92, 0.7)

@export_group("Decorations")
@export var decoration_color: Color = Color(0.4, 0.6, 0.3)
@export var accent_decoration_color: Color = Color(0.85, 0.35, 0.45)
@export var decoration_seed: int = 1
@export_range(0, 200) var decoration_count: int = 48
