extends Control



signal stop_requested

const CURRENT: = "#ffff00"
const DONE: = "#8a8a7a"
const HAVE: = "#00ff00"
const MISSING: = "#ff4040"
const ICON_PX: = 20

var side: Control
var items_ui: Node
var msg: = {}
var _text: RichTextLabel
var _stop: Control
var _empty: Label


func build() -> void :
	size = side.PANEL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = ""
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.position = Vector2(12, 50)
	_text.size = Vector2(169, 166)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_font_override("normal_font", side._font("p12"))
	_text.add_theme_font_size_override("normal_font_size", 16)
	_text.add_theme_font_override("bold_font", side._font("b12"))
	_text.add_theme_font_size_override("bold_font_size", 16)
	_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_text.add_theme_constant_override("shadow_offset_x", 1)
	_text.add_theme_constant_override("shadow_offset_y", 1)
	_text.add_theme_constant_override("line_separation", 0)
	side._style_quest_scrollbar(_text.get_v_scroll_bar())
	add_child(_text)
	_empty = Label.new()
	_empty.text = "No quest tracked. Open a quest in the Quest List and click Track quest."
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.position = Vector2(14, 56)
	_empty.size = Vector2(162, 90)
	_empty.add_theme_font_override("font", side._font("p12"))
	_empty.add_theme_font_size_override("font_size", 16)
	_empty.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(_empty)
	_stop = Control.new()
	add_child(_stop)
	side._panel_button(_stop, Rect2(40, 228, 110, 22), "Stop tracking", func(): stop_requested.emit())
	var credit: = Control.new()
	credit.position = Vector2(6, 25)
	credit.size = Vector2(178, 18)
	credit.tooltip_text = "Guides derived from Quest Helper by Zoinkwiz (BSD 2-Clause)\nhttps://github.com/Zoinkwiz/quest-helper"
	add_child(credit)
	refresh()


func on_guide(m: Dictionary) -> void :
	msg = {} if m.has("off") else m
	refresh()


func refresh() -> void :
	if _text == null:
		return
	var tracking: = not msg.is_empty()
	_text.visible = tracking
	_stop.visible = tracking
	_empty.visible = not tracking
	if not tracking:
		return
	var bar: = _text.get_v_scroll_bar()
	var scroll: = bar.value
	_text.clear()
	_text.append_text("[b][color=#ff981f]%s[/color][/b]\n" % _safe(String(msg["quest"])))
	_text.append_text("[b][color=#ff981f]Current step[/color][/b]\n")
	_text.append_text("[color=#ffffff]%s[/color]\n" % _safe(String(msg["text"])))
	var items: Array = msg.get("items", [])
	if not items.is_empty():
		_text.append_text("[b][color=#ff981f]Items needed[/color][/b]\n")
		for it in items:
			_item_row(int(it[0]), int(it[1]), int(it[2]))
	_text.append_text("[b][color=#ff981f]Steps[/color][/b]\n")
	for r in msg.get("steps", []):
		if r.has("h"):
			_text.append_text("[color=#c8b078]%s[/color]\n" % _safe(String(r["h"])))
		elif r.get("c", false):
			_text.append_text("[color=%s]> %s[/color]\n" % [CURRENT, _safe(String(r["t"]))])
		elif r.get("d", false):
			_text.append_text("[s][color=%s]%s[/color][/s]\n" % [DONE, _safe(String(r["t"]))])
		else:
			_text.append_text("[color=#ffffff]%s[/color]\n" % _safe(String(r["t"])))
	bar.value = scroll


func _item_row(id: int, need: int, have: int) -> void :
	var icon: Texture2D = items_ui.icon_for(id, 1) if items_ui != null else null
	if icon != null:
		_text.add_image(icon, ICON_PX, ICON_PX)
	var nm: = str(items_ui.meta.get(id, {}).get("n", "Item %d" % id)) if items_ui != null else "Item %d" % id
	var shown: = "%s %d/%d" % [nm, mini(have, need), need] if need > 1 else nm
	_text.append_text(" [color=%s]%s[/color]\n" % [HAVE if have >= need else MISSING, _safe(shown)])


static func _safe(s: String) -> String:
	return s.replace("[", "[lb]")
