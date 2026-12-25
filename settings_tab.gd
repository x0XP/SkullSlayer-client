extends RefCounted



var side: Control
var views: = {}
var house: = {}
var house_buttons: = {}
var house_radios: = {}
var door_ticks: Array = []
var room_count: Label
var current: = "display"
var aid_button: Button
var tab_buttons: = {}

const US: = preload("res://ui_scale.gd")
const Polished: = preload("res://polished_ui.gd")
const INNER: = Rect2(5, 37, 180, 189)
const ROW_X: = 10.0
const ROW_W: = 170.0
const CAT: = [["display", "Display", 22], ["audio", "Audio", 2], ["camera", "Camera", 26]]
const WEATHER: = ["Clear day", "Overcast", "Sunset", "Foggy", "Rain", "Night", "Dusk", "Snow", "Night snow", "Dawn"]


func build(host: Control, page: Control) -> void :
	side = host

	var chrome: = Control.new()
	chrome.size = side.PANEL
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(chrome)
	views["chrome"] = chrome
	for key in ["display", "audio", "camera", "house"]:
		var view: = Control.new()
		view.size = side.PANEL
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(view)
		views[key] = view
	for i in CAT.size():
		var name: String = CAT[i][0]
		var b: = icon_button(chrome, Rect2(8 + i * 60, 2, 54, 32), int(CAT[i][2]), CAT[i][1], func(): show(name))
		tab_buttons[name] = b
	inset(chrome, INNER)
	aid_button = icon_button(chrome, Rect2(8, 228, 54, 31), 6, "", func(): side.accept_aid_toggled.emit( not side.accept_aid))
	icon_button(chrome, Rect2(68, 228, 54, 31), 17, "House options", func():
		show("house")
		side.house_command.emit("settings"))
	icon_button(chrome, Rect2(128, 228, 54, 31), 51, "All settings", func():
		side.advanced_settings.emit({"display": "interface", "audio": "audio", "camera": "camera"}.get(current, "interface")))
	refresh_aid()

	var d: Control = views.display
	var y: = INNER.position.y + 5
	bar_setting(d, "bright", 0, "Brightness", y);y += 24
	choice(d, "UI size", "hud_size", y, ["Tiny", "Small", "Medium", "Large"]);y += 24
	bar_setting(d, "chat_bg", 5, "Chat box background: 0% clear, 100% solid (Smoked glass and Ember; Classic stays solid)", y);y += 25
	choice(d, "Roofs", "roofs", y, ["Auto", "Always hide", "Always show"]);y += 21
	choice(d, "Tabs", "sidebar_layout", y, ["Bottom row", "Top and bottom"]);y += 21
	choice(d, "UI style", "chat_style", y, ["Classic", "Smoked glass", "Ember"]);y += 21
	weather_choice(d, y);y += 24
	tick(d, "Hide tabs", "hide_closed_tabs", y, ROW_X + 2, 80.0, "Hide closed tabs: the side panel's tab stones hide while no tab is open")
	tick(d, "Key hints", "key_hints", y, ROW_X + 90, 80.0, "Show key hints")

	var a: Control = views.audio
	for i in 4:
		bar_setting(a, ["master", "music", "sfx", "ambience"][i], [58, 1, 2, 14][i], ["Main volume", "Music", "Sound effects", "Ambience"][i], INNER.position.y + 8 + i * 30)
	tick(a, "Mute everything", "mute_all", INNER.position.y + 132)
	tick(a, "Mute music", "music_mute", INNER.position.y + 152)

	var c: Control = views.camera
	y = INNER.position.y + 5
	bar_setting(c, "sens", 4, "Camera sensitivity", y);y += 26
	bar_setting(c, "fov", 33, "Field of view", y);y += 29
	choice(c, "Camera", "camera_style", y, ["Classic", "Over shoulder", "First person"]);y += 22
	tick(c, "First person", "first_person", y, ROW_X + 2, ROW_W, "Enable first person, including zooming fully in to enter it");y += 19
	choice(c, "Lock-on", "lock_mode", y, ["Off", "Manual", "On hit"]);y += 26
	tick(c, "Pull in at walls", "cam_collision", y);y += 19
	tick(c, "Auto-switch target", "lock_nearest", y)
	build_house(views.house)
	update_house()
	show("display")



func icon_button(parent: Control, rect: Rect2, icon_id: int, tip: String, action: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	set_red(b, false)
	var icon: = TextureRect.new()
	icon.texture = side._sprite("options_icons_%d" % icon_id)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.size = rect.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_child(icon)
	b.pressed.connect(action)
	parent.add_child(b)
	return b



func set_red(b: Button, red: bool) -> void :
	Polished.button(b, red)



func inset(parent: Control, rect: Rect2) -> void :
	var panel: = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", Polished.box(false, true))
	parent.add_child(panel)



func cut(name: String, region: Rect2) -> Texture2D:
	var at: = AtlasTexture.new()
	at.atlas = side._sprite(name)
	at.region = region
	return at




func bar(parent: Control, icon_id: int, tip: String, y: float, get: Callable, put: Callable, done: = Callable()) -> Callable:
	var icon: = TextureRect.new()
	icon.texture = side._sprite("options_icons_%d" % icon_id)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.position = Vector2(ROW_X, y - 4)
	icon.size = Vector2(30, 26)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_STOP
	icon.tooltip_text = tip
	parent.add_child(icon)
	var w: = ROW_W - 34.0
	var track: = Control.new()
	track.position = Vector2(ROW_X + 34.0, y + 1)
	track.size = Vector2(w, 16)
	track.mouse_filter = Control.MOUSE_FILTER_STOP
	track.tooltip_text = tip
	parent.add_child(track)
	for part in [["options_slider_8", Rect2(0, 0, 32, 16), 16.0, w - 32.0], ["options_slider_0", Rect2(0, 0, 16, 16), 0.0, 16.0], 
			["options_slider_3", Rect2(16, 0, 16, 16), w - 16.0, 16.0]]:
		var t: = TextureRect.new()
		t.texture = cut(part[0], part[1])
		t.position = Vector2(part[2], 0)
		t.size = Vector2(part[3], 16)
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(t)
		Polished.tint(t)
	var knob: = TextureRect.new()
	knob.texture = cut("options_slider_5", Rect2(7, 0, 16, 16))
	knob.size = Vector2(16, 16)
	knob.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(knob)
	var place: = func() -> void :
		knob.position = Vector2(8.0 + clampf(float(get.call()), 0.0, 1.0) * (w - 32.0), 0)
	place.call()
	track.gui_input.connect( func(ev):
		var down: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or \
		(ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		if down:
			put.call(clampf((track.get_local_mouse_position().x - 16.0) / (w - 32.0), 0.0, 1.0))
			place.call()
		elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and done.is_valid():
			done.call())
	return place



func bar_setting(parent: Control, key: String, icon_id: int, tip: String, y: float) -> void :
	var place: = bar(parent, icon_id, tip, y, func(): return float(side.settings[key]), func(v: float): put_setting(key, v))
	side._watch(key, place)



func tick(parent: Control, title: String, key: String, y: float, x: = ROW_X + 2, w: = ROW_W - 2, tip: = "") -> void :
	var row: = Control.new()
	row.position = Vector2(x, y)
	row.size = Vector2(w, 17)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(row)
	var box: = TextureRect.new()
	box.size = Vector2(16, 16)
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var l: Label = side._label(title, "p12", side.ORANGE)
	l.position = Vector2(22, -1)
	row.add_child(l)
	var redraw: = func(): box.texture = side._sprite("checkbox_2" if bool(side.settings[key]) else "checkbox_0")
	redraw.call()
	side._watch(key, redraw)
	row.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			put_setting(key, not bool(side.settings[key])))



func weather_choice(parent: Control, y: float) -> void :
	var b: = stone(parent, Rect2(ROW_X, y, ROW_W, 20))
	var redraw: = func(): b.text = "Weather: " + ("Auto" if bool(side.settings["weather_auto"]) else str(WEATHER[int(side.settings["atmos"]) % WEATHER.size()]))
	redraw.call()
	side._watch("weather_auto", redraw)
	side._watch("atmos", redraw)
	b.pressed.connect( func():
		if bool(side.settings["weather_auto"]):
			put_setting("atmos", 0)
		elif int(side.settings["atmos"]) >= WEATHER.size() - 1:
			put_setting("weather_auto", true)
		else:
			put_setting("atmos", int(side.settings["atmos"]) + 1)
		redraw.call())


func put_setting(key: String, value: Variant) -> void :
	side.settings[key] = value
	side._refresh(key)
	side.setting_changed.emit(key, value)
	side._save_settings()



func stone(parent: Control, rect: Rect2) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	Polished.button(b)
	b.add_theme_font_override("font", side._font("p12"))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.42))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box: = b.get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		box.content_margin_left = 4
		box.content_margin_right = 4
		b.add_theme_stylebox_override(state, box)
	parent.add_child(b)
	return b


func build_house(home: Control) -> void :
	side._centered(home, "House Options", 3, Polished.GOLD, "b12")
	var close: = stone(home, Rect2(162, 3, 23, 22))
	close.text = "X"
	close.add_theme_font_override("font", side._font("b12"))
	close.add_theme_color_override("font_color", Color("e54b23"))
	close.tooltip_text = "Close House Options"
	close.pressed.connect( func(): show(current))
	inset(home, Rect2(5, 66, 180, 84))
	var viewer: = stone_button(home, "", Rect2(10, 25, 105, 40), func(): side.house_command.emit("settings viewer"))
	house_buttons.viewer = viewer
	picture(viewer, "viewer", Vector2(0, 4))
	var caption: Label = side._label("Viewer", "p12", side.ORANGE)
	caption.position = Vector2(64, 12)
	viewer.add_child(caption)
	house_label(home, "On", Rect2(136, 53, 23, 15), "p11", true)
	house_label(home, "Off", Rect2(159, 53, 25, 15), "p11", true)
	for i in 3:
		var action: String = ["build", "inside", "default"][i]
		var field: String = ["building", "tele_inside", "default_build"][i]
		house_label(home, ["Building Mode", "Teleport Inside", "Default Building Mode"][i], Rect2(10, 68 + i * 19, 126, 17), "p11" if i == 2 else "p12")
		var pair: = []
		for on in [true, false]:
			var tick: = TextureButton.new()
			tick.position = Vector2(138 if on else 163, 68 + i * 19)
			tick.tooltip_text = ["Toggle building mode inside your own house.", "Teleport inside or outside your house.", "Use building mode by default when teleporting inside."][i]
			tick.pressed.connect( func():
				if bool(house.get(field, false)) != on:
					side.house_command.emit("settings %s %s" % [action, "on" if on else "off"]))
			home.add_child(tick)
			pair.append(tick)
		house_radios[action] = pair
		house_buttons[action] = pair[0]
	house_label(home, "Doors", Rect2(10, 128, 39, 17))

	door_ticks = []
	for i in 3:
		var icon: = picture(home, ["door_closed", "door_open", "door_none"][i], Vector2(50 + i * 47, 123))
		var tick: = picture(home, "off", Vector2(70 + i * 47, 131))
		door_ticks.append(tick)
		for node in [icon, tick]:
			node.mouse_filter = Control.MOUSE_FILTER_STOP
			node.tooltip_text = ["Doors closed in your house's doorways", "Doors open in your house's doorways", "No doors in your house's doorways"][i]
			node.gui_input.connect( func(e: InputEvent):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					side.house_command.emit("settings doors %d" % i))
	for i in 3:
		var action: String = ["expel", "servant", "leave"][i]
		var b: = stone_button(home, ["Expel Guests", "Call Servant", "Leave House"][i], Rect2(10, 155 + i * 29, 170, 27), func(): side.house_command.emit("settings " + action))
		house_buttons[action] = b
		if action == "servant":
			b.tooltip_text = "Calls your servant to you (as the dining room's bell-pull)."
	room_count = house_label(home, "Number of rooms: 0", Rect2(10, 241, 170, 16), "p12", true)


func house_label(parent: Control, text: String, rect: Rect2, font: = "p12", centered: = false) -> Label:
	var label: Label = side._label(text, font, side.ORANGE)
	label.position = rect.position
	label.size = rect.size
	label.set_meta("text_area_width", rect.size.x)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func picture(parent: Control, key: String, pos: Vector2) -> TextureRect:
	var icon: = TextureRect.new()
	icon.texture = side._sprite("poh_options_" + key)
	icon.position = pos
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon


func stone_button(parent: Control, text: String, rect: Rect2, action: Callable) -> Button:
	var b: = stone(parent, rect)
	b.text = text
	b.pressed.connect(action)
	return b




func refresh_aid() -> void :
	if aid_button == null:
		return
	aid_button.tooltip_text = "Accept Aid: " + ("On" if side.accept_aid else "Off") + "\nLets other players cast Teleother, Lunar aid spells and clan invitations on you."
	set_red(aid_button, side.accept_aid)


func button(parent: Control, text: String, pos: Vector2, sz: Vector2, action: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.clip_text = true
	b.add_theme_font_override("font", side._font("p12"))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", side.ORANGE)
	b.add_theme_color_override("font_hover_color", side.YELLOW)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box: = StyleBoxFlat.new()
		box.bg_color = Color("423a2d") if state != "hover" else Color("594e39")
		box.border_color = Color("77664b") if state != "pressed" else Color("b39a63")
		box.set_border_width_all(1)
		box.content_margin_left = 3
		box.content_margin_right = 3
		b.add_theme_stylebox_override(state, box)
	parent.add_child(b)
	b.pressed.connect(action)
	return b


func choice(parent: Control, title: String, key: String, y: float, options: Array) -> void :
	var b: = stone(parent, Rect2(ROW_X, y, ROW_W, 20))
	b.pressed.connect( func(): put_setting(key, (int(side.settings[key]) + 1) % options.size()))
	var redraw: = func(): b.text = title + ": " + str(options[int(side.settings[key]) % options.size()])
	side._watch(key, redraw)
	redraw.call()


func show(key: String) -> void :
	if key != "house":
		current = key
	for name in views:
		views[name].visible = name == key or (name == "chrome" and key != "house")
	for name in tab_buttons:
		set_red(tab_buttons[name], name == key)


func on_loc(packet: Dictionary) -> void :
	if packet.has("house_options"):
		house = packet.house_options
		update_house()
	if packet.get("house_left", false):
		house.inside = false
		house.owner = false
		house.building = false
		update_house()


func update_house() -> void :
	if room_count == null:
		return
	room_count.text = "Number of rooms: %d" % int(house.get("rooms", 0))
	for pair in [["build", "building"], ["inside", "tele_inside"], ["default", "default_build"]]:
		var value: bool = house.get(pair[1], false)
		for i in 2:
			var tick: TextureButton = house_radios[pair[0]][i]
			tick.texture_normal = side._sprite("poh_options_" + ("on" if value == (i == 0) else "off"))
			tick.texture_hover = tick.texture_normal
			tick.disabled = pair[0] == "build" and not house.get("owner", false)
			tick.modulate.a = 0.55 if tick.disabled else 1.0
	for i in door_ticks.size():
		(door_ticks[i] as TextureRect).texture = side._sprite("poh_options_" + ("on" if int(house.get("doors", 0)) == i else "off"))
	for action in ["viewer", "expel"]:
		house_buttons[action].disabled = not house.get("owner", false)
		house_buttons[action].tooltip_text = "Available inside your own house."
	house_buttons.viewer.disabled = not house.get("owner", false) or not house.get("building", false)
	house_buttons.leave.disabled = not house.get("inside", false)
