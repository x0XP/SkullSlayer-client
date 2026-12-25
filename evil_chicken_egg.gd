extends Node


var _mesh: Node3D
var _from: Vector3
var _follow: Callable
var _seconds: = 2.5
var _t: = 0.0
var _last: = Vector3.ZERO

func setup(mesh: Node3D, from: Vector3, follow: Callable, seconds: float) -> void :
	_mesh = mesh
	_from = from
	_follow = follow
	_seconds = maxf(seconds, 0.2)
	_last = from
	set_process(true)

	var gone: = get_tree().create_timer(_seconds + 1.0)
	gone.timeout.connect( func():
		if is_instance_valid(_mesh):
			_mesh.queue_free())

func _process(delta: float) -> void :
	_t += delta
	var to = _follow.call() if _follow.is_valid() else null
	if to is Vector3:
		_last = to
	var k: = clampf(_t / _seconds, 0.0, 1.0)
	var pos: = _from.lerp(_last, k)
	pos.y += sin(k * PI) * 2.6
	_mesh.global_position = pos
	_mesh.rotate_y(delta * 3.0)
	if k >= 1.0:
		_mesh.queue_free()
