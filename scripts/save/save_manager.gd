class_name SaveManager
extends RefCounted
## Reads and writes the player's progress as a ConfigFile.
##
## Loading never crashes the game: a missing file gives defaults, a damaged
## file is moved aside (".corrupt") and replaced by defaults, and every value
## is type-checked and sanitized. Saving writes a temporary file first and
## then replaces the old one, so an interrupted save cannot destroy progress.
##
## Versions: 1 — progress and language; 2 — upgrades, volumes, graphics
## quality and fullscreen; 3 — every playable faction keeps its own campaign
## progress ("progress" holds the active faction, "progress_<id>" the others);
## 4 — best stars (1-3) of each won level; territories whose all-stars reward was paid.
## Older saves are upgraded on load (missing values get defaults);
## a save from a newer game version is read as far as it is understood.

const VERSION := 4
## Keys of one faction's campaign progress.
const PROGRESS_KEYS: PackedStringArray = ["completed_levels", "captured_territories", "unlocked_units",
	"gold", "marks", "upgrades", "level_stars", "star_territories"]
## Section prefix of the factions that are not being played.
const OTHER_PROGRESS_PREFIX := "progress_"
const QUALITY_LEVELS: PackedStringArray = ["high", "low"]
## Highest level a stored upgrade may have (guards against edited saves).
const MAX_UPGRADE_LEVEL := 10
const DEFAULT_PATH := "user://save.cfg"

var path: String = DEFAULT_PATH
## Set by load_data() when the file existed but could not be used.
var last_load_was_corrupt := false
## Version of the file read by the last load_data() (0 if there was none).
var last_loaded_version := 0


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


## Default progress of a fresh game.
static func default_data() -> Dictionary:
	return {
		"faction": "",
		"completed_levels": PackedStringArray(),
		"captured_territories": PackedStringArray(),
		"unlocked_units": PackedStringArray(),
		"gold": 0,
		"marks": 0,
		"upgrades": {},
		"level_stars": {},  # level id -> best stars (1-3)
		"star_territories": PackedStringArray(),  # territories whose all-stars reward was paid
		"faction_progress": {},  # faction id -> progress (PROGRESS_KEYS) of the factions not played now
		"locale": "",
		"music_volume": 0.6,
		"sfx_volume": 0.8,
		"quality": "high",
		"fullscreen": false,
	}


func exists() -> bool:
	return FileAccess.file_exists(path)


## Campaign progress of a faction that has not played yet.
static func default_progress() -> Dictionary:
	var data := default_data()
	var progress := {}
	for key in PROGRESS_KEYS:
		progress[key] = data[key]
	return progress


## Loads, validates and sanitizes the save. Always returns a usable dictionary.
func load_data() -> Dictionary:
	last_load_was_corrupt = false
	last_loaded_version = 0
	var data := default_data()
	if not exists():
		return data
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK or not file.has_section("meta") or typeof(file.get_value("meta", "version", null)) != TYPE_INT:
		_set_aside("cannot parse (error %d)" % error)
		return data
	last_loaded_version = file.get_value("meta", "version")
	if last_loaded_version > VERSION:
		push_warning("SaveManager: save '%s' comes from a newer version (%d); reading what is known" % [path,
			last_loaded_version])
	data.faction = _read_string(file, "progress", "faction")
	data.merge(_read_progress(file, "progress"), true)
	for section in file.get_sections():
		var faction_id := section.trim_prefix(OTHER_PROGRESS_PREFIX)
		if section.begins_with(OTHER_PROGRESS_PREFIX) and not faction_id.is_empty() \
				and faction_id != data.faction:
			data.faction_progress[faction_id] = _read_progress(file, section)
	data.locale = _read_string(file, "settings", "locale")
	data.music_volume = _read_volume(file, "music_volume", data.music_volume)
	data.sfx_volume = _read_volume(file, "sfx_volume", data.sfx_volume)
	var quality := _read_string(file, "settings", "quality")
	if QUALITY_LEVELS.has(quality):
		data.quality = quality
	var fullscreen: Variant = file.get_value("settings", "fullscreen", false)
	data.fullscreen = fullscreen if typeof(fullscreen) == TYPE_BOOL else false
	return data


## Writes the save. Returns false if the file could not be written.
func save_data(data: Dictionary) -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	file.set_value("meta", "saved_at", Time.get_datetime_string_from_system())
	file.set_value("progress", "faction", String(data.get("faction", "")))
	_write_progress(file, "progress", data)
	var others: Dictionary = data.get("faction_progress", {})
	for faction_id: Variant in others:
		if typeof(others[faction_id]) == TYPE_DICTIONARY and String(faction_id) != String(data.get("faction", "")):
			_write_progress(file, OTHER_PROGRESS_PREFIX + String(faction_id), others[faction_id])
	file.set_value("settings", "locale", String(data.get("locale", "")))
	file.set_value("settings", "music_volume", float(data.get("music_volume", 0.6)))
	file.set_value("settings", "sfx_volume", float(data.get("sfx_volume", 0.8)))
	file.set_value("settings", "quality", String(data.get("quality", "high")))
	file.set_value("settings", "fullscreen", bool(data.get("fullscreen", false)))
	var temp_path := path + ".tmp"
	var error := file.save(temp_path)
	if error != OK:
		push_warning("SaveManager: cannot write '%s' (error %d)" % [temp_path, error])
		return false
	error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		push_warning("SaveManager: cannot replace '%s' (error %d)" % [path, error])
		return false
	return true


## Removes the save (new game, tests).
func delete() -> void:
	for file_path in [path, path + ".tmp"]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)


func _set_aside(reason: String) -> void:
	last_load_was_corrupt = true
	push_warning("SaveManager: save '%s' is damaged (%s); starting with a fresh one" % [path, reason])
	DirAccess.rename_absolute(path, path + ".corrupt")


static func _read_progress(file: ConfigFile, section: String) -> Dictionary:
	return {
		"completed_levels": _read_ids(file, section, "completed_levels"),
		"captured_territories": _read_ids(file, section, "captured_territories"),
		"unlocked_units": _read_ids(file, section, "unlocked_units"),
		"gold": maxi(_read_int(file, section, "gold"), 0),
		"marks": maxi(_read_int(file, section, "marks"), 0),
		"upgrades": _read_levels(file, section, "upgrades"),
		"level_stars": _read_stars(file, section, "level_stars"),
		"star_territories": _read_ids(file, section, "star_territories"),
	}


static func _write_progress(file: ConfigFile, section: String, progress: Dictionary) -> void:
	for key in ["completed_levels", "captured_territories", "unlocked_units", "star_territories"]:
		file.set_value(section, key, PackedStringArray(progress.get(key, PackedStringArray())))
	file.set_value(section, "gold", int(progress.get("gold", 0)))
	file.set_value(section, "marks", int(progress.get("marks", 0)))
	file.set_value(section, "upgrades", Dictionary(progress.get("upgrades", {})))
	file.set_value(section, "level_stars", Dictionary(progress.get("level_stars", {})))


static func _read_string(file: ConfigFile, section: String, key: String) -> String:
	var value: Variant = file.get_value(section, key, "")
	return value if typeof(value) == TYPE_STRING else ""


static func _read_int(file: ConfigFile, section: String, key: String) -> int:
	var value: Variant = file.get_value(section, key, 0)
	return value if typeof(value) == TYPE_INT else 0


static func _read_ids(file: ConfigFile, section: String, key: String) -> PackedStringArray:
	var value: Variant = file.get_value(section, key, PackedStringArray())
	var result := PackedStringArray()
	if typeof(value) != TYPE_PACKED_STRING_ARRAY and typeof(value) != TYPE_ARRAY:
		return result
	for item: Variant in value:
		if typeof(item) == TYPE_STRING and not String(item).is_empty() and not result.has(item):
			result.append(item)
	return result


## Upgrade levels: only string keys with whole levels in range are kept.
static func _read_levels(file: ConfigFile, section: String, key: String) -> Dictionary:
	var value: Variant = file.get_value(section, key, {})
	var result := {}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for id: Variant in value:
		var level: Variant = value[id]
		if (typeof(id) == TYPE_STRING or typeof(id) == TYPE_STRING_NAME) and not String(id).is_empty() \
				and typeof(level) == TYPE_INT and level > 0:
			result[String(id)] = mini(level, MAX_UPGRADE_LEVEL)
	return result


## Level stars: string keys with whole values 1-3 are kept.
static func _read_stars(file: ConfigFile, section: String, key: String) -> Dictionary:
	var value: Variant = file.get_value(section, key, {})
	var result := {}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for id: Variant in value:
		var stars: Variant = value[id]
		if (typeof(id) == TYPE_STRING or typeof(id) == TYPE_STRING_NAME) and not String(id).is_empty() \
				and typeof(stars) == TYPE_INT and stars >= 1:
			result[String(id)] = mini(stars, 3)
	return result


static func _read_volume(file: ConfigFile, key: String, fallback: float) -> float:
	var value: Variant = file.get_value("settings", key, fallback)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return fallback
	var volume := float(value)
	return clampf(volume, 0.0, 1.0) if is_finite(volume) else fallback
