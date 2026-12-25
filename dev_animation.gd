extends HBoxContainer





signal note(text: String)

const Preview: = preload("res://dev_preview.gd")
const GOLD: = Color(0.86, 0.72, 0.44)
const DIM: = Color(0.62, 0.66, 0.74)
const CACHE: = "OSRS cache"
const OWN: = "The fighter's own"
const MISC: = "Universal (other)"

const PACK_MIN: = 2

const NAMES: = {"u_er": "Elden Ring (u_er_)", "u_sky": "Sky 2h (u_sky_)", "u_sword": "Sword (u_sword_)", "u_heavy": "Heavy (u_heavy_)"}

const SHOW_MAX: = 300

var info_cb: Callable
var preview: Control
var loop_anim: = ""

var _search: LineEdit
var _tree: Tree
var _count: Label
var _title: Label
var _kv: Label
var _speed: HSlider
var _hold: OptionButton
var _packs: = {}
var _order: Array = []
var _total: = 0
var _sel: = ""
var _filling: = false
var _built_for: = -1


func _ready() -> void :
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left: = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	add_child(left)
	_search = LineEdit.new()
	_search.placeholder_text = "Find a clip in every pack (sky, attack, a1023, heavy ...)"
	_search.clear_button_enabled = true
	_search.text_changed.connect( func(_t): _fill())
	left.add_child(_search)
	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.columns = 2
	_tree.set_column_expand(1, false)
	_tree.set_column_custom_minimum_width(1, 70)
	_tree.select_mode = Tree.SELECT_ROW
	_tree.add_theme_color_override("font_color", Color(0.86, 0.88, 0.93))
	_tree.add_theme_color_override("guide_color", Color(0, 0, 0, 0))
	_tree.item_selected.connect(_on_selected)
	_tree.item_activated.connect(_on_activated)
	left.add_child(_tree)
	_count = Label.new()
	_count.add_theme_font_size_override("font_size", 12)
	_count.add_theme_color_override("font_color", DIM)
	_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_count)

	var card: = PanelContainer.new()
	card.theme_type_variation = "Card"
	card.custom_minimum_size = Vector2(320, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	card.add_child(m)
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(scroll)
	var right: = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(right)
	preview = Preview.new()
	preview.custom_minimum_size = Vector2(0, 300)
	right.add_child(preview)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", GOLD)
	_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	right.add_child(_title)
	_kv = Label.new()
	_kv.add_theme_color_override("font_color", DIM)
	right.add_child(_kv)
	var srow: = HBoxContainer.new()
	var sl: = Label.new()
	sl.text = "Speed"
	srow.add_child(sl)
	_speed = HSlider.new()
	_speed.min_value = 0.2
	_speed.max_value = 3.0
	_speed.step = 0.05
	_speed.value = 1.0
	_speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_speed.focus_mode = Control.FOCUS_NONE
	srow.add_child(_speed)
	var sv: = Label.new()
	sv.text = "1.00 x"
	sv.custom_minimum_size = Vector2(54, 0)
	_speed.value_changed.connect( func(x: float):
		sv.text = "%.2f x" % x
		_show_info())
	srow.add_child(sv)
	right.add_child(srow)
	var hrow: = HBoxContainer.new()
	var hl: = Label.new()
	hl.text = "Hold"
	hrow.add_child(hl)
	_hold = OptionButton.new()
	_hold.focus_mode = Control.FOCUS_NONE
	_hold.add_item("My gear (what I wear)")
	_hold.add_item("Bare hands")
	_hold.item_selected.connect( func(_i): _dress())
	hrow.add_child(_hold)
	right.add_child(hrow)
	var brow: = HFlowContainer.new()
	right.add_child(brow)
	_button(brow, "Play once", func(): _play(_sel, false))
	_button(brow, "Loop", func(): _play(_sel, true))
	_button(brow, "Stop", stop)
	_button(brow, "Copy name", func():
		if _sel != "":
			DisplayServer.clipboard_set(_sel)
			note.emit("Copied " + _sel))
	var how: = Label.new()
	how.text = "Play once and Loop act on your own fighter (the game view behind this window); the view above always loops the clip. Drag across it to turn the fighter. A pack is what the clip names share up to the clip's own part (u_sword_regular_a: u_sword_); anything added to the library is listed here, and in Combat > Weapons > Animations, where it can be swapped in for a weapon class."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.add_theme_font_size_override("font_size", 12)
	how.add_theme_color_override("font_color", DIM)
	right.add_child(how)
	add_child(card)


func _button(parent: Control, text: String, cb: Callable) -> void :
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)




static func prefix_of(anim: String) -> String:
	var parts: = anim.split("_")
	if parts.size() < 2:
		return ""
	if parts[0] == "u" and parts.size() > 2:
		return "u_" + parts[1]
	return parts[0]


static func is_cache(anim: String) -> bool:
	return anim.length() > 1 and anim.begins_with("a") and anim.substr(1).is_valid_int()



static func group(names: Array) -> Array:
	var counts: = {}
	for n in names:
		var s: = str(n)
		if not is_cache(s):
			var p: = prefix_of(s)
			counts[p] = int(counts.get(p, 0)) + 1
	var packs: = {}
	for n in names:
		var s: = str(n)
		var label: = CACHE
		if not is_cache(s):
			var p: = prefix_of(s)
			if p == "":
				label = OWN
			elif int(counts[p]) >= PACK_MIN:
				label = str(NAMES.get(p, p + "_"))
			else:
				label = MISC
		if not packs.has(label):
			packs[label] = []
		(packs[label] as Array).append(s)
	for label in packs:
		(packs[label] as Array).sort_custom( func(a, b): return str(a).naturalnocasecmp_to(str(b)) < 0)
	var order: Array = packs.keys()
	var rank: = func(l: String) -> int:
		if l == OWN:
			return 0
		if l == CACHE:
			return 3
		return 2 if l == MISC else 1
	order.sort_custom( func(a, b): return rank.call(a) < rank.call(b) or (rank.call(a) == rank.call(b) and str(a) < str(b)))
	return [packs, order]


func _info() -> Dictionary:
	if info_cb.is_valid():
		var d = info_cb.call()
		if typeof(d) == TYPE_DICTIONARY:
			return d
	return {}



func refresh() -> void :
	var names: Array = _info().get("names", [])
	if names.size() != _built_for:
		_built_for = names.size()
		var g: = group(names)
		_packs = g[0]
		_order = g[1]
		_total = names.size()
		_fill()
	_dress()
	if preview.shown() == "":
		var stand: = str((_info().get("anims", {}) as Dictionary).get("stand", "ready"))
		_pick(stand if stand != "" else "ready", false)


func _dress() -> void :
	preview.set_worn([] if _hold.selected == 1 else _info().get("worn", []))


func _length(s: String) -> float:
	var info: = _info()
	return float((info["length"] as Callable).call(s)) if info.has("length") else 0.0



func _fill() -> void :
	_filling = true
	_tree.clear()
	var root: = _tree.create_item()
	var q: = _search.text.strip_edges().to_lower()
	var shown: = 0
	for label in _order:
		var clips: Array = _packs[label]
		var head: = _tree.create_item(root)
		head.set_selectable(0, false)
		head.set_selectable(1, false)
		head.set_custom_color(0, GOLD)
		if q == "":
			head.set_text(0, "%s" % label)
			head.set_text(1, "%d" % clips.size())
			head.collapsed = true
			for c in clips:
				_clip_row(head, str(c))
			continue
		var hits: Array = clips.filter( func(c): return str(c).to_lower().contains(q))
		if hits.is_empty():
			root.remove_child(head)
			head.free()
			continue
		head.set_text(0, label)
		head.set_text(1, "%d of %d" % [hits.size(), clips.size()])
		for i in mini(hits.size(), SHOW_MAX):
			_clip_row(head, str(hits[i]))
		if hits.size() > SHOW_MAX:
			var more: = _tree.create_item(head)
			more.set_text(0, "+ %d more: narrow the search" % (hits.size() - SHOW_MAX))
			more.set_selectable(0, false)
			more.set_selectable(1, false)
			more.set_custom_color(0, DIM)
		shown += hits.size()
	if q == "":
		_count.text = "%d clips in %d packs. Click a pack's arrow to list its clips, or search all of them at once." % [_total, _order.size()]
	else:
		_count.text = "%d of %d clips match." % [shown, _total] if shown > 0 else "No clip matches \"%s\"." % q
	_filling = false


func _clip_row(parent: TreeItem, s: String) -> void :
	var it: = _tree.create_item(parent)
	it.set_text(0, s)
	it.set_text(1, "%.2f s" % _length(s))
	it.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
	it.set_custom_color(1, DIM)
	it.set_metadata(0, s)
	if s == _sel:
		it.select(0)


func _on_selected() -> void :
	if _filling:
		return
	var it: = _tree.get_selected()
	if it != null and typeof(it.get_metadata(0)) == TYPE_STRING:
		_pick(str(it.get_metadata(0)), true)


func _on_activated() -> void :
	var it: = _tree.get_selected()
	if it != null and typeof(it.get_metadata(0)) == TYPE_STRING:
		_play(str(it.get_metadata(0)), true)


func _pick(s: String, on_fighter: bool) -> void :
	_sel = s
	preview.show_anim(s, float(_speed.value))
	_title.text = s
	_show_info()
	if on_fighter:
		_play(s, false)


func _show_info() -> void :
	if _sel == "":
		_kv.text = ""
		return
	var label: = CACHE
	for l in _packs:
		if (_packs[l] as Array).has(_sel):
			label = str(l)
			break
	var secs: = _length(_sel)
	_kv.text = "Pack: %s\nLength: %.2f s at %.2f x (%.2f s at 1.00 x)" % [label, secs / maxf(float(_speed.value), 0.01), float(_speed.value), secs]


func speed() -> float:
	return float(_speed.value)



func _play(s: String, loop: bool) -> void :
	var info: = _info()
	if s == "" or not info.has("play"):
		return
	loop_anim = s if loop else ""
	(info["play"] as Callable).call(s, speed())
	preview.show_anim(s, speed())
	note.emit("%s %s" % ["Looping" if loop else "Playing", s])


func stop() -> void :
	loop_anim = ""
	var info: = _info()
	if info.has("stop"):
		(info["stop"] as Callable).call()



func tick() -> void :
	if loop_anim == "":
		return
	var info: = _info()
	if info.has("busy") and not bool((info["busy"] as Callable).call()):
		(info["play"] as Callable).call(loop_anim, speed())
