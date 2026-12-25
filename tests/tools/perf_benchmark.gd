extends SceneTree
## Stress benchmark: a full 5×9 field of defenders against a constant stream
## of orcs (projectiles, splash, effects, status effects, summons), measured
## frame by frame in real time. Prints average and worst frame costs.
## godot --headless --path . -s res://tests/tools/perf_benchmark.gd [-- --seconds=30 --low]
## Run without --headless (under a display) to include rendering.

const BATTLE := "res://scenes/battle/battle.tscn"
const ENEMIES := ["orc_warrior", "orc_shieldbearer", "orc_berserker", "orc_wolf_rider", "orc_shaman",
	"orc_axe_thrower", "orc_drummer", "orc_brute"]
const LAYOUT := [  # column -> unit id
	"forest_novice", "sun_priestess", "rune_sorcerer", "moon_seer", "frost_seer", "high_archmage",
	"spirit_summoner", "rune_sorcerer", "grove_guardian"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("AudioManager").silent = true
	var seconds := 30.0
	var no_enemies := false
	var only_column := -1
	var low := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = float(arg.trim_prefix("--seconds="))
		if arg == "--no-enemies":
			no_enemies = true
		if arg.begins_with("--only-column="):
			only_column = int(arg.trim_prefix("--only-column="))
		if arg == "--low":
			low = true
	root.get_node("ProgressionManager").configure("user://benchmark_progress.cfg")
	root.get_node("ProgressionManager").set_setting("quality", "low" if low else "high")
	root.get_node("FactionManager").select_faction(&"elves")
	var faction = root.get_node("FactionManager").get_faction(&"elves")
	# The game renders sounds on a worker thread at start-up; headless runs
	# build them on first use, so build them here to measure the game itself.
	for id in SoundLibrary.SOUNDS:
		root.get_node("AudioManager").get_sound(id)
	var battle = load(BATTLE).instantiate()
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	battle.record_progress = false
	root.add_child(battle)
	await process_frame
	for row in 5:
		for column in 9:
			if only_column == -1 or column == only_column:
				battle.units.place_unit(faction.get_unit(StringName(LAYOUT[column])), Vector2i(column, row))
	var enemy_data := {}
	for id in ENEMIES:
		enemy_data[id] = load("res://resources/enemies/orcs/%s.tres" % id)
	var probe_start = load("res://tests/tools/frame_probe.gd").new()
	var probe_end = load("res://tests/tools/frame_probe.gd").new()
	probe_end.is_end = true
	probe_end.start_probe = probe_start
	root.add_child(probe_start)
	root.add_child(probe_end)
	battle.combat.combatant_died.connect(func(c) -> void: probe_start.events.append("died:" + c.name.left(14)))
	battle.combat.effect_spawned.connect(func(k, _p) -> void: probe_start.events.append("fx%d" % k))
	battle.units.unit_placed.connect(func(d, _c) -> void: probe_start.events.append("placed:" + String(d.data.unit_id)))
	var physics_ms := PackedFloat32Array()
	var process_ms := PackedFloat32Array()
	var frame_ms := PackedFloat32Array()
	var spawn_timer := 0.0
	var elapsed := 0.0
	var peak_enemies := 0
	var peak_nodes := 0
	var draw_calls := 0
	var primitives := 0
	var last := Time.get_ticks_usec()
	var spawned := 0
	while elapsed < seconds:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		elapsed += dt
		spawn_timer -= dt
		if spawn_timer <= 0.0:
			spawn_timer = 0.35
			# Keep the field busy: about 40 orcs alive at a time.
			if battle.enemies.get_child_count() < 40 and not no_enemies:
				var id: String = ENEMIES[spawned % ENEMIES.size()]
				battle.enemies.spawn_enemy(enemy_data[id], spawned % 5)
				spawned += 1
		# Defenders that fall are replaced so the field stays full.
		if int(elapsed * 10.0) % 20 == 0:
			for row in 5:
				for column in 9:
					if battle.units.get_unit_at(Vector2i(column, row)) == null and (only_column == -1 or column == only_column):
						battle.units.place_unit(faction.get_unit(StringName(LAYOUT[column])), Vector2i(column, row))
		if elapsed <= 3.0:  # skip warm-up
			probe_end.samples.clear()
			probe_end.node_deltas.clear()
			probe_end.step_events.clear()
		else:
			frame_ms.append(dt * 1000.0)
			peak_enemies = maxi(peak_enemies, battle.enemies.get_child_count())
			peak_nodes = maxi(peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			draw_calls = maxi(draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			primitives = maxi(primitives, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	print("quality=%s frames=%d spawned=%d peak_enemies=%d peak_nodes=%d" % [
		root.get_node("ProgressionManager").get_quality(), frame_ms.size(), spawned, peak_enemies, peak_nodes])
	physics_ms = probe_end.samples
	var slow := []
	for i in physics_ms.size():
		if physics_ms[i] > 8.0:
			slow.append("step %d: %.1f ms nodes%+d %s" % [i, physics_ms[i], probe_end.node_deltas[i],
				probe_end.step_events[i]])
	print("physics steps over 8 ms: %d %s" % [slow.size(), slow])
	print("physics ms  avg=%.2f p95=%.2f p99=%.2f max=%.2f (per physics step, %d steps)" % (_stats(physics_ms)
		+ [physics_ms.size()]))
	print("peak draw calls=%d primitives=%d" % [draw_calls, primitives])
	print("frame ms    avg=%.2f p95=%.2f p99=%.2f max=%.2f" % _stats(frame_ms))
	probe_start.free()
	probe_end.free()
	battle.free()
	root.get_node("ProgressionManager").reset_progress()
	root.get_node("ProgressionManager").set_setting("quality", "high")
	await root.get_node("AudioManager").shutdown()
	quit()


func _stats(values: PackedFloat32Array) -> Array:
	var sorted := Array(values)
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += v
	return [total / maxf(sorted.size(), 1.0), sorted[int(sorted.size() * 0.95)], sorted[int(sorted.size() * 0.99)],
		sorted[-1]]
