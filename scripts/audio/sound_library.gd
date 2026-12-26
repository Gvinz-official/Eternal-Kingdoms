class_name SoundLibrary
extends RefCounted
## Recipes of the game's placeholder sounds and music, built with [Synth].
## Every id here is original; replace a recipe with a real sound file later
## without touching the code that plays it (see AudioManager).

const W := Synth.Wave

## Sound ids the game plays.
const SOUNDS: Array[StringName] = [&"click", &"place", &"pickup", &"hit_magic", &"hit_physical",
	&"enemy_death", &"defender_death", &"last_defense", &"horn", &"victory", &"defeat", &"boss",
	&"upgrade", &"error", &"heal", &"summon", &"blood_rune", &"blood_rain", &"rumble", &"eruption",
	&"flame", &"charge", &"gunshot", &"cannon", &"snap", &"explosion", &"wail", &"raise", &"clank"]

const MUSIC: Array[StringName] = [&"menu", &"battle"]


static func build_sound(id: StringName) -> AudioStreamWAV:
	var voices: Array = []
	var length := 0.3
	match id:
		&"click":
			length = 0.07
			voices.append(Synth.voice(W.SINE, 0.0, 0.07, 1250.0, 0.5, 40.0, 820.0))
		&"place":
			length = 0.4
			var whoosh := Synth.voice(W.NOISE, 0.0, 0.18, 1.0, 0.35, 14.0)
			whoosh.lowpass = 0.12
			voices.append(whoosh)
			voices.append(Synth.voice(W.TRIANGLE, 0.04, 0.32, Synth.note(7), 0.45, 9.0))
			voices.append(Synth.voice(W.SINE, 0.09, 0.3, Synth.note(14), 0.3, 9.0))
		&"pickup":
			length = 0.42
			for i in 3:
				voices.append(Synth.voice(W.SINE, i * 0.06, 0.3, Synth.note(15 + [0, 4, 7][i]), 0.4, 10.0))
				voices.append(Synth.voice(W.TRIANGLE, i * 0.06, 0.2, Synth.note(27 + [0, 4, 7][i]), 0.12, 14.0))
		&"hit_magic":
			length = 0.14
			var zap := Synth.voice(W.TRIANGLE, 0.0, 0.14, 1500.0, 0.4, 20.0, 380.0)
			zap.noise = 0.15
			voices.append(zap)
		&"hit_physical":
			length = 0.16
			voices.append(Synth.voice(W.SINE, 0.0, 0.16, 170.0, 0.7, 18.0, 60.0))
			var crack := Synth.voice(W.NOISE, 0.0, 0.07, 1.0, 0.35, 40.0)
			crack.lowpass = 0.35
			voices.append(crack)
		&"enemy_death":
			length = 0.5
			var growl := Synth.voice(W.SAW, 0.0, 0.45, 210.0, 0.4, 5.0, 70.0)
			growl.lowpass = 0.18
			growl.vibrato_rate = 22.0
			growl.vibrato_depth = 0.06
			voices.append(growl)
			var dust := Synth.voice(W.NOISE, 0.05, 0.3, 1.0, 0.2, 9.0)
			dust.lowpass = 0.08
			voices.append(dust)
		&"defender_death":
			length = 0.5
			voices.append(Synth.voice(W.TRIANGLE, 0.0, 0.45, Synth.note(3), 0.45, 5.0, Synth.note(-9)))
			voices.append(Synth.voice(W.SINE, 0.05, 0.4, Synth.note(10), 0.2, 6.0, Synth.note(-2)))
		&"last_defense":
			length = 1.0
			var rush := Synth.voice(W.NOISE, 0.0, 0.9, 1.0, 0.4, 3.0)
			rush.lowpass = 0.05
			rush.attack = 0.15
			voices.append(rush)
			for i in 4:
				var bell := Synth.voice(W.SINE, i * 0.07, 0.8, Synth.note(12 + [0, 3, 7, 12][i]), 0.28, 4.0)
				bell.vibrato_rate = 5.0
				bell.vibrato_depth = 0.01
				voices.append(bell)
		&"horn":
			length = 1.5
			for f in [Synth.note(-22), Synth.note(-15)]:
				var horn := Synth.voice(W.SAW, 0.0, 1.45, f, 0.35, 0.0)
				horn.attack = 0.35
				horn.release = 0.4
				horn.lowpass = 0.07
				horn.vibrato_rate = 4.5
				horn.vibrato_depth = 0.012
				horn.detune = 1.004
				voices.append(horn)
		&"victory":
			length = 1.7
			var melody := [0, 4, 7, 12, 7, 12, 16]
			for i in melody.size():
				var v := Synth.voice(W.TRIANGLE, i * 0.13, 0.6 if i < 6 else 1.0, Synth.note(3 + melody[i]), 0.4, 3.5)
				voices.append(v)
			for f in [3, 7, 10]:
				var pad := Synth.voice(W.SINE, 0.78, 0.9, Synth.note(f - 12), 0.22, 2.0)
				pad.attack = 0.1
				voices.append(pad)
		&"defeat":
			length = 1.8
			var melody := [7, 5, 3, 2, 0]
			for i in melody.size():
				var v := Synth.voice(W.TRIANGLE, i * 0.24, 0.7 if i < 4 else 1.1, Synth.note(-12 + melody[i]), 0.4, 3.0)
				v.vibrato_rate = 5.0
				v.vibrato_depth = 0.008
				voices.append(v)
			var low := Synth.voice(W.SAW, 0.95, 0.85, Synth.note(-24), 0.25, 2.0)
			low.lowpass = 0.06
			voices.append(low)
		&"boss":
			length = 1.2
			var roar := Synth.voice(W.SAW, 0.0, 1.1, 75.0, 0.55, 1.8, 55.0)
			roar.noise = 0.35
			roar.lowpass = 0.1
			roar.attack = 0.08
			roar.vibrato_rate = 9.0
			roar.vibrato_depth = 0.08
			voices.append(roar)
		&"upgrade":
			length = 0.7
			for i in 5:
				voices.append(Synth.voice(W.SINE, i * 0.07, 0.4, Synth.note(12 + [0, 2, 4, 7, 12][i]), 0.32, 7.0))
				voices.append(Synth.voice(W.TRIANGLE, i * 0.07, 0.25, Synth.note(24 + [0, 2, 4, 7, 12][i]), 0.1, 12.0))
		&"error":
			length = 0.16
			var buzz := Synth.voice(W.SQUARE, 0.0, 0.15, 150.0, 0.25, 8.0)
			buzz.lowpass = 0.2
			voices.append(buzz)
		&"heal":
			length = 0.5
			for i in 2:
				var shimmer := Synth.voice(W.SINE, i * 0.08, 0.4, Synth.note(19 + i * 5), 0.25, 6.0)
				shimmer.vibrato_rate = 12.0
				shimmer.vibrato_depth = 0.015
				voices.append(shimmer)
		&"summon":
			length = 0.6
			var rise := Synth.voice(W.TRIANGLE, 0.0, 0.5, Synth.note(-5), 0.35, 3.0, Synth.note(12))
			rise.vibrato_rate = 7.0
			rise.vibrato_depth = 0.02
			voices.append(rise)
			var air := Synth.voice(W.NOISE, 0.0, 0.5, 1.0, 0.15, 4.0)
			air.lowpass = 0.06
			voices.append(air)
		&"blood_rune":  # the warlock marks a column: an ominous low chime
			length = 0.9
			for f in [Synth.note(-14), Synth.note(-13)]:
				var chime := Synth.voice(W.SINE, 0.0, 0.85, f, 0.35, 3.0)
				chime.vibrato_rate = 6.0
				chime.vibrato_depth = 0.02
				voices.append(chime)
			var hiss := Synth.voice(W.NOISE, 0.0, 0.6, 1.0, 0.12, 4.0)
			hiss.lowpass = 0.04
			hiss.attack = 0.2
			voices.append(hiss)
		&"blood_rain":  # heavy drops over a low drone
			length = 0.9
			var drone := Synth.voice(W.SAW, 0.0, 0.85, Synth.note(-29), 0.3, 3.0, Synth.note(-31))
			drone.lowpass = 0.05
			voices.append(drone)
			for i in 9:
				var drop := Synth.voice(W.NOISE, i * 0.08 + randf() * 0.03, 0.06, 1.0, 0.3, 45.0)
				drop.lowpass = 0.2 + 0.05 * (i % 3)
				voices.append(drop)
		&"rumble":  # a fissure starts to glow
			length = 0.8
			var quake := Synth.voice(W.NOISE, 0.0, 0.75, 1.0, 0.45, 2.5)
			quake.lowpass = 0.02
			quake.attack = 0.25
			voices.append(quake)
			voices.append(Synth.voice(W.SINE, 0.0, 0.7, 48.0, 0.35, 3.0, 40.0))
		&"eruption":  # boom, then hissing lava
			length = 0.9
			voices.append(Synth.voice(W.SINE, 0.0, 0.4, 95.0, 0.8, 8.0, 38.0))
			var blast := Synth.voice(W.NOISE, 0.0, 0.3, 1.0, 0.5, 9.0)
			blast.lowpass = 0.15
			voices.append(blast)
			var sizzle := Synth.voice(W.NOISE, 0.12, 0.7, 1.0, 0.2, 4.0)
			sizzle.lowpass = 0.6
			voices.append(sizzle)
		&"flame":  # a roaring jet of fire
			length = 0.8
			var roar := Synth.voice(W.NOISE, 0.0, 0.75, 1.0, 0.55, 2.5)
			roar.lowpass = 0.09
			roar.attack = 0.06
			voices.append(roar)
			var crackle := Synth.voice(W.NOISE, 0.05, 0.6, 1.0, 0.18, 5.0)
			crackle.lowpass = 0.5
			voices.append(crackle)
			var body := Synth.voice(W.SAW, 0.0, 0.7, 110.0, 0.2, 3.0, 70.0)
			body.lowpass = 0.06
			body.vibrato_rate = 14.0
			body.vibrato_depth = 0.05
			voices.append(body)
		&"charge":  # galloping hooves, then the lance's crash
			length = 0.7
			for i in 4:
				voices.append(Synth.voice(W.SINE, i * 0.07, 0.08, 140.0 - i * 10.0, 0.5, 30.0, 70.0))
			var crash := Synth.voice(W.NOISE, 0.3, 0.3, 1.0, 0.5, 12.0)
			crash.lowpass = 0.3
			voices.append(crash)
			voices.append(Synth.voice(W.TRIANGLE, 0.3, 0.35, Synth.note(-2), 0.3, 8.0, Synth.note(-14)))
		&"gunshot":  # a dwarf rifle's sharp crack
			length = 0.25
			var crack := Synth.voice(W.NOISE, 0.0, 0.12, 1.0, 0.6, 30.0)
			crack.lowpass = 0.6
			voices.append(crack)
			voices.append(Synth.voice(W.SINE, 0.0, 0.18, 220.0, 0.5, 20.0, 80.0))
		&"cannon":  # a deep boom with a rolling tail
			length = 0.8
			voices.append(Synth.voice(W.SINE, 0.0, 0.7, 90.0, 0.9, 5.0, 35.0))
			var blast := Synth.voice(W.NOISE, 0.0, 0.6, 1.0, 0.5, 6.0)
			blast.lowpass = 0.12
			voices.append(blast)
		&"snap":  # steel jaws slamming shut
			length = 0.22
			voices.append(Synth.voice(W.SQUARE, 0.0, 0.05, 1800.0, 0.35, 60.0, 900.0))
			var clack := Synth.voice(W.NOISE, 0.0, 0.08, 1.0, 0.5, 45.0)
			clack.lowpass = 0.8
			voices.append(clack)
			voices.append(Synth.voice(W.TRIANGLE, 0.03, 0.18, 640.0, 0.3, 18.0, 420.0))
		&"explosion":  # a powder keg going off
			length = 1.0
			voices.append(Synth.voice(W.SINE, 0.0, 0.9, 70.0, 1.0, 4.0, 28.0))
			var boom := Synth.voice(W.NOISE, 0.0, 0.9, 1.0, 0.7, 4.0)
			boom.lowpass = 0.2
			voices.append(boom)
			var debris := Synth.voice(W.NOISE, 0.2, 0.6, 1.0, 0.2, 8.0)
			debris.lowpass = 0.6
			voices.append(debris)
		&"wail":  # the banshee's rising, warbling scream
			length = 1.1
			var scream := Synth.voice(W.SINE, 0.0, 1.05, 620.0, 0.35, 2.5, 1240.0)
			scream.attack = 0.15
			scream.vibrato_rate = 9.0
			scream.vibrato_depth = 0.05
			voices.append(scream)
			var breath := Synth.voice(W.NOISE, 0.0, 1.0, 1.0, 0.12, 2.5)
			breath.lowpass = 0.25
			voices.append(breath)
		&"raise":  # a corpse rising: rattling bones over a low moan
			length = 0.8
			for i in 5:
				voices.append(Synth.voice(W.TRIANGLE, i * 0.07, 0.06, 900.0 + i * 140.0, 0.25, 40.0, 600.0))
			var moan := Synth.voice(W.SAW, 0.0, 0.75, Synth.note(-24), 0.25, 3.0, Synth.note(-19))
			moan.lowpass = 0.08
			moan.attack = 0.1
			voices.append(moan)
		&"clank":  # iron plates bolted into place
			length = 0.4
			for i in 2:
				voices.append(Synth.voice(W.SQUARE, i * 0.12, 0.2, 380.0 - i * 60.0, 0.3, 14.0, 300.0 - i * 60.0))
				var ring := Synth.voice(W.TRIANGLE, i * 0.12, 0.3, 1320.0, 0.15, 10.0)
				voices.append(ring)
		_:
			push_warning("SoundLibrary: unknown sound '%s'" % id)
			return null
	return Synth.to_stream(Synth.render(voices, length))


## Chords of the loops (semitones from A4): Am – F – C – G, dark-fantasy minor.
const PROGRESSION := [[-12, -9, -5], [-16, -12, -9], [-9, -5, -2], [-14, -10, -7]]


static func build_music(id: StringName) -> AudioStreamWAV:
	match id:
		&"menu":
			return Synth.to_stream(Synth.render(_menu_voices(), 19.2, true), true, 0.7)
		&"battle":
			return Synth.to_stream(Synth.render(_battle_voices(), 12.8, true), true, 0.7)
	push_warning("SoundLibrary: unknown music '%s'" % id)
	return null


## Slow pads and a harp arpeggio (4.8 s per chord).
static func _menu_voices() -> Array:
	var voices: Array = []
	var bar := 4.8
	for c in PROGRESSION.size():
		var chord: Array = PROGRESSION[c]
		for n: int in chord:
			var pad := Synth.voice(W.SAW, c * bar, bar + 1.2, Synth.note(n - 12), 0.12, 0.0)
			pad.attack = 1.2
			pad.release = 1.6
			pad.lowpass = 0.035
			pad.detune = 1.005
			voices.append(pad)
		var pattern := [0, 1, 2, 1, 2, 0, 1, 2]
		for step in 8:
			var pitch: int = chord[pattern[step]] + (12 if step >= 4 else 0)
			var harp := Synth.voice(W.TRIANGLE, c * bar + step * bar / 8.0, 1.2, Synth.note(pitch), 0.16, 3.5)
			voices.append(harp)
	return voices


## Marching drums, bass and pads at 75 bpm (3.2 s per chord).
static func _battle_voices() -> Array:
	var voices: Array = []
	var bar := 3.2
	var beat := bar / 4.0
	for c in PROGRESSION.size():
		var chord: Array = PROGRESSION[c]
		for n: int in chord:
			var pad := Synth.voice(W.SAW, c * bar, bar + 0.6, Synth.note(n - 12), 0.08, 0.0)
			pad.attack = 0.4
			pad.release = 0.8
			pad.lowpass = 0.05
			pad.detune = 1.006
			voices.append(pad)
		for b in 4:
			var t := c * bar + b * beat
			voices.append(Synth.voice(W.SINE, t, 0.35, 95.0, 0.55, 12.0, 45.0))  # war drum
			var bass := Synth.voice(W.TRIANGLE, t, beat * 0.9, Synth.note(chord[0] - 24), 0.3, 2.5)
			voices.append(bass)
			var tick := Synth.voice(W.NOISE, t + beat * 0.5, 0.06, 1.0, 0.12, 50.0)
			voices.append(tick)
		var horn := Synth.voice(W.SAW, c * bar + beat * 2.0, beat * 1.8, Synth.note(chord[2]), 0.1, 1.0)
		horn.attack = 0.15
		horn.lowpass = 0.06
		horn.vibrato_rate = 5.0
		horn.vibrato_depth = 0.01
		voices.append(horn)
	return voices
