extends Node




const OsrsCharacter: = preload("res://character.gd")
const GatherTools: = preload("res://gather_tools.gd")
const FILE: = "res://anim_sounds.json"
const GAIN_DB: = -3.0

var main: Node3D
var _table: = {}
var _t: = {}


func _ready() -> void :
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if typeof(d) == TYPE_DICTIONARY:
			_table = d


func _process(delta: float) -> void :
	if main == null or main.sfx == null or main.player == null or _table.is_empty():
		return
	var mine: bool = main.player.swing_left <= 0.0
	_tick("me", main.player.character, main.player.gather_anim if mine else "", main.player.global_position, delta)
	if main.npcs != null:
		for slot in main.npcs.others:
			var n: Dictionary = main.npcs.others[slot]
			_tick(slot, n["visual"], str(n.get("gather", "")), (n["node"] as Node3D).global_position, delta)


func _tick(who, character: Node, anim: String, at: Vector3, delta: float) -> void :
	if anim == "" or character == null or not character.has_method("anim_length") or not character.anims.has(anim):
		_t.erase(who)
		return
	var a: Dictionary = character.anims[anim]
	var sounds: Array = _table.get(str(int(a.get("seq", -1))), [])
	if sounds.is_empty():
		return
	var length: float = character.anim_length(anim)
	if length <= 0.0:
		return
	var before: float = _t.get(who, 0.0)
	var now: = before + delta
	var wrapped: = now >= length
	var delays: PackedInt32Array = a["delays"]
	if GatherTools.HOLD_FRAMES.has(anim):
		now = character.time if character.current == anim else before
		wrapped = now < before
		if wrapped and now >= GatherTools.hold_times(anim, delays, OsrsCharacter.TICK_SECONDS).x:
			_t[who] = now
			return
	now = fposmod(now, length)
	_t[who] = now
	for s in sounds:
		var frame: int = mini(int(s[0]), delays.size())
		var offset: = 0.0
		for i in frame:
			offset += delays[i] * OsrsCharacter.TICK_SECONDS
		var crossed: = (before < offset and offset <= now) if not wrapped else (offset > before or offset <= now)
		if crossed:
			var gain: = GAIN_DB
			if str(who) != "me":
				var level: float = main.sfx.heard(main.sfx.seq_radius(int(a.get("seq", -1)), int(s[1])), at, main.player.global_position)
				if level <= 0.0:
					continue
				gain += linear_to_db(level)
			main.sfx.play_at(int(s[1]), at + Vector3(0, 1.0, 0), gain)
