extends Control






const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(560, 424)
const BODY: = Rect2(136, 42, 412, 370)
const VIEWS: = ["Overview", "Members", "Ranks", "Permissions", "Recruiting", "Outfit"]
const CLAN_ONLY: = ["Ranks", "Recruiting", "Outfit"]

const GUEST_PERMS: = ["hall", "partydeposit", "partylever", "partydrops"]

const SYMBOLS: = ["None", "Dragon med helm", "Compass", "Axe and pickaxe", "Party hat", "Bones", "Wizard hat", "Holy star of Saradomin", "Fish", "Tragedy", 
	"Heart", "Robin hat", "Unholy symbol of Zamorak", "Rake and spade", "Comedy", "Swords", "Arrows", "Icon of Guthix", "Hunter", "Bob", "Mask", "Defence", 
	"Cabbage", "Rose", "Ring", "Skull", "Ironman", "Ultimate Ironman"]
const SYMBOL_TEX: = [88, 65, 76, 68, 62, 73, 63, 79, 77, 67, 78, 82, 85, 69, 64, 66, 70, 71, 80, 75, 72, 84, 74, 83, 81, 61, 86, 87]

const COLOURS: = ["Black", "Orange", "Blue", "Red", "Green", "Yellow", "Light blue", "Purple"]

const TINT_NAMES: = ["As drawn", "Black", "Orange", "Blue", "Red", "Green", "Yellow", "Light blue", "Purple"]

const TINTS: = [Color.WHITE, Color("#2a2625"), Color("#da9935"), Color("#353666"), Color("#9b1710"), Color("#7d9705"), Color("#dcda43"), 
	Color("#c4cdd7"), Color("#996db2")]
var ui: RefCounted
var view: = "Overview"
var title: Label
var body: VBoxContainer
var scroll: ScrollContainer
var outfit: = [0, 0, 0, 0, 0]
var slot: = 1
var _edited: = false
var picker: = {}

func _ready() -> void :
	visible = false
	z_index = 85
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title = Polished.frame(self, SIZE, "Clan settings", hide)
	var well: = Panel.new()
	well.position = BODY.position - Vector2(4, 4)
	well.size = BODY.size + Vector2(8, 8)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(well)
	scroll = ScrollContainer.new()
	scroll.position = BODY.position
	scroll.size = BODY.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	preload("res://groups_ui.gd").style_scroll(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	get_viewport().size_changed.connect(_place)

func open() -> void :
	_place()
	_edited = false
	refresh()
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_view(name: String) -> void :
	view = name
	picker = {}
	refresh()

func _place() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()

func _text(text: String, colour: = Polished.ORANGE, parent: Control = null) -> Label:
	var label: = Win.label("", Rect2(0, 0, BODY.size.x - 16, 20), colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = BODY.size.x - 16
	label.text = text
	(body if parent == null else parent).add_child(label)
	return label

func _left_buttons(clan: bool) -> void :
	for i in VIEWS.size():
		var id: String = "settings_" + VIEWS[i]
		var name: String = VIEWS[i]
		if not (ui.controls.has(id) and is_instance_valid(ui.controls[id])):
			ui._button(self, id, Rect2(12, 42 + i * 36, 112, 30), name, func(): show_view(name))
		var b: Button = ui.controls[id]
		Polished.button(b, view == name)
		b.visible = clan or not name in CLAN_ONLY

func refresh() -> void :
	if body == null:
		return
	for child in body.get_children():
		child.free()
	for id in ui.controls.keys():
		if String(id).begins_with("outfit_"):
			ui.controls.erase(id)
	var group = ui.state.get(ui.mode)
	var clan: bool = ui.mode == "clan" and group is Dictionary
	if view in CLAN_ONLY and not clan:
		view = "Overview"
	if not clan:
		picker = {}
	_left_buttons(clan)
	title.text = group["name"] if group is Dictionary else ("Clan settings" if ui.mode == "clan" else "Chat-channel setup")
	if not group is Dictionary:
		_text("You are not in a clan." if ui.mode == "clan" else "You are not in a chat-channel.")
		_text("Use the controls on the left to create or join one.", Color.WHITE)
		return
	if not picker.is_empty():
		_picker(group)
	elif view == "Members":
		_text("Members: %d" % group["members"].size())
		_text("Right-click a lower-ranked member to manage them.", Color.WHITE)
		for member in group["members"]:
			ui._member(member, int(group["rank"]), body)
	elif view == "Ranks":
		_ranks(group)
	elif view == "Permissions":
		if ui.mode == "clan":
			_permissions(group)
		else:
			_text("Your rank: " + ("Owner" if int(group["rank"]) == 2 else "Member"))
			_text("Owner: Remove members from the channel for one hour and close the channel.")
			_text("Member: Chat in the channel and leave the channel.")
	elif view == "Outfit":
		_outfit(group)
	elif view == "Recruiting":
		_recruiting(group)
	else:
		var count: int = group["members"].filter( func(member): return int(member[2]) > 0).size()
		_text("Name: " + group["name"])
		_text("Owner: " + group["owner"])
		_text("Members: %d\nOnline: %d\nWorld: 301" % [group["members"].size(), count])
		_text("Your rank: " + (ui.rank_name(group, int(group["rank"])) if ui.mode == "clan" else ("Owner" if int(group["rank"]) == 2 else "Member")))




func _rank_row(group: Dictionary, rank: int, words: String, button: String, id: String, press: Callable) -> void :
	var row: = _row(30)
	var w: = BODY.size.x - 16
	var icon: Texture2D = ui.title_icon(ui.title_of(group, rank))
	if icon != null:
		var pic: = _pic(row, icon, Rect2(2, 7, 16, 16))
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var label: = Win.label(words, Rect2(24, 0, w - 24 - (124 if button != "" else 0), 30), Polished.ORANGE, "p12")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.tooltip_text = words
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	if button != "":
		ui._button(row, id, Rect2(w - 120, 1, 118, 28), button, press)

func _ranks(group: Dictionary) -> void :
	var edit: bool = ui.can(group, "titles")
	_text("Each rank's title and icon, from Recruit (0) up to the Owner (126).", Color.WHITE)
	for rank in ui.RANKS:
		var r: int = rank
		var custom: bool = not ui.FIXED.has(r)
		_rank_row(group, r, "%s  (%d)" % [ui.rank_name(group, r), r], "Change title" if edit and custom else "", "outfit_rank_%d" % r, func():
			picker = {"kind": "title", "rank": r};refresh())

func _permissions(group: Dictionary) -> void :
	var edit: bool = ui.can(group, "permissions")
	_text("Your rank: %s. A permission is held by its rank and every rank above it; the Owner holds them all." % ui.rank_name(group, int(group["rank"])), Color.WHITE)
	for row in ui.PERMS:
		var perm: String = row[0]
		var label_text: String = row[1]
		var at: = int((group.get("perms", {}) as Dictionary).get(perm, ui.OWNER))
		var r: = _row(30)
		var w: = BODY.size.x - 16
		var label: = Win.label(label_text, Rect2(0, 0, 150, 30), Polished.ORANGE, "p12")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		r.add_child(label)
		var icon: Texture2D = ui.title_icon(ui.title_of(group, at))
		if icon != null:
			var pic: = _pic(r, icon, Rect2(152, 7, 16, 16))
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var who: = Win.label(ui.rank_name(group, at) + "+", Rect2(172, 0, w - 172 - (84 if edit else 0), 30), Color.WHITE, "p12")
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.clip_text = true
		r.add_child(who)
		if edit:
			ui._button(r, "outfit_perm_" + perm, Rect2(w - 80, 1, 78, 28), "Change", func():
				picker = {"kind": "perm", "perm": perm, "label": label_text};refresh())


func pick_rank(member: String, current: int) -> void :
	picker = {"kind": "rank", "name": member, "current": current}
	refresh()


func _picker(group: Dictionary) -> void :
	var mine: = int(group["rank"])
	var w: = BODY.size.x - 16
	var head: = _row(30)
	var question: = ""
	var cells: = []
	match String(picker["kind"]):
		"rank":
			question = "Set %s's rank:" % picker["name"]
			for rank in ui.RANKS:
				if int(rank) < mine:
					cells.append([ui.rank_name(group, rank), ui.title_icon(ui.title_of(group, rank)), int(rank) == int(picker["current"]), "clan rank %s %d" % [picker["name"], rank]])
		"perm":
			question = "Lowest rank for %s:" % picker["label"]
			var at: = int((group.get("perms", {}) as Dictionary).get(picker["perm"], ui.OWNER))
			for rank in ([-1] if picker["perm"] in GUEST_PERMS else []) + ui.RANKS:
				if int(rank) <= mine:
					cells.append([ui.rank_name(group, rank), ui.title_icon(ui.title_of(group, rank)), int(rank) == at, "clan perm %s %d" % [picker["perm"], rank]])
		"title":
			question = "Title for rank %d:" % picker["rank"]
			var now: int = ui.title_of(group, int(picker["rank"]))
			var all: Dictionary = ui.titles()
			for t in range(1, 266):
				if all.has(str(t)):
					cells.append([String(all[str(t)][0]), ui.title_icon(t), t == now, "clan title %d %d" % [picker["rank"], t]])
	var label: = Win.label(question, Rect2(0, 0, w - 90, 30), Polished.ORANGE, "b12")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	head.add_child(label)
	ui._button(head, "outfit_back", Rect2(w - 84, 1, 82, 28), "Back", func(): picker = {};refresh())
	var cols: = 3
	var cw: = (w - (cols - 1) * 4) / cols
	var grid: = _row(ceili(cells.size() / float(cols)) * 30)
	for i in cells.size():
		var c: Array = cells[i]
		var command: String = c[3]
		var b: Button = ui._button(grid, "outfit_pick_%d" % i, Rect2((i % cols) * (cw + 4), (i / cols) * 30, cw, 28), "", func():
			ui.send.call(command);picker = {};refresh(), bool(c[2]))
		if c[1] != null:
			var pic: = _pic(b, c[1], Rect2(6, 6, 16, 16))
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var words: = Win.label(String(c[0]), Rect2(26, 0, cw - 30, 28), Polished.ORANGE, "p12")
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.clip_text = true
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(words)
		b.tooltip_text = String(c[0])



func _recruiting(group: Dictionary) -> void :
	var w: = BODY.size.x - 16
	var recruit: bool = ui.can(group, "recruit")
	var profile: bool = ui.can(group, "profile")
	var Board: = preload("res://clan_board_ui.gd")
	var top: = _row(30)
	var inviting: = bool(group.get("inviting", false))
	if recruit:
		ui._button(top, "outfit_inviting", Rect2(0, 0, 250, 28), "Inviting applications: " + ("On" if inviting else "Off"), func():
			ui.send.call("clan inviting " + ("off" if inviting else "on")), inviting)
	else:
		_text("Inviting applications: " + ("On" if inviting else "Off"), Polished.ORANGE, top)
	var mins: = _row(30)
	var combat: = int(group.get("minCombat", 0))
	var total: = int(group.get("minTotal", 0))
	if recruit:
		ui._button(mins, "outfit_mincombat", Rect2(0, 0, 196, 28), "Minimum combat: %d" % combat, func():
			ui._prompt("Minimum combat level to apply (0 for any):", "clan applymin ", 3, func(v: String): return "%d %d" % [v.to_int(), total]))
		ui._button(mins, "outfit_mintotal", Rect2(202, 0, 196, 28), "Minimum total: %d" % total, func():
			ui._prompt("Minimum total level to apply (0 for any):", "clan applymin ", 4, func(v: String): return "%d %d" % [combat, v.to_int()]))
	else:
		_text("Applicants need combat %d and total %d." % [combat, total], Color.WHITE, mins)

	var advert: = String(group.get("advert", ""))
	if bool(group.get("advertLocked", false)):
		_text("Your clan's advert was removed by a moderator.", Board.RED)
	elif recruit:
		var ad: = _row(30)
		ui._button(ad, "outfit_advert", Rect2(0, 0, 196, 28), "Edit advert" if not advert.is_empty() else "Write an advert", func():
			ui._prompt("Your clan's advert on the recruitment board (%d characters):" % Board.ADVERT_MAX, "clan advert ", Board.ADVERT_MAX))
		if not advert.is_empty():
			ui._button(ad, "outfit_advert_clear", Rect2(202, 0, 196, 28), "Remove advert", func(): ui.send.call("clan advert"))
	_text(advert if not advert.is_empty() else "No advert yet.", Color.WHITE)
	_text("Interests (the board shows and filters on these):")
	var bits: = int(group.get("interests", 0))
	var grid: = _row(ceili(Board.INTERESTS.size() / 3.0) * 28)
	for i in Board.INTERESTS.size():
		var bit: = 1 << i
		var b: Button = ui._button(grid, "outfit_interest_%d" % i, Rect2((i % 3) * 133, (i / 3) * 28, 130, 26), Board.INTERESTS[i], func():
			ui.send.call("clan interests %d" % (bits ^ bit)), bits & bit != 0)
		b.add_theme_font_size_override("font_size", 12)
		b.disabled = not profile
	var applicants: Array = group.get("applicants", [])
	if not recruit:
		return
	_text("Applicants: %d" % applicants.size() if not applicants.is_empty() else "No one has applied yet.")
	for name in applicants:
		var who: String = name
		var r: = _row(30)
		var l: = Win.label(who, Rect2(0, 0, w - 200, 30), Color.WHITE, "p12")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		r.add_child(l)
		ui._button(r, "outfit_accept_" + who, Rect2(w - 196, 1, 96, 28), "Accept", func(): ui.send.call("clan accept " + who))
		var d: Button = ui._button(r, "outfit_reject_" + who, Rect2(w - 96, 1, 96, 28), "Decline", func(): ui.send.call("clan reject " + who))
		d.add_theme_color_override("font_color", Color("e54b23"))



func _item_tex(id: int) -> Texture2D:
	var img: Image = Bundle.image("res://assets/ui/items/%d.png" % id)
	return ImageTexture.create_from_image(img) if img != null else null

func _symbol_tex(i: int) -> Texture2D:
	return _image("res://assets/tex/%d.png" % int(SYMBOL_TEX[i]))

static var _images: = {}
func _image(path: String) -> Texture2D:
	if not _images.has(path):
		var img: Image = Bundle.image(path)
		_images[path] = ImageTexture.create_from_image(img) if img != null else null
	return _images[path]

func _pic(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var pic: = TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = tex
	pic.position = rect.position
	pic.size = rect.size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)
	return pic

func _well(parent: Control, rect: Rect2) -> void :
	var well: = Panel.new()
	well.position = rect.position
	well.size = rect.size
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(well)


func _tint(t: int) -> Color:
	return TINTS[clampi(t, 0, TINTS.size() - 1)]


func _tint_pic(cell: Control, t: int) -> void :
	for child in cell.get_children():
		if child is TextureRect:
			(child as TextureRect).modulate = _tint(t)


func _cell(parent: Control, id: String, rect: Rect2, tex: Texture2D, tip: String, chosen: bool, editable: bool, pick: Callable) -> Button:
	var b: = Button.new()
	Polished.button(b, chosen)
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not editable
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if editable else Control.CURSOR_ARROW
	if tex != null:
		_pic(b, tex, Rect2(Vector2(4, 4), rect.size - Vector2(8, 8)))
	b.pressed.connect(pick)
	parent.add_child(b)
	ui.controls[id] = b
	return b

func _row(height: float) -> Control:
	var row: = Control.new()
	row.custom_minimum_size = Vector2(BODY.size.x - 16, height)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(row)
	return row

func _outfit(group: Dictionary) -> void :
	if not _edited:
		outfit = (group.get("outfit", [0, 0, 0]) as Array).duplicate()
		while outfit.size() < 5:
			outfit.append(0)
	var editable: bool = ui.can(group, "icons")
	var colour: = clampi(int(outfit[0]), 0, COLOURS.size() - 1)

	var top: = _row(84)
	var w: = BODY.size.x - 16
	for k in 4:
		var x: = 4.0 + k * (w / 4.0)
		_well(top, Rect2(x + 14, 0, 64, 64))
		var tex: Texture2D
		var words: String
		match k:
			0: tex = _item_tex(int(ui.CLOAKS[colour]));words = "Clan cloak"
			1: tex = _item_tex(int(ui.VEXILLA[colour]));words = "Clan vexillum"
			2: tex = _symbol_tex(int(outfit[1]));words = "Top: " + SYMBOLS[int(outfit[1])]
			3: tex = _symbol_tex(int(outfit[2]));words = "Bottom: " + SYMBOLS[int(outfit[2])]
		if tex != null and not (k >= 2 and int(outfit[k - 1]) == 0):
			var pic: = _pic(top, tex, Rect2(x + 18 if k >= 2 else x + 14, 4 if k >= 2 else 0, 56 if k >= 2 else 64, 56 if k >= 2 else 64))
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if k >= 2:
				pic.modulate = _tint(int(outfit[k + 1]))
		var label: = Win.label(words, Rect2(x, 66, w / 4.0 - 4, 18), Color.WHITE, "p11", 12)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.clip_text = true
		label.tooltip_text = words
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		top.add_child(label)

	_text("Colour: " + COLOURS[colour])
	var colours: = _row(42)
	for i in COLOURS.size():
		var c: = i
		_cell(colours, "outfit_colour_%d" % i, Rect2(i * 49, 0, 45, 40), _item_tex(int(ui.CLOAKS[i])), COLOURS[i], i == colour, editable, func():
			outfit[0] = c;_edited = true;refresh())

	var slots: = _row(30)
	for s in [1, 2]:
		var which: int = s
		ui._button(slots, "outfit_slot_%d" % s, Rect2((s - 1) * 150, 0, 144, 28), "Top symbol" if s == 1 else "Bottom symbol", func():
			slot = which;refresh(), slot == s)

	var tint_at: int = slot + 2
	if int(outfit[slot]) == 0:
		_text("Choose a symbol to give it a colour.", Color.WHITE)
	else:
		_text(("Top" if slot == 1 else "Bottom") + " symbol colour: " + TINT_NAMES[clampi(int(outfit[tint_at]), 0, TINT_NAMES.size() - 1)])
		var tints: = _row(42)
		for t in TINT_NAMES.size():
			var pick: int = t
			var cell: = _cell(tints, "outfit_tint_%d" % t, Rect2(t * 44, 0, 40, 40), _symbol_tex(int(outfit[slot])), TINT_NAMES[t], int(outfit[tint_at]) == t, editable, func():
				outfit[tint_at] = pick;_edited = true;refresh())
			_tint_pic(cell, t)
	var grid: = _row(ceili(SYMBOLS.size() / 10.0) * 40)
	for i in SYMBOLS.size():
		var sym: = i
		var tex: Texture2D = null if i == 0 else _symbol_tex(i)
		var cell: = _cell(grid, "outfit_symbol_%d" % i, Rect2((i % 10) * 40, (i / 10) * 40, 38, 38), tex, SYMBOLS[i], int(outfit[slot]) == i, editable, func():
			outfit[slot] = sym;_edited = true;refresh())
		_tint_pic(cell, int(outfit[slot + 2]))
		if i == 0:
			var none: = Win.label("None", Rect2(0, 0, 38, 38), Polished.ORANGE, "p11", 12)
			none.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(none)
	if editable:
		var foot: = _row(30)
		ui._button(foot, "outfit_save", Rect2(0, 0, 120, 28), "Save", func():
			_edited = false
			ui.send.call("clan outfit %d %d %d %d %d" % [int(outfit[0]), int(outfit[1]), int(outfit[2]), int(outfit[3]), int(outfit[4])]))
		var hint: = Win.label("Every member's cloak and vexillum change with it.", Rect2(128, 0, w - 128, 28), Color.WHITE, "p11", 12)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		foot.add_child(hint)
	else:
		_text("Your rank cannot change the outfit.", Color.WHITE)
