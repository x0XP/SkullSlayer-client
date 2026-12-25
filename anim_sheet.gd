extends SceneTree



const Bundle: = preload("res://asset_bundle.gd")
const OsrsCharacter: = preload("res://character.gd")


func _initialize() -> void :
	var args: = OS.get_cmdline_user_args()
	var out: String = args[0]
	var names: PackedStringArray = args[1].split(",")
	var frac: = float(args[2]) if args.size() > 2 else 0.45
	var cols: = int(args[3]) if args.size() > 3 else 8
	var wear: PackedStringArray = args[4].split(",") if args.size() > 4 else PackedStringArray()
	var turn: = float(args[5]) if args.size() > 5 else 0.35

	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.55, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)
	var we: = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)

	var rows: = int(ceil(float(names.size()) / cols))
	var spacing: = 1.7
	var path: = preload("res://asset_path.gd").of("res://assets/char_man.json")
	for i in names.size():
		var c: Node3D = OsrsCharacter.new()
		root.add_child(c)
		c.load_from(path)
		for w in wear:
			var wp: = preload("res://asset_path.gd").of("res://assets/wear/%s.json" % w)
			if Bundle.has(wp):
				c.add_attachment(int(w), wp)
		var col: = i % cols
		var row: = i / cols
		c.position = Vector3((col - (cols - 1) / 2.0) * spacing, - row * 2.5, 0)
		c.rotation.y = turn
		var nm: = names[i].get_slice("@", 0)
		var f: = float(names[i].get_slice("@", 1)) if "@" in names[i] else frac
		var legs: = ""
		if "+" in nm:
			legs = nm.get_slice("+", 1)
			nm = nm.get_slice("+", 0)
		c.play(nm)
		c.speed = 0.0
		c.time = c.anim_length(nm) * f
		if legs != "":
			c.set_legs(legs, 0.0)
			c._legs_time = c.anim_length(legs) * f
			c._legs_w = 1.0
			c._update_legs(0.0)
		var l: = Label3D.new()
		l.text = names[i]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.008
		l.position = Vector3(0, 2.1, 0)
		l.no_depth_test = true
		l.modulate = Color(1, 1, 0.3)
		c.add_child(l)
	var cam: = Camera3D.new()
	var width: = cols * spacing
	var height: = rows * 2.5
	var dist: = maxf(width / 1.25, height / 1.0) * 1.15
	cam.look_at_from_position(Vector3(0, - height / 2.0 + 1.6, dist), Vector3(0, - height / 2.0 + 1.6, 0))
	root.add_child(cam)
	cam.fov = 40
	out_path = out


var out_path: = ""
var _frames: = 0


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 25:
		var img: = root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		quit()
	return false
