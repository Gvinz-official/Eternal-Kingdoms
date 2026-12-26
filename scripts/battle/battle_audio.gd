class_name BattleAudio
extends Node
## Plays the battle's sounds by listening to the battle systems' signals;
## no game system calls the audio directly. Lives in the battle scene as a
## child of [Battle].

@onready var battle: Battle = get_parent() as Battle


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if battle == null:
		return
	# Wait for Battle._ready so its managers are set up.
	battle.ready.connect(_connect, CONNECT_ONE_SHOT)


func _connect() -> void:
	AudioManager.play_music(&"battle")
	battle.units.unit_placed.connect(_on_placed)
	battle.deployment.deployment_failed.connect(func(_r: int, _u: UnitData, _c: Vector2i) -> void:
		AudioManager.play_sfx(&"error"))
	battle.units.placement_failed.connect(func(_r: int, _c: Vector2i) -> void:
		AudioManager.play_sfx(&"error"))
	battle.pickups.pickup_collected.connect(func(_amount: int) -> void:
		AudioManager.play_sfx(&"pickup", 0.04))
	battle.combat.damage_dealt.connect(_on_damage)
	battle.combat.combatant_died.connect(_on_died)
	battle.combat.healed.connect(func(_t: Combatant, _a: float) -> void: AudioManager.play_sfx(&"heal", 0.08))
	battle.combat.effect_spawned.connect(_on_effect)
	battle.base.last_defense_activated.connect(func(_lane: int) -> void: AudioManager.play_sfx(&"last_defense"))
	battle.waves.big_wave_incoming.connect(func(_index: int) -> void: AudioManager.play_sfx(&"horn"))
	battle.enemies.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if enemy is BossController:
			AudioManager.play_sfx(&"boss"))
	battle.fissures.warned.connect(func(_cell: Vector2i) -> void: AudioManager.play_sfx(&"rumble", 0.1))
	battle.finished.connect(_on_finished)


func _on_damage(_target: Combatant, info: DamageInfo) -> void:
	if info == null or info.amount <= 0.0:
		return
	var source := info.source as Combatant
	if source != null and is_instance_valid(source) and source.get_stats().hit_sound != &"":
		AudioManager.play_sfx(source.get_stats().hit_sound, 0.1)
		return
	AudioManager.play_sfx(&"hit_magic" if info.damage_type == &"magic" else &"hit_physical", 0.12)


## A player's placement or a summon: the unit's own sound, or the generic
## placement sound for units the player deployed.
func _on_placed(defender: Defender, _cell: Vector2i) -> void:
	var sound := defender.data.place_sound
	if sound != &"":
		AudioManager.play_sfx(sound, 0.06)
	elif defender.data.resource_cost > 0:
		AudioManager.play_sfx(&"place", 0.05)


func _on_died(combatant: Combatant) -> void:
	AudioManager.play_sfx(&"enemy_death" if combatant.get_team() == Combatant.Team.ENEMIES else &"defender_death", 0.1)


func _on_effect(kind: VisualEffect.Kind, _pos: Vector2) -> void:
	match kind:
		VisualEffect.Kind.SUMMON:
			AudioManager.play_sfx(&"summon")
		VisualEffect.Kind.ROAR:
			AudioManager.play_sfx(&"boss")
		VisualEffect.Kind.SLAM:
			AudioManager.play_sfx(&"hit_physical")
		VisualEffect.Kind.BLOOD_MARK:
			AudioManager.play_sfx(&"blood_rune")
		VisualEffect.Kind.BLOOD_RAIN:
			AudioManager.play_sfx(&"blood_rain")
		VisualEffect.Kind.ERUPTION:
			AudioManager.play_sfx(&"eruption", 0.08)
		VisualEffect.Kind.FLAME:
			AudioManager.play_sfx(&"flame", 0.05)
		VisualEffect.Kind.CHARGE, VisualEffect.Kind.RUSH:
			AudioManager.play_sfx(&"charge", 0.06)


func _on_finished(result: Battle.Outcome) -> void:
	AudioManager.play_music(&"")
	AudioManager.play_sfx(&"victory" if result == Battle.Outcome.VICTORY else &"defeat")
