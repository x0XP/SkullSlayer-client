extends RefCounted





const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const FriendNotes: = preload("res://friend_notes.gd")
const ROW: = 15.0
const LIST: = Rect2(5, 24, 180, 196)
const ORANGE: = Color(1.0, 0.565, 0.251)
const WHITE: = Color(1, 1, 1)
const GREEN: = Color(0.0, 1.0, 0.0)
const RED: = Color(1.0, 0.0, 0.0)

var side: Control
var lookup: = Callable()
var send: Callable
var ask: Callable
var menu: Callable
var friends: Array = []
var ignores: Array = []
var _online_label: Label
var _rows: = {}
var _empty: = {}


func _init(panels: Control) -> void :
	side = panels


func build() -> void :
	_build("friends", "Friends List", "Add Friend", "Del Friend", "Your friends list is empty.")
	_build("ignore", "Ignore List", "Add Name", "Del Name", "Your ignore list is empty.")


func _build(key: String, title: String, add_text: String, del_text: String, empty: String) -> void :
	var page: Control = side._new_page(key)
	page.visible = false
	side._centered(page, title, 5, ORANGE)
	var list_rect: = LIST
	if key == "friends":
		_online_label = side._centered(page, "Players online: ...", 23, Color.YELLOW)
		list_rect = Rect2(5, 43, 180, 177)
	side._plate(page, list_rect)
	var scroll: = ScrollContainer.new()
	scroll.position = list_rect.position + Vector2(2, 2)
	scroll.size = list_rect.size - Vector2(4, 4)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var rows: = VBoxContainer.new()
	rows.custom_minimum_size = Vector2(scroll.size.x - 10.0, 0)
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	_rows[key] = rows
	var e: Label = side._centered(page, empty, list_rect.position.y + 20.0, WHITE, "p11")
	_empty[key] = e
	var friend: = key == "friends"
	_button(page, Rect2(6, 226, 86, 28), add_text, func(): _add(friend))
	_button(page, Rect2(98, 226, 86, 28), del_text, func(): _delete_prompt(friend))
	_fill(key)



func _button(page: Control, rect: Rect2, text: String, cb: Callable) -> void :
	side.stone_button(page, rect, text, cb)



func on_friends(msg: Dictionary) -> void :
	if _online_label != null and msg.has("online"):
		var count: = maxi(0, int(msg["online"]))
		_online_label.text = "%d player%s online" % [count, "" if count == 1 else "s"]
	friends = msg.get("f", [])
	ignores = msg.get("i", [])
	_fill("friends")
	_fill("ignore")


func _fill(key: String) -> void :
	var rows: VBoxContainer = _rows.get(key)
	if rows == null:
		return
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	var friend: = key == "friends"
	var names: Array = friends if friend else ignores
	(_empty[key] as Label).visible = names.is_empty()
	for e in names:
		var who: String = String(e[0]) if friend else String(e)
		var world: int = int(e[1]) if friend else 0
		var note: = FriendNotes.note_of(who) if Mods.on(side, "mod_friend_notes") else ""
		var mark: Texture2D = FriendNotes.icon() if note != "" and Mods.on(side, "fn_icons") else null
		var row: = FriendNotes.Row.new()
		row.note = note
		row.custom_minimum_size = Vector2(rows.custom_minimum_size.x, ROW)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		var hover: = ColorRect.new()
		hover.color = Color(1, 1, 1, 0)
		hover.size = Vector2(rows.custom_minimum_size.x, ROW)
		hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hover)
		var n: Label = side._label(who, "p12", WHITE)
		n.position = Vector2(2, -1)
		row.add_child(n)
		if friend:
			var font: Font = n.label_settings.font
			var size: = n.label_settings.font_size
			var room: = rows.custom_minimum_size.x - 2.0 - 6.0 - (_mark_w(mark) if mark != null else 0.0) - font.get_string_size("World %d" % world if world > 0 else "Offline", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
				var cut: = who
				while cut.length() > 1 and font.get_string_size(cut + "..", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
					cut = cut.left(-1)
				n.text = cut + ".."
				n.tooltip_text = who
				n.mouse_filter = Control.MOUSE_FILTER_PASS if note == "" else Control.MOUSE_FILTER_IGNORE
		if mark != null:
			var ic: = TextureRect.new()
			ic.texture = mark
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.size = mark.get_size()
			ic.position = Vector2(n.position.x + n.label_settings.font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.label_settings.font_size).x + 3.0, floorf((ROW - ic.size.y) * 0.5))
			row.add_child(ic)
		if friend:
			var w: Label = side._label("World %d" % world if world > 0 else "Offline", "p12", GREEN if world > 0 else RED)
			w.position = Vector2(0, -1)
			w.size = Vector2(rows.custom_minimum_size.x - 2.0, ROW)
			w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(w)
		row.mouse_entered.connect( func(): hover.color = Color(1, 1, 1, 0.12))
		row.mouse_exited.connect( func(): hover.color = Color(1, 1, 1, 0))
		row.gui_input.connect( func(ev):
			if not (ev is InputEventMouseButton and ev.pressed):
				return
			if ev.button_index == MOUSE_BUTTON_LEFT and friend:
				message(who)
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				var opts: Array = []
				if friend:
					opts.append(["Message", who, func(): message(who)])
				if lookup.is_valid() and friend:
					opts.append(["Lookup", who, func(): lookup.call(who)])
				if Mods.on(side, "mod_friend_notes"):
					opts.append(["Edit Note" if note != "" else "Add Note", who, func(): edit_note(who)])
					if note != "":
						opts.append(["Delete Note", who, func(): FriendNotes.set_note(who, "");refresh()])
				opts.append(["Delete", who, func(): _remove(friend, who)])
				menu.call(opts))
		rows.add_child(row)



var last_from: = ""



func reply() -> bool:
	if last_from == "":
		return false
	message(last_from)
	return true



func message(who: String) -> void :
	ask.call("Enter message to send to %s" % who, func(t: String): send.call("pm %s %s" % [who.replace(" ", "_"), t]), 80)


func _add(friend: bool) -> void :
	ask.call("Enter name of friend to add to list" if friend else "Enter name of player to add to list", 
		func(n: String): send.call(("friend" if friend else "ignore") + " add " + _clean(n)), 12)


func _delete_prompt(friend: bool) -> void :
	ask.call("Enter name of friend to delete from list" if friend else "Enter name of player to delete from list", 
		func(n: String): _remove(friend, _clean(n)), 12)



func _remove(friend: bool, who: String) -> void :
	if friend:
		FriendNotes.set_note(who, "")
	send.call(("friend" if friend else "ignore") + " del " + who)



func edit_note(who: String) -> void :
	ask.call("%s's Notes (Limit %d Characters)" % [who, FriendNotes.LIMIT], func(t: String):
		FriendNotes.set_note(who, t)
		refresh(), FriendNotes.LIMIT, FriendNotes.note_of(who))



static func _mark_w(mark: Texture2D) -> float:
	return mark.get_size().x + 3.0



func refresh() -> void :
	_fill("friends")
	_fill("ignore")



static func _clean(n: String) -> String:
	var out: = ""
	for ch in n.strip_edges().replace(" ", "_"):
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_":
			out += ch
	return out.substr(0, 12)
