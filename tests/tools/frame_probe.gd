class_name FrameProbe
extends Node
## Measures the real cost of every physics frame: one probe runs first and
## one last in the physics step; the difference is the frame's game logic.
## Used by perf_benchmark.gd.

var is_end := false
var samples := PackedFloat32Array()
var start_probe: FrameProbe
var _t0 := 0
var _nodes0 := 0
## Per step: nodes created during the step (instantiation shows up here).
var node_deltas := PackedInt32Array()
var events: Array = []  # labels recorded by the benchmark for the current step
var step_events: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100000 if is_end else -100000


func _physics_process(_delta: float) -> void:
	if is_end:
		samples.append((Time.get_ticks_usec() - start_probe._t0) / 1000.0)
		node_deltas.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - start_probe._nodes0)
		step_events.append(start_probe.events.duplicate())
		start_probe.events.clear()
	else:
		_t0 = Time.get_ticks_usec()
		_nodes0 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
