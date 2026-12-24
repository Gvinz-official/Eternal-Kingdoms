extends Control
## Main menu: start the game, switch language, quit.

@onready var _play_button: Button = %PlayButton
@onready var _language_button: Button = %LanguageButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(func() -> void: GameManager.start_battle())
	_language_button.pressed.connect(GameManager.cycle_locale)
	_quit_button.pressed.connect(GameManager.quit_game)
	_quit_button.visible = not OS.has_feature("web")
	_refresh_language_button()
	_play_button.grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_language_button()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.quit_game()


func _refresh_language_button() -> void:
	_language_button.text = tr("MENU_LANGUAGE") % tr("LANGUAGE_NAME")
