extends RefCounted










const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const KEYS: = "123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const KEY_COLOUR: = Color8(204, 204, 255)
const HIGHLIGHT: = Color8(255, 255, 255)
const BACKING: = Color(0.08, 0.065, 0.045, 0.92)
const MAX_KEYS: = 8


const ALT_NEXUS: = {7: "Exam Centre", 8: "Ape Atoll", 9: "Canifis", 14: "Demonic Ruins", 17: "Frozen Waste Plateau", 18: "Graveyard of Shadows", 
	33: "Edgeville Dungeon", 34: "Ice Mountain", 35: "Crazy Archaeologist"}

var main
var menu: = ""
var entries: Array = []
var _recent: Array = []
var _wait_until: = 0


static func on(side) -> bool:
	return side != null and Mods.on(side, "mod_better_teleport_menu")


func enabled() -> bool:
	return main != null and on(main.get("side"))



static func cleanify(s: String) -> String:
	var out: = ""
	for c in s.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
		elif c == " " or c == "-":
			out += "-"
	return out


static func default_key(index: int) -> String:
	return KEYS[index] if index >= 0 and index < KEYS.length() else ""




static func alt_name(side, id: int) -> String:
	if on(side) and Mods.on(side, "bt_alt_names") and ALT_NEXUS.has(id):
		return ALT_NEXUS[id]
	return ""



func begin(title: String) -> void :
	menu = cleanify(title)
	entries.clear()
	_recent.clear()
	_wait_until = 0



func add(card: Control, index: int, name: String, width: float, pick: Callable, ident_name: = "") -> void :
	var ident: = menu + "-" + cleanify(ident_name if ident_name != "" else name)
	var e: = {"ident": ident, "name": name, "default": default_key(index), "pick": pick, "keys": []}
	e["keys"] = _keys_of(e)
	var back: = ColorRect.new()
	back.color = BACKING
	back.position = Vector2(4, 4)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	var label: = Win.label("", Rect2(6, 4, width - 12, 16), KEY_COLOUR, "p12")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(label)
	e["label"] = label
	e["back"] = back
	e["width"] = width
	entries.append(e)
	_draw(e, false)
	card.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and enabled():
			card.accept_event()
			_menu(e))


func _keys_of(e: Dictionary) -> Array:
	var saved = main.side.settings.get("bt_keys", {}) if enabled() else {}
	if saved is Dictionary and saved.has(e["ident"]):
		var text: = str(saved[e["ident"]])
		return [] if text == "" else Array(text.split(" "))
	return [] if e["default"] == "" else [e["default"]]


static func bind_text(keys: Array) -> String:
	return "Not set" if keys.is_empty() else " ".join(keys)


func _draw(e: Dictionary, highlight: bool) -> void :
	var label: Label = e["label"]
	label.visible = enabled() and not (e["keys"] as Array).is_empty()
	label.text = " ".join(e["keys"])
	label.label_settings.font_color = HIGHLIGHT if highlight else KEY_COLOUR
	var back: ColorRect = e["back"]
	back.visible = label.visible
	var w: float = label.label_settings.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.label_settings.font_size).x
	back.size = Vector2(minf(w + 5.0, float(e["width"]) - 8.0), 16)



func _menu(e: Dictionary) -> void :
	var opts: Array = [["Set Hotkey (%s)" % bind_text(e["keys"]), "", func(): _ask(e)]]
	var saved = main.side.settings.get("bt_keys", {})
	if saved is Dictionary and saved.has(e["ident"]) and e["keys"] != ([] if e["default"] == "" else [e["default"]]):
		opts.append(["Reset Hotkey (%s)" % bind_text([] if e["default"] == "" else [e["default"]]), "", func(): _save(e, null)])
	if not (e["keys"] as Array).is_empty():
		opts.append(["Unset Hotkey", "", func(): _save(e, "")])
	main.items_ui._open_menu(opts)


func _ask(e: Dictionary) -> void :
	main.chat.prompt("Hotkey for %s (letters or digits, typed in order):" % e["name"], func(text: String):
		var keys: Array = []
		for c in text.to_upper():
			if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
				keys.append(c)
		if not keys.is_empty():
			_save(e, " ".join(keys)), MAX_KEYS)



func _save(e: Dictionary, value) -> void :
	var saved: Dictionary = (main.side.settings.get("bt_keys", {}) as Dictionary).duplicate() if main.side.settings.get("bt_keys") is Dictionary else {}
	if value == null:
		saved.erase(e["ident"])
	else:
		saved[e["ident"]] = value
	main.side.settings["bt_keys"] = saved
	main.side._save_settings()
	for other in entries:
		if other["ident"] == e["ident"]:
			other["keys"] = _keys_of(other)
			_draw(other, false)




func token(ev: InputEventKey) -> String:
	var k: = ev.keycode
	if ev.ctrl_pressed or ev.alt_pressed or ev.shift_pressed or ev.meta_pressed:
		return ""
	if k >= KEY_0 and k <= KEY_9:
		return String.chr(k)
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return String.chr(KEY_0 + k - KEY_KP_0) if Mods.on(main.side, "bt_numpad") else "Num" + String.chr(KEY_0 + k - KEY_KP_0)
	if k >= KEY_A and k <= KEY_Z:
		return String.chr(k)
	return ""




func key(ev: InputEvent, digits_only: = false) -> bool:
	if not enabled() or not (ev is InputEventKey) or not ev.pressed or ev.echo or entries.is_empty() or Time.get_ticks_msec() < _wait_until:
		return false
	if main.get("chat") != null and main.chat.is_typing():
		return false
	var t: = token(ev)
	if t == "" or (digits_only and not (t >= "0" and t <= "9")):
		return false
	_recent.append(t)
	while _recent.size() > MAX_KEYS:
		_recent.pop_front()
	var order: = entries.duplicate()
	order.sort_custom( func(a, b): return (a["keys"] as Array).size() > (b["keys"] as Array).size())
	var taken: = false
	for e in order:
		var m: = _match(e["keys"])
		if m == 2:
			_wait_until = Time.get_ticks_msec() + 400
			_recent.clear()
			for o in entries:
				_draw(o, false)
			(e["pick"] as Callable).call()
			return true
		if m == 1:
			taken = true
		_draw(e, m == 1)
	return taken



func _match(keys: Array) -> int:
	if keys.is_empty():
		return 0
	for start in _recent.size():
		var rest: = _recent.slice(start)
		if rest.size() <= keys.size() and keys.slice(0, rest.size()) == rest:
			return 2 if rest.size() == keys.size() else 1
	return 0
