class_name ObjectPool
extends Node2D
## Reuses instances of one scene instead of creating and freeing them
## (projectiles, frequent effects). Pooled instances are children of the pool,
## hidden and with processing disabled while they wait.
## Instances that emit a "finished(instance)" signal are released automatically.

@export var scene: PackedScene
## Extra idle instances beyond this count are freed instead of kept.
@export var max_idle: int = 64

var _idle: Array[Node] = []
var _active_count: int = 0


func acquire() -> Node:
	var node: Node
	if _idle.is_empty():
		node = scene.instantiate()
		if node.has_signal(&"finished"):
			node.connect(&"finished", release)
		add_child(node)
	else:
		node = _idle.pop_back()
	node.process_mode = Node.PROCESS_MODE_INHERIT
	if node is CanvasItem:
		(node as CanvasItem).show()
	_active_count += 1
	return node


func release(node: Node) -> void:
	if node.get_parent() != self or _idle.has(node):
		return
	_active_count -= 1
	if _idle.size() >= max_idle:
		node.queue_free()
		return
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).hide()
	_idle.append(node)


## Creates idle instances ahead of time to avoid hitches mid-battle.
func prewarm(count: int) -> void:
	var created: Array[Node] = []
	for i in count:
		created.append(acquire())
	for node in created:
		release(node)


func get_active_count() -> int:
	return _active_count


func get_idle_count() -> int:
	return _idle.size()
