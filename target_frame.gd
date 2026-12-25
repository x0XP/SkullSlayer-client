extends Control



const UiStyle: = preload("res://ui_style.gd")
const Head: = preload("res://chathead.gd")
const NameTag: = preload("res://name_tag.gd")
const NpcPack: = preload("res://npc_pack.gd")
const PLATE: = Vector2(300, 84)
const FACE: = 68
const BAR_W: = 208.0
const BAR_H: = 18.0

const FACES_KEPT: = 4

var _face_slot: Panel
var _face: Control
var _face_type: = -999
var _faces: = {}
var _task: = -1
var _task_type: = -999
var _name: Label
var _level: Label
var _bar: ColorRect
var _hp: Label


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = PLATE
	var plate: = Panel.new()
	plate.size = PLATE
	plate.add_theme_stylebox_override("panel", _box(Color(UiStyle.BG_WINDOW, 0.9), UiStyle.EDGE_BRASS))
	add_child(plate)
	_face_slot = Panel.new()
	_face_slot.position = Vector2(8, 8)
	_face_slot.size = Vector2(FACE, FACE)
	_face_slot.add_theme_stylebox_override("panel", _box(UiStyle.BG_SLOT, UiStyle.EDGE_STONE))
	add_child(_face_slot)
	_name = UiStyle.label("", "label", UiStyle.GOLD)
	_name.position = Vector2(84, 8)
	_name.size = Vector2(150, 20)
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_name)
	_level = UiStyle.label("", "label", UiStyle.TEXT)
	_level.position = Vector2(84, 8)
	_level.size = Vector2(208, 20)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_level)
	var back: = ColorRect.new()
	back.color = Color(0.1, 0.0, 0.0, 0.85)
	back.position = Vector2(84, 40)
	back.size = Vector2(BAR_W, BAR_H)
	add_child(back)
	_bar = ColorRect.new()
	_bar.color = Color(0.85, 0.12, 0.12)
	_bar.position = back.position
	_bar.size = back.size
	add_child(_bar)
	_hp = UiStyle.label("", "label", Color.WHITE)
	_hp.position = back.position
	_hp.size = back.size
	_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_hp)



func hide_target() -> void :
	visible = false
	_face_type = -999
	_show_face(null)



func _show_face(face: Control) -> void :
	if _face != null and _face != face:
		_face.visible = false
		_draw_face(_face, false)
		if not _faces.values().has(_face):
			_face.queue_free()
	_face = face
	if _face != null:
		_face.visible = true
		_draw_face(_face, true)


static func _draw_face(face: Control, on: bool) -> void :
	face.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for vp in face.find_children("*", "SubViewport", false, false):
		(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED




func _want_face(type_id: int) -> void :
	if _faces.has(type_id):
		var face: Control = _faces[type_id]
		_faces.erase(type_id)
		_faces[type_id] = face
		_show_face(face)
		return
	_show_face(null)
	if _task != -1:
		return
	_task_type = type_id
	NpcPack.shared()
	if OS.has_feature("nothreads"):
		Head.prepare(type_id)
		_task = -2
		return
	_task = WorkerThreadPool.add_task( func(): Head.prepare(type_id), false, "target face")


func _process(_delta: float) -> void :
	if _task == -1 or (_task >= 0 and not WorkerThreadPool.is_task_completed(_task)):
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var face: Control = Head.make(_task_type, -1, 1, FACE - 4)
	if face == null:
		face = Head.make_body(_task_type, FACE - 4)
	if face != null:
		face.position = Vector2(2, 2)
		face.visible = false
		_face_slot.add_child(face)
	_faces[_task_type] = face
	while _faces.size() > FACES_KEPT:
		var old: Variant = _faces.keys()[0]
		if _faces[old] != null and _faces[old] != _face:
			(_faces[old] as Control).queue_free()
		_faces.erase(old)
	if _face_type != -999:
		_want_face(_face_type)


func _exit_tree() -> void :
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(2)
	return s



func show_target(type_id: int, npc_name: String, level: int, my_level: int, hp: int, max_hp: int) -> void :
	if type_id != _face_type:
		_face_type = type_id
		_want_face(type_id)
	_name.text = UiStyle.untag(npc_name)
	_name.add_theme_color_override("font_color", UiStyle.tag_colour(npc_name, UiStyle.GOLD))
	_level.text = "Level %d" % level
	_name.size.x = maxf(0.0, BAR_W - _level.get_minimum_size().x - 8.0)
	_level.add_theme_color_override("font_color", NameTag.level_colour(level, my_level))
	_bar.size.x = BAR_W * clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
	_hp.text = "%d / %d" % [hp, max_hp]
	visible = true
