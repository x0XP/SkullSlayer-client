extends Node3D




const QuestHelper: = preload("res://quest_helper.gd")
const ARROW_Y: = 3.0
const FAR: = 100.0
const STAR_FAR: = 64.0

var npcs: Node3D
var player: Node3D
var target: = {}
var star: = {}
var _arrow: Node3D
var _clock: = 0.0


func _ready() -> void :
	_arrow = QuestHelper.make_arrow()
	add_child(_arrow)
	_arrow.visible = false


func on_hint(m: Dictionary) -> void :
	if m.has("star"):
		star = {} if m.has("off") else m
		return
	target = {} if m.has("off") else m



func _spot() -> Variant:
	var t: Dictionary = target if not target.is_empty() else star
	if t.is_empty() or player == null or int(t.get("lv", 0)) != int(player.get("level")):
		return null
	var n = npcs.npcs.get(int(t.get("k", -1))) if npcs != null else null
	var at: Vector3
	var slot: = int(t.get("p", -1))
	var body: Node3D = null
	if slot >= 0 and npcs != null:
		body = player if slot == int(npcs.my_slot) else (npcs.others[slot]["node"] if npcs.others.has(slot) else null)
	if body != null:
		at = body.global_position
	elif n != null and not npcs.off_floor(n):
		at = (n["node"] as Node3D).global_position
	elif npcs != null:
		at = npcs._ground(float(t["x"]), float(t["y"]), int(t.get("lv", 0)))
	else:
		at = Vector3(float(t["x"]), 0.0, - float(t["y"]))
	var p: Vector3 = player.global_position
	return null if Vector2(at.x - p.x, at.z - p.z).length() > (STAR_FAR if t.has("star") else FAR) else at



func minimap_target() -> Variant:
	return _spot()


func _process(delta: float) -> void :
	_clock += delta
	var at = _spot()
	_arrow.visible = at != null
	if at == null:
		return
	_arrow.global_position = (at as Vector3) + Vector3(0, ARROW_Y + sin(_clock * 3.5) * 0.14, 0)
	_arrow.rotation.y = _clock * 1.5
