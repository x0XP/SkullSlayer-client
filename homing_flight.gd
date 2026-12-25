extends Node




var node: Node3D
var follow: Node3D
var heading: = 0.0
var speed: = 7.0
var turn: = 0.5
var home_left: = 1.0
var life: = 4.0
var _lift: = 1.1


func setup(p_node: Node3D, p_follow: Node3D, from: Vector3, to: Vector3, p_speed: float, p_turn: float, p_home: float, p_life: float) -> void :
	node = p_node
	follow = p_follow
	speed = p_speed
	turn = p_turn
	home_left = p_home
	life = p_life
	heading = atan2(to.x - from.x, - (to.z - from.z))


func _process(delta: float) -> void :
	life -= delta
	if node == null or not is_instance_valid(node) or life <= 0.0:
		if node != null and is_instance_valid(node):
			node.queue_free()
		return
	var pos: = node.global_position
	if home_left > 0.0 and follow != null and is_instance_valid(follow):
		home_left -= delta
		var want: = atan2(follow.global_position.x - pos.x, - (follow.global_position.z - pos.z))
		var diff: = wrapf(want - heading, - PI, PI)
		heading += clampf(diff, - turn * delta, turn * delta)
	pos += Vector3(sin(heading), 0.0, - cos(heading)) * speed * delta
	if follow != null and is_instance_valid(follow):
		pos.y = lerpf(pos.y, follow.global_position.y + _lift, minf(1.0, delta * 1.6))
	node.global_position = pos
