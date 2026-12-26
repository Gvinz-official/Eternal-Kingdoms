class_name PlaceholderArt
extends RefCounted
## Original procedural placeholder art drawn with CanvasItem primitives.
##
## Entry point used by battlefield units, card portraits and placement
## previews until final sprites exist, so every placeholder shares one
## consistent cartoon style and correct proportions. Works on both Node2D
## and Control canvas items. Defenders face right, enemies face left.
## The drawings themselves live in scripts/utilities/art/ (one file per
## family, sharing the ArtKit toolkit).

## Height of a standard figure at scale 1.0, in pixels.
const FIGURE_HEIGHT := 84.0

const OUTLINE := ArtKit.INK
const WOOD := Color(0.5, 0.33, 0.18)
const STEEL := Color(0.66, 0.68, 0.73)
const BONE := Color(0.96, 0.93, 0.82)
const GOLD := Color(0.98, 0.78, 0.28)

const ELF_VARIANTS := {
	&"elf_caster": &"caster", &"elf_rune_mage": &"rune_mage", &"elf_frost_seer": &"frost",
	&"elf_sun_priestess": &"sun", &"elf_summoner": &"summoner", &"elf_moon_seer": &"moon",
	&"elf_archmage": &"archmage",
}
const HUMAN_VARIANTS := {
	&"human_collector": &"collector", &"human_archer": &"archer", &"human_crossbowman": &"crossbowman",
	&"human_shieldbearer": &"shieldbearer", &"human_swordsman": &"swordsman",
	&"human_standard_bearer": &"standard_bearer", &"human_paladin": &"paladin", &"human_knight": &"knight",
}
const UNDEAD_VARIANTS := {
	&"undead_gravedigger": &"gravedigger", &"undead_skeleton_archer": &"skeleton_archer",
	&"undead_skeleton_warrior": &"skeleton_warrior", &"undead_ghoul": &"ghoul",
	&"undead_necromancer": &"necromancer", &"undead_banshee": &"banshee", &"undead_bone_golem": &"bone_golem",
	&"undead_lich": &"lich",
}
const GOBLIN_VARIANTS := {
	&"goblin_scavenger": &"scavenger", &"goblin_slinger": &"slinger", &"goblin_alchemist": &"alchemist",
	&"goblin_tinker": &"tinker",
}
const DWARF_VARIANTS := {
	&"dwarf_prospector": &"prospector", &"dwarf_miner": &"miner", &"dwarf_thunderer": &"thunderer",
	&"dwarf_ironbreaker": &"ironbreaker", &"dwarf_engineer": &"engineer", &"dwarf_runesmith": &"runesmith",
	&"dwarf_flamethrower": &"flamethrower", &"dwarf_cannon": &"cannon",
}
const ORC_VARIANTS := {
	&"orc_warrior": &"warrior", &"orc_shieldbearer": &"shieldbearer", &"orc_berserker": &"berserker",
	&"orc_shaman": &"shaman", &"orc_axe_thrower": &"axe_thrower", &"orc_drummer": &"drummer",
	&"orc_brute": &"brute", &"orc_chieftain": &"chieftain", &"orc_blood_warlock": &"warlock",
	&"orc_forge_lord": &"forge_lord", &"orc_rockbreaker": &"rockbreaker", &"orc_fume_master": &"fume_master",
	&"orc_barrow_reaver": &"barrow_reaver", &"orc_frost_chieftain": &"frost_chieftain", &"orc_overlord": &"overlord",
}


## Draws a figure of the given [param style] with its feet at [param feet].
## [param broken] hides breakable gear (a shield that was destroyed).
static func draw_figure(ci: CanvasItem, style: StringName, feet: Vector2, s: float,
		tint: Color, accent: Color, alpha := 1.0, broken := false) -> void:
	if ELF_VARIANTS.has(style):
		ElfArt.draw(ci, feet, s, tint, accent, alpha, ELF_VARIANTS[style])
	elif HUMAN_VARIANTS.has(style):
		HumanArt.draw(ci, feet, s, tint, accent, alpha, HUMAN_VARIANTS[style])
	elif DWARF_VARIANTS.has(style):
		DwarfArt.draw(ci, feet, s, tint, accent, alpha, DWARF_VARIANTS[style])
	elif GOBLIN_VARIANTS.has(style):
		GoblinArt.draw(ci, feet, s, tint, accent, alpha, GOBLIN_VARIANTS[style])
	elif UNDEAD_VARIANTS.has(style):
		UndeadArt.draw(ci, feet, s, tint, accent, alpha, UNDEAD_VARIANTS[style])
	elif ORC_VARIANTS.has(style):
		OrcArt.draw(ci, feet, s, tint, accent, alpha, ORC_VARIANTS[style], broken)
	else:
		match style:
			&"elf_grove_guardian":
				BeastArt.draw_grove_guardian(ci, feet, s, tint, accent, alpha)
			&"spirit_wolf":
				BeastArt.draw_spirit_wolf(ci, feet, s, tint, accent, alpha)
			&"orc_wolf_rider":
				OrcArt.draw_wolf_rider(ci, feet, s, tint, accent, alpha)
			&"orc_pack_warlord":
				OrcArt.draw_pack_warlord(ci, feet, s, tint, accent, alpha)
			&"dwarf_barricade":
				DwarfArt.draw_barricade(ci, feet, s, tint, accent, alpha)
			&"goblin_snap_trap":
				GoblinArt.draw_snap_trap(ci, feet, s, tint, accent, alpha)
			&"goblin_spike_pit":
				GoblinArt.draw_spike_pit(ci, feet, s, tint, accent, alpha)
			&"goblin_powder_keg":
				GoblinArt.draw_powder_keg(ci, feet, s, tint, accent, alpha)
			&"goblin_junk_wall":
				GoblinArt.draw_junk_wall(ci, feet, s, tint, accent, alpha)
			_:
				ElfArt.draw(ci, feet, s, tint, accent, alpha, &"caster")


## Shadow radius matching [method draw_figure] for a style (at scale 1).
static func shadow_radius(style: StringName) -> float:
	match style:
		&"orc_wolf_rider", &"orc_pack_warlord":
			return 44.0
		&"elf_grove_guardian", &"orc_brute", &"orc_chieftain", &"orc_blood_warlock", &"orc_forge_lord", \
				&"orc_rockbreaker", &"orc_fume_master", &"orc_barrow_reaver", &"orc_frost_chieftain", &"orc_overlord":
			return 38.0
		&"spirit_wolf":
			return 32.0
		&"human_knight", &"human_shieldbearer", &"dwarf_ironbreaker", &"dwarf_barricade", &"dwarf_cannon", &"undead_bone_golem":
			return 30.0
	return 34.0 if ORC_VARIANTS.has(style) else 27.0


## Soft elliptical shadow under a figure (a darker core in a lighter rim).
static func draw_shadow(ci: CanvasItem, feet: Vector2, radius: float, alpha := 0.35) -> void:
	ci.draw_set_transform(feet + Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, radius * 1.15, Color(0, 0, 0, alpha * 0.45))
	ci.draw_circle(Vector2.ZERO, radius * 0.85, Color(0, 0, 0, alpha))
	ci.draw_set_transform(Vector2.ZERO)
