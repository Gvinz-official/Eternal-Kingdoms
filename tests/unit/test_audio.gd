extends TestCase
## Sound and music (GDD section 16, stage 7 "Звуки").


func after_each() -> void:
	ProgressionManager.reset_progress()
	ProgressionManager.set_setting("sfx_volume", 0.8)
	ProgressionManager.set_setting("music_volume", 0.6)


func test_every_sound_renders() -> void:
	for id in SoundLibrary.SOUNDS:
		var stream := AudioManager.get_sound(id)
		assert_not_null(stream, "%s renders" % id)
		if stream == null:
			continue
		assert_true(stream.data.size() > 200, "%s has samples" % id)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s does not loop" % id)
	assert_null(SoundLibrary.build_sound(&"no_such_sound"), "unknown id gives nothing")


func test_synth_output_is_normalised() -> void:
	var loud: Array = []
	for i in 6:
		loud.append(Synth.voice(Synth.Wave.SQUARE, 0.0, 0.1, 220.0 + i * 50.0, 1.0, 0.0))
	var buffer := Synth.render(loud, 0.1)
	var stream := Synth.to_stream(buffer)
	var peak := 0
	for i in range(0, stream.data.size(), 2):
		peak = maxi(peak, absi(stream.data.decode_s16(i)))
	assert_true(peak <= 32767 and peak > 20000, "peak normalised without clipping: %d" % peak)


func test_music_loops_seamlessly() -> void:
	var stream := SoundLibrary.build_music(&"battle")
	assert_not_null(stream)
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "music loops")
	assert_eq(stream.loop_end, stream.data.size() / 2, "the whole buffer loops")
	# Wrapped voices keep the end and the start close (no click at the seam).
	var last := stream.data.decode_s16(stream.data.size() - 2)
	var first := stream.data.decode_s16(0)
	assert_true(absi(last - first) < 6000, "seam jump %d" % absi(last - first))


func test_buses_follow_the_volume_settings() -> void:
	var sfx := AudioServer.get_bus_index(AudioManager.BUS_SFX)
	var music := AudioServer.get_bus_index(AudioManager.BUS_MUSIC)
	assert_true(sfx != -1 and music != -1, "buses exist")
	ProgressionManager.set_setting("sfx_volume", 0.5)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.5), 0.01)
	assert_false(AudioServer.is_bus_mute(sfx))
	ProgressionManager.set_setting("sfx_volume", 0.0)
	assert_true(AudioServer.is_bus_mute(sfx), "zero volume mutes")
	assert_false(AudioManager.play_sfx(&"click"), "muted sounds are skipped")
	ProgressionManager.set_setting("music_volume", 0.0)
	assert_true(AudioServer.is_bus_mute(music))


func test_repeated_sound_is_throttled() -> void:
	ProgressionManager.set_setting("sfx_volume", 0.8)
	await wait_frames(int(AudioManager.REPEAT_GUARD * 60.0) + 4)
	assert_true(AudioManager.play_sfx(&"hit_magic"), "first play")
	assert_false(AudioManager.play_sfx(&"hit_magic"), "same sound right after is skipped")
	assert_true(AudioManager.play_sfx(&"pickup"), "another sound still plays")
	assert_false(AudioManager.play_sfx(&"no_such_sound"), "unknown id")


func test_buttons_click_without_extra_code() -> void:
	var button := Button.new()
	add_child(button)
	var clicks := button.pressed.get_connections().filter(func(c: Dictionary) -> bool:
		return c.callable.get_object() == AudioManager)
	assert_eq(clicks.size(), 1, "button hooked to the click sound once")
	button.free()


func test_battle_starts_battle_music_and_menus_menu_music() -> void:
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(1)
	assert_eq(AudioManager.get_current_music(), &"battle")
	battle._finish(Battle.Outcome.DEFEAT)
	assert_eq(AudioManager.get_current_music(), &"", "music stops for the result jingle")
	get_tree().paused = false
	battle.free()


func test_hazards_and_boss_attacks_have_sounds() -> void:
	ProgressionManager.set_setting("sfx_volume", 0.8)
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = load("res://resources/levels/ashen_wastes/ashen_wastes_2.tres")
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(int(AudioManager.REPEAT_GUARD * 60.0) + 4)
	var sounds := {
		VisualEffect.Kind.BLOOD_MARK: &"blood_rune",
		VisualEffect.Kind.BLOOD_RAIN: &"blood_rain",
		VisualEffect.Kind.ERUPTION: &"eruption",
		VisualEffect.Kind.FLAME: &"flame",
		VisualEffect.Kind.CHARGE: &"charge",
	}
	for kind: VisualEffect.Kind in sounds:
		var before := int(AudioManager._last_played.get(sounds[kind], -1))
		battle.combat.spawn_effect(kind, Vector2(400, 300), Color.RED)
		assert_true(int(AudioManager._last_played.get(sounds[kind], -1)) > before,
			"%s plays its sound" % sounds[kind])
	# The boss's rush gallops too (after the repeat guard of the charge).
	await get_tree().create_timer(AudioManager.REPEAT_GUARD * 2.0, true, false, true).timeout
	var gallop_before := int(AudioManager._last_played.get(&"charge", -1))
	battle.combat.spawn_effect(VisualEffect.Kind.RUSH, Vector2(400, 300), Color.RED)
	assert_true(int(AudioManager._last_played.get(&"charge", -1)) > gallop_before, "the rush gallops")
	var rumble_before := int(AudioManager._last_played.get(&"rumble", -1))
	battle.fissures.warned.emit(Vector2i(2, 0))
	assert_true(int(AudioManager._last_played.get(&"rumble", -1)) > rumble_before, "fissure warning rumbles")
	battle.free()


func test_faction_units_have_their_own_sounds() -> void:
	ProgressionManager.set_setting("sfx_volume", 0.8)
	for id in [&"gunshot", &"cannon", &"snap", &"explosion", &"wail", &"raise", &"clank"]:
		assert_not_null(SoundLibrary.build_sound(id), "%s builds" % id)
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.faction = FactionManager.get_faction(&"goblins")
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(int(AudioManager.REPEAT_GUARD * 60.0) + 4)
	# A snap trap's bite sounds like a snap, not a generic hit.
	var trap := battle.units.place_unit(battle.faction.get_unit(&"snap_trap"), Vector2i(4, 2))
	var orc := battle.enemies.spawn_enemy(load("res://resources/factions/orcs.tres").get_enemy(&"orc_warrior"), 2)
	var before := int(AudioManager._last_played.get(&"snap", -1))
	var payload := AttackPayload.new()
	payload.damage = 10.0
	payload._source = weakref(trap)
	battle.combat.deal_damage(orc, payload)
	assert_true(int(AudioManager._last_played.get(&"snap", -1)) > before, "the trap snaps")
	# A risen corpse announces itself with rattling bones.
	var risen: UnitData = load("res://resources/units/undead/summons/risen_skeleton.tres")
	var raise_before := int(AudioManager._last_played.get(&"raise", -1))
	battle.units.place_unit(risen, Vector2i(6, 0))
	assert_true(int(AudioManager._last_played.get(&"raise", -1)) > raise_before, "the dead rise audibly")
	battle.free()
