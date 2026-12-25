extends SceneTree
## Minimal test runner (no third-party plugins).
## Usage: godot --headless --path . -s res://tests/run_tests.gd [-- --filter=name]
## Exit code is 0 when every test passes, 1 otherwise.

const TEST_DIR := "res://tests/unit/"
## Tests never touch the player's real save.
const TEST_SAVE := "user://test_progress.cfg"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var progression := root.get_node("ProgressionManager")
	progression.configure(TEST_SAVE)
	progression.reset_progress()
	var filter := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.trim_prefix("--filter=")

	var files := Array(DirAccess.get_files_at(TEST_DIR)).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd"))
	files.sort()
	for file in files:
		await _run_file(TEST_DIR + file, filter)

	print("")
	print("==== %d passed, %d failed ====" % [_passed, _failed])
	await root.get_node("AudioManager").shutdown()
	quit(0 if _failed == 0 and _passed > 0 else 1)


func _run_file(path: String, filter: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		print("[ERROR] cannot load %s" % path)
		_failed += 1
		return
	print("-- %s" % path.get_file())
	for method in script.get_script_method_list():
		var test_name: String = method.name
		if not test_name.begins_with("test_"):
			continue
		if not filter.is_empty() and not test_name.contains(filter) and not path.contains(filter):
			continue
		var test: TestCase = script.new()
		root.add_child(test)
		await test.before_each()
		await test.call(test_name)
		await test.after_each()
		var failures := test.get_failures()
		if failures.is_empty():
			_passed += 1
			print("   [PASS] %s" % test_name)
		else:
			_failed += 1
			print("   [FAIL] %s" % test_name)
			for failure in failures:
				print("          - %s" % failure)
		test.queue_free()
		await process_frame
