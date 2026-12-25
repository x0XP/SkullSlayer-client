extends SceneTree

const OsrsCharacter: = preload("res://character.gd")
var out_path: = ""
var _frames: = 0

func _initialize() -> void :
	var args: = OS.get_cmdline_user_args()
	out_path = args[0]
	var id: = args[1]
	var anim: = args[2] if args.size() > 2 else "ready"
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
	var path: = ProjectSettings.globalize_path("res://assets/npc/npc_%s.json" % id)
	var fracs: = [0.0, 0.25, 0.5, 0.75]
	for i in fracs.size():
		var c: Node3D = OsrsCharacter.new()
		root.add_child(c)
		c.load_from(path)
		c.position = Vector3((i - 1.5) * float(args[3] if args.size() > 3 else "4"), 0, 0)
		c.rotation.y = 0.5
		c.play(anim)
		c.speed = 0.0
		c.time = c.anim_length(anim) * fracs[i]
	var cam: = Camera3D.new()
	root.add_child(cam)
	cam.fov = 45
	var cd: = float(args[4] if args.size() > 4 else "12");cam.look_at_from_position(Vector3(0, cd * 0.25, cd), Vector3(0, cd * 0.17, 0))

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 25:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit()
	return false
