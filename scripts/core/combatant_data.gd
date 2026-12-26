class_name CombatantData
extends Resource
## Stats shared by everything that fights: player defenders ([UnitData]) and
## enemies ([EnemyData]). Text fields hold localization keys.

const DAMAGE_TYPES: Array[StringName] = [&"physical", &"magic"]
## Procedural placeholder styles known to [PlaceholderArt].
const PLACEHOLDER_STYLES: Array[StringName] = [
	&"elf_caster", &"elf_rune_mage", &"elf_frost_seer", &"elf_sun_priestess",
	&"elf_grove_guardian", &"elf_summoner", &"elf_moon_seer", &"elf_archmage", &"spirit_wolf",
	&"human_collector", &"human_archer", &"human_crossbowman", &"human_shieldbearer", &"human_swordsman",
	&"human_standard_bearer", &"human_paladin", &"human_knight",
	&"dwarf_prospector", &"dwarf_miner", &"dwarf_thunderer", &"dwarf_ironbreaker", &"dwarf_engineer",
	&"dwarf_runesmith", &"dwarf_flamethrower", &"dwarf_cannon", &"dwarf_barricade",
	&"goblin_scavenger", &"goblin_slinger", &"goblin_alchemist", &"goblin_tinker",
	&"goblin_snap_trap", &"goblin_spike_pit", &"goblin_powder_keg", &"goblin_junk_wall",
	&"undead_gravedigger", &"undead_skeleton_archer", &"undead_skeleton_warrior", &"undead_ghoul",
	&"undead_necromancer", &"undead_banshee", &"undead_bone_golem", &"undead_lich",
	&"orc_warrior", &"orc_shieldbearer", &"orc_wolf_rider", &"orc_berserker",
	&"orc_shaman", &"orc_axe_thrower", &"orc_drummer", &"orc_brute", &"orc_chieftain", &"orc_blood_warlock", &"orc_forge_lord", &"orc_pack_warlord", &"orc_rockbreaker", &"orc_fume_master", &"orc_barrow_reaver", &"orc_frost_chieftain", &"orc_overlord",
]

## Localization key of the name.
@export var display_name: String
## Localization key of the description.
@export_multiline var description: String

@export_group("Combat")
@export var health: float = 100.0
## Damage of one attack before mitigation.
@export var damage: float = 10.0
## Attacks per second. 0 means the combatant does not attack.
@export var attack_speed: float = 1.0
## Attack range measured in grid cells.
@export var attack_range: float = 5.0
@export var damage_type: StringName = &"physical"
@export_range(0.0, 1.0) var crit_chance: float = 0.0
@export var crit_multiplier: float = 1.5

@export_group("Defence")
## Reduces physical damage by armor / (armor + 100).
@export var armor: float = 0.0
## Reduces magic damage by magic_resist / (magic_resist + 100).
@export var magic_resist: float = 0.0

@export_group("Abilities")
## Short id of the signature ability (used by descriptions and balance docs).
@export var special_ability: StringName
## Abilities turned into components when the combatant spawns.
@export var abilities: Array[AbilityData] = []

@export_group("Presentation")
@export var icon: Texture2D
@export var character_scene: PackedScene
## Placeholder art used while final sprites are not available.
@export var placeholder_style: StringName = &"elf_caster"
@export var placeholder_tint: Color = Color(0.3, 0.65, 0.4)
@export var placeholder_accent: Color = Color(0.95, 0.8, 0.35)
## Size of the figure; bosses are drawn larger than one cell.
@export var placeholder_scale: float = 1.0
## Sound its attacks make when they land (a rifle's crack, a trap's snap);
## empty = the generic hit sound for the damage type.
@export var hit_sound: StringName
## Sound it makes when it appears on the field (empty = the generic one).
@export var place_sound: StringName


## Checks the shared fields; subclasses add their own checks.
func validate_common(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if health <= 0.0:
		errors.append("%s: health must be positive" % label)
	if damage < 0.0:
		errors.append("%s: damage must not be negative" % label)
	if attack_speed < 0.0:
		errors.append("%s: attack_speed must not be negative" % label)
	if attack_range < 0.0:
		errors.append("%s: attack_range must not be negative" % label)
	if not DAMAGE_TYPES.has(damage_type):
		errors.append("%s: unknown damage_type '%s'" % [label, damage_type])
	if crit_chance < 0.0 or crit_chance > 1.0:
		errors.append("%s: crit_chance must be within 0..1" % label)
	if crit_multiplier < 1.0:
		errors.append("%s: crit_multiplier must be at least 1" % label)
	if armor < 0.0 or magic_resist < 0.0:
		errors.append("%s: armor and magic_resist must not be negative" % label)
	if not PLACEHOLDER_STYLES.has(placeholder_style):
		errors.append("%s: unknown placeholder_style '%s'" % [label, placeholder_style])
	if character_scene == null:
		errors.append("%s: character_scene is not set" % label)
	if placeholder_scale <= 0.0:
		errors.append("%s: placeholder_scale must be positive" % label)
	for sound in [hit_sound, place_sound]:
		if sound != &"" and not SoundLibrary.SOUNDS.has(sound):
			errors.append("%s: unknown sound '%s'" % [label, sound])
	for ability in abilities:
		if ability == null:
			errors.append("%s: empty ability slot" % label)
		else:
			errors.append_array(ability.validate(label))
	return errors
