class_name SettingsPanel
extends Control
## Settings overlay: language, music and sound volume, graphics quality and
## (on desktop) fullscreen. Opens over any screen, works while the game is
## paused, and saves every change at once through ProgressionManager.

signal closed

const SCENE := "res://scenes/ui/settings_panel.tscn"
const LANGUAGES := [["ru", "Русский"], ["en", "English"]]
const QUALITIES := ["high", "low"]

var _language: OptionButton
var _music: HSlider
var _music_value: Label
var _sfx: HSlider
var _sfx_value: Label
var _quality: OptionButton
var _fullscreen: CheckButton  # desktop only
var _close: Button
var _holder: CanvasLayer


## Opens the panel above everything else; returns it (tests listen to it).
static func open_over(parent: Node) -> SettingsPanel:
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := (load(SCENE) as PackedScene).instantiate() as SettingsPanel
	panel._holder = layer
	layer.add_child(panel)
	parent.add_child(layer)
	return panel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var items: VBoxContainer = %Items
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 16)
	items.add_child(grid)
	items.move_child(grid, 1)

	_language = OptionButton.new()
	for entry: Array in LANGUAGES:
		_language.add_item(entry[1])
	_language.item_selected.connect(func(index: int) -> void: GameManager.set_locale(LANGUAGES[index][0]))
	_add_row(grid, "SETTINGS_LANGUAGE", _language)

	_music = _slider()
	_music_value = _value_label()
	_music.value_changed.connect(func(v: float) -> void: ProgressionManager.set_setting("music_volume", v / 100.0))
	_add_row(grid, "SETTINGS_MUSIC", _pair(_music, _music_value))

	_sfx = _slider()
	_sfx_value = _value_label()
	_sfx.value_changed.connect(func(v: float) -> void: ProgressionManager.set_setting("sfx_volume", v / 100.0))
	_sfx.drag_ended.connect(func(_changed: bool) -> void: AudioManager.play_sfx(&"pickup"))
	_add_row(grid, "SETTINGS_SFX", _pair(_sfx, _sfx_value))

	_quality = OptionButton.new()
	_quality.item_selected.connect(func(index: int) -> void: ProgressionManager.set_setting("quality", QUALITIES[index]))
	_add_row(grid, "SETTINGS_QUALITY", _quality)

	if GameManager.supports_fullscreen_toggle():
		_fullscreen = CheckButton.new()
		_fullscreen.toggled.connect(func(on: bool) -> void: ProgressionManager.set_setting("fullscreen", on))
		_add_row(grid, "SETTINGS_FULLSCREEN", _fullscreen)
		_fullscreen.flat = true
		_fullscreen.custom_minimum_size = Vector2(0, 40)
		_fullscreen.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_fullscreen.add_theme_icon_override(&"checked", _toggle_icon(true))
		_fullscreen.add_theme_icon_override(&"unchecked", _toggle_icon(false))

	_close = %CloseButton
	_close.pressed.connect(close)
	ProgressionManager.settings_changed.connect(refresh)
	refresh()
	_close.grab_focus.call_deferred()
	UiMotion.pop_in.call_deferred($Center/Panel)


func refresh() -> void:
	var locale := GameManager.get_locale()
	for i in LANGUAGES.size():
		if LANGUAGES[i][0] == locale:
			_language.select(i)
	_music.set_value_no_signal(roundf(ProgressionManager.get_music_volume() * 100.0))
	_sfx.set_value_no_signal(roundf(ProgressionManager.get_sfx_volume() * 100.0))
	_music_value.text = "%d%%" % int(_music.value)
	_sfx_value.text = "%d%%" % int(_sfx.value)
	var selected_quality := QUALITIES.find(ProgressionManager.get_quality())
	_quality.clear()
	_quality.add_item(tr("SETTINGS_QUALITY_HIGH"))
	_quality.add_item(tr("SETTINGS_QUALITY_LOW"))
	_quality.select(maxi(selected_quality, 0))
	if _fullscreen != null:
		_fullscreen.set_pressed_no_signal(ProgressionManager.is_fullscreen())


func close() -> void:
	closed.emit()
	if _holder != null:
		_holder.queue_free()
	else:
		queue_free()


func get_music_slider() -> HSlider:
	return _music


func get_sfx_slider() -> HSlider:
	return _sfx


func get_quality_option() -> OptionButton:
	return _quality


func get_language_option() -> OptionButton:
	return _language


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _quality != null:
		refresh()


func _add_row(grid: GridContainer, key: String, control: Control) -> void:
	var label := Label.new()
	label.text = key
	label.add_theme_font_size_override(&"font_size", 20)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(label)
	control.custom_minimum_size.x = maxf(control.custom_minimum_size.x, 300.0)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


func _slider() -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(230, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.13, 0.1, 0.16)
	track.border_color = Color(0.85, 0.65, 0.25, 0.7)
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color(0.32, 0.82, 0.66)
	fill.border_color = Color(0.6, 1.0, 0.85, 0.8)
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	slider.add_theme_icon_override(&"grabber", _grabber_icon(Color(0.98, 0.84, 0.42)))
	slider.add_theme_icon_override(&"grabber_highlight", _grabber_icon(Color(1.0, 0.93, 0.65)))
	return slider


## A pill-shaped switch: green with the knob right when on.
static func _toggle_icon(on: bool) -> ImageTexture:
	var w := 56
	var h := 28
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := Color(0.32, 0.82, 0.66) if on else Color(0.2, 0.16, 0.24)
	var border := Color(0.85, 0.65, 0.25)
	var knob_x := w - h * 0.5 if on else h * 0.5
	var r := h * 0.5 - 0.5
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, h * 0.5, w - h * 0.5)
			var d := p.distance_to(Vector2(cx, h * 0.5))
			if d > r:
				continue
			var color := border if d > r - 1.5 else track
			var kd := p.distance_to(Vector2(knob_x, h * 0.5))
			if kd < r - 3.0:
				color = Color(0.98, 0.84, 0.42).lerp(Color.WHITE, 0.2 * (1.0 - kd / r))
			color.a = clampf(r - d, 0.0, 1.0)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


## A round gold knob (drawn once; no image assets needed).
static func _grabber_icon(color: Color) -> ImageTexture:
	var size := 22
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size, size) * 0.5 - Vector2(0.5, 0.5)
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(center)
			if d <= size * 0.5 - 0.5:
				var edge := clampf(size * 0.5 - 0.5 - d, 0.0, 1.0)
				var shade := color.darkened(0.35) if d > size * 0.5 - 3.0 else color.lerp(Color.WHITE, 0.25 * (1.0 - d / (size * 0.5)))
				shade.a = edge
				image.set_pixel(x, y, shade)
	return ImageTexture.create_from_image(image)


func _value_label() -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.custom_minimum_size = Vector2(56, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override(&"font_size", 18)
	return label


func _pair(slider: HSlider, value: Label) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	box.add_child(slider)
	box.add_child(value)
	slider.value_changed.connect(func(v: float) -> void: value.text = "%d%%" % int(v))
	return box
