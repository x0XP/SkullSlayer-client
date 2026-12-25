extends Node





const POOL_3D: = 20
const POOL_UI: = 8
const HIT_SOUNDS: = [518, 519, 520, 521]
const SPELL_SOUNDS: = {
	91: ["windstrike_cast_and_fire", "windstrike_hit"], 94: ["waterstrike_cast_and_fire", "waterstrike_hit"], 
	97: ["earthstrike_cast_and_fire", "earthstrike_hit"], 100: ["firestrike_cast_and_fire", "firestrike_hit"], 
	118: ["windbolt_cast_and_fire", "windbolt_hit"], 121: ["waterbolt_cast_and_fire", "waterbolt_hit"], 
	124: ["earthbolt_cast_and_fire", "earthbolt_hit"], 127: ["firebolt_cast_and_fire", "firebolt_hit"], 
	130: ["fireblast_cast_and_fire", "fireblast_hit"], 156: ["firewave_cast_and_fire", "firewave_hit"], 
	393: ["firebreath", ""], 394: ["firebreath", ""], 395: ["ice_cast", "ice_rush_impact"], 396: ["shock_dummy", ""], 
	1227: ["lesserdemon_fire_cast", "firestrike_hit"], 1155: ["lesserdemon_fire_cast", "firestrike_hit"], 
	1304: ["curse_cast_and_fire", "curse_hit"], 1196: ["smoke_cast", ""], 1199: ["windblast_cast_and_fire", "windblast_hit"], 
	1200: ["windblast_cast_and_fire", "windblast_hit"], 1202: ["earthblast_cast_and_fire", "earthblast_hit"], 
	1225: ["firewave_cast_and_fire", "firewave_hit"], 
	448: ["firewave_cast_and_fire", "firewave_hit"], 

	165: ["earthwave_cast_and_fire", "earthwave_hit"], 146: ["crumble_cast_and_fire", "crumble_hit"], 

	133: ["windblast_cast_and_fire", "windblast_hit"], 136: ["waterblast_cast_and_fire", "waterblast_hit"], 
	139: ["earthblast_cast_and_fire", "earthblast_hit"], 
	159: ["windwave_cast_and_fire", "windwave_hit"], 162: ["waterwave_cast_and_fire", "waterwave_hit"], 
	1456: ["windsurge_cast_and_fire", "windsurge_hit"], 1459: ["watersurge_cast_and_fire", "watersurge_hit"], 
	1462: ["earthsurge_cast_and_fire", "earthsurge_hit"], 1465: ["firesurge_cast_and_fire", "firesurge_hit"], 
	103: ["confuse_cast_and_fire", "confuse_hit"], 106: ["weaken_all", ""], 109: ["curse_cast_and_fire", "curse_hit"], 178: ["bind_cast", "bind_impact"], 
	168: ["vulnerability_all", ""], 171: ["enfeeble_cast_and_fire", "enfeeble_hit"], 174: ["stun_all", ""], 1299: ["teleportblock_cast", "teleportblock_impact"], 
	384: ["smoke_cast", "smoke_rush_impact"], 386: ["smoke_cast", "smoke_blitz_impact"], 378: ["shadow_cast", "shadow_rush_impact"], 
	380: ["shadow_cast", "shadow_blitz_impact"], 372: ["blood_cast", "blood_rush_impact"], 360: ["ice_cast", "ice_rush_impact"], 

	16: ["ice_cast", "ice_burst_impact"], 17: ["blood_cast", "blood_barrage_impact"], 
}
const LEGACY_SPELL: = {10: 91, 11: 94, 12: 97, 13: 100, 14: 1304, 15: 1155}

const EAT: = 2393
const DRINK: = 2401
const PRAYER_SOUNDS: = {
	"Thick Skin": 2690, "Burst of Strength": 2688, "Clarity of Thought": 2664, "Sharp Eye": 2685, "Mystic Will": 2670, 
	"Rock Skin": 2684, "Superhuman Strength": 2689, "Improved Reflexes": 2662, "Rapid Restore": 2679, "Rapid Heal": 2678, 
	"Protect Item": 1982, "Hawk Eye": 2666, "Mystic Lore": 2668, "Steel Skin": 2687, "Ultimate Strength": 2691, 
	"Incredible Reflexes": 2667, "Protect from Magic": 2675, "Protect from Missiles": 2677, "Protect from Melee": 2676, 
	"Eagle Eye": 2665, "Mystic Might": 2669, "Retribution": 2682, "Redemption": 2680, "Smite": 2686, "Chivalry": 3826, "Piety": 3825, 
}
const SPECIAL_SOUNDS: = {
	1215: 2537, 1231: 2537, 5680: 2537, 5698: 2537, 11802: 3869, 11804: 3869, 11806: 3869, 11808: 3869, 4153: 2715, 4151: 2713, 
	4587: 2540, 1305: 2529, 1434: 2541, 861: 2545, 859: 2545, 
	27690: 6182, 27869: 6182, 
}

var volume: = 0.6
var ambience: = 1.0
var tables: = {}
var _streams: = {}
var _pool3d: Array = []
var _pool_ui: Array = []
var _next3d: = 0
var _next_ui: = 0
var _rng: = RandomNumberGenerator.new()
var _debug: = OS.has_environment("SFX_DEBUG")



static var shared: Node

func _ready() -> void :
	shared = self
	_rng.randomize()
	var f: = FileAccess.open("res://assets/sfx/tables.json", FileAccess.READ)
	if f != null:
		var raw = JSON.parse_string(f.get_as_text())
		if typeof(raw) == TYPE_DICTIONARY:
			tables = {"weapons": _int_keys(raw.get("weapons", {})), "npcs": _int_keys(raw.get("npcs", {})), 
				"seq": _int_keys(raw.get("seq", {})), "names": raw.get("names", {})}
	for i in POOL_3D:
		var p: = AudioStreamPlayer3D.new()
		if OS.has_feature("web"):
			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.unit_size = 7.0
		p.max_distance = 50.0
		p.max_db = 0.0
		p.attenuation_filter_cutoff_hz = 20500.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool3d.append(p)
	for i in POOL_UI:
		var p: = AudioStreamPlayer.new()
		if OS.has_feature("web"):
			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		_pool_ui.append(p)


func _int_keys(d: Dictionary) -> Dictionary:
	var out: = {}
	for k in d:
		out[int(k)] = d[k]
	return out



func stream(ref) -> AudioStream:
	if _streams.has(ref):
		return _streams[ref]
	var path: = preload("res://asset_path.gd").of("res://assets/sfx/%s.wav" % str(ref))
	var s: AudioStream = null
	if FileAccess.file_exists(path):
		s = _load_wav(path)
	elif OS.has_feature("web") and FileAccess.file_exists(path.get_basename() + ".ogg"):
		s = AudioStreamOggVorbis.load_from_file(path.get_basename() + ".ogg")
	elif str(ref).is_valid_int():
		preload("res://fx.gd").missing("sound", str(ref))
	_streams[ref] = s
	return s



func _load_wav(path: String) -> AudioStreamWAV:
	var bytes: = FileAccess.get_file_as_bytes(path)
	if bytes.size() <= 44:
		return null
	var s: = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = bytes.decode_u32(24)
	s.stereo = bytes.decode_u16(22) == 2
	s.data = bytes.slice(44)
	return s



func sound_list() -> Array:
	var by_id: = {}
	var names: Dictionary = tables.get("names", {})
	for n in names:
		by_id[str(int(names[n]))] = str(n)
	var out: Array = []
	var d: = DirAccess.open("res://assets/sfx")
	if d != null:
		for f in d.get_files():
			if f.ends_with(".wav") or (OS.has_feature("web") and f.ends_with(".ogg")):
				var ref: = f.get_basename()
				out.append([ref, ("%s  (%s)" % [by_id[ref], ref]) if by_id.has(ref) else ref])
	out.sort_custom( func(a, b): return str(a[1]).naturalnocasecmp_to(str(b[1])) < 0)
	return out



static func ref_of(text: String) -> Variant:
	return int(text) if text.is_valid_int() else text


func id_of(name: String) -> int:
	return int(tables.get("names", {}).get(name, -1))



func _vary(ref) -> float:
	return _rng.randf_range(0.96, 1.04) if str(ref).begins_with("c_") else 1.0




static func heard(radius: int, at: Vector3, ear: Vector3) -> float:
	if radius <= 0:
		return 0.0
	return clampf(1.0 - maxf(absf(at.x - ear.x) + absf(at.z - ear.z) - 1.0, 0.0) / radius, 0.0, 1.0)



func seq_radius(seq_id: int, sound: int) -> int:
	for e in tables.get("seq", {}).get(seq_id, []):
		if int(e[1]) == sound and e.size() > 3:
			return int(e[3])
	return 0



var last_ui = null


func play_ui(ref, gain_db: = 0.0, pitch: = 1.0) -> void :
	last_ui = ref
	var s: = stream(ref)
	if _debug:
		print("sfx ui ", ref, " ", "ok" if s != null else "MISSING")
	if s == null or volume <= 0.001:
		return
	var p: AudioStreamPlayer = _pool_ui[_next_ui]
	_next_ui = (_next_ui + 1) % _pool_ui.size()
	p.stream = s
	p.volume_db = gain_db + linear_to_db(volume)
	p.pitch_scale = pitch * _vary(ref)
	p.play()



func play_at(ref, at: Vector3, gain_db: = 0.0, pitch: = 1.0, delay: = 0.0, distance: = 50.0) -> void :
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect( func(): play_at(ref, at, gain_db, pitch, 0.0, distance))
		return
	var s: = stream(ref)
	if _debug:
		print("sfx 3d ", ref, " ", "ok" if s != null else "MISSING")
	if s == null or volume <= 0.001:
		return
	var p: AudioStreamPlayer3D = _pool3d[_next3d]
	_next3d = (_next3d + 1) % _pool3d.size()
	p.stream = s
	p.volume_db = gain_db + linear_to_db(volume)
	p.pitch_scale = pitch * _vary(ref)
	p.global_position = at
	p.max_distance = distance
	p.play()





func weapon_casts(weapon_id: int) -> bool:
	var w: Array = tables.get("weapons", {}).get(weapon_id, [])
	return not w.is_empty() and int(w[0]) in [178, 6410]



func player_swing(weapon_id: int, step: int, jump: bool) -> void :
	var w: Array = tables.get("weapons", {}).get(weapon_id, [])
	var idx: = 2 if (step == 2 or jump) else 0
	var sid: = -1
	if w.size() > idx:
		sid = int(w[idx])
	if sid < 0 and w.size() > 0:
		sid = int(w[0])
	if sid < 0:
		sid = 2564 if not jump else 2565
	play_ui(sid, -2.0)


func player_hurt(dmg: int) -> void :
	if dmg > 0:
		play_ui(HIT_SOUNDS[_rng.randi() % HIT_SOUNDS.size()], 0.0)
	else:
		play_ui(511, -4.0)


func player_dies() -> void :
	play_ui(512)



func npc_attack(npc_id: int, at: Vector3, style: int, big: bool) -> void :
	var e: Dictionary = tables.get("npcs", {}).get(npc_id, {})
	if npc_id == 3127:

		play_at("c_charge", at, -2.0, 0.85)
		if style <= 2:
			play_at("c_boss_swing", at, -3.0)
		return
	if e.has("atk"):
		play_at(int(e["atk"]), at, -1.0)
	elif style <= 2:
		play_at("c_boss_swing" if big else "c_dash", at, -3.0 if big else -9.0, 1.0 if big else 0.7)



func npc_hit(npc_id: int, at: Vector3, mine: bool) -> void :
	var e: Dictionary = tables.get("npcs", {}).get(npc_id, {})
	if e.has("def"):
		play_at(int(e["def"]), at, -1.0)
	elif mine:
		play_at("c_hit", at, -3.0)



func human_hit(at: Vector3) -> void :
	play_at(HIT_SOUNDS[_rng.randi() % HIT_SOUNDS.size()], at, -1.0)



func prayer(prayer_name: String, on: bool, at = null) -> void :
	var ref = int(PRAYER_SOUNDS.get(prayer_name, -1)) if on else id_of("prayer_disable")
	if at == null:
		play_ui(ref, -5.0)
	else:
		play_at(ref, at, -4.0)



func special(weapon_id: int, at = null) -> void :
	var ref: = int(SPECIAL_SOUNDS.get(weapon_id, -1))
	if ref < 0:
		return
	if at == null:
		play_ui(ref, -1.0)
	else:
		play_at(ref, at, 0.0)


func npc_dies(npc_id: int, at: Vector3, big: bool) -> void :
	var e: Dictionary = tables.get("npcs", {}).get(npc_id, {})
	if e.has("death"):
		play_at(int(e["death"]), at)
	else:
		play_at("c_death", at, -2.0 if big else -6.0, 0.7 if big else 1.0)






func play_seq(seq_id: int, at: Vector3, delays: PackedInt32Array, speed: = 1.0, skip: = 0.0, upto: = 0.0, ear = null) -> bool:
	var list: Array = tables.get("seq", {}).get(seq_id, [])
	if list.is_empty():
		return false


	var weighted: = {}
	var selected: Array = []
	for e in list:
		if e.size() < 5:
			selected.append(e)
		else:
			var frame: = int(e[0])
			if not weighted.has(frame): weighted[frame] = []
			weighted[frame].append(e)
	for frame in weighted:
		var choices: Array = weighted[frame]
		if choices.size() == 1:
			selected.append(choices[0])
			continue
		var roll: = randf() * 100.0
		var cursor: = 0.0
		for e in choices:
			cursor += float(e[4])
			if roll < cursor:
				selected.append(e)
				break
	for e in selected:
		var t: = 0.0
		for k in mini(int(e[0]), delays.size()):
			t += float(delays[k]) * 0.02
		if t < skip - 0.001 or (upto > 0.0 and t > skip + upto):
			continue
		var gain: = -2.0
		if ear != null:
			var level: = heard(int(e[3]) if e.size() > 3 else 0, at, ear)
			if level <= 0.0:
				continue
			gain += linear_to_db(level)
		play_at(int(e[1]), at, gain, 1.0, (t - skip) / maxf(speed, 0.001))
	return true



func cast(gfx_or_kind: int, at: Vector3, by_player: bool) -> void :
	var g: = int(LEGACY_SPELL.get(gfx_or_kind, gfx_or_kind)) if gfx_or_kind < 100 else gfx_or_kind
	var names: Array = SPELL_SOUNDS.get(g, [])
	if names.is_empty():
		return
	var sid: = id_of(str(names[0]))
	if sid < 0:
		return
	if by_player:
		play_ui(sid, -2.0)
	else:
		play_at(sid, at, -3.0)


func impact(gfx_or_kind: int, at: Vector3, delay: float) -> void :
	var g: = int(LEGACY_SPELL.get(gfx_or_kind, gfx_or_kind)) if gfx_or_kind < 100 else gfx_or_kind
	var names: Array = SPELL_SOUNDS.get(g, [])
	if names.size() < 2 or str(names[1]) == "":
		return
	var sid: = id_of(str(names[1]))
	if sid >= 0:
		play_at(sid, at, -3.0, 1.0, delay)
