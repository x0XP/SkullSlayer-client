extends Node3D

var offset: Callable
signal pose_changed

static func attach(target: Node3D, provider: Callable) -> void :
	if target.has_meta("sailing_float"):
		return
	var wrapper: = new()
	wrapper.name = "BoatFloat"
	wrapper.offset = provider
	wrapper.process_priority = 100
	target.get_parent().add_child(wrapper)
	target.reparent(wrapper, false)
	target.set_meta("sailing_float", true)
	target.tree_exited.connect(wrapper.queue_free)

static func pose(pivot: Vector3, heading: Basis, seconds: float, strength: float) -> Transform3D:
	var heave: = (sin(seconds * 1.35) * 0.045 + sin(seconds * 2.1 + 0.8) * 0.015) * strength
	var pitch: = sin(seconds * 1.1 + 0.6) * deg_to_rad(0.65) * strength
	var roll: = sin(seconds * 1.55 + 1.2) * deg_to_rad(1.1) * strength
	var tilt: = heading * Basis.from_euler(Vector3(pitch, 0, roll)) * heading.inverse()
	return Transform3D(tilt, pivot + Vector3.UP * heave - tilt * pivot)

func _process(_delta: float) -> void :
	var parent: = get_parent() as Node3D
	if parent == null or not offset.is_valid():
		transform = Transform3D.IDENTITY
		return

	transform = parent.global_transform.affine_inverse() * (offset.call() as Transform3D) * parent.global_transform
	pose_changed.emit()
