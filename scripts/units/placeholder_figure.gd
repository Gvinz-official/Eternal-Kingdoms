@tool
class_name PlaceholderFigure
extends Node2D
## Node that renders a combatant with [PlaceholderArt] and plays its simple
## animations (idle, spawn, attack, hit). The node origin is the figure's feet.
## Replaced by AnimatedSprite2D once final art exists.

@export var style: StringName = &"elf_caster":
	set(value):
		style = value
		queue_redraw()
@export var tint: Color = Color(0.3, 0.65, 0.4):
	set(value):
		tint = value
		queue_redraw()
@export var accent: Color = Color(0.95, 0.8, 0.35):
	set(value):
		accent = value
		queue_redraw()
@export var figure_scale: float = 1.0:
	set(value):
		figure_scale = value
		queue_redraw()
## Opacity of the whole figure (used for placement previews).
@export_range(0.0, 1.0) var opacity: float = 1.0:
	set(value):
		opacity = value
		queue_redraw()
## Breakable gear is gone (a shieldbearer's shield).
@export var gear_broken: bool = false:
	set(value):
		gear_broken = value
		queue_redraw()
@export var idle_animation: bool = true
## Offset of the attack lunge (enemies lunge left, casters recoil).
@export var attack_lunge: Vector2 = Vector2(-3, 0)

var _idle_tween: Tween
var _action_tween: Tween
var _hit_tween: Tween
var _rest_position: Vector2


var _cache_key := ""
## Set by a walking enemy: a stepping bob and waddle (transform only).
var walking := false:
	set(value):
		if walking == value:
			return
		walking = value
		set_process(walking)
		if not walking:
			rotation = 0.0
			position.y = _rest_position.y
## Steps per second while walking (radians of the bob cycle).
var walk_rate := 6.0
var _walk_time := 0.0


func _ready() -> void:
	_rest_position = position
	set_process(false)
	if idle_animation and not Engine.is_editor_hint():
		_start_idle()
	if DrawingCache.is_enabled():
		FigureCache.notifier.ready.connect(_on_cache_ready)


## Takes style and colours from the combatant's data.
func apply_stats(stats: CombatantData) -> void:
	style = stats.placeholder_style
	tint = stats.placeholder_tint
	accent = stats.placeholder_accent
	figure_scale = stats.placeholder_scale


func _draw() -> void:
	# Cached picture: one draw call instead of hundreds of polygons.
	var cached := FigureCache.fetch(style, tint, accent, figure_scale, gear_broken)
	_cache_key = FigureCache.key_of(style, tint, accent, figure_scale, gear_broken)
	if cached != null:
		material = DrawingCache.material()
		draw_texture_rect(cached.texture, cached.rect, false, Color(1, 1, 1, opacity))
		return
	material = null
	PlaceholderArt.draw_shadow(self, Vector2.ZERO,
		PlaceholderArt.shadow_radius(style) * figure_scale, 0.35 * opacity)
	PlaceholderArt.draw_figure(self, style, Vector2.ZERO, figure_scale, tint, accent, opacity,
		gear_broken)


func _on_cache_ready(key: String) -> void:
	if key == _cache_key:
		queue_redraw()


## Short "pop" played when the unit appears on the field.
func play_spawn() -> void:
	scale = Vector2(0.6, 1.3)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Quick lunge and squash so attacks are clearly visible.
func play_attack() -> void:
	if _action_tween != null:
		_action_tween.kill()
	position = _rest_position
	_action_tween = create_tween()
	_action_tween.tween_property(self, "position", _rest_position + attack_lunge, 0.07)
	_action_tween.parallel().tween_property(self, "scale", Vector2(1.08, 0.94), 0.07)
	_action_tween.tween_property(self, "position", _rest_position, 0.16)
	_action_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.16)


## Brief bright flash when taking damage.
func play_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()
	# Large figures (bosses) are hit constantly: a softer flash keeps them readable.
	var flash := 1.7 if figure_scale <= 1.2 else 1.25
	modulate = Color(flash, flash, flash, modulate.a)
	_hit_tween = create_tween()
	_hit_tween.tween_property(self, "modulate", Color(1, 1, 1, modulate.a), 0.18)


func _process(delta: float) -> void:
	_walk_time += delta * walk_rate
	var step := absf(sin(_walk_time))
	position.y = _rest_position.y - step * 3.0 * minf(figure_scale, 1.4)
	rotation = sin(_walk_time) * 0.045


# Gentle swaying animation; the tween only touches the transform, so the
# figure is not redrawn every frame.
func _start_idle() -> void:
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(self, "skew", 0.035, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(self, "skew", -0.035, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
