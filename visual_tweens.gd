extends Node


static var enabled: = true
const SPEED_META: = "visual_tween_base_speed"
var last_scale: = 1.0

static func create(owner: Node, base_speed: = 1.0) -> Tween:
	var tween: = owner.create_tween()
	tween.set_speed_scale(base_speed)
	if not enabled: return tween
	var scene_root: = owner.get_tree().root
	var clock: = scene_root.get_node_or_null("CombatVisualClock")
	if clock == null:
		clock = load("res://visual_tweens.gd").new()
		clock.name = "CombatVisualClock"
		scene_root.add_child(clock)
	tween.set_meta(SPEED_META, base_speed)
	tween.set_ignore_time_scale(true)
	tween.set_speed_scale(base_speed * Engine.time_scale)
	return tween

func _ready() -> void :
	last_scale = Engine.time_scale
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100

func _process(_delta: float) -> void :
	if last_scale == Engine.time_scale: return
	last_scale = Engine.time_scale
	for tween in get_tree().get_processed_tweens():
		if tween.has_meta(SPEED_META):
			tween.set_speed_scale(float(tween.get_meta(SPEED_META)) * last_scale)
