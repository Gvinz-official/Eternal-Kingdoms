extends Node
## AudioManager (autoload): music and sound effects.
##
## Sounds are played by id (see SoundLibrary.SOUNDS) through a small pool of
## players on the "SFX" bus; the same id is not restarted within a short
## window, so a volley of hits stays readable. Music loops play on the
## "Music" bus and are rendered on a worker thread, so screens never wait.
## Volumes come from the saved settings. Every button in the game clicks
## without extra code: buttons are hooked as they enter the tree.

const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const POOL_SIZE := 10
## Minimum seconds between two plays of the same sound.
const REPEAT_GUARD := 0.06

var _sounds: Dictionary = {}       # id -> AudioStreamWAV (built on first use)
var _music: Dictionary = {}        # id -> AudioStreamWAV
var _music_tasks: Dictionary = {}  # id -> WorkerThreadPool task id
var _music_results: Dictionary = {}
var _last_played: Dictionary = {}  # id -> msec
var _pool: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music_player: AudioStreamPlayer
var _wanted_music: StringName = &""
var _mutex := Mutex.new()
## No sound output at all (screenshot and benchmark tools).
var silent := false
var _sound_task := -1
var _prebuilt_sounds: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_pool.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)
	apply_volumes()
	ProgressionManager.settings_changed.connect(apply_volumes)
	get_tree().node_added.connect(_on_node_added)
	if is_music_enabled():
		# Real runs render everything on a worker thread up front, so the
		# first play of a sound never stalls a frame. Tests build lazily.
		_sound_task = WorkerThreadPool.add_task(_render_all_sounds, false, "sound effects")
		set_process(true)
		for id in SoundLibrary.MUSIC:
			_start_music_render(id)


## Sound is output only when it can be heard: headless runs (tests, tools)
## use a dummy driver that never mixes, so playbacks would never be released.
## Tools that render with a display but the dummy audio driver set
## [member silent] (that driver cannot be detected from a script).
func is_output_enabled() -> bool:
	return not silent and DisplayServer.get_name() != "headless"


## Music is rendered only when it can be heard.
func is_music_enabled() -> bool:
	return is_output_enabled()


func apply_volumes() -> void:
	_set_bus_volume(BUS_MUSIC, ProgressionManager.get_music_volume())
	_set_bus_volume(BUS_SFX, ProgressionManager.get_sfx_volume())


## Plays a sound effect. Returns false if it was skipped (muted, repeated
## too soon or unknown).
func play_sfx(id: StringName, pitch_variation := 0.0) -> bool:
	if ProgressionManager.get_sfx_volume() <= 0.0:
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(id, -100000)) < int(REPEAT_GUARD * 1000.0):
		return false
	var stream := get_sound(id)
	if stream == null:
		return false
	_last_played[id] = now
	var player := _pool[_next_player]
	_next_player = (_next_player + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation) if pitch_variation > 0.0 else 1.0
	if is_output_enabled():
		player.play()
	return true


## The stream of a sound, built on first use. While the start-up render is
## still running, a missing sound is skipped instead of being built on the
## main thread (that would stall a frame).
func get_sound(id: StringName) -> AudioStreamWAV:
	if not _sounds.has(id):
		if _sound_task != -1:
			return null
		_sounds[id] = SoundLibrary.build_sound(id)
	return _sounds[id]


## Starts a music loop (or keeps it if already playing). "" stops the music.
func play_music(id: StringName) -> void:
	_wanted_music = id
	if id == &"":
		_music_player.stop()
		return
	if not is_music_enabled():
		return
	var stream := _get_music(id)
	if stream == null:
		_start_music_render(id)  # starts when ready, see _process
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.play()


func get_current_music() -> StringName:
	return _wanted_music


func _process(_delta: float) -> void:
	if _sound_task != -1 and WorkerThreadPool.is_task_completed(_sound_task):
		WorkerThreadPool.wait_for_task_completion(_sound_task)
		_sound_task = -1
		_mutex.lock()
		for id: StringName in _prebuilt_sounds:
			if not _sounds.has(id):
				_sounds[id] = _prebuilt_sounds[id]
		_prebuilt_sounds.clear()
		_mutex.unlock()
	for id: StringName in _music_tasks.keys():
		if WorkerThreadPool.is_task_completed(_music_tasks[id]):
			WorkerThreadPool.wait_for_task_completion(_music_tasks[id])
			_music_tasks.erase(id)
			_mutex.lock()
			_music[id] = _music_results.get(id)
			_mutex.unlock()
			if id == _wanted_music:
				play_music(id)
	set_process(not _music_tasks.is_empty() or _sound_task != -1)


func _get_music(id: StringName) -> AudioStreamWAV:
	return _music.get(id)


func _start_music_render(id: StringName) -> void:
	if _music.has(id) or _music_tasks.has(id) or not SoundLibrary.MUSIC.has(id):
		return
	_music_tasks[id] = WorkerThreadPool.add_task(_render_music.bind(id), false, "music %s" % id)
	set_process(true)


func _render_all_sounds() -> void:
	for id in SoundLibrary.SOUNDS:
		var stream := SoundLibrary.build_sound(id)
		_mutex.lock()
		_prebuilt_sounds[id] = stream
		_mutex.unlock()


func _render_music(id: StringName) -> void:
	var stream := SoundLibrary.build_music(id)
	_mutex.lock()
	_music_results[id] = stream
	_mutex.unlock()


## Stops every sound and waits until the audio server has released them;
## call before quitting so no playback outlives the game.
func shutdown() -> void:
	_wanted_music = &""
	for player in _pool + [_music_player]:
		player.stop()
		player.stream = null
	await get_tree().process_frame
	await get_tree().process_frame


func _exit_tree() -> void:
	if _sound_task != -1:
		WorkerThreadPool.wait_for_task_completion(_sound_task)
		_sound_task = -1
	for id: StringName in _music_tasks:
		WorkerThreadPool.wait_for_task_completion(_music_tasks[id])
	_music_tasks.clear()
	# Stop playbacks so the audio server releases their streams on quit.
	for player in _pool + [_music_player]:
		player.stop()
		player.stream = null
	_sounds.clear()
	_music.clear()
	_music_results.clear()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta(&"silent"):
		(node as BaseButton).pressed.connect(play_sfx.bind(&"click", 0.0))


static func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


static func _set_bus_volume(bus_name: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
