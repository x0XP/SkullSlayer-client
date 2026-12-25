extends SceneTree




const OsrsCharacter: = preload("res://character.gd")
var out_path: = ""
var _frames: = 0


func _initialize() -> void :
	var args: = OS.get_cmdline_user_args()
	out_path = args[0]
	var ids: PackedStringArray = args[1].split(",")
	var turn: = float(args[2]) if args.size() > 2 else 0.0
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.36, 0.45)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	var we: = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	root.add_child(sun)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/items.json"))
	var kit_part: = {4: "torso", 6: "arms", 7: "legs", 8: "hair", 9: "hands", 10: "feet", 11: "jaw"}
	var spacing: = 0.5
	for i in ids.size():
		var c: Node3D = OsrsCharacter.new()
		root.add_child(c)
		c.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json"))
		var id: = int(ids[i].get_slice(":", 0))
		var hidden: Array = []
		if ":" in ids[i]:
			hidden = Array(ids[i].get_slice(":", 1).split("+"))
		elif id > 0:
			c.add_attachment(0, preload("res://asset_path.gd").of("res://assets/wear/%d.json" % id))
			var m: Dictionary = meta.get(str(id), {})
			for s in [0, int(m.get("w2", -1)), int(m.get("w3", -1))]:
				if kit_part.has(s) and not (kit_part[s] in hidden):
					hidden.append(kit_part[s])
			if (8 in [int(m.get("w2", -1)), int(m.get("w3", -1))]) and not ("head" in hidden) and not m.has("face"):
				hidden.append("head")
		c.set_hidden_parts(hidden)
		c.position = Vector3((i - (ids.size() - 1) / 2.0) * spacing, 0, 0)
		c.rotation.y = turn
		var l: = Label3D.new()
		l.text = "%s %s" % [ids[i], str(hidden)]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.0012
		l.position = Vector3(0, 1.08, 0.2)
		l.no_depth_test = true
		l.modulate = Color(1, 1, 0.4)
		c.add_child(l)
		c.play("ready" if c.has_anim("ready") else "idle")
	var cam: = Camera3D.new()
	cam.look_at_from_position(Vector3(0, 1.38, 0.62 + ids.size() * 0.12), Vector3(0, 1.38, 0))
	cam.fov = 40
	root.add_child(cam)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 20:
		get_root().get_viewport().get_texture().get_image().save_png(out_path)
		quit()
	return false
