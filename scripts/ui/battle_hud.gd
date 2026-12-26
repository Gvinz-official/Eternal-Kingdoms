class_name BattleHud
extends CanvasLayer
## Battle interface: resource counter, unit card bar, wave indicator,
## warnings, feedback messages, pause menu and victory/defeat screens. Emits intents; the Battle controller decides what
## they mean. Card availability is read (never changed) from [Deployment].

signal card_pressed(unit: UnitData)
signal pause_requested
signal resume_requested
signal main_menu_requested
signal retry_requested

const VICTORY_COLOR := Color(0.98, 0.84, 0.42)
const DEFEAT_COLOR := Color(0.95, 0.35, 0.3)
const WARNING_COLOR := Color(1.0, 0.38, 0.28)

const UNIT_CARD_SCENE := preload("res://scenes/ui/unit_card.tscn")
const MESSAGE_SECONDS := 1.6

var _cards: Array[UnitCard] = []
var _message_tween: Tween
var _deployment: Deployment
var _resource_tween: Tween
var _waves: WaveManager
var _boss: BossController
var _wave_count: int = 0
var _banner_tween: Tween
var _reward_text := ""
var _result_stars := 0
var _result_banner: ResultBanner
var _reward_chips: HBoxContainer
var _unlock_cards: HBoxContainer
const DEFEAT_TIP_COUNT := 5

@onready var _card_bar: HBoxContainer = %CardBar
@onready var _message_label: Label = %MessageLabel
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _menu_button: Button = %MenuButton
@onready var _resume_button: Button = %ResumeButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _pause_settings_button: Button = %PauseSettingsButton
@onready var _debug_hint: Label = %DebugHint
@onready var _resource_panel: Control = %ResourcePanel
@onready var _resource_icon: ResourceIcon = %ResourceIcon
@onready var _resource_label: Label = %ResourceLabel
var _secondary_icon: ResourceIcon
var _secondary_label: Label
@onready var _wave_panel: Control = %WavePanel
@onready var _wave_label: Label = %WaveLabel
@onready var _wave_progress: WaveProgressBar = %WaveProgress
@onready var _wave_status: Label = %WaveStatus
@onready var _banner_label: Label = %BannerLabel
@onready var _boss_panel: Control = %BossPanel
@onready var _boss_name: Label = %BossName
@onready var _boss_bar: ProgressBar = %BossBar
@onready var _result_overlay: Control = %ResultOverlay
@onready var _result_title: Label = %ResultTitle
@onready var _result_text: Label = %ResultText
@onready var _rewards_label: Label = %RewardsLabel
@onready var _retry_button: Button = %RetryButton
@onready var _result_menu_button: Button = %ResultMenuButton


func _ready() -> void:
	_build_result_extras()
	_menu_button.pressed.connect(pause_requested.emit)
	_resume_button.pressed.connect(resume_requested.emit)
	_main_menu_button.pressed.connect(main_menu_requested.emit)
	_pause_settings_button.pressed.connect(open_settings)
	_retry_button.pressed.connect(retry_requested.emit)
	_result_menu_button.pressed.connect(main_menu_requested.emit)
	_pause_overlay.hide()
	_result_overlay.hide()
	_message_label.modulate.a = 0.0
	_banner_label.modulate.a = 0.0
	_wave_panel.hide()


## Builds one card per unit, in order. [param deployment] (optional) is used
## to show which cards can be used right now.
func setup(units: Array[UnitData], deployment: Deployment = null,
		economy: EconomyConfig = null) -> void:
	_deployment = deployment
	if economy != null:
		_resource_icon.color = economy.pickup_color
		_resource_icon.style = economy.pickup_style
		_resource_panel.tooltip_text = economy.display_name
	for card in _cards:
		card.queue_free()
	_cards.clear()
	for unit in units:
		var card := UNIT_CARD_SCENE.instantiate() as UnitCard
		card.setup(unit)
		card.card_pressed.connect(card_pressed.emit)
		_card_bar.add_child(card)
		card.set_resource_color(_resource_icon.color, _resource_icon.style)
		if economy != null and economy.has_secondary():
			card.set_secondary_resource(economy.secondary_color, economy.secondary_style)
		_cards.append(card)


func get_cards() -> Array[UnitCard]:
	return _cards


func set_resource_amount(amount: int) -> void:
	var previous := _resource_label.text
	_resource_label.text = str(amount)
	if previous != _resource_label.text and is_inside_tree():
		if _resource_tween != null:
			_resource_tween.kill()
		_resource_label.pivot_offset = _resource_label.size * 0.5
		_resource_label.scale = Vector2(1.18, 1.18)
		_resource_tween = create_tween()
		_resource_tween.tween_property(_resource_label, "scale", Vector2.ONE, 0.2)


## Adds the second resource's counter (the dwarves' metal) under the first.
func show_secondary(economy: EconomyConfig) -> void:
	if _secondary_label != null:
		return
	_resource_icon.custom_minimum_size.y = 38
	var row := HBoxContainer.new()
	row.name = "SecondaryRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.tooltip_text = economy.secondary_display_name
	_secondary_icon = ResourceIcon.new()
	_secondary_icon.custom_minimum_size = Vector2(20, 20)
	_secondary_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_secondary_icon.color = economy.secondary_color
	_secondary_icon.style = economy.secondary_style
	_secondary_label = Label.new()
	_secondary_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_secondary_label.add_theme_font_size_override(&"font_size", 18)
	_secondary_label.add_theme_constant_override(&"outline_size", 4)
	_secondary_label.add_theme_color_override(&"font_color", economy.secondary_color.lightened(0.3))
	_secondary_label.text = "0"
	row.add_child(_secondary_icon)
	row.add_child(_secondary_label)
	_resource_panel.add_child(row)
	_resource_label.add_theme_font_size_override(&"font_size", 22)


func has_secondary() -> bool:
	return _secondary_label != null


func set_secondary_amount(amount: int) -> void:
	if _secondary_label != null:
		_secondary_label.text = str(amount)


func get_secondary_amount_text() -> String:
	return _secondary_label.text if _secondary_label != null else ""


func get_secondary_anchor_global() -> Vector2:
	if _secondary_icon == null:
		return get_resource_anchor_global()
	return _secondary_icon.get_global_rect().get_center()


func get_resource_amount_text() -> String:
	return _resource_label.text


## Global position of the resource counter (collected pickups fly there).
func get_resource_anchor_global() -> Vector2:
	return _resource_icon.get_global_rect().get_center()


## Shows the wave indicator for a level run by [param waves] (read-only).
func setup_waves(waves: WaveManager, level: LevelData) -> void:
	_waves = waves
	_wave_count = level.waves.size()
	var big: Array[bool] = []
	for wave in level.waves:
		big.append(wave.is_big_wave)
	_wave_progress.set_waves(big)
	_wave_panel.show()


## Big centred announcement (big wave, final wave, last defence).
func show_banner(text: String, color: Color = WARNING_COLOR) -> void:
	_banner_label.text = text
	_banner_label.add_theme_color_override(&"font_color", color)
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_label.pivot_offset = _banner_label.size * 0.5
	_banner_label.scale = Vector2(0.6, 0.6)
	_banner_label.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_label, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(_banner_label, "modulate:a", 0.0, 0.5)


func get_banner_text() -> String:
	return _banner_label.text if _banner_label.modulate.a > 0.0 else ""


## Banner art and reward rows of the result panel, made in code so the
## scene stays a plain list of labels and buttons.
func _build_result_extras() -> void:
	var items := _result_title.get_parent()
	_result_banner = ResultBanner.new()
	_result_banner.name = "ResultBanner"
	items.add_child(_result_banner)
	items.move_child(_result_banner, 0)
	_reward_chips = HBoxContainer.new()
	_reward_chips.name = "RewardChips"
	_reward_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_chips.add_theme_constant_override(&"separation", 14)
	items.add_child(_reward_chips)
	items.move_child(_reward_chips, _result_text.get_index() + 1)
	_unlock_cards = HBoxContainer.new()
	_unlock_cards.name = "UnlockCards"
	_unlock_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_unlock_cards.add_theme_constant_override(&"separation", 10)
	items.add_child(_unlock_cards)
	items.move_child(_unlock_cards, _reward_chips.get_index() + 1)
	_reward_chips.hide()
	_unlock_cards.hide()
	items.add_theme_constant_override(&"separation", 10)


## Victory or defeat screen, with what the victory earned. [param stars]
## (1-3) rates a victory by the last defences it cost.
func show_result(victory: bool, reward: RewardResult = null, stars := 3) -> void:
	_pause_overlay.hide()
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_label.modulate.a = 0.0
	_result_title.text = "VICTORY_TITLE" if victory else "DEFEAT_TITLE"
	_result_title.add_theme_color_override(&"font_color", VICTORY_COLOR if victory else DEFEAT_COLOR)
	_result_text.text = "VICTORY_TEXT" if victory else "DEFEAT_TEXT"
	_reward_text = describe_reward(reward) if victory and reward != null else ""
	_build_reward_display(reward if victory else null)
	if not victory:
		_rewards_label.text = tr("DEFEAT_TIP") % tr("DEFEAT_TIP_%d" % (randi() % DEFEAT_TIP_COUNT + 1))
		_rewards_label.visible = true
	_result_stars = stars if victory else 0
	_result_banner.play(victory, _result_stars)
	_result_overlay.show()
	UiMotion.pop_in(_result_overlay.get_node("Center/Panel"), 0.8)
	# After a victory the natural next step is to move on; after a defeat, to retry.
	(_result_menu_button if victory else _retry_button).grab_focus()


## Reward lines for the victory screen (empty when nothing was earned).
static func describe_reward(reward: RewardResult) -> String:
	var lines := PackedStringArray()
	if reward.captured_territory != null:
		lines.append(TranslationServer.translate("REWARD_TERRITORY_CAPTURED")
			% TranslationServer.translate(reward.captured_territory.display_name))
	if reward.gold > 0:
		lines.append(TranslationServer.translate("REWARD_GOLD") % reward.gold)
	if reward.marks > 0:
		lines.append(TranslationServer.translate("REWARD_MARKS") % reward.marks)
	for unit in reward.unlocked_units:
		lines.append(TranslationServer.translate("REWARD_UNIT") % TranslationServer.translate(unit.display_name))
	for territory in reward.opened_territories:
		lines.append(TranslationServer.translate("REWARD_TERRITORY_OPENED")
			% TranslationServer.translate(territory.display_name))
	return "\n".join(lines)


func get_rewards_text() -> String:
	return _reward_text


func get_result_stars() -> int:
	return _result_stars


## Reward chips (gold, marks) and cards of the newly unlocked units; the
## territory lines stay as text under them.
func _build_reward_display(reward: RewardResult) -> void:
	for child in _reward_chips.get_children():
		child.queue_free()
	for child in _unlock_cards.get_children():
		child.queue_free()
	_reward_chips.visible = false
	_unlock_cards.visible = false
	_rewards_label.visible = false
	if reward == null:
		return
	if reward.gold > 0:
		_reward_chips.add_child(_reward_chip(&"coin", Color(1.0, 0.8, 0.3), "+%d" % reward.gold, tr("REWARD_GOLD_LABEL")))
	if reward.marks > 0:
		_reward_chips.add_child(_reward_chip(&"gem", Color(0.45, 0.95, 0.85), "+%d" % reward.marks, tr("REWARD_MARKS_LABEL")))
	_reward_chips.visible = _reward_chips.get_child_count() > 0
	for unit in reward.unlocked_units:
		_unlock_cards.add_child(_unlock_card(unit))
	_unlock_cards.visible = _unlock_cards.get_child_count() > 0
	var lines := PackedStringArray()
	if reward.new_best_stars and not reward.first_victory:
		lines.append(tr("REWARD_NEW_BEST_STARS"))
	if reward.captured_territory != null:
		lines.append(tr("REWARD_TERRITORY_CAPTURED") % tr(reward.captured_territory.display_name))
	if reward.star_reward_territory != null:
		lines.append(tr("REWARD_ALL_STARS") % [tr(reward.star_reward_territory.display_name),
			reward.star_reward_territory.star_reward_gold, reward.star_reward_territory.star_reward_marks])
	for territory in reward.opened_territories:
		lines.append(tr("REWARD_TERRITORY_OPENED") % tr(territory.display_name))
	_rewards_label.text = "\n".join(lines)
	_rewards_label.visible = not lines.is_empty()


func _reward_chip(icon_style: StringName, color: Color, amount: String, caption: String) -> Control:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override(&"panel", _chip_style(color))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	chip.add_child(row)
	var icon := ResourceIcon.new()
	icon.style = icon_style
	icon.color = color
	icon.custom_minimum_size = Vector2(40, 40)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override(&"separation", -4)
	row.add_child(text)
	var value := Label.new()
	value.text = amount
	value.add_theme_font_size_override(&"font_size", 24)
	value.add_theme_color_override(&"font_color", color.lightened(0.2))
	text.add_child(value)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override(&"font_size", 13)
	text.add_child(label)
	return chip


func _unlock_card(unit: UnitData) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", _chip_style(Color(0.4, 0.9, 0.8)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	card.add_child(column)
	var tag := Label.new()
	tag.text = tr("REWARD_NEW_UNIT")
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override(&"font_size", 12)
	tag.add_theme_color_override(&"font_color", Color(0.5, 1.0, 0.85))
	column.add_child(tag)
	var portrait := UnitPortrait.new()
	portrait.custom_minimum_size = Vector2(84, 60)
	portrait.unit = unit
	column.add_child(portrait)
	var name_label := Label.new()
	name_label.text = tr(unit.display_name)
	name_label.custom_minimum_size.x = 96
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override(&"font_size", 13)
	column.add_child(name_label)
	return card


static func _chip_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.04, 0.08, 0.85)
	style.border_color = Color(color, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8)
	style.content_margin_right = 14
	return style


func is_result_visible() -> bool:
	return _result_overlay.visible


func get_result_title() -> String:
	return _result_title.text


func _update_waves() -> void:
	_wave_label.text = tr("WAVE_COUNTER") % [maxi(_waves.get_wave_number(), 1), _wave_count]
	_wave_progress.progress = _waves.get_progress()
	match _waves.state:
		WaveManager.State.PREPARING:
			_wave_status.text = tr("NEXT_WAVE_IN") % ceili(_waves.get_time_to_next_wave())
		WaveManager.State.SPAWNING, WaveManager.State.FIGHTING:
			_wave_status.text = tr("ENEMIES_LEFT") % _waves.get_remaining_enemies()
		_:
			_wave_status.text = ""


func _process(_delta: float) -> void:
	if _waves != null:
		_update_waves()
	_update_boss()
	if _deployment == null:
		return
	for card in _cards:
		card.set_availability(_deployment.resources.can_afford(card.unit.resource_cost),
			_deployment.deck.get_cooldown_ratio(card.unit))


func set_selected_unit(unit: UnitData) -> void:
	for card in _cards:
		card.set_selected(unit != null and card.unit == unit)


## Shows a short localized message (takes a translation key).
func show_message(key: String) -> void:
	_message_label.text = key
	if _message_tween != null:
		_message_tween.kill()
	_message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_SECONDS)
	_message_tween.tween_property(_message_label, "modulate:a", 0.0, 0.4)


func set_debug_hint_visible(visible_now: bool) -> void:
	_debug_hint.visible = visible_now


func is_debug_hint_visible() -> bool:
	return _debug_hint.visible


func set_debug_hint_text(text: String) -> void:
	_debug_hint.text = text


## Shows the boss health bar until the boss is gone.
func show_boss(boss: BossController) -> void:
	_boss = boss
	_boss_name.text = tr(boss.data.display_name)
	_boss_bar.value = boss.health.get_ratio()
	_boss_panel.show()


func is_boss_bar_visible() -> bool:
	return _boss_panel.visible


func get_boss_bar_ratio() -> float:
	return _boss_bar.value


func _update_boss() -> void:
	if _boss == null:
		return
	if not is_instance_valid(_boss) or not _boss.is_alive():
		_boss = null
		_boss_panel.hide()
		return
	_boss_bar.value = _boss.health.get_ratio()


## Settings over the pause menu (the battle stays paused underneath).
func open_settings() -> SettingsPanel:
	var panel := SettingsPanel.open_over(self)
	panel.closed.connect(_pause_settings_button.grab_focus)
	return panel


func set_pause_menu_visible(visible_now: bool) -> void:
	_pause_overlay.visible = visible_now
	if visible_now:
		UiMotion.pop_in(_pause_overlay.get_node("Center/Panel"))
		_resume_button.grab_focus()
