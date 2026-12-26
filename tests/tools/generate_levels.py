# Generates resources/levels/<territory>/<territory>_N.tres from compact tables
# (Border Marches, Blood Hills, Ashen Wastes and the fronts of the dwarves, goblins
# and undead; the Forest Edge levels are edited by hand).
# Run from anywhere: python3 tests/tools/generate_levels.py
# Edit a table (waves, rocks, fissures, rewards), regenerate, then run the
# tests and tests/tools/balance_report.gd -- --territory=<territory>.
import os
LEVEL_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "resources", "levels")
ENEMIES = {
    "warrior": "orc_warrior", "shield": "orc_shieldbearer", "wolf": "orc_wolf_rider",
    "axe": "orc_axe_thrower", "berserker": "orc_berserker", "shaman": "orc_shaman",
    "drummer": "orc_drummer", "brute": "orc_brute", "warlock": "bosses/orc_blood_warlock",
    "forge_lord": "bosses/orc_forge_lord", "pack_warlord": "bosses/orc_pack_warlord", "rockbreaker": "bosses/orc_rockbreaker",
    "fume_master": "bosses/orc_fume_master", "barrow_reaver": "bosses/orc_barrow_reaver",
    "frost_chieftain": "bosses/orc_frost_chieftain", "overlord": "bosses/orc_overlord",
}
# wave = (delay_before, big, [(enemy, count, start, interval, lanes?)])
BLOOD_HILLS = {
    1: dict(type="normal", gold=90, marks=1, rocks=[(4, 1), (6, 3)], waves=[
        (25, False, [("warrior", 3, 0, 7), ("axe", 1, 12, 1)]),
        (12, False, [("berserker", 2, 0, 6), ("warrior", 2, 4, 5), ("axe", 1, 8, 1)]),
        (12, False, [("shield", 2, 0, 5), ("berserker", 2, 3, 5), ("shaman", 1, 8, 1)]),
        (15, True, [("warrior", 6, 0, 2), ("berserker", 3, 3, 3), ("axe", 2, 6, 4), ("shield", 2, 2, 5)]),
        (15, True, [("warrior", 7, 0, 1.6), ("berserker", 4, 3, 3), ("axe", 3, 6, 3), ("shaman", 2, 8, 5), ("brute", 1, 10, 1)]),
    ]),
    2: dict(type="normal", gold=100, marks=1, rocks=[(3, 0), (5, 2), (3, 4)], waves=[
        (25, False, [("warrior", 3, 0, 7), ("wolf", 1, 14, 1)]),
        (12, False, [("wolf", 2, 0, 6), ("shield", 2, 4, 5)]),
        (12, False, [("shield", 3, 0, 4), ("shaman", 2, 4, 6), ("axe", 2, 6, 5)]),
        (15, True, [("wolf", 4, 0, 3), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("axe", 2, 8, 4)]),
        (15, True, [("shield", 4, 0, 3), ("wolf", 4, 4, 3), ("warrior", 6, 2, 1.8), ("shaman", 2, 8, 5), ("brute", 1, 12, 1)]),
    ]),
    3: dict(type="challenge", gold=130, marks=2, rocks=[(2, 2), (6, 1), (6, 3), (4, 0)], waves=[
        (25, False, [("warrior", 3, 0, 6), ("drummer", 1, 10, 1)]),
        (12, False, [("brute", 1, 0, 1), ("warrior", 3, 3, 4), ("drummer", 1, 6, 1)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 2, 1), ("brute", 1, 8, 1), ("axe", 2, 6, 5)]),
        (15, True, [("brute", 2, 0, 7), ("warrior", 6, 2, 2), ("drummer", 2, 3, 6), ("shaman", 2, 6, 5)]),
        (15, True, [("brute", 3, 0, 6), ("berserker", 4, 3, 3), ("drummer", 2, 4, 6), ("warrior", 6, 1, 1.8), ("axe", 3, 8, 3)]),
    ]),
    4: dict(type="assault", gold=140, marks=2, rocks=[(4, 0), (4, 4), (7, 2)], waves=[
        (25, False, [("warrior", 4, 0, 6), ("shield", 1, 14, 1)]),
        (12, False, [("wolf", 3, 0, 4), ("berserker", 2, 6, 5)]),
        (12, True, [("warrior", 6, 0, 2), ("shield", 2, 2, 5), ("drummer", 1, 4, 1), ("axe", 2, 6, 4)]),
        (15, True, [("berserker", 5, 0, 2.5), ("wolf", 3, 4, 3), ("shaman", 2, 6, 5), ("brute", 2, 8, 7)]),
        (15, True, [("warrior", 9, 0, 1.4), ("shield", 4, 2, 3), ("berserker", 4, 5, 3), ("drummer", 2, 4, 6), ("axe", 3, 8, 3), ("brute", 2, 10, 7)]),
    ]),
    5: dict(type="boss", gold=200, marks=3, rocks=[(5, 1), (5, 3)], waves=[
        (25, False, [("warrior", 3, 0, 7), ("axe", 1, 16, 1)]),
        (15, False, [("shield", 2, 0, 6), ("shaman", 1, 6, 1), ("wolf", 2, 8, 5)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("brute", 2, 0, 8), ("warrior", 6, 2, 2), ("shaman", 2, 6, 5), ("wolf", 2, 9, 3)]),
        (18, True, [("warrior", 6, 0, 2.5), ("warlock", 1, 6, 1, [2]), ("shield", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}

# Ashen Wastes: lava fissures erupt every FISSURE_INTERVAL s (burning both sides).
ASHEN_WASTES = {
    1: dict(type="normal", gold=110, marks=1, rocks=[(6, 0)], fissures=[(3, 1), (5, 3)], waves=[
        (25, False, [("warrior", 3, 0, 6), ("berserker", 1, 12, 1)]),
        (12, False, [("shield", 2, 0, 5), ("axe", 2, 3, 5), ("warrior", 2, 6, 4)]),
        (12, False, [("berserker", 3, 0, 4), ("shaman", 1, 5, 1), ("wolf", 2, 7, 4)]),
        (15, True, [("warrior", 7, 0, 1.8), ("brute", 1, 4, 1), ("axe", 3, 5, 3), ("shield", 2, 2, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("berserker", 4, 3, 3), ("brute", 2, 6, 6), ("shaman", 2, 8, 5), ("drummer", 1, 10, 1)]),
    ]),
    2: dict(type="normal", gold=120, marks=1, rocks=[], fissures=[(2, 0), (4, 2), (2, 4), (6, 1), (6, 3)], waves=[
        (25, False, [("warrior", 4, 0, 6), ("wolf", 1, 14, 1)]),
        (12, False, [("wolf", 3, 0, 4), ("shield", 2, 4, 5)]),
        (12, False, [("shield", 3, 0, 4), ("shaman", 2, 4, 6), ("axe", 2, 6, 5), ("berserker", 2, 8, 4)]),
        (15, True, [("wolf", 3, 0, 3), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("brute", 1, 8, 1)]),
        (15, True, [("shield", 3, 0, 3), ("wolf", 3, 4, 3), ("warrior", 6, 2, 1.6), ("drummer", 2, 6, 6), ("brute", 1, 10, 6)]),
    ]),
    3: dict(type="challenge", gold=150, marks=2, rocks=[(7, 1), (7, 3)], fissures=[(1, 2), (3, 0), (3, 4), (5, 2)], waves=[
        (25, False, [("warrior", 3, 0, 6), ("drummer", 1, 10, 1), ("berserker", 1, 14, 1)]),
        (12, False, [("brute", 1, 0, 1), ("berserker", 3, 3, 4), ("drummer", 1, 6, 1)]),
        (12, False, [("berserker", 4, 0, 3), ("brute", 2, 4, 6), ("axe", 2, 6, 5), ("shaman", 1, 8, 1)]),
        (15, True, [("brute", 3, 0, 6), ("warrior", 6, 2, 2), ("drummer", 2, 3, 6), ("shaman", 2, 6, 5)]),
        (15, True, [("brute", 3, 0, 5), ("berserker", 5, 3, 2.5), ("drummer", 2, 4, 6), ("warrior", 7, 1, 1.6), ("axe", 3, 8, 3)]),
    ]),
    4: dict(type="assault", gold=160, marks=2, rocks=[(2, 2)], fissures=[(4, 1), (4, 3), (6, 2)], waves=[
        (25, False, [("warrior", 4, 0, 5), ("shield", 2, 12, 4)]),
        (12, False, [("wolf", 3, 0, 4), ("berserker", 3, 5, 4)]),
        (12, True, [("warrior", 7, 0, 1.8), ("shield", 3, 2, 4), ("drummer", 1, 4, 1), ("axe", 3, 6, 4)]),
        (15, True, [("berserker", 5, 0, 2.5), ("wolf", 4, 4, 3), ("shaman", 2, 6, 5), ("brute", 2, 8, 6)]),
        (15, True, [("warrior", 10, 0, 1.3), ("shield", 4, 2, 3), ("berserker", 5, 5, 2.5), ("drummer", 2, 4, 6), ("axe", 3, 8, 3), ("brute", 3, 10, 6)]),
    ]),
    5: dict(type="boss", gold=250, marks=4, rocks=[(6, 1), (6, 3)], fissures=[(3, 2), (5, 0), (5, 4)], waves=[
        (25, False, [("warrior", 4, 0, 7), ("axe", 1, 18, 1)]),
        (15, False, [("shield", 2, 0, 5), ("shaman", 1, 6, 1), ("wolf", 2, 8, 5)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("brute", 1, 8, 1)]),
        (15, True, [("brute", 2, 0, 7), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("wolf", 3, 9, 3)]),
        (18, True, [("warrior", 6, 0, 2.5), ("forge_lord", 1, 6, 1, [2]), ("shield", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}
# Border Marches: the humans' first front. Wheat fields (fertile cells) make
# economy units produce more; wolf riders raid the farms. Unlocks: human units.
BORDER_MARCHES = {
    1: dict(type="normal", gold=50, marks=0, rocks=[], fertile=[(0, 1), (0, 3), (1, 2)], unlocks=["humans/swordsman"], waves=[
        (20, False, [("warrior", 2, 0, 10)]),
        (12, False, [("warrior", 3, 0, 7), ("wolf", 1, 10, 1)]),
        (12, False, [("warrior", 4, 0, 5), ("shield", 1, 8, 1)]),
        (15, True, [("warrior", 6, 0, 2.5), ("wolf", 2, 6, 4), ("shield", 1, 4, 1)]),
        (15, True, [("warrior", 8, 0, 2.0), ("wolf", 3, 5, 3), ("shield", 2, 3, 4)]),
    ]),
    2: dict(type="normal", gold=60, marks=0, rocks=[(5, 0)], fertile=[(0, 0), (1, 2), (0, 4)], unlocks=["humans/shieldbearer"], waves=[
        (20, False, [("warrior", 3, 0, 8)]),
        (12, False, [("wolf", 3, 0, 5), ("warrior", 2, 4, 6)]),
        (12, False, [("shield", 2, 0, 6), ("wolf", 2, 4, 5), ("axe", 1, 10, 1)]),
        (15, True, [("warrior", 5, 0, 2), ("wolf", 4, 3, 3), ("shield", 2, 2, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("wolf", 5, 4, 2.5), ("shield", 3, 3, 4), ("axe", 2, 8, 4)]),
    ]),
    3: dict(type="challenge", gold=80, marks=1, rocks=[(6, 1), (6, 3)], fertile=[(0, 2), (1, 0), (1, 4), (2, 2)],
        unlocks=["humans/crossbowman", "humans/standard_bearer"], waves=[
        (25, False, [("warrior", 3, 0, 6), ("drummer", 1, 10, 1)]),
        (12, False, [("wolf", 3, 0, 4), ("berserker", 2, 4, 6)]),
        (12, False, [("shield", 3, 0, 4), ("wolf", 2, 4, 5), ("drummer", 1, 6, 1), ("axe", 2, 8, 5)]),
        (15, True, [("wolf", 5, 0, 2.5), ("warrior", 5, 2, 2), ("drummer", 1, 4, 1), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 7, 0, 1.8), ("wolf", 5, 3, 2.5), ("berserker", 3, 5, 3), ("drummer", 2, 4, 6), ("axe", 2, 8, 4)]),
    ]),
    4: dict(type="assault", gold=100, marks=1, rocks=[(4, 2)], fertile=[(0, 1), (0, 3), (2, 0), (2, 4)],
        unlocks=["humans/paladin", "humans/royal_knight"], waves=[
        (25, False, [("warrior", 3, 0, 7), ("wolf", 2, 10, 5)]),
        (12, False, [("shield", 3, 0, 5), ("brute", 1, 8, 1)]),
        (12, True, [("wolf", 5, 0, 2.5), ("warrior", 4, 2, 3), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("brute", 2, 4, 8), ("wolf", 4, 6, 3), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("wolf", 6, 3, 2), ("brute", 2, 5, 7), ("drummer", 2, 4, 6), ("shield", 3, 2, 4)]),
    ]),
    5: dict(type="boss", gold=150, marks=2, rocks=[], fertile=[(0, 0), (0, 2), (0, 4), (1, 1), (1, 3)], unlocks=[], waves=[
        (25, False, [("warrior", 2, 0, 9), ("wolf", 1, 18, 1)]),
        (15, False, [("wolf", 3, 0, 5), ("shield", 2, 6, 6)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("wolf", 4, 0, 3), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("brute", 1, 9, 1)]),
        (18, True, [("warrior", 6, 0, 2.5), ("pack_warlord", 1, 6, 1, [2]), ("wolf", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}
# Stone Pass: the dwarves' first front, a narrow mountain pass. Boulders
# block cells; rich ore veins (fertile cells) make miners dig more.
STONE_PASS = {
    1: dict(type="normal", gold=50, marks=0, rocks=[(5, 0), (5, 4)], fertile=[(0, 1), (0, 3)], unlocks=["dwarves/ironbreaker"], waves=[
        (20, False, [("warrior", 2, 0, 10)]),
        (12, False, [("warrior", 3, 0, 7), ("shield", 1, 10, 1)]),
        (12, False, [("warrior", 4, 0, 5), ("axe", 1, 8, 1)]),
        (15, True, [("warrior", 6, 0, 2.5), ("shield", 2, 4, 4), ("axe", 1, 6, 1)]),
        (15, True, [("warrior", 8, 0, 2.0), ("shield", 2, 3, 4), ("axe", 2, 5, 3)]),
    ]),
    2: dict(type="normal", gold=60, marks=0, rocks=[(4, 1), (6, 3), (3, 4)], fertile=[(0, 0), (0, 2), (1, 4)], unlocks=["dwarves/engineer"], waves=[
        (20, False, [("warrior", 3, 0, 8)]),
        (12, False, [("shield", 2, 0, 6), ("warrior", 2, 4, 6)]),
        (12, False, [("shield", 2, 0, 6), ("axe", 2, 4, 5), ("wolf", 1, 10, 1)]),
        (15, True, [("warrior", 5, 0, 2), ("shield", 3, 3, 3), ("axe", 2, 2, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("shield", 3, 4, 3), ("wolf", 2, 3, 4), ("axe", 2, 8, 4)]),
    ]),
    3: dict(type="challenge", gold=80, marks=1, rocks=[(3, 0), (3, 2), (3, 4), (7, 1)], fertile=[(0, 1), (0, 3), (1, 2)],
        unlocks=["dwarves/runesmith", "dwarves/flamethrower"], waves=[
        (25, False, [("warrior", 3, 0, 6), ("drummer", 1, 10, 1)]),
        (12, False, [("shield", 3, 0, 4), ("berserker", 2, 4, 6)]),
        (12, False, [("brute", 1, 0, 1), ("warrior", 3, 3, 4), ("axe", 2, 8, 5)]),
        (15, True, [("shield", 4, 0, 2.5), ("warrior", 5, 2, 2), ("drummer", 1, 4, 1), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 7, 0, 1.8), ("brute", 2, 3, 7), ("berserker", 3, 5, 3), ("drummer", 2, 4, 6), ("axe", 2, 8, 4)]),
    ]),
    4: dict(type="assault", gold=100, marks=1, rocks=[(5, 1), (5, 3)], fertile=[(0, 0), (0, 4), (1, 2)],
        unlocks=["dwarves/dwarf_cannon"], waves=[
        (25, False, [("warrior", 3, 0, 7), ("shield", 2, 10, 5)]),
        (12, False, [("brute", 1, 0, 1), ("shield", 2, 4, 5)]),
        (12, True, [("warrior", 6, 0, 2.5), ("shield", 3, 2, 3), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("brute", 2, 4, 8), ("wolf", 3, 6, 3), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("shield", 4, 2, 3), ("brute", 2, 5, 7), ("drummer", 2, 4, 6), ("wolf", 3, 3, 4)]),
    ]),
    5: dict(type="boss", gold=150, marks=2, rocks=[(6, 0), (6, 4)], fertile=[(0, 0), (0, 2), (0, 4), (1, 1), (1, 3)], unlocks=[], waves=[
        (25, False, [("warrior", 2, 0, 9), ("shield", 1, 18, 1)]),
        (15, False, [("wolf", 3, 0, 5), ("shield", 2, 6, 6)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("wolf", 4, 0, 3), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("brute", 1, 9, 1)]),
        (18, True, [("warrior", 6, 0, 2.5), ("rockbreaker", 1, 6, 1, [2]), ("wolf", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}

# Sulphur Mines: the goblins' first front, tunnels under the hills. Sulphur
# vents (fissures) spew acid gas that burns both sides.
SULFUR_MINES = {
    1: dict(type="normal", gold=50, marks=0, rocks=[(6, 2)], fissures=[(4, 1), (4, 3)], unlocks=["goblins/junk_wall"], waves=[
        (20, False, [("warrior", 2, 0, 10)]),
        (12, False, [("warrior", 3, 0, 7), ("wolf", 1, 10, 1)]),
        (12, False, [("warrior", 4, 0, 5), ("shield", 1, 8, 1)]),
        (15, True, [("warrior", 6, 0, 2.5), ("wolf", 2, 6, 4), ("shield", 1, 4, 1)]),
        (15, True, [("warrior", 8, 0, 2.0), ("wolf", 3, 5, 3), ("shield", 2, 3, 4)]),
    ]),
    2: dict(type="normal", gold=60, marks=0, rocks=[(3, 0)], fissures=[(5, 0), (3, 2), (5, 4)], unlocks=["goblins/spike_pit"], waves=[
        (20, False, [("warrior", 3, 0, 8)]),
        (12, False, [("wolf", 3, 0, 5), ("warrior", 2, 4, 6)]),
        (12, False, [("berserker", 2, 0, 6), ("wolf", 2, 4, 5), ("axe", 1, 10, 1)]),
        (15, True, [("warrior", 5, 0, 2), ("wolf", 4, 3, 3), ("berserker", 2, 2, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("wolf", 4, 4, 2.5), ("shield", 2, 3, 4), ("axe", 2, 8, 4)]),
    ]),
    3: dict(type="challenge", gold=80, marks=1, rocks=[(7, 0), (7, 4)], fissures=[(2, 1), (2, 3), (5, 2)],
        unlocks=["goblins/alchemist", "goblins/tinker"], waves=[
        (25, False, [("warrior", 3, 0, 6), ("shaman", 1, 10, 1)]),
        (12, False, [("berserker", 3, 0, 4), ("wolf", 2, 4, 6)]),
        (12, False, [("shield", 3, 0, 4), ("berserker", 2, 4, 5), ("drummer", 1, 6, 1), ("axe", 2, 8, 5)]),
        (15, True, [("wolf", 4, 0, 2.5), ("warrior", 5, 2, 2), ("drummer", 1, 4, 1), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 7, 0, 1.8), ("berserker", 4, 3, 2.5), ("wolf", 3, 5, 3), ("drummer", 2, 4, 6), ("axe", 2, 8, 4)]),
    ]),
    4: dict(type="assault", gold=100, marks=1, rocks=[(4, 2)], fissures=[(3, 0), (3, 4), (6, 2)],
        unlocks=["goblins/powder_keg"], waves=[
        (25, False, [("warrior", 3, 0, 7), ("shield", 1, 12, 1)]),
        (12, False, [("shield", 3, 0, 5), ("brute", 1, 8, 1)]),
        (12, True, [("berserker", 4, 0, 2.5), ("warrior", 4, 2, 3), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("brute", 2, 4, 8), ("wolf", 4, 6, 3), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("berserker", 4, 3, 2.5), ("brute", 2, 5, 7), ("drummer", 2, 4, 6), ("shield", 3, 2, 4)]),
    ]),
    5: dict(type="boss", gold=150, marks=2, rocks=[], fissures=[(4, 0), (4, 4), (6, 2)], unlocks=[], waves=[
        (25, False, [("warrior", 2, 0, 9), ("axe", 1, 18, 1)]),
        (15, False, [("shield", 2, 0, 6), ("shaman", 1, 6, 1), ("warrior", 2, 8, 5)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("brute", 1, 0, 1), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("wolf", 2, 9, 3)]),
        (18, True, [("warrior", 6, 0, 2.5), ("fume_master", 1, 6, 1, [2]), ("shield", 2, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}

# Barrow Downs: the undead's first front, a marsh of old burial mounds.
# Graves (fertile cells) yield more souls; toppled crypts block cells.
BARROW_DOWNS = {
    1: dict(type="normal", gold=50, marks=0, rocks=[(6, 1)], fertile=[(0, 1), (0, 3)], unlocks=["undead/ghoul"], waves=[
        (20, False, [("warrior", 2, 0, 10)]),
        (12, False, [("warrior", 3, 0, 7), ("wolf", 1, 10, 1)]),
        (12, False, [("warrior", 4, 0, 5), ("shield", 1, 8, 1)]),
        (15, True, [("warrior", 6, 0, 2.5), ("wolf", 2, 6, 4), ("shield", 1, 4, 1)]),
        (15, True, [("warrior", 8, 0, 2.0), ("wolf", 3, 5, 3), ("shield", 2, 3, 4)]),
    ]),
    2: dict(type="normal", gold=60, marks=0, rocks=[(5, 3)], fertile=[(0, 0), (1, 2), (0, 4)], unlocks=["undead/banshee"], waves=[
        (20, False, [("warrior", 3, 0, 8)]),
        (12, False, [("shield", 2, 0, 6), ("warrior", 2, 4, 6)]),
        (12, False, [("shield", 2, 0, 6), ("wolf", 2, 4, 5), ("axe", 1, 10, 1)]),
        (15, True, [("warrior", 5, 0, 2), ("wolf", 3, 3, 3), ("shield", 2, 2, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("wolf", 4, 4, 2.5), ("shield", 3, 3, 4), ("axe", 2, 8, 4)]),
    ]),
    3: dict(type="challenge", gold=80, marks=1, rocks=[(4, 0), (4, 4), (7, 2)], fertile=[(0, 2), (1, 0), (1, 4), (2, 2)],
        unlocks=["undead/necromancer", "undead/bone_golem"], waves=[
        (25, False, [("warrior", 3, 0, 6), ("shaman", 1, 10, 1)]),
        (12, False, [("berserker", 3, 0, 4), ("shield", 2, 4, 6)]),
        (12, False, [("shield", 3, 0, 4), ("wolf", 2, 4, 5), ("drummer", 1, 6, 1), ("axe", 2, 8, 5)]),
        (15, True, [("wolf", 4, 0, 2.5), ("warrior", 5, 2, 2), ("drummer", 1, 4, 1), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 7, 0, 1.8), ("wolf", 4, 3, 2.5), ("berserker", 3, 5, 3), ("drummer", 2, 4, 6), ("axe", 2, 8, 4)]),
    ]),
    4: dict(type="assault", gold=100, marks=1, rocks=[(5, 1), (3, 3)], fertile=[(0, 1), (0, 3), (2, 0), (2, 4)],
        unlocks=["undead/lich"], waves=[
        (25, False, [("warrior", 3, 0, 7), ("wolf", 2, 10, 5)]),
        (12, False, [("shield", 3, 0, 5), ("brute", 1, 8, 1)]),
        (12, True, [("wolf", 4, 0, 2.5), ("warrior", 4, 2, 3), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("warrior", 6, 0, 2), ("brute", 2, 4, 8), ("wolf", 3, 6, 3), ("shaman", 2, 6, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("wolf", 5, 3, 2), ("brute", 2, 5, 7), ("drummer", 2, 4, 6), ("shield", 3, 2, 4)]),
    ]),
    5: dict(type="boss", gold=150, marks=2, rocks=[(7, 1), (7, 3)], fertile=[(0, 0), (0, 2), (0, 4), (1, 1), (1, 3)], unlocks=[], waves=[
        (25, False, [("warrior", 2, 0, 9), ("wolf", 1, 18, 1)]),
        (15, False, [("wolf", 3, 0, 5), ("shield", 2, 6, 6)]),
        (12, False, [("berserker", 3, 0, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 5)]),
        (15, True, [("wolf", 4, 0, 3), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("brute", 1, 9, 1)]),
        (18, True, [("warrior", 6, 0, 2.5), ("barrow_reaver", 1, 6, 1, [2]), ("wolf", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}
# Frost Fangs: glaciers beyond the Ashen Wastes. Ice geysers (fissures) burst
# with freezing spray that slows; ice blocks fill some cells.
FROST_FANGS = {
    1: dict(type="normal", gold=130, marks=1, rocks=[(5, 1), (5, 3)], fissures=[(3, 0), (3, 4), (6, 2)], waves=[
        (30, False, [("warrior", 3, 0, 6), ("wolf", 1, 14, 1)]),
        (12, False, [("wolf", 2, 0, 4), ("shield", 2, 4, 5), ("axe", 1, 8, 1)]),
        (12, False, [("berserker", 2, 0, 4), ("shaman", 1, 5, 1), ("wolf", 2, 7, 4)]),
        (15, True, [("warrior", 7, 0, 1.8), ("wolf", 3, 3, 3), ("brute", 1, 6, 1), ("shield", 2, 2, 5)]),
        (15, True, [("warrior", 8, 0, 1.5), ("wolf", 4, 3, 2.5), ("brute", 2, 6, 6), ("shaman", 2, 8, 5), ("drummer", 1, 10, 1)]),
    ]),
    2: dict(type="normal", gold=140, marks=1, rocks=[(7, 2)], fissures=[(2, 1), (2, 3), (4, 0), (4, 4), (5, 2)], waves=[
        (30, False, [("warrior", 3, 0, 6), ("axe", 1, 14, 1)]),
        (12, False, [("shield", 2, 0, 4), ("axe", 2, 4, 5)]),
        (12, False, [("wolf", 3, 0, 3), ("berserker", 2, 5, 4), ("shaman", 1, 8, 1)]),
        (15, True, [("shield", 3, 0, 4), ("warrior", 6, 2, 2), ("axe", 3, 5, 3), ("brute", 1, 8, 1)]),
        (15, True, [("wolf", 4, 0, 2.5), ("warrior", 7, 2, 1.6), ("drummer", 2, 5, 6), ("brute", 2, 8, 6), ("axe", 2, 10, 4)]),
    ]),
    3: dict(type="challenge", gold=170, marks=2, rocks=[(3, 2), (6, 0), (6, 4)], fissures=[(1, 1), (1, 3), (4, 2), (5, 0), (5, 4)], waves=[
        (30, False, [("warrior", 2, 0, 6), ("drummer", 1, 10, 1), ("wolf", 2, 14, 4)]),
        (12, False, [("brute", 1, 0, 1), ("berserker", 2, 3, 4), ("shaman", 1, 6, 1)]),
        (12, False, [("berserker", 3, 0, 3), ("brute", 2, 4, 6), ("axe", 2, 6, 5), ("drummer", 1, 8, 1)]),
        (15, True, [("brute", 3, 0, 6), ("wolf", 4, 2, 3), ("drummer", 2, 3, 6), ("shaman", 2, 6, 5)]),
        (15, True, [("brute", 3, 0, 5), ("berserker", 5, 3, 2.5), ("drummer", 2, 4, 6), ("warrior", 7, 1, 1.6), ("wolf", 3, 8, 3)]),
    ]),
    4: dict(type="assault", gold=180, marks=2, rocks=[(7, 1), (7, 3)], fissures=[(3, 1), (3, 3), (5, 2)], waves=[
        (30, False, [("warrior", 3, 0, 5), ("warrior", 2, 12, 4)]),
        (12, False, [("wolf", 3, 0, 3), ("berserker", 2, 5, 4)]),
        (12, True, [("warrior", 6, 0, 1.8), ("shield", 2, 2, 4), ("drummer", 1, 4, 1), ("axe", 2, 6, 4)]),
        (15, True, [("berserker", 5, 0, 2.5), ("wolf", 5, 4, 2.5), ("shaman", 2, 6, 5), ("brute", 2, 8, 6)]),
        (15, True, [("warrior", 10, 0, 1.3), ("shield", 4, 2, 3), ("berserker", 5, 5, 2.5), ("drummer", 2, 4, 6), ("wolf", 4, 8, 2.5), ("brute", 3, 10, 6)]),
    ]),
    5: dict(type="boss", gold=280, marks=4, rocks=[(6, 1), (6, 3)], fissures=[(3, 2), (4, 0), (4, 4)], waves=[
        (30, False, [("warrior", 3, 0, 7), ("wolf", 1, 18, 1)]),
        (15, False, [("shield", 2, 0, 5), ("shaman", 1, 6, 1), ("wolf", 2, 8, 5)]),
        (12, False, [("berserker", 2, 0, 4), ("drummer", 1, 4, 1), ("warrior", 2, 8, 4)]),
        (15, True, [("brute", 1, 0, 1), ("warrior", 5, 2, 2), ("shaman", 2, 6, 5), ("wolf", 3, 9, 3)]),
        (18, True, [("warrior", 6, 0, 2.5), ("frost_chieftain", 1, 6, 1, [2]), ("shield", 3, 10, 4), ("drummer", 1, 8, 1), ("axe", 2, 14, 4)]),
    ]),
}

# Black Citadel: the orcs' last stronghold and the end of the campaign.
# Fire pits (fissures) burn in the courtyard; fallen masonry blocks cells.
BLACK_CITADEL = {
    1: dict(type="normal", gold=150, marks=1, rocks=[(4, 0), (4, 4)], fissures=[(6, 1), (6, 3)], waves=[
        (30, False, [("warrior", 3, 0, 5), ("warrior", 1, 12, 1)]),
        (12, False, [("shield", 2, 0, 4), ("axe", 2, 4, 5), ("berserker", 1, 8, 1)]),
        (12, False, [("brute", 1, 0, 1), ("berserker", 2, 3, 4), ("shaman", 1, 6, 1)]),
        (15, True, [("warrior", 8, 0, 1.6), ("shield", 3, 2, 4), ("drummer", 1, 4, 1), ("brute", 1, 8, 1)]),
        (15, True, [("warrior", 9, 0, 1.4), ("berserker", 4, 3, 3), ("brute", 2, 6, 6), ("shaman", 2, 8, 5), ("drummer", 2, 10, 5)]),
    ]),
    2: dict(type="normal", gold=160, marks=1, rocks=[(6, 2)], fissures=[(2, 0), (2, 4), (4, 2), (5, 1), (5, 3)], waves=[
        (30, False, [("warrior", 3, 0, 6), ("berserker", 1, 14, 1)]),
        (12, False, [("berserker", 2, 0, 4), ("axe", 2, 4, 5)]),
        (12, False, [("shield", 2, 0, 4), ("shaman", 2, 4, 6), ("wolf", 2, 6, 4)]),
        (15, True, [("berserker", 4, 0, 3), ("warrior", 6, 2, 2), ("drummer", 2, 4, 6), ("brute", 1, 8, 1)]),
        (15, True, [("brute", 2, 0, 6), ("berserker", 5, 3, 2.5), ("warrior", 7, 2, 1.6), ("drummer", 2, 5, 6), ("axe", 3, 8, 3)]),
    ]),
    3: dict(type="challenge", gold=190, marks=2, rocks=[(3, 1), (3, 3), (7, 0), (7, 4)], fissures=[(1, 2), (5, 0), (5, 2), (5, 4)], waves=[
        (30, False, [("warrior", 2, 0, 6), ("drummer", 1, 10, 1), ("brute", 1, 14, 1)]),
        (12, False, [("brute", 2, 0, 6), ("berserker", 2, 3, 4)]),
        (12, False, [("berserker", 3, 0, 3), ("brute", 2, 4, 6), ("shaman", 2, 6, 5), ("drummer", 1, 8, 1)]),
        (15, True, [("brute", 3, 0, 6), ("warrior", 6, 2, 2), ("drummer", 2, 3, 6), ("shaman", 2, 6, 5), ("axe", 2, 8, 4)]),
        (15, True, [("brute", 4, 0, 5), ("berserker", 5, 3, 2.5), ("drummer", 2, 4, 6), ("warrior", 7, 1, 1.6), ("shield", 3, 8, 3)]),
    ]),
    4: dict(type="assault", gold=200, marks=2, rocks=[(5, 2)], fissures=[(3, 0), (3, 4), (6, 1), (6, 3)], waves=[
        (30, False, [("warrior", 3, 0, 5), ("warrior", 2, 12, 4)]),
        (12, False, [("wolf", 3, 0, 3), ("berserker", 2, 5, 4)]),
        (12, True, [("warrior", 7, 0, 1.6), ("shield", 2, 2, 4), ("drummer", 2, 4, 5), ("axe", 2, 6, 4)]),
        (15, True, [("berserker", 6, 0, 2.2), ("wolf", 4, 4, 3), ("shaman", 2, 6, 5), ("brute", 3, 8, 5)]),
        (15, True, [("warrior", 11, 0, 1.2), ("shield", 4, 2, 3), ("berserker", 6, 5, 2.2), ("drummer", 2, 4, 6), ("axe", 3, 8, 3), ("brute", 3, 10, 5)]),
    ]),
    5: dict(type="boss", gold=400, marks=6, rocks=[(7, 1), (7, 3)], fissures=[(4, 0), (4, 4), (2, 2)], waves=[
        (30, False, [("warrior", 3, 0, 7), ("warrior", 1, 18, 1)]),
        (15, False, [("shield", 2, 0, 5), ("shaman", 1, 6, 1), ("berserker", 2, 8, 5)]),
        (12, False, [("berserker", 2, 0, 4), ("drummer", 1, 4, 1), ("brute", 1, 8, 1)]),
        (15, True, [("brute", 2, 0, 7), ("warrior", 6, 2, 2), ("shaman", 2, 6, 5), ("wolf", 3, 9, 3)]),
        (18, True, [("warrior", 6, 0, 2.5), ("overlord", 1, 6, 1, [2]), ("shield", 3, 10, 4), ("drummer", 2, 8, 6), ("axe", 2, 14, 4)]),
    ]),
}
TERRITORIES = {
    "border_marches": dict(levels=BORDER_MARCHES, theme="border_marches"),
    "blood_hills": dict(levels=BLOOD_HILLS, theme="blood_hills"),
    "ashen_wastes": dict(levels=ASHEN_WASTES, theme="ashen_wastes", fissure_interval=14.0,
        fissure_warning=1.5, fissure_damage=60.0, fissure_effect="burning"),
    "stone_pass": dict(levels=STONE_PASS, theme="stone_pass"),
    "sulfur_mines": dict(levels=SULFUR_MINES, theme="sulfur_mines", fissure_interval=16.0,
        fissure_warning=1.8, fissure_damage=40.0, fissure_effect="acid", fissure_color=(0.62, 0.95, 0.25)),
    "barrow_downs": dict(levels=BARROW_DOWNS, theme="barrow_downs"),
    "frost_fangs": dict(levels=FROST_FANGS, theme="frost_fangs", fissure_interval=15.0,
        fissure_warning=1.6, fissure_damage=35.0, fissure_effect="frost_slow", fissure_color=(0.55, 0.9, 1.0)),
    "black_citadel": dict(levels=BLACK_CITADEL, theme="black_citadel", fissure_interval=13.0,
        fissure_warning=1.4, fissure_damage=60.0, fissure_effect="burning"),
}


def write(territory, n, spec):
    info = TERRITORIES[territory]
    used = []
    for _, _, entries in spec["waves"]:
        for e in entries:
            if e[0] not in used:
                used.append(e[0])
    out = ['[gd_resource type="Resource" script_class="LevelData" format=3]', "",
        '[ext_resource type="Script" path="res://scripts/core/level_data.gd" id="1_level"]',
        '[ext_resource type="Script" path="res://scripts/core/wave_data.gd" id="2_wave"]',
        '[ext_resource type="Script" path="res://scripts/core/wave_spawn_entry.gd" id="3_entry"]',
        '[ext_resource type="Resource" path="res://resources/battlefields/%s.tres" id="4_theme"]' % info["theme"],
        '[ext_resource type="Script" path="res://scripts/core/unit_data.gd" id="u_script"]']
    if spec.get("fissures"):
        out.append('[ext_resource type="Resource" path="res://resources/effects/%s.tres" id="5_fissure_effect"]' % info["fissure_effect"])
    for i, unit in enumerate(spec.get("unlocks", [])):
        out.append('[ext_resource type="Resource" path="res://resources/units/%s.tres" id="unlock_%d"]' % (unit, i))
    for key in used:
        out.append('[ext_resource type="Resource" path="res://resources/enemies/orcs/%s.tres" id="e_%s"]' % (ENEMIES[key], key))
    out.append("")
    wave_ids = []
    for w, (delay, big, entries) in enumerate(spec["waves"], 1):
        ids = []
        for i, e in enumerate(entries, 1):
            sid = "w%d_e%d" % (w, i)
            ids.append(sid)
            out += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = ExtResource("3_entry")',
                'enemy = ExtResource("e_%s")' % e[0], "count = %d" % e[1], "start_delay = %s" % float(e[2]),
                "spawn_interval = %s" % float(e[3])]
            if len(e) > 4:
                out.append("lanes = PackedInt32Array(%s)" % ", ".join(str(x) for x in e[4]))
            out.append("")
        wid = "wave_%d" % w
        wave_ids.append(wid)
        out += ['[sub_resource type="Resource" id="%s"]' % wid, 'script = ExtResource("2_wave")',
            "delay_before = %s" % float(delay), "is_big_wave = %s" % ("true" if big else "false"),
            'entries = Array[ExtResource("3_entry")]([%s])' % ", ".join('SubResource("%s")' % x for x in ids), ""]
    out += ["[resource]", 'script = ExtResource("1_level")', 'level_id = &"%s_%d"' % (territory, n),
        'display_name = "LEVEL_%s_%d"' % (territory.upper(), n), 'battlefield_theme = ExtResource("4_theme")',
        'waves = Array[ExtResource("2_wave")]([%s])' % ", ".join('SubResource("%s")' % x for x in wave_ids),
        "blocked_cells = Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in spec["rocks"])]
    if spec.get("fissures"):
        out += ["fissure_cells = Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in spec["fissures"]),
            "fissure_interval = %s" % info["fissure_interval"], "fissure_warning = %s" % info["fissure_warning"],
            "fissure_damage = %s" % info["fissure_damage"], 'fissure_effect = ExtResource("5_fissure_effect")']
        if "fissure_color" in info:
            out.append("fissure_color = Color(%s, %s, %s, 1)" % info["fissure_color"])
    if spec.get("fertile"):
        out.append("fertile_cells = Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in spec["fertile"]))
        if "fertile_bonus" in info:
            out.append("fertile_bonus = %s" % info["fertile_bonus"])
    out += [
        'level_type = &"%s"' % spec["type"], "reward_gold = %d" % spec["gold"], "reward_marks = %d" % spec["marks"],
        'unlock_units = Array[ExtResource("u_script")]([%s])' % ", ".join(
            'ExtResource("unlock_%d")' % i for i in range(len(spec.get("unlocks", [])))), ""]
    folder = os.path.join(LEVEL_DIR, territory)
    os.makedirs(folder, exist_ok=True)
    open(os.path.join(folder, "%s_%d.tres" % (territory, n)), "w").write("\n".join(out))


for territory, info in TERRITORIES.items():
    for n, spec in info["levels"].items():
        write(territory, n, spec)
    print("written", territory, len(info["levels"]))
