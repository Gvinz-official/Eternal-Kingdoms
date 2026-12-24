extends TestCase

var health: HealthComponent


func before_each() -> void:
	health = HealthComponent.new()
	health.max_health = 100.0
	add_child(health)


func after_each() -> void:
	health.free()


func test_starts_full() -> void:
	assert_almost_eq(health.current_health, 100.0)
	assert_false(health.is_dead)


func test_damage_reduces_health_and_reports_applied_amount() -> void:
	assert_almost_eq(health.take_damage(30.0), 30.0)
	assert_almost_eq(health.current_health, 70.0)
	assert_almost_eq(health.take_damage(-5.0), 0.0, 0.0001, "negative damage is ignored")


func test_death_fires_once_and_blocks_further_changes() -> void:
	var deaths := [0]
	health.died.connect(func() -> void: deaths[0] += 1)
	assert_almost_eq(health.take_damage(250.0), 100.0, 0.0001, "overkill is clamped")
	assert_true(health.is_dead)
	assert_almost_eq(health.take_damage(10.0), 0.0)
	assert_almost_eq(health.heal(10.0), 0.0)
	assert_eq(deaths[0], 1)


func test_heal_is_capped_at_max() -> void:
	health.take_damage(20.0)
	assert_almost_eq(health.heal(50.0), 20.0)
	assert_almost_eq(health.get_ratio(), 1.0)


func test_reset_sets_new_maximum() -> void:
	health.take_damage(100.0)
	health.reset(300.0)
	assert_false(health.is_dead)
	assert_almost_eq(health.current_health, 300.0)
