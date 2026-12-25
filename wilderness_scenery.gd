extends Node3D

const Bundle: = preload("res://asset_bundle.gd")
var origin: = Vector3.ZERO
var angle: = 0

static func attach(pack: RefCounted, key: Vector2i, roots: Dictionary) -> void :
	if key not in [Vector2i(46, 61), Vector2i(52, 60)] or not roots.has(0):
		return
	var data = JSON.parse_string(Bundle.text("res://assets/wilderness_scenery/placements.json"))
	if not data is Dictionary:
		return
	if key == Vector2i(46, 61):
		for row in data.spikes:
			var spike: Node3D = pack.spawn_loc(int(row[0]), int(row[4]), int(row[5]), int(row[1]), int(row[2]), int(row[3]))
			if spike != null:
				spike.name = "pit_spikes_%d_%d" % [row[1], row[2]]
				roots[0].add_child(spike)
	else:
		var row: Array = data.fountain
		var anchor: Node3D = pack.spawn_loc(int(row[0]), int(row[4]), int(row[5]), int(row[1]), int(row[2]), int(row[3]))
		if anchor != null:
			var effect = load("res://wilderness_scenery.gd").new()
			effect.origin = anchor.get_meta("origin")
			effect.angle = int(row[5])
			effect.name = "FountainRuneEffect"
			anchor.free()
			roots[0].add_child(effect)

func _ready() -> void :
	_build.call_deferred()

func _build() -> void :
	var actor: = preload("res://character.gd").new()
	if not actor.load_from(preload("res://asset_path.gd").of("res://assets/wilderness_scenery/fountain.json")):
		actor.free()
		return
	actor.name = "NativeFountain"
	actor.position = origin
	actor.rotation.y = - angle * PI / 2.0
	add_child(actor)
	actor.play("loop")
	actor.time = fposmod(float(Time.get_ticks_msec()) / 1000.0, actor.anim_length("loop"))
	actor._process(0.0)
