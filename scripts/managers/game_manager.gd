extends Node
## GameManager (autoload): scene flow (menu → faction → map → army → battle),
## the battle about to be played and the game language.

signal locale_changed(locale: String)

const SCENE_MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const SCENE_FACTION_SELECT := "res://scenes/menus/faction_select.tscn"
const SCENE_WORLD_MAP := "res://scenes/world_map/world_map.tscn"
const SCENE_UNIT_SELECT := "res://scenes/menus/unit_select.tscn"
const SCENE_BATTLE := "res://scenes/battle/battle.tscn"
const SCENE_UPGRADES := "res://scenes/menus/upgrades.tscn"
## Level used when a battle is opened without the map (tests, debugging).
const DEFAULT_LEVEL_PATH := "res://resources/levels/forest_edge/forest_edge_1.tres"

const SUPPORTED_LOCALES: PackedStringArray = ["ru", "en"]
const FALLBACK_LOCALE := "en"

## Level the next battle will play.
var current_level: LevelData
## Territory the current level belongs to (null outside the campaign).
var current_territory: TerritoryData
## Cards chosen for the next battle (empty: the battle uses the whole roster).
var current_deck: Array[UnitData] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputActions.register()
	ensure_translations()
	var saved_locale := ProgressionManager.get_locale()
	set_locale(saved_locale if not saved_locale.is_empty() else OS.get_locale_language(), false)
	if ProgressionManager.has_chosen_faction():
		FactionManager.select_faction(ProgressionManager.get_faction_id())
	AudioManager.play_music(&"menu")
	apply_display_settings()
	ProgressionManager.settings_changed.connect(apply_display_settings)


func goto_main_menu() -> void:
	_change_scene(SCENE_MAIN_MENU)


## "Play": the faction screen on the first run, the campaign map afterwards.
func start_game() -> void:
	var faction := FactionManager.get_faction(ProgressionManager.get_faction_id()) \
		if ProgressionManager.has_chosen_faction() else null
	if faction == null or not faction.is_playable:
		goto_faction_select()
	else:
		goto_world_map()


func goto_faction_select() -> void:
	_change_scene(SCENE_FACTION_SELECT)


## Remembers the player's faction and opens the map.
func choose_faction(faction_id: StringName) -> bool:
	if not FactionManager.select_faction(faction_id):
		return false
	ProgressionManager.set_faction(faction_id)
	goto_world_map()
	return true


func goto_world_map() -> void:
	_change_scene(SCENE_WORLD_MAP)


func goto_upgrades() -> void:
	_change_scene(SCENE_UPGRADES)


## Opens army selection for a level of a territory.
func open_level(territory: TerritoryData, level: LevelData) -> void:
	current_territory = territory
	current_level = level
	_change_scene(SCENE_UNIT_SELECT)


## Opens the battle scene for a level (default: the current/first level).
## [param deck] replaces the chosen cards when given.
func start_battle(level: LevelData = null, deck: Array[UnitData] = []) -> void:
	if level != null:
		current_level = level
	if not deck.is_empty():
		current_deck = deck
	_change_scene(SCENE_BATTLE)


## Leaves a battle: back to the map inside the campaign, else to the menu.
func leave_battle() -> void:
	if current_territory != null:
		goto_world_map()
	else:
		goto_main_menu()


## The level to play: the chosen one, or the default level.
func get_current_level() -> LevelData:
	if current_level == null:
		current_level = load(DEFAULT_LEVEL_PATH) as LevelData
	return current_level


func _exit_tree() -> void:
	# Cached textures live in static variables; release them before the
	# engine checks for leaks on exit.
	FigureCache.clear()
	DrawingCache.release()


## Fullscreen is a desktop option; phones are always fullscreen.
func supports_fullscreen_toggle() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name() != "headless"


func apply_display_settings() -> void:
	if not supports_fullscreen_toggle():
		return
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if ProgressionManager.is_fullscreen() \
		else DisplayServer.WINDOW_MODE_WINDOWED
	var current := DisplayServer.window_get_mode()
	var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != (wanted == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(wanted)


func quit_game() -> void:
	await AudioManager.shutdown()
	get_tree().quit()


## Texts normally come from the .translation files the editor imports from
## localization/*.csv. When the game runs from a checkout that was never
## imported (or the import failed), they are missing and every label shows
## its raw key, so the CSV is read directly instead.
func ensure_translations() -> void:
	for locale in SUPPORTED_LOCALES:
		var existing := TranslationServer.get_translation_object(locale)
		if existing != null and existing.locale.begins_with(locale) \
				and existing.get_message(&"MENU_PLAY") != &"":
			continue
		var loaded := load_csv_translation("res://localization/%s.csv" % locale, locale)
		if loaded != null:
			TranslationServer.add_translation(loaded)


## Reads one language column of a localization CSV ("keys,<locale>").
static func load_csv_translation(path: String, locale: String) -> Translation:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("GameManager: no translations at %s" % path)
		return null
	var header := file.get_csv_line()
	var column := header.find(locale)
	if column < 1:
		return null
	var translation := Translation.new()
	translation.locale = locale
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() <= column or row[0].strip_edges().is_empty():
			continue
		translation.add_message(row[0], row[column].c_unescape())
	return translation


## Switches the game language at runtime. Unsupported locales fall back to
## English. The choice is saved unless [param remember] is false.
## Returns the locale that was applied.
func set_locale(locale: String, remember := true) -> String:
	var language := locale.split("_")[0].to_lower()
	if not SUPPORTED_LOCALES.has(language):
		language = FALLBACK_LOCALE
	if TranslationServer.get_locale() != language:
		TranslationServer.set_locale(language)
	if remember:
		ProgressionManager.set_locale(language)
	locale_changed.emit(language)
	return language


func get_locale() -> String:
	return TranslationServer.get_locale().split("_")[0]


## Moves to the next supported language and returns it.
func cycle_locale() -> String:
	var index := SUPPORTED_LOCALES.find(get_locale())
	return set_locale(SUPPORTED_LOCALES[(index + 1) % SUPPORTED_LOCALES.size()])


func _change_scene(path: String) -> void:
	get_tree().paused = false
	if path != SCENE_BATTLE:
		AudioManager.play_music(&"menu")  # the battle scene starts its own music
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("GameManager: cannot open scene '%s' (error %d)" % [path, error])
		return
	UiMotion.fade_in()
