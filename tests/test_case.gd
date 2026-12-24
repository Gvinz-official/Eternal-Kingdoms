class_name TestCase
extends Node
## Base class for automated tests run by tests/run_tests.gd.
## Every method whose name starts with "test_" is a test. Tests may await.

var _failures: PackedStringArray = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func get_failures() -> PackedStringArray:
	return _failures


func clear_failures() -> void:
	_failures.clear()


func fail(message: String) -> void:
	_failures.append(message)


func assert_true(condition: bool, message := "") -> void:
	if not condition:
		fail("expected true. %s" % message)


func assert_false(condition: bool, message := "") -> void:
	if condition:
		fail("expected false. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		fail("expected <%s> but got <%s>. %s" % [expected, actual, message])


func assert_ne(actual: Variant, unexpected: Variant, message := "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		fail("did not expect <%s>. %s" % [unexpected, message])


func assert_almost_eq(actual: float, expected: float, epsilon := 0.0001, message := "") -> void:
	if absf(actual - expected) > epsilon:
		fail("expected %f ± %f but got %f. %s" % [expected, epsilon, actual, message])


func assert_null(value: Variant, message := "") -> void:
	if value != null:
		fail("expected null but got <%s>. %s" % [value, message])


func assert_not_null(value: Variant, message := "") -> void:
	if value == null:
		fail("expected a value but got null. %s" % message)


func assert_empty(errors: PackedStringArray, message := "") -> void:
	if not errors.is_empty():
		fail("expected no errors but got: %s. %s" % ["; ".join(errors), message])


## Waits for the given number of processed frames.
func wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Advances game time by [param seconds], running physics faster than real
## time so long fights finish quickly.
func simulate(seconds: float, time_scale := 8.0) -> void:
	var previous := Engine.time_scale
	Engine.time_scale = time_scale
	await get_tree().create_timer(seconds, true, true).timeout
	Engine.time_scale = previous
