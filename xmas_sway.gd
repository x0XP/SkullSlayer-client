extends Node3D



const LEAN: = 0.3
var _t: = 0.0


func _process(delta: float) -> void :
	if not is_visible_in_tree():
		return
	_t += delta
	rotation.x = deg_to_rad(LEAN) * (sin(_t * 0.55) + 0.4 * sin(_t * 1.3 + 1.0))
	rotation.z = deg_to_rad(LEAN * 0.85) * (sin(_t * 0.47 + 2.0) + 0.4 * sin(_t * 1.1))
