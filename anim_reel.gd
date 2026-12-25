extends SceneTree




const Bundle: = preload("res://asset_bundle.gd")
const OsrsCharacter: = preload("res://character.gd")


const CLIPS: = [
	["Rune scimitar - three hit combo", 1333, ["u_sword_regular_a", "u_sword_regular_b", "u_sword_regular_c_hit"], 1.0, 2], 
	["Dragon 2h sword - heavy combo", 7158, ["u_heavy_1", "u_heavy_2", "u_heavy_4"], 1.0, 2], 
	["Dragon dagger - quick combo", 1215, ["u_melee_hook", "u_sword_regular_a", "u_sword_regular_b"], 1.15, 2], 
	["Jump and slam", 1333, ["u_ninjajump_start", "u_ninjajump_idle_loop", "u_ninjajump_land"], 1.0, 2], 
	["Also retargeted: dash, block, knockback", 1333, ["u_sword_dash", "u_sword_block", "u_hit_knockback"], 1.0, 1], 
]

var character: Node3D
var cam: Camera3D
var caption: Label
var clip: = -1
var rep: = 0
var step: = 0
var wait: = 0.0
var t: = 0.0
var yaw: = 0.0
var state: = "start"
var _weapon: = -1


func _initialize() -> void :
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.25, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.8
	var we: = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mesh: = MeshInstance3D.new()
	var plane: = PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var fm: = StandardMaterial3D.new()
	fm.albedo_color = Color(0.32, 0.4, 0.3)
	floor_mesh.material_override = fm
	floor_mesh.position = Vector3(0, -0.02, 0)
	root.add_child(floor_mesh)
	character = OsrsCharacter.new()
	root.add_child(character)
	character.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json"))
	character.rotation.y = 0.75
	cam = Camera3D.new()
	root.add_child(cam)
	cam.fov = 38
	var layer: = CanvasLayer.new()
	root.add_child(layer)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 34)
	caption.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	caption.add_theme_constant_override("outline_size", 8)
	caption.position = Vector2(40, 30)
	layer.add_child(caption)


func _set_weapon(item: int) -> void :
	if _weapon == item:
		return
	if _weapon >= 0:
		character.remove_attachment(_weapon)
	var p: = preload("res://asset_path.gd").of("res://assets/wear/%d.json" % item)
	if Bundle.has(p):
		character.add_attachment(item, p)
	_weapon = item


func _process(delta: float) -> bool:
	t += delta
	yaw = deg_to_rad(18.0) + sin(t * 0.35) * deg_to_rad(28.0)
	var focus: = Vector3(0, 0.95, 0)
	cam.position = focus + Vector3(sin(yaw) * 4.3, 0.35, cos(yaw) * 4.3)
	cam.look_at(focus)
	wait -= delta
	if wait > 0.0:
		return false
	match state:
		"start":
			clip = 0
			rep = 0
			step = 0
			_begin_clip()
			state = "play"
		"play":
			var c: Array = CLIPS[clip]
			var chain: Array = c[2]
			if step < chain.size():
				var nm: String = chain[step]
				if not character.has_anim(nm):
					print("missing animation ", nm)
					step += 1
					return false
				character.release()
				character.play_once(nm, c[3])
				wait = character.anim_length(nm) / c[3]
				step += 1
			else:
				step = 0
				rep += 1
				character.release()
				character.play("ready")
				wait = 0.9
				if rep >= int(c[4]):
					state = "next"
		"next":
			clip += 1
			if clip >= CLIPS.size():
				state = "end"
				wait = 0.8
			else:
				rep = 0
				step = 0
				_begin_clip()
				state = "play"
		"end":
			quit()
	return false


func _begin_clip() -> void :
	var c: Array = CLIPS[clip]
	caption.text = c[0]
	_set_weapon(int(c[1]))
	character.release()
	character.play("ready")
	wait = 0.8
