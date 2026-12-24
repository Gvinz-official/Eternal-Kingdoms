class_name SaveManager
extends RefCounted
## Reads and writes the player's progress as a ConfigFile.
##
## Loading never crashes the game: a missing file gives defaults, a damaged
## file is moved aside (".corrupt") and replaced by defaults, and every value
## is type-checked and sanitized. Saving writes a temporary file first and
## then replaces the old one, so an interrupted save cannot destroy progress.

const VERSION := 1
const DEFAULT_PATH := "user://save.cfg"

var path: String = DEFAULT_PATH
## Set by load_data() when the file existed but could not be used.
var last_load_was_corrupt := false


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
		"locale": "",
	}


func exists() -> bool:
	return FileAccess.file_exists(path)


## Loads, validates and sanitizes the save. Always returns a usable dictionary.
func load_data() -> Dictionary:
	last_load_was_corrupt = false
	var data := default_data()
	if not exists():
		return data
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK or not file.has_section("meta") or typeof(file.get_value("meta", "version", null)) != TYPE_INT:
		_set_aside("cannot parse (error %d)" % error)
		return data
	data.faction = _read_string(file, "progress", "faction")
	data.completed_levels = _read_ids(file, "progress", "completed_levels")
	data.captured_territories = _read_ids(file, "progress", "captured_territories")
	data.unlocked_units = _read_ids(file, "progress", "unlocked_units")
	data.gold = maxi(_read_int(file, "progress", "gold"), 0)
	data.marks = maxi(_read_int(file, "progress", "marks"), 0)
	data.locale = _read_string(file, "settings", "locale")
	return data


## Writes the save. Returns false if the file could not be written.
func save_data(data: Dictionary) -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	file.set_value("meta", "saved_at", Time.get_datetime_string_from_system())
	file.set_value("progress", "faction", String(data.get("faction", "")))
	for key in ["completed_levels", "captured_territories", "unlocked_units"]:
		file.set_value("progress", key, PackedStringArray(data.get(key, PackedStringArray())))
	file.set_value("progress", "gold", int(data.get("gold", 0)))
	file.set_value("progress", "marks", int(data.get("marks", 0)))
	file.set_value("settings", "locale", String(data.get("locale", "")))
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
