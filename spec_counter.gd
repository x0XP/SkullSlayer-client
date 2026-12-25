extends Node








const Mods: = preload("res://mods.gd")
const UiFont: = preload("res://ui_font.gd")
const FX: = preload("res://fx.gd")
const MOD: = "mod_spec_counter"



const WEAPONS: = [
	["Dragon Warhammer", [13576, 28035], false, "sc_t_dwh", 0.7], 
	["Arclight", [19675], false, "sc_t_arclight", 0.0], 
	["Darklight", [6746], false, "sc_t_darklight", 0.0], 
	["Bandos Godsword", [11804, 20370], true, "sc_t_bgs", 0.0], 
	["Barrelchest Anchor", [10887], true, "", 0.0], 
	["Bone Dagger", [8872, 8874, 8876, 8878], true, "", 0.0], 
	["Dorgeshuun Crossbow", [8880], true, "", 0.0], 
	["Dinh's Bulwark", [21015], false, "sc_t_bulwark", 0.0], 
	["Accursed Sceptre", [27665, 27679], false, "", 0.0], 
	["Tonalztics of Ralos", [28922], true, "", 0.0], 
	["Elder Maul", [21003, 27100], false, "sc_t_elder", 0.65], 
	["Seercull", [6724], true, "", 0.0], 
	["Emberlight", [29589], false, "sc_t_emberlight", 0.0], 
	["Eye of Ayak", [31113], true, "sc_t_ayak", 0.0], 
]
const TONALZTICS: = 9
const BGS: = 3


const IGNORED_NPCS: = [320, 8062, 8063, 2668, 7413, 6613, 6614, 5916, 5918]
const TEKTON: = [7540, 7541, 7542, 7543, 7544, 7545]
const DUKE_DEAD: = [12192, 12196]
const DROP_SECONDS: = 2.0
const DROP_FROM: = 100.0 / 128.0
const DROP_RISE: = 400.0 / 128.0
const PAIR_SECONDS: = 1.5

var main: Node
var side: Node
var infoboxes: Control
var icon: = Callable()
var chat: Node
var counts: = {}
var drain: = -1.0
var drain_weapon: = -1
var interacted: = {}
var _spec_weapon: = 0
var _energy: = -1
var _pair: = {}
var _frame: = -1
var _frame_key: = -1


static func weapon_of(item_id: int) -> int:
	for i in WEAPONS.size():
		if (WEAPONS[i][1] as Array).has(item_id):
			return i
	return -1


func _setting(key: String) -> Variant:
	var v = side.settings.get(key) if side != null else null
	return Mods.defaults().get(key) if v == null else v


func _worn_weapon() -> int:
	var ui = main.items_ui if main != null else null
	return int(ui.worn_items[3][0]) if ui != null and ui.worn_items.size() > 3 else 0



func on_spec(m: Dictionary) -> void :
	if not m.has("energy"):
		return
	var e: = int(m["energy"])
	if _energy >= 0 and e < _energy:
		_spec_weapon = _worn_weapon()
	_energy = e



func on_spec_hit(key: int, npc_id: int, dmg: int) -> void :
	if not Mods.on(side, MOD):
		return
	var item: = _spec_weapon if _spec_weapon > 0 else _worn_weapon()
	var w: = weapon_of(item)
	if w < 0:
		return
	var frame: = Engine.get_process_frames()
	if frame == _frame and key != _frame_key:
		return
	_frame = frame
	_frame_key = key
	var now: = Time.get_ticks_msec() / 1000.0
	if w == TONALZTICS:
		if not _pair.is_empty() and int(_pair["key"]) == key and now - float(_pair["at"]) <= PAIR_SECONDS:
			var both: = int(_pair["sum"]) + mini(dmg, 1)
			_pair = {}
			_spec_weapon = 0
			_landed(w, key, npc_id, both)
		else:
			_target(key, npc_id)
			_pair = {"key": key, "sum": mini(dmg, 1), "at": now}
		return
	_spec_weapon = 0
	_target(key, npc_id)
	_landed(w, key, npc_id, dmg)



func _target(key: int, npc_id: int) -> void :
	if IGNORED_NPCS.has(npc_id) or interacted.has(key):
		return
	clear()
	interacted[key] = true


func _landed(w: int, _key: int, npc_id: int, hit: int) -> void :
	var tekton: = TEKTON.has(npc_id)
	var counter: = hit if bool(WEAPONS[w][2]) else mini(hit, 1)
	if w == BGS and hit == 0 and tekton:
		counter = 10
	var d: = 0.0
	if float(WEAPONS[w][4]) > 0.0:
		d = float(WEAPONS[w][4]) if hit > 0 else (0.95 if tekton else 0.0)
	if bool(_setting("sc_infobox")):
		if d > 0.0 and bool(_setting("sc_drain")):
			if drain < 0.0:
				drain = 1.0
				drain_weapon = w
			drain *= d
		if counter > 0:
			counts[w] = int(counts.get(w, 0)) + counter
			var t: = int(_setting(WEAPONS[w][3])) if WEAPONS[w][3] != "" else 0
			if t > 0 and int(counts[w]) >= t and bool(_setting("sc_notify")) and chat != null:
				chat.add_message("%s special attack threshold reached!" % WEAPONS[w][0])
		_show()
	if counter > 0 or d > 0.0 or bool(_setting("sc_drop_miss")):
		_drop(w, counter)



func _show() -> void :
	if infoboxes == null:
		return
	var keep: = []
	for w in counts:
		var id: = "spec:%d" % w
		keep.append(id)
		var n: = int(counts[w])
		var t: = int(_setting(WEAPONS[w][3])) if WEAPONS[w][3] != "" else 0
		var colour: = Color.WHITE if t <= 0 else (Color(0, 1, 0) if n >= t else Color(1, 0, 0))
		infoboxes.put(id, _icon(w), str(n), colour, tooltip(w, n), 60 + int(w))
	if drain >= 0.0:
		keep.append("spec:drain")
		var pct: = "%d%%" % int((1.0 - drain) * 100.0)
		infoboxes.put("spec:drain", _icon(drain_weapon), pct, Color.WHITE, "Opponent defence has been reduced by %s." % pct, 59)
	infoboxes.drop_all("spec:", keep)


static func tooltip(w: int, n: int) -> String:
	if bool(WEAPONS[w][2]):
		return "%s special has hit %d total." % [WEAPONS[w][0], n]
	return "%s special has hit %d time%s." % [WEAPONS[w][0], n, "" if n == 1 else "s"]


func _icon(w: int) -> Texture2D:
	return icon.call(int(WEAPONS[w][1][0])) if icon.is_valid() and w >= 0 else null



func clear() -> void :
	interacted.clear()
	counts.clear()
	drain = -1.0
	drain_weapon = -1
	_pair = {}
	if infoboxes != null:
		infoboxes.drop_all("spec:")



func reset() -> void :
	clear()
	_energy = -1
	_spec_weapon = 0


func on_npc_died(key: int, _id: int) -> void :
	if interacted.has(key):
		clear()



func on_npc_changed(_key: int, id: int) -> void :
	if DUKE_DEAD.has(id):
		clear()




func on_msg(text: String) -> void :
	if text.begins_with("Sotetseg chooses "):
		clear()


func on_setting(k: String, _v) -> void :
	if k == MOD and not Mods.on(side, MOD):
		clear()
	elif k.begins_with("sc_t_"):
		_show()



func _drop(w: int, hit: int) -> void :
	if not bool(_setting("sc_drops")) or main == null or main.player == null:
		return
	var px: = FX.SPLAT_PIXEL * 1.25
	var font: = UiFont.get_font("b12")
	var text: = str(hit)
	var tw: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var root: = Node3D.new()
	main.player.add_child(root)
	root.position = Vector3(0, FX.HEAD_SPLAT + DROP_FROM, 0)
	var parts: Array = []
	var tex: = _icon(w)
	if tex != null:
		var s: = Sprite3D.new()
		s.texture = tex
		s.pixel_size = px * 24.0 / maxf(tex.get_size().x, 1.0)
		s.position = Vector3(-12.0 * px - px, 0, 0)
		parts.append(s)
	if hit == 0:
		var blue: = FX._splat_texture(0)
		if blue != null:
			var b: = Sprite3D.new()
			b.texture = blue
			b.pixel_size = px
			b.position = Vector3((12.0 + tw * 0.5) * px, 0, 0)
			b.render_priority = 23
			parts.append(b)
	var colour: = Color.from_string(str(_setting("sc_drop_col")), Color.WHITE)
	for c in [[Color.BLACK, Vector3(px, - px, 0), 25], [colour, Vector3.ZERO, 26]]:
		var l: = Label3D.new()
		l.text = text
		l.font = font
		l.font_size = 12
		l.pixel_size = px
		l.outline_size = 0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.modulate = c[0]
		l.position = Vector3(12.0 * px, 0, 0) + c[1]
		l.render_priority = c[2]
		parts.append(l)
	for p in parts:
		p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		p.no_depth_test = true
		p.shaded = false
		if p is Sprite3D:
			p.double_sided = true
			if p.render_priority == 0:
				p.render_priority = 24
		root.add_child(p)
	var t: = root.create_tween().set_parallel(true)
	t.tween_property(root, "position:y", root.position.y + DROP_RISE, DROP_SECONDS)
	for p in parts:
		t.tween_property(p, "modulate:a", 0.0, DROP_SECONDS)
	t.chain().tween_callback(root.queue_free)
