extends "res://shop_ui.gd"





const TABS: = ["Unlock", "Extend", "Buy", "Tasks"]
const WINDOW_SIZE: = Vector2(660, 430)
const LIST: = Rect2(16, 82, 636, 288)
const ROW_H: = 38.0
const NOTE_LINE: = 13.0
const WHITE: = Color(1.0, 1.0, 1.0)
const GREEN_TEXT: = Color8(13, 220, 13)
const GREY_TEXT: = Color8(150, 140, 120)

var data: = {}
var tab: = 0
var _tab_buttons: Array = []
var _points: Label
var _hint: Label
var _list: VBoxContainer
var _cards: GridContainer
var _armed: = ""


func _build() -> void :
	root.size = WINDOW_SIZE
	title = preload("res://polished_ui.gd").frame(root, WINDOW_SIZE, "Slayer Rewards", close, 382)
	_tiles = {"grey": _button_style("grey"), "red": _button_style("red")}
	_points = _label("", Rect2(16, 40, 240, 28), preload("res://polished_ui.gd").GOLD)
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	root.add_child(_points)
	for i in TABS.size():
		var b: = Button.new()
		b.position = Vector2(290 + i * 87, 40)
		b.size = Vector2(81, 28)
		b.focus_mode = Control.FOCUS_NONE
		b.text = TABS[i]
		preload("res://polished_ui.gd").button(b)
		b.pressed.connect( func():
			tab = i
			_armed = ""
			_refresh_rows())
		root.add_child(b)
		_tab_buttons.append(b)
	scroll = ScrollContainer.new()
	scroll.position = LIST.position
	scroll.size = LIST.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LIST.size.x - 14, 0)
	_list.add_theme_constant_override("separation", 3)
	var content: = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_child(_list)
	_cards = GridContainer.new()
	_cards.columns = 4
	_cards.add_theme_constant_override("h_separation", 8)
	_cards.add_theme_constant_override("v_separation", 8)
	content.add_child(_cards)
	_hint = _label("", Rect2(16, 389, 628, 24), ORANGE)
	root.add_child(_hint)



func place(vp: Vector2) -> void :
	var scale_factor: = preload("res://ui_scale.gd").window(vp, WINDOW_SIZE)
	root.scale = Vector2.ONE * scale_factor
	position = ((vp - WINDOW_SIZE * scale_factor) / 2).round()

func on_rewards(msg: Dictionary) -> void :
	data = msg
	title.text = "Slayer Rewards: %s" % String(msg.get("master", ""))
	_points.text = "Reward points: %d" % int(msg.get("pts", 0))
	_armed = ""
	if not visible:
		visible = true
		tab = 0
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		scroll.scroll_vertical = 0
	_refresh_rows()


func close() -> void :
	if visible:
		command.emit("slayer rw close")
		_hide()




func _refresh_rows() -> void :
	for i in _tab_buttons.size():
		_tab_buttons[i].add_theme_stylebox_override("normal", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("hover", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("pressed", _tiles["red"])
	for holder in [_list, _cards]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	_cards.visible = tab == 2
	_list.visible = tab != 2
	var pts: = int(data.get("pts", 0))
	match tab:
		0:
			_hint.text = "Unlocks let the masters give you more kinds of task."
			for u in data.get("unlock", []):
				_row(String(u[1]), int(u[2]), String(u[3]), int(u[4]) == 1, pts, "slayer rw unlock " + String(u[0]))
		1:
			_hint.text = "An extension makes that task longer from every master."
			for e in data.get("extend", []):
				_row(String(e[1]), int(e[2]), String(e[3]), int(e[4]) == 1, pts, "slayer rw extend " + String(e[0]))
		2:
			_hint.text = "Hover for details. Click twice to buy."
			for b in data.get("buy", []):
				_item_card(b, pts)
		3:
			_tasks(pts)


class RewardCard extends Button:
	var item_name: = ""
	var notes: = ""
	var items: Control
	var item_id: = 0
	func _make_custom_tooltip(_text: String) -> Object:
		var content: = preload("res://bank_ui.gd").ItemTooltip.new()
		content.items = items
		content.item_id = item_id
		content.add_child(preload("res://skin_tooltip.gd").tip(item_name, Color("ffe04a")))
		content.add_child(preload("res://skin_tooltip.gd").tip(notes, Color.WHITE, 270))
		for line in content.get_children():
			line.set_meta("no_pixel_aa", true)
			line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			line.add_theme_font_override("font", preload("res://ui_font.gd").get_font("p12"))
			line.add_theme_font_size_override("font_size", 16)
			line.add_theme_color_override("font_shadow_color", Color.BLACK)
			line.add_theme_constant_override("shadow_offset_x", 1)
			line.add_theme_constant_override("shadow_offset_y", 1)
		return content

func _item_card(row: Array, pts: int) -> void :
	var card: = RewardCard.new()
	card.item_name = str(row[1])
	card.notes = str(row[3])
	card.items = items_ui
	card.item_id = int(row[0])
	card.tooltip_text = card.notes
	card.custom_minimum_size = Vector2(150, 136)
	card.focus_mode = Control.FOCUS_NONE
	var line: = str(row[5]) if row.size() > 5 else "slayer rw buy %d" % int(row[0])
	preload("res://polished_ui.gd").button(card, _armed == line)
	card.pressed.connect( func(): _pick(line, str(row[1]), int(row[2])))
	var icon: = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(51, 10)
	icon.size = Vector2(48, 48)
	icon.texture = items_ui.icon_for(int(row[0]), 1) if items_ui != null else null
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	var name_label: = _label("", Rect2(5, 61, 140, 42), ORANGE, "b12")
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.text = str(row[1])
	name_label.clip_text = true
	card.add_child(name_label)
	card.add_child(_label(_cost_text(int(row[2])), Rect2(5, 109, 140, 20), preload("res://polished_ui.gd").GOLD if pts >= int(row[2]) else GREY_TEXT))
	_cards.add_child(card)

func _cost_text(cost: int) -> String:
	return "%d points" % cost



func _row(name: String, cost: int, notes: String, owned: bool, pts: int, line: String) -> void :
	var notes_w: = LIST.size.x - 30
	var two: = UiFont.get_font("p11").get_string_size(notes, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > notes_w
	var b: = Button.new()
	b.custom_minimum_size = Vector2(LIST.size.x - 14, ROW_H + (NOTE_LINE if two else 0.0))
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = notes
	var picked: = _armed == line
	var flat: = preload("res://polished_ui.gd").box(picked)
	var hover: = preload("res://polished_ui.gd").box(true)
	for s in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, flat)
	b.add_theme_stylebox_override("hover", hover)
	var n: = _label(name, Rect2(8, 2, 300, 18), ORANGE if not owned else GREEN_TEXT)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_child(n)
	var c: = _label("Owned" if owned else ("Free" if cost == 0 else "%d points" % cost), Rect2(LIST.size.x - 14 - 128, 2, 120, 18), 
		GREEN_TEXT if owned else (YELLOW if pts >= cost else GREY_TEXT))
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(c)

	var d: = _label("", Rect2(8, 19, notes_w, 16 + (NOTE_LINE if two else 0.0)), WHITE, "p11", 14)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.text = notes
	b.add_child(d)
	if not owned:
		b.pressed.connect( func(): _pick(line, name, cost))
	_list.add_child(b)



func _pick(line: String, name: String, cost: int) -> void :
	if _armed == line:
		_armed = ""
		command.emit(line)
		return
	_armed = line
	_refresh_rows()
	_hint.text = "Click %s again to spend %s." % [name, _cost_text(cost)]



func _tasks(pts: int) -> void :
	var task: = String(data.get("task", ""))
	_hint.text = "Blocking a task stops this master giving it to you again."
	var head: = _label("No task: ask a master for one." if task == "" else "Your task: %d %s left." % [int(data.get("left", 0)), task.to_lower()], 
		Rect2(0, 0, LIST.size.x - 14, 22), WHITE)
	head.custom_minimum_size = Vector2(LIST.size.x - 14, 22)
	_list.add_child(head)
	if task != "":
		_row("Cancel task", int(data.get("cancel", 30)), "Cancels your task. Your streak stays.", false, pts, "slayer rw cancel")
		_row("Block task", int(data.get("block", 0)), "Cancels your task and stops this master giving it to you again.", false, pts, "slayer rw block")
	if int(data.get("storage", 0)) == 1:
		var stored: = String(data.get("stored", ""))
		if stored == "" and task != "":
			_row("Store task", 0, "Keeps your task for later; you can swap it back at any Slayer master's rewards.", false, 1, "slayer rw store")
		elif stored != "":
			var note: = "Stored: %d %s." % [int(data.get("storedLeft", 0)), stored.to_lower()]
			_row("Swap with stored task" if task != "" else "Unstore task", 0, note, false, 1, "slayer rw swap")
	var blocked: Array = data.get("blocked", [])
	var sub: = _label("Blocked here (%d / %d):" % [blocked.size(), int(data.get("slots", 6))], Rect2(0, 0, LIST.size.x - 14, 22), ORANGE)
	sub.custom_minimum_size = Vector2(LIST.size.x - 14, 22)
	_list.add_child(sub)
	for t in blocked:
		_row(String(t[1]), 0, "Click twice to unblock it (free).", false, 1, "slayer rw unblock %d" % int(t[0]))
