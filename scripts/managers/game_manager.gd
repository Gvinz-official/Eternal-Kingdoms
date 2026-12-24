extends Node
## GameManager (autoload): global game state, scene flow and language.

signal locale_changed(locale: String)

const SCENE_MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const SCENE_BATTLE := "res://scenes/battle/battle.tscn"
## Level played from the main menu until the territory map exists (Stage 6).
const DEFAULT_LEVEL_PATH := "res://resources/levels/forest_edge/forest_edge_1.tres"

const SUPPORTED_LOCALES: PackedStringArray = ["ru", "en"]
const FALLBACK_LOCALE := "en"

## Level the next battle will play.
var current_level: LevelData


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputActions.register()
	set_locale(OS.get_locale_language())


func goto_main_menu() -> void:
	_change_scene(SCENE_MAIN_MENU)


## Opens the battle scene for a level (default: the current/first level).
func start_battle(level: LevelData = null) -> void:
	if level != null:
		current_level = level
	_change_scene(SCENE_BATTLE)


## The level to play: the chosen one, or the default level.
func get_current_level() -> LevelData:
	if current_level == null:
		current_level = load(DEFAULT_LEVEL_PATH) as LevelData
	return current_level


func quit_game() -> void:
	get_tree().quit()


## Switches the game language at runtime. Unsupported locales fall back to
## English. Returns the locale that was applied.
func set_locale(locale: String) -> String:
	var language := locale.split("_")[0].to_lower()
	if not SUPPORTED_LOCALES.has(language):
		language = FALLBACK_LOCALE
	if TranslationServer.get_locale() != language:
		TranslationServer.set_locale(language)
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
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("GameManager: cannot open scene '%s' (error %d)" % [path, error])
