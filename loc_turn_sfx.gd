extends Node




var actor: Node
var sfx: Node
var sound: = 0
var starts: Array = []
var _step: = -1


func _process(_delta: float) -> void :
	if not is_instance_valid(actor) or sfx == null or not actor.is_processing() or actor.current != "ready":
		_step = -1
		return
	var at: float = actor.time / maxf(actor.anim_length("ready"), 0.001) * float(starts[-1])
	var step: = 0
	while step + 1 < starts.size() - 1 and at >= float(starts[step + 1]):
		step += 1
	if step != _step:
		if _step >= 0 and actor.is_inside_tree():
			sfx.play_at(sound, (actor as Node3D).global_position + Vector3(0, 0.8, 0))
		elif _step >= 0:
			sfx.play_at(sound, Vector3.ZERO)
		_step = step
