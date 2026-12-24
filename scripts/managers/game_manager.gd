extends Node
## GameManager (autoload): global game state, scene flow and language.

signal locale_changed(locale: String)

const SCENE_MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const SCENE_BATTLE := "res://scenes/battle/battle.tscn"

const SUPPORTED_LOCALES: PackedStringArray = ["ru", "en"]
const FALLBACK_LOCALE := "en"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputActions.register()
	set_locale(OS.get_locale_language())


func goto_main_menu() -> void:
	_change_scene(SCENE_MAIN_MENU)


func start_battle() -> void:
	_change_scene(SCENE_BATTLE)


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
