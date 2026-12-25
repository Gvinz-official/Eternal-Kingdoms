# Generates resources/levels/blood_hills/blood_hills_N.tres from compact tables.
# Run from anywhere: python3 tests/tools/generate_blood_hills.py
# Edit the LEVELS table (waves, rocks, rewards), regenerate, then run the tests
# and tests/tools/balance_report.gd -- --territory=blood_hills.
import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "resources", "levels", "blood_hills", "blood_hills_%d.tres")
ENEMIES = {
    "warrior": "orc_warrior", "shield": "orc_shieldbearer", "wolf": "orc_wolf_rider",
    "axe": "orc_axe_thrower", "berserker": "orc_berserker", "shaman": "orc_shaman",
    "drummer": "orc_drummer", "brute": "orc_brute", "warlock": "bosses/orc_blood_warlock",
}
# wave = (delay_before, big, [(enemy, count, start, interval, lanes?)])
LEVELS = {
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


def write(n, spec):
    used = []
    for _, _, entries in spec["waves"]:
        for e in entries:
            if e[0] not in used:
                used.append(e[0])
    out = ['[gd_resource type="Resource" script_class="LevelData" format=3]', "",
        '[ext_resource type="Script" path="res://scripts/core/level_data.gd" id="1_level"]',
        '[ext_resource type="Script" path="res://scripts/core/wave_data.gd" id="2_wave"]',
        '[ext_resource type="Script" path="res://scripts/core/wave_spawn_entry.gd" id="3_entry"]',
        '[ext_resource type="Resource" path="res://resources/battlefields/blood_hills.tres" id="4_theme"]',
        '[ext_resource type="Script" path="res://scripts/core/unit_data.gd" id="u_script"]']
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
    out += ["[resource]", 'script = ExtResource("1_level")', 'level_id = &"blood_hills_%d"' % n,
        'display_name = "LEVEL_BLOOD_HILLS_%d"' % n, 'battlefield_theme = ExtResource("4_theme")',
        'waves = Array[ExtResource("2_wave")]([%s])' % ", ".join('SubResource("%s")' % x for x in wave_ids),
        "blocked_cells = Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in spec["rocks"]),
        'level_type = &"%s"' % spec["type"], "reward_gold = %d" % spec["gold"], "reward_marks = %d" % spec["marks"],
        'unlock_units = Array[ExtResource("u_script")]([])', ""]
    open(ROOT % n, "w").write("\n".join(out))


for n, spec in LEVELS.items():
    write(n, spec)
print("written", len(LEVELS))
