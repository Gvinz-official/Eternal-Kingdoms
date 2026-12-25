class_name FactionCard
extends Button
## A faction on the faction screen: colours, emblem, name, description and
## whether it can be played yet.

signal faction_chosen(faction: FactionData)

var faction: FactionData

@onready var _name_label: Label = $Margin/Items/Name
@onready var _desc_label: Label = $Margin/Items/Description
@onready var _status_label: Label = $Margin/Items/Status


func setup(faction_data: FactionData) -> void:
	faction = faction_data
	if is_node_ready():
		_refresh()


func _ready() -> void:
	pressed.connect(func() -> void: faction_chosen.emit(faction))
	_refresh()


func _refresh() -> void:
	if faction == null:
		return
	_name_label.text = faction.display_name
	_desc_label.text = faction.description
	disabled = not faction.is_playable
	var won := ProgressionManager.get_faction_completed_count(faction.faction_id)
	if not faction.is_playable:
		_status_label.text = "FACTION_ENEMY_ONLY"
	elif won > 0:
		_status_label.text = tr("FACTION_PROGRESS") % won
	else:
		_status_label.text = "FACTION_PLAYABLE"
	_status_label.add_theme_color_override(&"font_color",
		faction.accent_color if faction.is_playable else Color(0.7, 0.6, 0.6))
	modulate = Color.WHITE if faction.is_playable else Color(0.7, 0.7, 0.75)
	queue_redraw()


func _draw() -> void:
	if faction == null:
		return
	# Banner: the faction's colours, a hill and three of its warriors.
	var banner := Rect2(Vector2(12, 12), Vector2(size.x - 24, 150))
	var top := faction.primary_color.darkened(0.2)
	var bottom := faction.primary_color.darkened(0.7)
	draw_polygon(PackedVector2Array([banner.position, Vector2(banner.end.x, banner.position.y), banner.end,
		Vector2(banner.position.x, banner.end.y)]), PackedColorArray([top, top, bottom, bottom]))
	ArtKit.glow(self, banner.get_center() + Vector2(0, -10), 90.0, faction.accent_color, 0.7)
	var hill := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		hill.append(Vector2(banner.position.x + banner.size.x * t, banner.end.y - 22.0 - sin(t * PI) * 16.0))
	hill.append(banner.end)
	hill.append(Vector2(banner.position.x, banner.end.y))
	ArtKit.fill(self, hill, faction.primary_color.darkened(0.55))
	var heroes := _heroes()
	var slots := [Vector2(-62, 0), Vector2(62, 0), Vector2(0, 8)]
	var scales := [0.95, 0.95, 1.15]
	for i in heroes.size():
		var hero: CombatantData = heroes[i]
		var feet := Vector2(banner.get_center().x, banner.end.y - 18.0) + (slots[i] as Vector2)
		PlaceholderArt.draw_shadow(self, feet, PlaceholderArt.shadow_radius(hero.placeholder_style) * scales[i])
		PlaceholderArt.draw_figure(self, hero.placeholder_style, feet, scales[i], hero.placeholder_tint,
			hero.placeholder_accent)
	draw_rect(Rect2(banner.position, Vector2(banner.size.x, 6)), faction.secondary_color)
	draw_rect(banner, ArtKit.INK, false, 2.0)


## Up to three warriors that show what the faction fields: its units when
## playable, else the army it attacks with.
func _heroes() -> Array:
	var pool: Array = faction.units.filter(func(u: UnitData) -> bool: return u.placeholder_style != &"elf_grove_guardian") \
		if not faction.units.is_empty() else faction.enemies
	if pool.is_empty():
		return []
	var picks := [pool[mini(1, pool.size() - 1)], pool[mini(2, pool.size() - 1)], pool[0]]
	if pool.size() > 6:
		picks = [pool[1], pool[5], pool[6]] if faction.units.is_empty() else [pool[1], pool[2], pool[pool.size() - 1]]
	return picks
