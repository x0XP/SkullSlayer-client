extends CanvasLayer


signal command(line: String)
const Style: = preload("res://ui_style.gd")
const PlayerScript: = preload("res://player.gd")
class DescriptionButton extends Button:
	func _make_custom_tooltip(text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(text, Color.TRANSPARENT, minf(340.0, get_viewport_rect().size.x - 32.0))
class DescriptionLabel extends Label:
	func _make_custom_tooltip(text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(text, Color.TRANSPARENT, minf(340.0, get_viewport_rect().size.x - 32.0))
var main: Node3D
var _fog_edge: MeshInstance3D
var _fog_key: = ""
var _fog_bounds: = Rect2()
var _fog_screen: ColorRect
const FOG_HEIGHT: = 9.0
const FOG_SKIRT: = [0.0, 6.0, 30.0]


const FOG_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;\r\nuniform vec4 tint : source_color = vec4(0.13, 0.14, 0.13, 1.0);\r\nuniform float ground = 0.0;\r\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\nfloat fbm(vec2 p) {\r\n\tfloat v = 0.0;\r\n\tfloat a = 0.5;\r\n\tfor (int k = 0; k < 4; k++) { v += a * noise(p); p *= 2.03; a *= 0.5; }\r\n\treturn v;\r\n}\r\nvoid fragment() {\r\n\tfloat drift = fbm(vec2(UV.x * 0.12 + TIME * 0.05, UV.y * 1.6 - TIME * 0.09));\r\n\tfloat puffs = fbm(vec2(UV.x * 0.35 - TIME * 0.03, UV.y * 3.0 + TIME * 0.04));\r\n\tfloat wall = (0.35 + 0.85 * drift * puffs) * (1.0 - smoothstep(0.3, 1.0, UV.y));\r\n\tfloat floor_fog = (0.3 + 0.5 * drift) * smoothstep(0.0, 0.35, UV.y) * 0.8;\r\n\tALBEDO = tint.rgb * (0.7 + 0.6 * puffs);\r\n\tALPHA = clamp(mix(wall, floor_fog, ground), 0.0, 0.9);\r\n}\r\n"



























const FOG_SCREEN_SHADER: = "\r\nshader_type canvas_item;\r\nuniform float amount = 0.0;\r\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\nvoid fragment() {\r\n\tfloat edge = smoothstep(0.2, 0.75, length(UV - 0.5));\r\n\tfloat smoke = noise(UV * 4.0 + vec2(TIME * 0.08, -TIME * 0.05)) * 0.6 + noise(UV * 9.0 - vec2(TIME * 0.11, TIME * 0.07)) * 0.4;\r\n\tCOLOR = vec4(vec3(0.09, 0.1, 0.09) * (0.8 + 0.4 * smoke), amount * (0.4 + 0.45 * edge + 0.15 * smoke));\r\n}\r\n"















var _hud: PanelContainer
var _title: Label
var _body: Label
var _metrics: VBoxContainer
var _game: = "pc"
var _shop: PanelContainer
var _balance: Label
var _rows: VBoxContainer
var _reward_grid: GridContainer
var _details: VBoxContainer
var _reward_scroll: ScrollContainer
var _reward_buy: Button
var _reward_name: Label
var _reward_icon: TextureRect
var _reward_cost: Label
var _reward_selected: = -1
var _reward_cards: Array[Button] = []
var _reward_rows: Array = []
var _reward_game: = ""
var _activity_grid: GridContainer
var _catalog_actions: HBoxContainer
var _catalog_selection: Label
var _catalog_join: Button
var _catalog_cards: Array[Button] = []
var _catalog_command: = ""
var _castle_shop: Control
var _race_markers: Node3D
var _race_next: = -2

func _ready() -> void :
	layer = 30
	var screen: = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	_hud = _panel(screen)
	_hud.position = Vector2(18, 120)
	_hud.custom_minimum_size = Vector2(300, 0)
	var column: = VBoxContainer.new()
	_hud.add_child(column)
	_title = Style.label("Minigame", "caption", Style.GOLD)
	column.add_child(_title)
	_body = Style.label("", "caption", Style.TEXT)
	column.add_child(_body)
	_metrics = VBoxContainer.new()
	_metrics.add_theme_constant_override("separation", 4)
	column.add_child(_metrics)
	var leave: = Button.new()
	leave.text = "Leave"
	preload("res://polished_ui.gd").button(leave)
	leave.focus_mode = Control.FOCUS_NONE
	leave.pressed.connect( func(): command.emit("say /%s leave" % _game))
	column.add_child(leave)
	_hud.hide()
	_fog_screen = ColorRect.new()
	_fog_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fog_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fog_look: = ShaderMaterial.new()
	fog_look.shader = Shader.new()
	fog_look.shader.code = FOG_SCREEN_SHADER
	_fog_screen.material = fog_look
	_fog_screen.visible = false
	screen.add_child(_fog_screen)
	screen.move_child(_fog_screen, 0)
	_shop = _panel(screen)
	_shop.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_shop.offset_left = -320
	_shop.offset_right = 320
	_shop.offset_top = -250
	_shop.offset_bottom = 250
	var shop_column: = VBoxContainer.new()
	_shop.add_child(shop_column)
	_balance = preload("res://osrs_window.gd").label("Rewards", Rect2(), Style.GOLD, "b12", 16)
	_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	shop_column.add_child(_balance)
	var content: = HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_column.add_child(content)
	var scroll: = ScrollContainer.new()
	_reward_scroll = scroll
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(392, 360)
	content.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content_rows: = VBoxContainer.new()
	content_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_rows)
	content_rows.add_child(_rows)
	_reward_grid = GridContainer.new()
	_reward_grid.columns = 3
	_reward_grid.add_theme_constant_override("h_separation", 6)
	_reward_grid.add_theme_constant_override("v_separation", 6)
	content_rows.add_child(_reward_grid)
	_activity_grid = GridContainer.new()
	_activity_grid.columns = 2
	_activity_grid.add_theme_constant_override("h_separation", 8)
	_activity_grid.add_theme_constant_override("v_separation", 8)
	content_rows.add_child(_activity_grid)
	_details = VBoxContainer.new()
	_details.custom_minimum_size.x = 190
	_details.add_theme_constant_override("separation", 14)
	content.add_child(_details)
	_reward_icon = TextureRect.new()
	_reward_icon.custom_minimum_size = Vector2(120, 120)
	_reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_details.add_child(_reward_icon)
	_reward_name = Style.label("Choose a reward", "caption", Style.GOLD, 1, true)
	_details.add_child(_reward_name)
	_reward_cost = Style.label("", "caption", Style.TEXT, 1, true)
	_details.add_child(_reward_cost)
	_reward_buy = Button.new()
	_reward_buy.text = "Buy"
	preload("res://polished_ui.gd").button(_reward_buy)
	_reward_buy.pressed.connect( func():
		if _reward_selected >= 0: command.emit("say /%s buy %d" % [_reward_game, int(_reward_rows[_reward_selected][0])]))
	_details.add_child(_reward_buy)
	_details.hide()
	_catalog_actions = HBoxContainer.new()
	_catalog_selection = preload("res://osrs_window.gd").label("Choose a minigame", Rect2(), Style.GOLD, "b12")
	_catalog_selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_actions.add_child(_catalog_selection)
	_catalog_join = Button.new()
	_catalog_join.text = "Travel"
	_catalog_join.custom_minimum_size = Vector2(150, 30)
	preload("res://polished_ui.gd").button(_catalog_join)
	_catalog_join.pressed.connect( func():
		if not _catalog_command.is_empty(): command.emit("say /minigames " + _catalog_command))
	_catalog_actions.add_child(_catalog_join)
	_catalog_actions.hide()
	shop_column.add_child(_catalog_actions)
	var close: = Button.new()
	close.text = "Close"
	close.custom_minimum_size.y = 30.0
	preload("res://polished_ui.gd").button(close)
	close.pressed.connect(_shop.hide)
	shop_column.add_child(close)
	_shop.hide()
	_castle_shop = preload("res://castle_rewards_ui.gd").new()
	_castle_shop.items_ui = main.items_ui if main != null else null
	_castle_shop.command.connect( func(line): command.emit(line))
	screen.add_child(_castle_shop)
	get_viewport().size_changed.connect(_fit_race_layout, CONNECT_DEFERRED)
	_shop.visibility_changed.connect(_fit_race_layout)
	_fit_race_layout()



func _fit_race_layout() -> void :
	if _shop == null:
		return
	var viewport_size: = get_viewport().get_visible_rect().size
	if _castle_shop != null: _castle_shop.place(viewport_size)
	var factor: = preload("res://ui_scale.gd").window(viewport_size, Vector2(664, 540), 24.0)
	_shop.pivot_offset = Vector2(320, 250)
	_shop.scale = Vector2.ONE * maxf(0.5, factor)

func _panel(parent: Control) -> PanelContainer:
	var panel: = PanelContainer.new()
	parent.add_child(panel)
	var style: = preload("res://polished_ui.gd").box(false, false, true)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func on_status(msg: Dictionary) -> void :
	if _hud == null:
		return
	_hud.visible = int(msg.get("on", 0)) == 1
	if not _hud.visible:
		_clear_fog()
		_clear_race()
		return
	_game = str(msg.get("game", "pc"))
	_render_hud(msg)
	if _game == "race":
		_hud.custom_minimum_size.x = 350
		_body.custom_minimum_size.x = 320
		_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_title.text = "Terrorbird Racing"
		_body.text = "\n".join(PackedStringArray(msg.get("lines", [])))
		_race_course(msg)
		return
	_clear_race()
	_hud.custom_minimum_size.x = 300
	_body.custom_minimum_size.x = 0
	_body.autowrap_mode = TextServer.AUTOWRAP_OFF
	if msg.has("title"):
		_title.text = str(msg["title"])
		_body.text = "\n".join(PackedStringArray(msg.get("lines", [])))
		return
	if _server_lines(msg):
		_title.text = _game_title(msg)
		_body.text = """
""".join(PackedStringArray(_own_lines(msg)))
		return
	_title.text = "Pest Control" if _game == "pc" else "Last Man Standing"
	if str(msg.get("state", "")) == "queued":
		_body.text = """%s
Players waiting: %d
Departure: %ds""" %[str(msg.get("tier", msg.get("mode", ""))), int(msg.get("waiting", 0)), int(msg.get("seconds", 0))]
		if _game == "lms":
			_body.text = "%s\n%d players + %d bots / %d" % [str(msg.get("mode", "")), int(msg.get("waiting", 0)) - int(msg.get("bots", 0)), int(msg.get("bots", 0)), int(msg.get("needed", 24))]
	elif _game == "pc":
		var lines: Array[String] = ["Void Knight: %d HP" % int(msg.get("knight", 0)), "Time: %ds | Activity: %d" % [int(msg.get("seconds", 0)), int(msg.get("activity", 0))], "Damage: %d" % int(msg.get("damage", 0))]
		for portal: Array in msg.get("portals", []):
			lines.append("%s: %d HP%s" % [str(portal[0]).capitalize(), int(portal[1]), " (shielded)" if bool(portal[2]) else ""])
		if bool(msg.get("practice", false)):
			lines.append("Practice - no rewards")
		_body.text = "\n".join(lines)
	else:
		var lines: Array[String] = ["Survivors: %d (%d bots) | Kills: %d" % [int(msg.get("alive", 0)), int(msg.get("bots", 0)), int(msg.get("kills", 0))], "Time: %ds | Fog: %s" % [int(msg.get("seconds", 0)), str(msg.get("fog", "Safe"))]]
		if int(msg.get("countdown", 0)) > 0:
			lines.append("Fight starts in %ds" % int(msg["countdown"]))
		if int(msg.get("immune", 0)) > 0:
			lines.append("Kill immunity: %ds" % int(msg["immune"]))
		var centre: Array = msg.get("centre", [])
		if centre.size() == 2:
			lines.append("Safe zone: %s" % str(msg.get("zone", "")))
			lines.append("%d, %d | Radius: %d" % [int(centre[0]), int(centre[1]), int(msg.get("radius", 0))])
			_draw_fog(centre, int(msg.get("radius", 100)), str(msg.get("fog", "Safe")) != "Safe")
		if bool(msg.get("practice", false)):
			lines.append("Practice - no rewards")
		_body.text = "\n".join(lines)

func _metric(text: String, value: String) -> void :
	var plate: = PanelContainer.new()
	plate.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	var row: = HBoxContainer.new()
	plate.add_child(row)
	var name: = preload("res://osrs_window.gd").label("", Rect2(), Style.GOLD, "p12")
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 170
	name.text = text
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var amount: = preload("res://osrs_window.gd").label(value, Rect2(), Style.TEXT, "b12")
	row.add_child(amount)
	_metrics.add_child(plate)

func _meter(text: String, value: float, maximum: float) -> void :
	_metric(text, "%d / %d" % [int(value), int(maximum)])
	var bar: = ProgressBar.new()
	bar.custom_minimum_size = Vector2(260, 10)
	bar.max_value = maxf(1, maximum)
	bar.value = value
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", preload("res://polished_ui.gd").box(false, true))
	var fill: = StyleBoxFlat.new()
	fill.bg_color = Style.GREEN
	bar.add_theme_stylebox_override("fill", fill)
	_metrics.add_child(bar)


func _soul_wars_places(rows: Array) -> void :
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var names: = ["west", "obelisk", "east"]
	for i in mini(rows.size(), 3):
		var box: = preload("res://soul_wars_place.gd").new()
		box.place = names[i]
		box.tooltip_text = ["Western graveyard", "Soul Obelisk", "Eastern graveyard"][i]
		box.set_state(rows[i])
		row.add_child(box)
	_metrics.add_child(row)

func _clock(seconds: int) -> String: return "%d:%02d" % [seconds / 60, seconds % 60]


const GAME_TITLES: = {"toa": "Tombs of Amascut", "sw": "Soul Wars", "cw": "Castle Wars", "moons": "Moons of Peril", "colosseum": "Fortis Colosseum", 
	"guardians": "Grotesque Guardians", "ba": "Barbarian Assault", "doom": "Doom of Mokhaiotl", "fog": "Fist of Guthix", "nightmare": "The Nightmare", 
	"gauntlet": "The Gauntlet", "archive": "The Fractured Archive", "whisperer": "The Whisperer", "cox": "Chambers of Xeric"}


func _server_lines(msg: Dictionary) -> bool:
	return GAME_TITLES.has(_game) or (_game != "lms" and _game != "pc" and msg.has("lines"))

func _game_title(msg: Dictionary) -> String:
	var lines: Array = msg.get("lines", [])
	return str(GAME_TITLES.get(_game, str(lines[0]) if not lines.is_empty() else _game.capitalize()))


func _own_lines(msg: Dictionary) -> Array:
	var lines: Array = (msg.get("lines", []) as Array).duplicate()
	if not lines.is_empty() and str(lines[0]) == _game_title(msg):
		lines.pop_front()
	return lines

func _render_hud(msg: Dictionary) -> void :
	for child in _metrics.get_children():
		_metrics.remove_child(child)
		child.queue_free()
	var state: = str(msg.get("state", ""))
	var structured: = state == "playing" or (_server_lines(msg) and msg.has("lines"))
	_metrics.visible = structured
	_body.visible = not structured
	if not structured: return
	if _game == "pc":
		_meter("Void Knight", float(msg.get("knight", 0)), float(msg.get("knightMax", maxi(1, int(msg.get("knight", 0))))))
		_metric("Time", _clock(int(msg.get("seconds", 0))))
		_meter("Activity", float(msg.get("activity", 0)), float(msg.get("activityMax", 1)))
		var portals: = HBoxContainer.new()
		for portal in msg.get("portals", []):
			var column: = VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var icon: = TextureRect.new()
			var path: = "res://assets/ui/minigames/portal_%s.png" % str(portal[0])
			var image: = preload("res://asset_bundle.gd").image(path)
			if image != null: icon.texture = ImageTexture.create_from_image(image)
			icon.custom_minimum_size = Vector2(48, 42)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			column.add_child(icon)
			column.add_child(preload("res://osrs_window.gd").label(str(portal[1]) + " HP", Rect2(), Style.TEXT, "p11", 12))
			column.add_child(preload("res://osrs_window.gd").label("Shielded" if bool(portal[2]) else "Open", Rect2(), Style.GOLD, "p11", 12))
			portals.add_child(column)
		_metrics.add_child(portals)
		_metric("Damage", str(msg.get("damage", 0)))
	elif _game == "doom":

		var pic: = TextureRect.new()
		pic.texture = preload("res://activity_art.gd").texture("doom_of_mokhaiotl")
		pic.custom_minimum_size = Vector2(260, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_metrics.add_child(pic)
		_metric("Delve level", str(int(msg.get("delve", 1))))
		_metric("Demonic charge", str(int(msg.get("charge", 0))))
		if int(msg.get("shield", -1)) >= 0: _meter("Demonic shield", float(msg.get("shield", 0)), 500.0)
	elif _game == "nightmare":

		var pic: = TextureRect.new()
		pic.texture = preload("res://activity_art.gd").texture("nightmare")
		pic.custom_minimum_size = Vector2(260, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_metrics.add_child(pic)
		for line in msg.get("lines", []): _metric(str(line), "")
		if msg.has("bar"): _meter(str(msg.bar), float(msg.get("cur", 0)), maxf(1.0, float(msg.get("max", 1))))
		for t in msg.get("totems", []): _meter("Totem (%s)" % str(t[0]), float(t[1]), maxf(1.0, float(t[2])))
	elif _game == "gauntlet" or _game == "whisperer" or _game == "cox":


		var pic: = TextureRect.new()
		pic.texture = preload("res://activity_art.gd").texture("chambers_of_xeric" if _game == "cox" else _game)
		pic.custom_minimum_size = Vector2(260, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_metrics.add_child(pic)
		for line in _own_lines(msg): _metric(str(line), "")
	elif _game == "lms":
		_metric("Alive", str(msg.get("alive", 0)))
		_metric("Kills", str(msg.get("kills", 0)))
		_metric("Time", _clock(int(msg.get("seconds", 0))))
		_metric("Safe zone", str(msg.get("fog", "Safe")))
		if int(msg.get("countdown", 0)) > 0: _metric("Fight starts", str(msg.countdown) + "s")
	elif _game in ["cw", "sw"]:
		var score: Array = msg.get("score", [])
		if score.size() == 2:
			_metric("Saradomin" if _game == "cw" else "Blue team", str(score[0]))
			_metric("Zamorak" if _game == "cw" else "Red team", str(score[1]))
		if msg.has("clock"): _metric("Time", str(msg.clock))
		elif msg.has("seconds"): _metric("Time", _clock(int(msg.seconds)))
		if msg.has("activity"): _meter("Activity", float(msg.activity), float(msg.get("activityMax", 1)))
		if msg.has("places"): _soul_wars_places(msg.places)
		for text in msg.get("lines", []):
			var line: = preload("res://osrs_window.gd").label("", Rect2(), Style.TEXT, "p11", 12)
			line.custom_minimum_size.x = 260
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.text = str(text)
			_metrics.add_child(line)
	else:
		for text in _own_lines(msg): _metric(str(text), "")
	if bool(msg.get("practice", false)): _metric("Practice", "No rewards")

func _menu_clear() -> void :
	_catalog_actions.hide()
	_catalog_cards.clear()
	_catalog_command = ""
	for child in _rows.get_children():
		if child == _reward_grid or child == _activity_grid: continue
		_rows.remove_child(child)
		child.queue_free()
	for holder in [_reward_grid, _activity_grid]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	_reward_grid.hide()
	_activity_grid.hide()
	_details.hide()

func on_shop(msg: Dictionary) -> void :
	_castle_shop.close()
	_reward_game = str(msg.get("game", "pc"))
	_balance.text = ("Barbarian Assault rewards - %d honour in each role" % int(msg.get("points", 0))) if _reward_game == "ba" else ("PK Points Shop - %d points" % int(msg.get("points", 0))) if _reward_game == "pk" else ("%s rewards - %d points" % ["Void Knights" if _reward_game == "pc" else "LMS", int(msg.get("points", 0))])
	_menu_clear()
	_reward_rows = msg.get("rows", [])
	_reward_cards.clear()
	_reward_selected = -1
	_reward_grid.show()
	_details.show()
	for index in _reward_rows.size():
		var row: Array = _reward_rows[index]
		var button: = Button.new()
		button.custom_minimum_size = Vector2(122, 128)
		button.tooltip_text = str(row[1])
		preload("res://polished_ui.gd").button(button)
		var icon: = TextureRect.new()
		icon.position = Vector2(37, 10)
		icon.size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var id: = int(row[3]) if row.size() > 3 else -1
		if id >= 0 and main != null: icon.texture = main.items_ui.icon_for(id, 1)
		elif row.size() > 4 and int(row[4]) >= 0: icon.texture = preload("res://osrs_window.gd").sprite("staticons_%d" % int(row[4]))
		button.add_child(icon)
		var label: = preload("res://osrs_window.gd").label("", Rect2(5, 59, 112, 40), Style.TEXT, "p11", 12)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
		label.ellipsis_char = "."
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.text = str(row[1])
		label.clip_text = true
		button.add_child(label)
		button.add_child(preload("res://osrs_window.gd").label(str(int(row[2])) + " pts", Rect2(5, 104, 112, 18), Style.GOLD, "p11", 12))
		button.pressed.connect( func(): _pick_reward(index))
		_reward_grid.add_child(button)
		_reward_cards.append(button)
	_reward_buy.disabled = true
	_reward_name.text = "Choose a reward"
	_reward_icon.texture = null
	_reward_cost.text = ""
	_shop.show()

func _pick_reward(index: int) -> void :
	_reward_selected = index
	var row: Array = _reward_rows[index]
	_reward_name.text = str(row[1])
	_reward_cost.text = "%s points" % row[2]
	_reward_icon.texture = (_reward_cards[index].get_child(0) as TextureRect).texture
	_reward_buy.disabled = false
	for i in _reward_cards.size(): preload("res://polished_ui.gd").button(_reward_cards[i], i == index)

func disconnect_game() -> void :
	_clear_fog()
	_clear_race()
	if main != null and main.player is PlayerScript:
		main.player.race_speed = -1.0
	_hud.hide()
	_shop.hide()
	_castle_shop.close()

func _unhandled_input(event: InputEvent) -> void :
	if _castle_shop != null and _castle_shop.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_castle_shop.close()
		get_viewport().set_input_as_handled()
		return
	if _shop.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_shop.hide()
		get_viewport().set_input_as_handled()

func _clear_rows(title: String) -> void :
	_balance.text = title
	_menu_clear()
	_shop.show()

func _button(parent: Node, text: String, line: String, game: = "lms") -> Button:
	var button: = DescriptionButton.new()
	button.text = text
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = text
	preload("res://polished_ui.gd").button(button)
	button.custom_minimum_size.y = 30.0
	button.pressed.connect( func(): command.emit("say /%s %s" % [game, line]))
	parent.add_child(button)
	return button


func on_menu(msg: Dictionary) -> void :
	if bool(msg.get("close", false)):
		_shop.hide()
		_castle_shop.close()
		return
	var game: = str(msg.get("game", "lms"))
	if game in ["cw", "fog", "tob", "cox"] and msg.has("shop"):
		_shop.hide()

		if _castle_shop.items_ui == null and main != null:
			_castle_shop.items_ui = main.items_ui
		_castle_shop.on_shop(msg)
		return
	_castle_shop.close()
	_clear_rows(str(msg.get("title", "Last Man Standing")))
	if game == "minigames":
		_activity_grid.show()
		_catalog_actions.show()
		_catalog_join.disabled = true
		_catalog_selection.text = "Choose a minigame"
		var menu_rows: Array = msg.get("rows", [])
		for i in menu_rows.size():
			var row: Array = menu_rows[i]
			var button: = Button.new()
			preload("res://polished_ui.gd").button(button)
			_activity_grid.add_child(button)
			_catalog_cards.append(button)
			button.pressed.connect( func():
				_catalog_command = str(row[1])
				_catalog_selection.text = str(row[0])
				_catalog_join.disabled = false
				for card in _catalog_cards: preload("res://polished_ui.gd").button(card, card == button))
			button.custom_minimum_size = Vector2(292, 176)
			var image: = TextureRect.new()
			var key: = str(row[1]).trim_prefix("travel ")
			image.texture = preload("res://activity_art.gd").texture(key)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			image.position = Vector2(8, 8)
			image.size = Vector2(276, 126)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(image)
			var label: = preload("res://osrs_window.gd").label(str(row[0]), Rect2(8, 138, 276, 30), Style.GOLD, "b12")
			button.add_child(label)
		return
	for row: Array in msg.get("rows", []):
		var description: = Style.untag(str(row[2])) if row.size() > 2 else ""
		if str(row[1]) == "":
			var label: = DescriptionLabel.new()
			label.text = str(row[0])
			Style.apply(label, "caption")
			label.add_theme_color_override("font_color", Style.TEXT)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = 440
			if not description.is_empty():
				label.mouse_filter = Control.MOUSE_FILTER_STOP
				label.tooltip_text = description
			_rows.add_child(label)
		else:
			var button: = _button(_rows, str(row[0]), str(row[1]), game)
			button.clip_text = true
			if not description.is_empty():
				button.tooltip_text = description
	if game != "lms":
		return
	var coffer: = HBoxContainer.new()
	_rows.add_child(coffer)
	var amount: = SpinBox.new()
	amount.min_value = 1000
	amount.max_value = 262143000
	amount.step = 1000
	amount.value = 500000
	Style.apply(amount, "caption")
	coffer.add_child(amount)
	for verb in ["deposit", "withdraw"]:
		var button: = Button.new()
		button.text = verb.capitalize()
		preload("res://polished_ui.gd").button(button)
		button.pressed.connect( func(): command.emit("say /lms %s %d" % [verb, int(amount.value)]))
		coffer.add_child(button)

func _clear_fog() -> void :
	if is_instance_valid(_fog_edge):
		_fog_edge.queue_free()
	_fog_edge = null
	_fog_key = ""
	_fog_bounds = Rect2()



func _draw_fog(centre: Array, radius: int, active: bool) -> void :
	var key: = "%s,%s,%d" % [str(centre[0]), str(centre[1]), radius] if active else ""
	if key == _fog_key:
		return
	_clear_fog()
	if not active or main == null or main.player == null:
		return
	_fog_key = key
	var offset: = Vector2(float(centre[0]), float(centre[1]))
	_fog_bounds = Rect2(offset - Vector2(radius, radius), Vector2(radius, radius) * 2)
	var mesh: = ImmediateMesh.new()
	var segments: = 64
	for ground in [false, true]:
		var material: = ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = FOG_SHADER
		material.set_shader_parameter("ground", 1.0 if ground else 0.0)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
		var rings: Array = FOG_SKIRT if ground else [0.0, 0.0]
		for ring in rings.size() - 1:
			for side in 4:
				for i in segments:
					var quad: Array = []
					for corner in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var t: = float(i + corner[0]) / segments
						var out: float = rings[ring + corner[1]]
						var r: = radius + out
						var square: Array[Vector2] = [Vector2( - r, - r), Vector2(r, - r), Vector2(r, r), Vector2( - r, r)]
						var point: Vector2 = square[side].lerp(square[(side + 1) % 4], t) + offset
						var y: float = main.player.height_at(point.x, point.y)
						var along: = t * 2.0 * r
						if ground:
							quad.append([Vector3(point.x, y + 0.2, - point.y), Vector2(along, out / FOG_SKIRT[-1])])
						else:
							quad.append([Vector3(point.x, y - 0.5 + corner[1] * FOG_HEIGHT, - point.y), Vector2(along, corner[1])])
					for k in [0, 1, 2, 0, 2, 3]:
						mesh.surface_set_uv(quad[k][1])
						mesh.surface_add_vertex(quad[k][0])
		mesh.surface_end()
	_fog_edge = MeshInstance3D.new()
	_fog_edge.mesh = mesh
	_fog_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(_fog_edge)


func _process(delta: float) -> void :
	if _fog_screen == null:
		return
	var inside: = true
	if _fog_bounds.size != Vector2.ZERO and main != null and main.player != null:
		inside = _fog_bounds.has_point(Vector2(main.player.pos.x, - main.player.pos.y))
	var material: = _fog_screen.material as ShaderMaterial
	var was = material.get_shader_parameter("amount")
	var amount: float = move_toward(float(was) if was != null else 0.0, 0.0 if inside else 1.0, delta * 1.5)
	material.set_shader_parameter("amount", amount)
	_fog_screen.visible = amount > 0.001

func _clear_race() -> void :
	if _race_markers != null:
		_race_markers.hide()
		_race_markers.queue_free()
		_race_markers = null
	_race_next = -2

func _race_course(msg: Dictionary) -> void :
	var next: = int(msg.get("next", -1))
	if main == null:
		return
	var points: Array = msg.get("checkpoints", [])
	if next < 0 or next >= points.size():
		_clear_race()
		return
	if _race_markers != null and _race_next == next:
		_race_heights(points)
		return
	_clear_race()
	_race_next = next
	_race_markers = Node3D.new()
	main.add_child(_race_markers)
	for offset in mini(2, points.size()):
		var i: = (next + offset) % points.size()
		var point: Array = points[i]
		var marker: = Node3D.new()
		marker.set_meta("checkpoint", i)
		_race_markers.add_child(marker)
		marker.position = main.npcs._ground(float(point[0]), float(point[1]), 0) + Vector3(0, 0.12, 0)
		var material: = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1.0, 0.8, 0.15) if i == next else Color(0.35, 0.55, 0.35)
		var ring: = MeshInstance3D.new()
		ring.mesh = TorusMesh.new()
		ring.mesh.inner_radius = 2.12
		ring.mesh.outer_radius = 2.28
		ring.mesh.rings = 24
		ring.mesh.ring_segments = 8
		ring.material_override = material
		marker.add_child(ring)
		var label: = Label3D.new()
		label.text = str(i + 1)
		label.position.y = 2.2
		label.font_size = 72 if i == next else 48
		label.modulate = material.albedo_color
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.add_child(label)
	_race_heights(points)

func _race_heights(points: Array) -> void :
	for marker in _race_markers.get_children():
		var i: int = marker.get_meta("checkpoint")
		marker.position = main.npcs._ground(float(points[i][0]), float(points[i][1]), 0) + Vector3(0, 0.12, 0)
