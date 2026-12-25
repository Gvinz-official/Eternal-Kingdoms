extends Control
## Main menu: start the game, switch language, open settings, quit.

@onready var _play_button: Button = %PlayButton
@onready var _language_button: Button = %LanguageButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(GameManager.start_game)
	_language_button.pressed.connect(GameManager.cycle_locale)
	_settings_button.pressed.connect(open_settings)
	_quit_button.pressed.connect(GameManager.quit_game)
	_quit_button.visible = not OS.has_feature("web")
	_refresh_language_button()
	_play_button.grab_focus()


func open_settings() -> SettingsPanel:
	var panel := SettingsPanel.open_over(self)
	panel.closed.connect(_settings_button.grab_focus)
	return panel


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_language_button()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.quit_game()


func _refresh_language_button() -> void:
	_language_button.text = tr("MENU_LANGUAGE") % tr("LANGUAGE_NAME")
