extends Control
## Main menu: start the game, change faction, switch language, open
## settings, quit.

@onready var _play_button: Button = %PlayButton
@onready var _faction_button: Button = %FactionButton
@onready var _language_button: Button = %LanguageButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(GameManager.start_game)
	_faction_button.pressed.connect(GameManager.goto_faction_select)
	# Before the first choice "Play" already opens the faction screen.
	_faction_button.visible = ProgressionManager.has_chosen_faction() \
		and FactionManager.get_playable_factions().size() > 1
	_language_button.pressed.connect(GameManager.cycle_locale)
	_settings_button.pressed.connect(open_settings)
	_quit_button.pressed.connect(GameManager.quit_game)
	_quit_button.visible = not OS.has_feature("web")
	_refresh_language_button()
	_add_corner_labels()
	_play_button.grab_focus()


## The chosen faction in the top-left corner (with its resource) and the
## game version in the bottom-right one.
func _add_corner_labels() -> void:
	if ProgressionManager.has_chosen_faction():
		var faction := FactionManager.get_selected_faction()
		if faction != null:
			var badge := PanelContainer.new()
			badge.name = "FactionBadge"
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.05, 0.03, 0.07, 0.8)
			style.border_color = Color(faction.economy.pickup_color, 0.7)
			style.set_border_width_all(2)
			style.set_corner_radius_all(10)
			style.set_content_margin_all(8)
			style.content_margin_right = 16
			badge.add_theme_stylebox_override(&"panel", style)
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 8)
			badge.add_child(row)
			var icon := ResourceIcon.new()
			icon.custom_minimum_size = Vector2(36, 36)
			icon.color = faction.economy.pickup_color
			icon.style = faction.economy.pickup_style
			row.add_child(icon)
			var label := Label.new()
			label.text = tr("MENU_FACTION") % tr(faction.display_name)
			label.add_theme_font_size_override(&"font_size", 17)
			label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(label)
			add_child(badge)
			badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	var version := Label.new()
	version.name = "Version"
	version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "")
	version.add_theme_font_size_override(&"font_size", 14)
	version.modulate = Color(1, 1, 1, 0.55)
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)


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
