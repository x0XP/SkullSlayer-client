extends Control








signal panel_toggled(open: bool)
signal xp_gained(skill: int, amount: int, xp: int, base: int)
signal levelup(icon: Texture2D, first: String, second: String)

const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const PANEL_SIZE: = Vector2(190, 261)
const CELL: = Vector2(61, 29)
const GRID_ORIGIN: = Vector2(4, 4)
const YELLOW: = Color(1.0, 1.0, 0.0)
const ORANGE: = Color(1.0, 0.596, 0.122)
const WHITE: = Color(1, 1, 1)
const BLACK: = Color(0, 0, 0)


const SKILL_NAMES: = ["Attack", "Defence", "Strength", "Hitpoints", "Ranged", "Prayer", "Magic", "Cooking", 
	"Woodcutting", "Fletching", "Fishing", "Firemaking", "Crafting", "Smithing", "Mining", "Herblore", "Agility", 
	"Thieving", "Slayer", "Farming", "Runecrafting", "Hunter", "Construction", "Sailing"]
const FILE_NAMES: = ["attack", "defence", "strength", "hitpoints", "ranged", "prayer", "magic", "cooking", 
	"woodcutting", "fletching", "fishing", "firemaking", "crafting", "smithing", "mining", "herblore", "agility", 
	"thieving", "slayer", "farming", "runecrafting", "hunter", "construction", "sailing"]

const LAYOUT: = [0, 3, 14, 2, 16, 13, 1, 15, 10, 4, 17, 7, 5, 12, 11, 6, 9, 8, 20, 18, 19, 22, 21, 23, -1]

var levels: = PackedInt32Array()
var bases: = PackedInt32Array()
var xps: = PackedInt32Array()
var have_stats: = false
var side: Node
var _bar_sig: = ""

var panel: Control
var cells: Array = []
var guide: Control
var tooltip: Control
var tooltip_label: Label
var drops_root: Control
var open: = false

var _tex_cache: = {}
var _font_cache: = {}


func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	levels.resize(SKILL_NAMES.size())
	bases.resize(SKILL_NAMES.size())
	xps.resize(SKILL_NAMES.size())
	guide = preload("res://skill_guide.gd").new()
	add_child(guide)
	_build_panel()
	_build_tooltip()
	_build_drops()
	panel.visible = false




func _tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file]
	var path: = preload("res://asset_path.gd").of("res://assets/ui/" + file)
	var img: = Image.load_from_file(path)
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_tex_cache[file] = t
	return t


func _font(name: String) -> Font:
	return UiFont.get_font(name)


func _label(text: String, font_name: String, color: Color, shadow: = true) -> Label:
	var l: = Label.new()
	l.text = text
	var s: = LabelSettings.new()
	s.font = _font(font_name)
	s.font_size = 12 if font_name == "p11" else 16
	s.font_color = color
	if shadow:
		s.shadow_color = BLACK
		s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l




func _build_panel() -> void :
	panel = Control.new()
	panel.scale = Vector2(US.s, US.s)
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	_place_panel()
	panel.gui_input.connect(_panel_input)

	var bg: = preload("res://panel_frame.gd").background(_sprite("side_background"), PANEL_SIZE)
	panel.add_child(bg)

	for i in LAYOUT.size():
		var skill: int = LAYOUT[i]
		var origin: = GRID_ORIGIN + Vector2((i % 3) * CELL.x, (i / 3) * CELL.y)
		var rect: = Rect2(origin, CELL - Vector2(1, 1) if skill >= 0 else Vector2(CELL.x * 3, 20))
		var cell: = {"rect": rect, "skill": skill}
		if skill >= 0:
			var plate: = TextureRect.new()
			plate.texture = _sprite("stat_plate")
			plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			plate.position = origin + Vector2(-1, 1)
			plate.size = Vector2(64, 30)
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(plate)
			var icon: = TextureRect.new()
			icon.texture = _tex("skill_%s.png" % FILE_NAMES[skill])
			icon.position = origin + Vector2(2, 4)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(icon)
			var slash: = Line2D.new()
			slash.points = PackedVector2Array([origin + Vector2(33, 26), origin + Vector2(49, 8)])
			slash.width = 1.0
			slash.default_color = Color(0, 0, 0)
			slash.antialiased = false
			panel.add_child(slash)
			var cur: = _label("1", "p11", YELLOW)
			cur.size = Vector2(20, 12)
			cur.position = origin + Vector2(27, 2)
			cur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(cur)
			var base: = _label("1", "p11", YELLOW)
			base.size = Vector2(20, 12)
			base.position = origin + Vector2(38, 14)
			base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(base)
			cell["cur"] = cur
			cell["base"] = base

			var track: = ColorRect.new()
			track.color = Color("8a1c14")
			track.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(track)
			var fill: = ColorRect.new()
			fill.color = Color("73b359")
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(fill)
			var veil: = ColorRect.new()
			veil.color = Color(0, 0, 0, 0.5)
			veil.position = origin + Vector2(-1, 1)
			veil.size = Vector2(62, 28)
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			veil.visible = false
			panel.add_child(veil)
			cell["track"] = track
			cell["fill"] = fill
			cell["veil"] = veil
		else:
			var box: = Panel.new()
			var sb: = StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0)
			sb.set_border_width_all(1)
			sb.border_color = Color(0.23, 0.21, 0.17)
			sb.set_corner_radius_all(3)
			box.add_theme_stylebox_override("panel", sb)
			box.position = origin + Vector2(0, 1)
			box.size = Vector2(CELL.x * 3, 20)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(box)
			var t1: = _label("Total level:", "p11", YELLOW)
			t1.position = origin + Vector2(35, 4)
			t1.size = Vector2(85, 12)
			t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(t1)
			var t2: = _label(str(SKILL_NAMES.size()), "p11", YELLOW)
			t2.position = origin + Vector2(120, 4)
			t2.size = Vector2(40, 12)
			t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(t2)
			cell["total"] = t2
		cells.append(cell)

	panel.add_child(preload("res://panel_frame.gd").make(PANEL_SIZE))


func _place_panel() -> void :
	panel.position = preload("res://tabs.gd").panel_origin(preload("res://tabs.gd").game_view(get_viewport_rect().size))


func relayout() -> void :
	if guide != null:
		guide._place()
	for p in [panel, tooltip]:
		(p as Control).scale = Vector2(US.s, US.s)
	_place_panel()
	_place_drops()
	preload("res://panel_frame.gd").apply_layout(panel)


func _sprite(name: String) -> Texture2D:
	if _tex_cache.has("sprite:" + name):
		return _tex_cache["sprite:" + name]
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_tex_cache["sprite:" + name] = t
	return t




func _build_tooltip() -> void :
	tooltip = PanelContainer.new()
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.2, 0.15, 0.97)
	sb.border_color = Color(0.0, 0.0, 0.0)
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	(tooltip as PanelContainer).add_theme_stylebox_override("panel", sb)
	tooltip_label = _label("", "p12", WHITE)
	tooltip.add_child(tooltip_label)
	tooltip.scale = Vector2(US.s, US.s)
	tooltip.visible = false
	var tip_layer: = CanvasLayer.new()
	tip_layer.layer = 64
	add_child(tip_layer)
	tip_layer.add_child(tooltip)




func _build_drops() -> void :
	drops_root = Control.new()
	drops_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drops_root.clip_contents = true
	drops_root.z_index = 25
	add_child(drops_root)
	_place_drops()


const DROP_RISE: = 150.0
const DROP_ROW: = 26.0
const DROP_ROWS: = 4
const DROP_WIDTH: = 110.0
var _last_drop: Control = null



func drops_home(vp: Vector2) -> Vector2:
	return Vector2(vp.x * 0.62, maxf(vp.y * 0.34 - DROP_RISE, 0.0))


func drops_size() -> Vector2:
	return Vector2(DROP_WIDTH * US.s, DROP_RISE + DROP_ROW * DROP_ROWS * US.s)


func _place_drops() -> void :
	if drops_root == null:
		return
	var vp: = preload("res://tabs.gd").game_view(get_viewport_rect().size)
	drops_root.size = drops_size()
	drops_root.position = preload("res://ui_layout.gd").pos("xp_drops", drops_home(vp), drops_root.size, vp)


var show_drops: = false


func _spawn_drop(skill: int, amount: int) -> void :
	if not show_drops:
		return
	var holder: = HBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("separation", 3)
	var Mods: = preload("res://mods.gd")
	var plugin: bool = side != null and Mods.on(side, "mod_xp_drop")
	if not (plugin and Mods.on(side, "xd_hide_icons")):
		var icon: = TextureRect.new()
		icon.texture = _tex("skill_%s.png" % FILE_NAMES[skill])
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
	holder.add_child(_label(_fmt(amount), "p12", _drop_colour(skill) if plugin else WHITE))
	holder.scale = Vector2(US.s, US.s)
	drops_root.add_child(holder)
	var row: = DROP_ROW * US.s
	var y: = DROP_RISE
	if is_instance_valid(_last_drop):
		y = maxf(_last_drop.position.y + row, DROP_RISE)
	var over: = y - (DROP_RISE + row * (DROP_ROWS - 1))
	if over > 0.0:
		y -= over
		for d in drops_root.get_children():
			d.set_meta("push", float(d.get_meta("push", 0.0)) + over)
			(d as Control).position.y -= over
	holder.position = Vector2((drops_root.size.x - holder.get_combined_minimum_size().x * US.s) / 2.0, y)
	holder.set_meta("push", 0.0)
	_last_drop = holder
	var tw: = holder.create_tween().set_parallel(true)
	tw.tween_method( func(t: float): holder.position.y = y - t - float(holder.get_meta("push", 0.0)), 0.0, DROP_RISE, 2.4)
	tw.tween_property(holder, "modulate:a", 0.0, 0.7).set_delay(1.7)
	tw.chain().tween_callback(holder.queue_free)




const XD_PRAYER_STYLE: = {"Burst of Strength": "melee", "Clarity of Thought": "melee", "Superhuman Strength": "melee", "Improved Reflexes": "melee", 
	"Ultimate Strength": "melee", "Incredible Reflexes": "melee", "Chivalry": "melee", "Piety": "melee", "Zeal": "melee", 
	"Sharp Eye": "range", "Hawk Eye": "range", "Eagle Eye": "range", "Deadeye": "range", "Rigour": "range", 
	"Mystic Will": "mage", "Mystic Lore": "mage", "Mystic Might": "mage", "Mystic Vigour": "mage", "Augury": "mage"}

func _drop_colour(skill: int) -> Color:
	var name: String = SKILL_NAMES[skill]
	var style: = "range" if name == "Ranged" else ("mage" if name == "Magic" else ("melee" if name in ["Attack", "Strength", "Defence"] else ""))
	if style != "" and "prayer_active" in side:
		var names: Array = preload("res://side_panels.gd").PRAYERS
		for i in side.prayer_active:
			if int(i) < names.size() and XD_PRAYER_STYLE.get(names[int(i)][0], "") == style:
				return Color.html(str(side.settings.get("xd_%s_col" % style, "#1580ad")))
	return Color.html(str(side.settings.get("xd_std_col", "#ffffff")))


func _show_levelup(skill: int, level: int) -> void :
	var name: String = SKILL_NAMES[skill]
	var article: = "an" if name[0] in "AEIOU" else "a"
	levelup.emit(_tex("skill_%s.png" % FILE_NAMES[skill]), "Congratulations, you just advanced %s %s level." % [article, name], 
		"Your %s level is now %d." % [name, level])




func on_stats(msg: Dictionary) -> void :
	var lv: Array = msg["lv"]
	var base: Array = msg["base"]
	var xp: Array = msg["xp"]
	var total: = 0
	for i in SKILL_NAMES.size():
		var new_xp: = int(xp[i]) if i < xp.size() else 0
		var new_base: = int(base[i]) if i < base.size() else 1
		if have_stats:
			if new_xp > xps[i]:
				_spawn_drop(i, new_xp - xps[i])
				xp_gained.emit(i, new_xp - xps[i], new_xp, new_base)
			if new_base > bases[i] and new_base - bases[i] <= 5:
				_show_levelup(i, new_base)
		levels[i] = int(lv[i]) if i < lv.size() else 1
		bases[i] = new_base
		xps[i] = new_xp
		total += new_base
	have_stats = true
	_bar_sig = ""
	_refresh_bars(-1)
	for c in cells:
		if c["skill"] >= 0:
			(c["cur"] as Label).text = str(levels[c["skill"]])
			(c["base"] as Label).text = str(bases[c["skill"]])
		else:
			(c["total"] as Label).text = str(total)



func _refresh_bars(hover: int) -> void :
	var Mods: = preload("res://mods.gd")
	var on: = Mods.on(side, "mod_skill_bars")
	var virtual: = Mods.on(side, "sb_virtual")
	var h: = 4.0 if Mods.on(side, "sb_thick") else 2.0
	var only_hover: = Mods.on(side, "sb_hover")
	var sig: = "%s%s%s%s%s%s%d" % [on, virtual, h, only_hover, Mods.on(side, "sb_dark_99"), Mods.on(side, "sb_dark_200m"), hover if only_hover else -1]
	if sig == _bar_sig and have_stats:
		return
	_bar_sig = sig
	for c in cells:
		var skill: int = c["skill"]
		if skill < 0:
			continue
		var track: ColorRect = c["track"]
		var fill: ColorRect = c["fill"]
		var veil: ColorRect = c["veil"]
		var xp: = xps[skill]
		var level: = bases[skill]
		if virtual and xp >= xp_for_level(99):
			level = 99
			while level < 126 and xp >= xp_for_level(level + 1):
				level += 1
		var show: = on and level < (126 if virtual else 99) and ( not only_hover or hover == skill)
		var rect: Rect2 = c["rect"]
		var w: = rect.size.x - 4.0
		track.visible = show
		fill.visible = show
		track.position = rect.position + Vector2(2, rect.size.y - h + 3.0)
		track.size = Vector2(w, h)
		var span: = maxi(xp_for_level(level + 1) - xp_for_level(level), 1)
		var share: = clampf(float(xp - xp_for_level(level)) / float(span), 0.0, 1.0)
		fill.position = track.position
		fill.size = Vector2(maxf(w * share, 0.0), h)
		veil.visible = on and ((Mods.on(side, "sb_dark_99") and bases[skill] >= 99) or (Mods.on(side, "sb_dark_200m") and xp >= 200000000))


static func xp_for_level(level: int) -> int:
	var points: = 0.0
	for i in range(1, level):
		points += floor(i + 300.0 * pow(2.0, i / 7.0))
	return int(floor(points / 4.0))


static func _fmt(n: int) -> String:
	var s: = str(n)
	var out: = ""
	var count: = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out




func _panel_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = event.position
		for cell in cells:
			if cell["skill"] >= 0 and cell["rect"].has_point(local):
				tooltip.visible = false
				guide.open_skill(cell["skill"])
				accept_event()
				return


func set_open(value: bool) -> void :
	if not value and guide != null:
		guide.close()
	open = value
	panel.visible = value
	tooltip.visible = false


func toggle() -> void :
	set_open( not open)
	panel_toggled.emit(open)


func _process(_delta: float) -> void :
	if not open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		tooltip.visible = false
		return
	var local: = panel.get_local_mouse_position()
	var found: = false
	var hovered: = -1
	for c in cells:
		if c["skill"] >= 0 and (c["rect"] as Rect2).has_point(local):
			hovered = c["skill"]
	_refresh_bars(hovered)
	for c in cells:
		var rect: Rect2 = c["rect"]
		if rect.has_point(local):
			found = true
			var skill: int = c["skill"]
			if skill >= 0:
				var next_level: = mini(bases[skill] + 1, 99)
				var lines: = ["%s XP: %s" % [SKILL_NAMES[skill], _fmt(xps[skill])]]
				if bases[skill] < 99:
					var need: = xp_for_level(next_level)
					lines.append("Next level at: %s" % _fmt(need))
					lines.append("Remaining XP: %s" % _fmt(maxi(need - xps[skill], 0)))
				tooltip_label.text = "\n".join(lines)
			else:
				var total_xp: = 0
				for v in xps:
					total_xp += v
				tooltip_label.text = "Total XP: %s" % _fmt(total_xp)
			tooltip.reset_size()
			var mp: = get_viewport().get_mouse_position()
			tooltip.position = mp + Vector2( - tooltip.size.x * US.s - 8, 14)
			break
	tooltip.visible = found
