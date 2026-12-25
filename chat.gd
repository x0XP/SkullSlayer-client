extends Control





signal group_said(channel: String, text: String)
signal said(text: String)
signal pm_status(which: String)
signal trade_clicked(who: String)
signal mentioned(who: String)
signal rank_fx_clicked(mode: int)

const UiFont: = preload("res://ui_font.gd")
const Bundle: = preload("res://asset_bundle.gd")
const US: = preload("res://ui_scale.gd")
const BOX_H: = 142.0
const BUTTON_H: = 22.0
const MAX_LINES: = 120
const TEXT_SIZE: = 12
const CHAT_SIZE: = 16
const INPUT_Y: = 123.0
const TABS: = [["All", "", 2], ["Game", "On", 0], ["Public", "On", 0], ["Private", "Friends", 0], ["Channel", "On", 0], 
	["Clan", "On", 0], ["Trade", "On", 0]]

const STAFF_NAME_BOX: = {2: "#7a1fc0", 3: "#c00000"}
const STAFF_NAME_GAME: = {2: "#c08bff", 3: "#ff5a5a"}



const RANK_BADGES: = {2: "rank_admin.png", 3: "rank_tester.png", 4: "rank_founder.png", 5: "rank_ember.png", 6: "rank_bonebound.png", 
	7: "rank_reaper.png", 8: "rank_wraith.png", 9: "rank_skull_knight.png", 10: "rank_eternal.png", 11: "rank_mythic.png", 12: "rank_godslayer.png"}

const RANK_PM_BADGES: = {2: ["A", "#f0c040"], 3: ["T", "#c8ced8"], 4: ["F", "#b98cf0"], 5: ["Em", "#ff9a3d"], 6: ["Ma", "#cd8c50"], 
	7: ["R", "#5be08f"], 8: ["W", "#7fd8ff"], 9: ["SK", "#ffd24a"], 10: ["Et", "#ff8ac8"], 11: ["M", "#c8a0ff"], 12: ["G", "#ffe680"]}
const Supporter: = preload("res://supporter_ranks.gd")
const RankFx: = preload("res://rank_fx.gd")
const STATUS_COLOURS: = {"On": "#00ff00", "Hide": "#00ffff", "Friends": "#ffff00", "Off": "#ff0000"}
const MENTION_BOX: = "#7f0000"
const MENTION_GAME: = "#ff981f"
const ChatColours: = preload("res://chat_colours.gd")
const INK: = "[color=@ink]"
var inks: Dictionary = ChatColours.defaults()

const RANK_HELMS: = {"Bronze": 1139, "Iron": 1137, "Steel": 1141, "Mithril": 1143, "Adamant": 1145, "Rune": 1147, "Dragon": 1149}
const RANK_ICON_H: = 15
const PM_LINES: = 5
const PM_MS: = 300000
const PM_NOTE_MS: = 20000
const PM_HISTORY_MS: = 900000
const PM_WAITING: = -1
const PM_FLASH_MS: = 500
const PM_TAB: = 3

var emojis_on: = Callable()
var box_w: = 519.0
var log_view: RichTextLabel
var movement_player: Node3D
var _pace: Panel
var _controller_active: = false
var _boot: TextureRect
var _walking: = false
var player_name: = "Player"
var name_label: RichTextLabel
var timer_label: Label
var root: Control
var bg: NinePatchRect




const LOOKS: = ["Classic", "Smoked glass", "Ember parchment"]
var look: = 0
var bg_opacity: = 0.4
var glass: TextureRect
var glass_edge: Panel
var tree: TextureRect
var _prompt_box: StyleBoxFlat
var arrows: Array = []
var track: Panel
var tab_holders: Array = []
var clock: Control
var clock_face: NinePatchRect
var clock_glass: Panel




const FX_W: = 30.0
const FX_ICON: = Vector2(24, 18)
const FX_STATES: = ["On", "Basic", "Off"]
var fx_button: Control
var fx_face: NinePatchRect
var fx_glass: Panel
var fx_icon: Control
var fx_mode: = 0
var timer_short: = false
var fx_tag_mode: = 0
var thumb: Panel
var input_rule: ColorRect
var input: LineEdit
var float_view: RichTextLabel
var pm_view: RichTextLabel
var touch: = false
var _tap_at: = Vector2.INF
var prompt_label: RichTextLabel
var emoji_list: Control
var _last_amount: = ""
var _prompt_cb: = Callable()
var search_area: Control
var _search_cb: = Callable()
var _pm: Array = []
var _pm_unread: = false
var _pm_flash: = false
var _pm_wait: = false
var private_status: = "On"


const FILTER_OPTIONS: = {"Public": [["Show standard", "On"], ["Show friends", "Friends"], ["Show none", "Off"], ["Hide", "Hide"]], 
	"Channel": [["Show all", "On"], ["Show friends", "Friends"], ["Show none", "Off"]], "Clan": [["Show all", "On"], ["Show friends", "Friends"], ["Show none", "Off"]], 
	"Trade": [["Show all", "On"], ["Show friends", "Friends"], ["Show none", "Off"]]}
const FILTER_PATH: = "user://chat_filters.cfg"
var filters: = {"Public": "On", "Channel": "On", "Clan": "On", "Trade": "On"}
var menu: = Callable()
var is_friend: = Callable()
var levelup_box: Control
var _lu_icon: TextureRect
var _lu_lines: Array = []
var _lu_was_open: = true
var open: = true
var selected_channel: = "All"
var _history: Array = []
const MAX_SENT: = 50
var _sent: Array = []
var _sent_at: = -1
var _draft: = ""
var _lines: = 0
var _reading: = false
var _rebuilding: = false
var _recent: Array = []
var _log_rows: Array = []
var _float_rows: Array = []
var _tex_cache: = {}
static var _rank_tex: = {}
static var _helm_tex: = {}
var _started: = Time.get_ticks_msec()


func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	bg = NinePatchRect.new()
	bg.texture = _sprite("chat_background")
	bg.self_modulate = Color(1.04, 1.04, 1.02)
	for side in ["left", "right", "top", "bottom"]:
		bg.set("patch_margin_" + side, 9)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	glass = TextureRect.new()
	var grad: = GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0, 1)
	grad.width = 4
	grad.height = 64
	glass.texture = grad
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(glass)
	glass_edge = Panel.new()
	var edge: = StyleBoxFlat.new()
	edge.bg_color = Color(0, 0, 0, 0)
	edge.border_color = Color("2e271c")
	edge.border_width_left = 1
	edge.border_width_top = 1
	edge.border_width_right = 1
	glass_edge.add_theme_stylebox_override("panel", edge)
	glass_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(glass_edge)
	tree = TextureRect.new()
	var tree_img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/chat_tree.png"))
	if tree_img != null:
		tree.texture = ImageTexture.create_from_image(tree_img)
	tree.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tree.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tree)

	log_view = RichTextLabel.new()
	log_view.bbcode_enabled = true
	log_view.scroll_following = true
	log_view.scroll_active = true
	log_view.fit_content = false
	log_view.position = Vector2(9, 7)
	log_view.mouse_filter = Control.MOUSE_FILTER_PASS
	log_view.add_theme_font_override("normal_font", UiFont.get_font("p12"))
	Supporter.use_bold(log_view, CHAT_SIZE)
	log_view.add_theme_font_size_override("normal_font_size", CHAT_SIZE)
	log_view.meta_underlined = false
	log_view.gui_input.connect( func(ev): _row_click(log_view, _log_rows, ev))
	log_view.add_theme_color_override("default_color", Color(0, 0, 0))
	log_view.add_theme_constant_override("line_separation", -2)
	log_view.add_theme_constant_override("paragraph_separation", 0)
	var log_box: = StyleBoxEmpty.new()
	log_box.content_margin_bottom = 2.0
	log_view.add_theme_stylebox_override("normal", log_box)


	log_view.material = RankFx.material()
	log_view.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	log_view.get_v_scroll_bar().value_changed.connect( func(_v):
		var bar: = log_view.get_v_scroll_bar()
		if not _rebuilding:
			_reading = bar.max_value - bar.page - bar.value > 2.0)
	root.add_child(log_view)

	for k in 2:
		var arrow: = TextureRect.new()
		arrow.texture = _sprite("scrollbar_v2_%d" % k)
		arrow.mouse_filter = Control.MOUSE_FILTER_STOP
		var dir: = -1.0 if k == 0 else 1.0
		arrow.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				var bar: = log_view.get_v_scroll_bar()
				bar.value += dir * 32.0)
		root.add_child(arrow)
		arrows.append(arrow)
	track = Panel.new()
	var track_style: = StyleBoxFlat.new()
	track_style.bg_color = Color("3d3525")
	track_style.set_border_width_all(1)
	track_style.border_color = Color("211d14")
	track.add_theme_stylebox_override("panel", track_style)
	track.mouse_filter = Control.MOUSE_FILTER_STOP
	track.gui_input.connect( func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT)\
		or (ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
			var bar: = log_view.get_v_scroll_bar()
			var frac: = clampf(ev.position.y / maxf(track.size.y, 1.0), 0.0, 1.0)
			bar.value = frac * maxf(bar.max_value - bar.page, 0.0))
	root.add_child(track)
	thumb = Panel.new()
	var thumb_style: = StyleBoxFlat.new()
	thumb_style.bg_color = Color("887751")
	thumb_style.set_border_width_all(1)
	thumb_style.border_color = Color("b2a17c")
	thumb_style.shadow_color = Color("302a1d")
	thumb_style.shadow_size = 1
	thumb.add_theme_stylebox_override("panel", thumb_style)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(thumb)
	input_rule = ColorRect.new()
	input_rule.color = Color(0.32, 0.29, 0.22, 0.65)
	input_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(input_rule)
	float_view = RichTextLabel.new()
	float_view.bbcode_enabled = true
	float_view.fit_content = false
	float_view.scroll_active = false
	float_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	float_view.meta_underlined = false
	float_view.gui_input.connect( func(ev): _row_click(float_view, _float_rows, ev))
	float_view.visible = false
	float_view.add_theme_font_override("normal_font", UiFont.get_font("p12"))
	Supporter.use_bold(float_view, 16)
	float_view.add_theme_font_size_override("normal_font_size", 16)
	float_view.add_theme_color_override("default_color", Color(1, 1, 1))
	float_view.add_theme_constant_override("shadow_offset_x", 1)
	float_view.add_theme_constant_override("shadow_offset_y", 1)
	float_view.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	float_view.material = RankFx.material()
	root.add_child(float_view)
	pm_view = RichTextLabel.new()
	pm_view.bbcode_enabled = true
	pm_view.scroll_active = false
	pm_view.fit_content = true
	pm_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pm_view.add_theme_font_override("normal_font", UiFont.get_font("p12"))
	Supporter.use_bold(pm_view, CHAT_SIZE)
	pm_view.add_theme_font_size_override("normal_font_size", CHAT_SIZE)
	pm_view.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	pm_view.add_theme_constant_override("shadow_offset_x", 1)
	pm_view.add_theme_constant_override("shadow_offset_y", 1)
	pm_view.add_theme_constant_override("line_separation", -2)
	pm_view.resized.connect(_position_pm)
	pm_view.material = RankFx.material()
	root.add_child(pm_view)
	if movement_player != null:
		_build_pace()

	name_label = RichTextLabel.new()
	name_label.bbcode_enabled = true
	name_label.fit_content = false
	name_label.scroll_active = false
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_override("normal_font", UiFont.get_font("p12"))
	name_label.add_theme_font_size_override("normal_font_size", CHAT_SIZE)
	name_label.add_theme_color_override("default_color", Color(0, 0, 0))
	root.add_child(name_label)
	set_player_name(player_name)
	input = LineEdit.new()
	input.visible = false
	input.max_length = 500
	input.placeholder_text = "Say something (Enter sends, Esc cancels)"
	input.context_menu_enabled = false
	input.custom_minimum_size = Vector2(0, 16)
	input.add_theme_font_override("font", UiFont.get_font("p12"))
	input.add_theme_font_size_override("font_size", CHAT_SIZE)
	input.add_theme_color_override("caret_color", Color("0000ff"))
	input.add_theme_color_override("font_color", Color(1, 1, 1))
	input.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.45))
	var ibox: = StyleBoxFlat.new()
	ibox.bg_color = Color(0, 0, 0, 0.72)
	ibox.border_color = Color(0.85, 0.75, 0.35)
	ibox.set_border_width_all(1)
	ibox.content_margin_left = 5
	ibox.content_margin_right = 5
	ibox.content_margin_top = 0
	ibox.content_margin_bottom = 0
	input.add_theme_stylebox_override("normal", ibox)
	input.add_theme_stylebox_override("focus", ibox)
	input.text_submitted.connect( func(t: String):
		var line: = t.strip_edges()
		var cb: = _prompt_cb
		stop_typing()
		if line == "":
			return
		if not cb.is_valid() and (_sent.is_empty() or _sent[-1] != line):
			_sent.append(line)
			if _sent.size() > MAX_SENT:
				_sent.pop_front()
		if cb.is_valid():
			cb.call(line)
		elif line.begins_with("//"):
			group_said.emit("Clan", line.substr(2).strip_edges())
		elif line.begins_with("/f "):
			group_said.emit("Channel", line.substr(3).strip_edges())
		elif line.begins_with("/c "):
			group_said.emit("Clan", line.substr(3).strip_edges())
		elif line.begins_with("/"):
			said.emit(line)
		elif selected_channel in ["Channel", "Clan"]:
			group_said.emit(selected_channel, line)
		else:
			said.emit(line))
	input.gui_input.connect( func(ev: InputEvent):
		_refresh_emoji_list()
		if ev is InputEventKey and emoji_list.key(ev):
			input.accept_event()
		elif ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
			input.accept_event()
			stop_typing()
		elif ev is InputEventKey and ev.pressed and ev.keycode in [KEY_UP, KEY_DOWN] and not _prompt_cb.is_valid():
			input.accept_event()
			_walk_sent(-1 if ev.keycode == KEY_UP else 1))
	input.focus_exited.connect(stop_typing)
	root.add_child(input)
	emoji_list = preload("res://emoji_picker.gd").new(input)
	_build_levelup()
	prompt_label = RichTextLabel.new()
	prompt_label.bbcode_enabled = true
	prompt_label.scroll_active = false
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label.add_theme_font_override("normal_font", UiFont.get_font("p12"))
	prompt_label.add_theme_font_size_override("normal_font_size", CHAT_SIZE)
	_prompt_box = StyleBoxFlat.new()
	_prompt_box.bg_color = Color(0.83, 0.77, 0.63, 1.0)
	prompt_label.add_theme_stylebox_override("normal", _prompt_box)
	prompt_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	prompt_label.add_theme_constant_override("shadow_offset_x", 1)
	prompt_label.add_theme_constant_override("shadow_offset_y", 1)
	prompt_label.visible = false
	root.add_child(prompt_label)
	search_area = Control.new()
	search_area.visible = false
	search_area.clip_contents = true
	root.add_child(search_area)
	input.text_changed.connect( func(t: String):
		if _search_cb.is_valid():
			_search_cb.call(t.strip_edges()))

	for i in TABS.size():
		var t: Array = TABS[i]
		var holder: = Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(holder)
		var face: = TextureRect.new()
		face.texture = _sprite("chat_tab_button_%d" % t[2])
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(face)
		var pane: = _glass_pane()
		holder.add_child(pane)
		var title: = _tiny(t[0])
		holder.add_child(title)
		var status: RichTextLabel = null
		if t[1] != "":
			status = _tiny("")
			status.append_text("[color=%s]%s[/color]" % [STATUS_COLOURS.get(t[1], "#ffffff"), t[1]])
			holder.add_child(status)
		tab_holders.append({"node": holder, "face": face, "glass": pane, "title": title, "status": status})
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		holder.tooltip_text = "Show %s messages" % t[0]
		if t[0] == "All":
			holder.tooltip_text = "Hide the chat; click again to show all messages"
		if t[0] == "Private":
			holder.tooltip_text += "; right-click to change privacy (On / Friends / Off)"
		elif FILTER_OPTIONS.has(t[0]):
			holder.tooltip_text += "; right-click to filter them (On / Friends / Off)"
		holder.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					if t[0] == "All" and open:
						selected_channel = "All"
						set_open(false)
					else:
						select_channel(t[0])
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					_tab_menu(t[0]))
	clock = Control.new()
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(clock)
	clock_face = NinePatchRect.new()
	clock_face.texture = _sprite("chat_tab_button_5")
	clock_face.patch_margin_left = 6
	clock_face.patch_margin_right = 6
	clock_face.patch_margin_top = 3
	clock_face.patch_margin_bottom = 3
	clock_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock.add_child(clock_face)
	clock_glass = _glass_pane()
	clock.add_child(clock_glass)
	timer_label = Label.new()
	var ls: = LabelSettings.new()
	ls.font = UiFont.get_font("p11")
	ls.font_size = TEXT_SIZE
	ls.font_color = Color(1, 1, 1)
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	timer_label.label_settings = ls
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock.add_child(timer_label)
	fx_button = Control.new()
	fx_button.mouse_filter = Control.MOUSE_FILTER_STOP
	fx_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(fx_button)
	fx_face = NinePatchRect.new()
	fx_face.texture = _sprite("chat_tab_button_5")
	fx_face.patch_margin_left = 6
	fx_face.patch_margin_right = 6
	fx_face.patch_margin_top = 3
	fx_face.patch_margin_bottom = 3
	fx_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_button.add_child(fx_face)
	fx_glass = _glass_pane()
	fx_button.add_child(fx_glass)
	fx_icon = Control.new()
	fx_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_icon.size = FX_ICON
	fx_icon.draw.connect(_draw_fx_icon)
	fx_button.add_child(fx_icon)
	fx_button.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			fx_button.accept_event()
			rank_fx_clicked.emit((fx_mode + 1) % 3))
	set_rank_fx_mode(fx_mode)
	root.add_child(emoji_list)
	_layout()
	_apply_look()


func _tiny(text: String) -> RichTextLabel:
	var l: = RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = false
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("normal_font", UiFont.get_font("p11"))
	l.add_theme_font_size_override("normal_font_size", 12)
	l.add_theme_color_override("default_color", Color(1, 1, 1))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.text = text
	return l



func _layout() -> void :
	bg.size = Vector2(box_w, BOX_H)
	glass.size = Vector2(box_w, BOX_H)
	glass_edge.size = Vector2(box_w, BOX_H)
	var tree_h: = 128.0
	var tree_w: = roundf(tree_h * 361.0 / 256.0)
	tree.size = Vector2(tree_w, tree_h)
	tree.position = Vector2(box_w - 20.0 - tree_w, roundf((BOX_H - tree_h) / 2.0) - 2.0)
	log_view.size = Vector2(box_w - 33.0, 114.0)
	arrows[0].position = Vector2(box_w - 19.0, 5)
	arrows[1].position = Vector2(box_w - 19.0, 105)
	track.position = Vector2(box_w - 19.0, 21)
	track.size = Vector2(16, 84)
	input_rule.position = Vector2(9, 121)
	input_rule.size = Vector2(box_w - 33.0, 1)
	input.position = Vector2(9, INPUT_Y - 4.0)
	input.size = Vector2(box_w - 33.0, 16)
	name_label.position = Vector2(9, INPUT_Y)
	name_label.size = Vector2(box_w - 33.0, 16)
	float_view.position = Vector2(8, BOX_H - 100.0)
	float_view.size = Vector2(box_w - 20.0, 98.0)
	if levelup_box != null:
		levelup_box.size = Vector2(box_w, BOX_H)
		_lu_icon.position = Vector2(box_w * 0.5 - 214.0, BOX_H * 0.5 - 28.0)
		for i in _lu_lines.size():
			(_lu_lines[i] as Label).position = Vector2(0, 28.0 + i * 24.0)
			(_lu_lines[i] as Label).size = Vector2(box_w + 56.0, 22.0)
	pm_view.size.x = box_w - 12.0
	_position_pm()
	prompt_label.position = Vector2(9, INPUT_Y - 17.0)
	prompt_label.size = Vector2(box_w - 33.0, 17)
	search_area.position = Vector2(6, 5)
	search_area.size = Vector2(box_w - 33.0, INPUT_Y - 23.0)
	var unit: = box_w / (TABS.size() + 1.45)
	for i in tab_holders.size():
		var h: Dictionary = tab_holders[i]
		var node: Control = h["node"]
		var left: = roundf(i * unit)
		var right: = roundf((i + 1) * unit)
		node.position = Vector2(left, BOX_H)
		node.size = Vector2(right - left, BUTTON_H)
		(h["face"] as TextureRect).size = node.size
		(h["glass"] as Panel).size = node.size
		var title: RichTextLabel = h["title"]
		title.size = Vector2(node.size.x, 14)
		title.position = Vector2(0, 0 if h["status"] != null else 5)
		title.add_theme_constant_override("outline_size", 0)
		title.text = ""
		title.append_text("[center]%s[/center]" % (("Hide" if open else "Show") if TABS[i][0] == "All" else TABS[i][0]))
		if h["status"] != null:
			var st: RichTextLabel = h["status"]
			st.size = Vector2(node.size.x, 14)
			st.position = Vector2(0, 10)
			st.text = ""
			var shown: String = private_status if TABS[i][0] == "Private" else str(filters.get(TABS[i][0], TABS[i][1]))
			st.append_text("[center][color=%s]%s[/color][/center]" % [STATUS_COLOURS.get(shown, "#ffffff"), shown])
	clock.position = Vector2(roundf(TABS.size() * unit), BOX_H)
	clock.size = Vector2(roundf(box_w) - FX_W - clock.position.x, BUTTON_H)
	clock_face.size = clock.size
	clock_glass.size = clock.size
	timer_label.size = clock.size

	var tf: = UiFont.get_font("p11")
	timer_short = clock.size.x < tf.get_string_size("00:00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + 6.0
	timer_label.visible = clock.size.x >= tf.get_string_size("00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + 6.0
	if fx_button != null:
		fx_button.position = Vector2(clock.position.x + clock.size.x, BOX_H)
		fx_button.size = Vector2(FX_W, BUTTON_H)
		fx_face.size = fx_button.size
		fx_glass.size = fx_button.size
		fx_icon.position = ((fx_button.size - FX_ICON) * 0.5).round()




func set_open(on: bool) -> void :
	open = on
	for n in [bg, log_view, track, thumb, name_label, input_rule] + arrows:
		(n as CanvasItem).visible = on
	float_view.visible = not on
	for i in TABS.size():
		_tab_face(i, on and TABS[i][0] == selected_channel)
	_layout()
	_apply_look()
	_refresh_float()



func set_buttons_alpha(a: float) -> void :
	for h in tab_holders:
		(h["node"] as CanvasItem).modulate.a = a
	if clock != null:
		clock.modulate.a = a
	if fx_button != null:
		fx_button.modulate.a = a



func set_rank_fx_mode(mode: int) -> void :
	fx_mode = clampi(mode, 0, 2)
	_fx_tooltip()
	if fx_icon != null:
		fx_icon.queue_redraw()



func set_rank_fx_tag_mode(mode: int) -> void :
	fx_tag_mode = clampi(mode, 0, 2)
	_fx_tooltip()



func _fx_tooltip() -> void :
	if fx_button == null:
		return
	var now: String = FX_STATES[fx_mode] if fx_mode == fx_tag_mode else "%s (chat), %s (overheads)" % [FX_STATES[fx_mode], FX_STATES[fx_tag_mode]]
	fx_button.tooltip_text = "Rank FX: %s\nClick: switch both to %s" % [now, FX_STATES[(fx_mode + 1) % 3]]



func _draw_fx_icon() -> void :
	var r: = Rect2(Vector2.ZERO, FX_ICON)
	var font: = UiFont.get_font("b12")
	var letters: Color = [Color(1, 1, 1), Color("fff8d6"), Color(0.55, 0.55, 0.55)][fx_mode]
	if fx_mode == 0:
		var per: = 2.0 * (r.size.x + r.size.y)
		for x in int(r.size.x):
			fx_icon.draw_rect(Rect2(x, 0, 1, 1), Color.from_hsv(float(x) / per, 0.85, 1.0))
			fx_icon.draw_rect(Rect2(r.size.x - 1 - x, r.size.y - 1, 1, 1), Color.from_hsv((r.size.x + r.size.y + x) / per, 0.85, 1.0))
		for y in int(r.size.y):
			fx_icon.draw_rect(Rect2(r.size.x - 1, y, 1, 1), Color.from_hsv((r.size.x + y) / per, 0.85, 1.0))
			fx_icon.draw_rect(Rect2(0, r.size.y - 1 - y, 1, 1), Color.from_hsv((2.0 * r.size.x + r.size.y + y) / per, 0.85, 1.0))
	else:
		fx_icon.draw_rect(r.grow(-0.5), Color("cd8c50") if fx_mode == 1 else Color(0.55, 0.55, 0.55), false, 1.0)
	var tw: = font.get_string_size("FX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at: = Vector2(roundf((r.size.x - tw) * 0.5), 14)
	fx_icon.draw_string(font, at + Vector2(1, 1), "FX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0))
	fx_icon.draw_string(font, at, "FX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, letters)
	if fx_mode == 2:
		fx_icon.draw_line(Vector2(2, r.size.y - 2), Vector2(r.size.x - 2, 2), Color(0.85, 0.12, 0.08), 2.0)



func _glass_pane() -> Panel:
	var pane: = Panel.new()
	var sb: = StyleBoxFlat.new()
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	pane.add_theme_stylebox_override("panel", sb)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.visible = false
	return pane



func _look_alpha(l: int) -> float:
	if l == 1:
		return clampf(bg_opacity * 1.15, 0.0, 1.0)
	if l == 2:
		return clampf(bg_opacity * 1.45, 0.0, 1.0)
	return 1.0




func _tab_face(i: int, lit: bool) -> void :
	var h: Dictionary = tab_holders[i]
	var face: TextureRect = h["face"]
	var alert: = i == PM_TAB and _pm_flash
	face.texture = _sprite("chat_tab_button_%d" % (4 if alert else 2 if lit else 0))
	var l: = shown_look()
	var a: = _look_alpha(l)
	face.visible = l != 1
	face.self_modulate = Color(0.6, 0.47, 0.33, a) if l == 2 and not alert else Color(1, 1, 1)
	var pane: Panel = h["glass"]
	pane.visible = l == 1
	if l == 1:
		var sb: = pane.get_theme_stylebox("panel") as StyleBoxFlat

		sb.bg_color = Color("4a3a24", maxf(a, 0.75)) if lit else Color(0, 0, 0, a)
		sb.border_color = Color("d4ad40", maxf(a, 0.8)) if lit else Color("2e271c", maxf(a, 0.5))
		if alert:
			sb.bg_color = Color("4b4470", maxf(a, 0.75))



func set_look(which: int, opacity: float) -> void :
	look = clampi(which, 0, LOOKS.size() - 1)
	bg_opacity = clampf(opacity, 0.0, 1.0)
	_apply_look()
	_refresh_log()



func set_ink(key: String, value: String) -> void :
	if not inks.has(key):
		return
	var ink: String = value if Color.html_is_valid(value) else str(ChatColours.defaults()[key])
	if ink == inks[key]:
		return
	inks[key] = ink
	if log_view != null:
		_refresh_log(true)
		_refresh_float()
		_refresh_pm()



func inked(bb: String, channel: String, dark: bool) -> String:
	return bb.replace(INK, "[color=%s]" % inks[ChatColours.key("see" if dark else "box", channel.to_lower())])



func shown_look() -> int:
	return 0 if search_area != null and search_area.visible else look



func see_through() -> bool:
	return shown_look() != 0


func _apply_look() -> void :
	if glass == null:
		return
	var l: = shown_look()
	bg.visible = open and l != 1
	glass.visible = open and l == 1
	glass_edge.visible = open and l == 1
	tree.visible = open and l != 0
	if l == 2:
		bg.self_modulate = Color(0.3, 0.24, 0.17, clampf(bg_opacity * 1.45, 0.0, 1.0))
		tree.modulate = Color(1.0, 0.596, 0.122, 0.3)
	else:
		bg.self_modulate = Color(1.04, 1.04, 1.02)
	if l == 1:
		var g: Gradient = (glass.texture as GradientTexture2D).gradient
		g.set_color(0, Color(0, 0, 0, clampf(bg_opacity * 0.7, 0.0, 1.0)))
		g.set_color(1, Color(0, 0, 0, clampf(bg_opacity * 1.15, 0.0, 1.0)))
		tree.modulate = Color(0.859, 0.839, 0.761, 0.26)
	var dark: = l != 0
	for v in [log_view, name_label]:
		(v as RichTextLabel).add_theme_color_override("default_color", Color(1, 1, 1) if dark else Color(0, 0, 0))
		(v as RichTextLabel).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1 if dark else 0))
		(v as RichTextLabel).add_theme_constant_override("shadow_offset_x", 1)
		(v as RichTextLabel).add_theme_constant_override("shadow_offset_y", 1)
	input_rule.color = Color("5a4c34", 0.8) if dark else Color(0.32, 0.29, 0.22, 0.65)
	_prompt_box.bg_color = Color(0, 0, 0, 0.6) if dark else Color(0.83, 0.77, 0.63, 1.0)
	prompt_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1 if dark else 0))
	for n in [track, thumb] + arrows:
		(n as CanvasItem).modulate.a = 0.8 if dark else 1.0
	for i in tab_holders.size():
		_tab_face(i, open and TABS[i][0] == selected_channel)
	if clock_glass != null:
		var a: = _look_alpha(l)
		for pair in [[clock_face, clock_glass], [fx_face, fx_glass]]:
			var face: NinePatchRect = pair[0]
			var pane: Panel = pair[1]
			if face == null:
				continue
			face.visible = l != 1
			face.self_modulate = Color(0.85, 0.6, 0.5, a) if l == 2 else Color(1, 1, 1)
			pane.visible = l == 1
			var cs: = pane.get_theme_stylebox("panel") as StyleBoxFlat
			cs.bg_color = Color(0.38, 0.06, 0.04, a)
			cs.border_color = Color("5a1a14", maxf(a, 0.5))
	if input.visible and open:
		input.add_theme_color_override("font_color", Color.WHITE if dark else Color.BLACK)
		input.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.45) if dark else Color(0, 0, 0, 0.45))
	set_player_name(player_name)



func start_typing() -> void :
	if input.visible:
		return
	if levelup_box != null and levelup_box.visible:
		_close_levelup()
	input.text = ""
	_sent_at = -1
	_draft = ""

	var style: = input.get_theme_stylebox("normal") as StyleBoxFlat
	style.bg_color = Color(0, 0, 0, 0) if open else Color(0, 0, 0, 0.72)
	style.set_border_width_all(0 if open else 1)
	style.content_margin_left = 0 if open else 5
	var on_parchment: = open and not see_through()
	input.add_theme_color_override("font_color", Color.BLACK if on_parchment else Color.WHITE)
	input.add_theme_color_override("font_placeholder_color", Color(0, 0, 0, 0.45) if on_parchment else Color(1, 1, 1, 0.45))
	input.visible = true
	name_label.visible = false
	input.grab_focus()



func _walk_sent(step: int) -> void :
	if _sent.is_empty() or (_sent_at == -1 and step > 0):
		return
	if _sent_at == -1:
		_draft = input.text
		_sent_at = _sent.size() - 1
	else:
		_sent_at = maxi(_sent_at + step, 0)
		if _sent_at >= _sent.size():
			_sent_at = -1
	input.text = _draft if _sent_at == -1 else str(_sent[_sent_at])
	input.caret_column = input.text.length()
	emoji_list.dismiss()




func prompt(question: String, cb: Callable, max_len: = 80, value: = "") -> void :
	stop_typing()
	if not open:
		set_open(true)
	if question == "Enter amount:":
		if value == "" and _last_amount != "":
			value = _last_amount
		var inner: = cb
		cb = func(t: String) -> void :
			if t.strip_edges() != "":
				_last_amount = t.strip_edges()
			inner.call(t)
	_prompt_cb = cb
	input.max_length = max_len
	input.placeholder_text = ""
	prompt_label.text = ""
	prompt_label.append_text("[color=%s]%s[/color]" % ["#ffffff" if see_through() else "#000000", question.replace("[", "[lb]")])
	prompt_label.visible = true
	start_typing()
	if value != "":
		input.text = value.left(max_len)
		input.caret_column = input.text.length()
		if question == "Enter amount:":
			input.select_all()




func search(question: String, on_change: Callable, on_enter: Callable, max_len: = 40) -> void :
	prompt(question, on_enter, max_len)
	_search_cb = on_change
	for c in search_area.get_children():
		search_area.remove_child(c)
		c.queue_free()
	search_area.visible = true
	log_view.visible = false
	_apply_look()
	prompt_label.text = ""
	prompt_label.append_text("[color=#000000]%s[/color]" % question.replace("[", "[lb]"))


func stop_typing() -> void :
	_prompt_cb = Callable()
	if _search_cb.is_valid():
		_search_cb = Callable()
		search_area.visible = false
		log_view.visible = open
		_apply_look()
	if prompt_label != null:
		prompt_label.visible = false
	input.max_length = 500
	input.placeholder_text = _hint()
	if not input.visible:
		return
	input.visible = false
	_refresh_emoji_list()
	name_label.visible = open
	if input.has_focus():
		input.release_focus()


func is_typing() -> bool:
	return input != null and input.visible



func _refresh_emoji_list() -> void :
	emoji_list.refresh(input.visible and not _prompt_cb.is_valid() and emojis_on.is_valid() and bool(emojis_on.call()), 
		Vector2(9, INPUT_Y - 6.0), box_w - 18.0)



static func rank_texture(rank: int) -> Texture2D:
	if rank <= 0 or rank == 1:
		return null
	var file: String = RANK_BADGES.get(rank, "rank_tester.png")
	if not _rank_tex.has(file):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/" + file))
		_rank_tex[file] = ImageTexture.create_from_image(img) if img != null else null
	return _rank_tex[file]



static func rank_icon(tag: String) -> Texture2D:
	if not RANK_HELMS.has(tag):
		return null
	if not _helm_tex.has(tag):
		var img: = Bundle.image("res://assets/ui/items/%d.png" % RANK_HELMS[tag])
		if img == null:
			_helm_tex[tag] = null
		else:
			img.convert(Image.FORMAT_RGBA8)
			img = img.get_region(img.get_used_rect())
			img.resize(maxi(1, img.get_width() * RANK_ICON_H / img.get_height()), RANK_ICON_H, Image.INTERPOLATE_LANCZOS)
			_helm_tex[tag] = ImageTexture.create_from_image(img)
	return _helm_tex[tag]



func _add_rank_icon(view: RichTextLabel, tag: String) -> void :
	var tex: = rank_icon(tag)
	if tex != null:
		view.add_image(tex)
		view.append_text(" ")





func add_chat(who: String, rank: int, text: String, tag: = "", title: = "", channel: = "Public", nc: = 0) -> void :
	if shows(channel, who) < 2:
		return
	var safe: = text.replace("[", "[lb]")
	if emojis_on.is_valid() and emojis_on.call():
		safe = preload("res://emojis.gd").mark(safe)
	var who_safe: = who.replace("[", "[lb]")
	var called: = _norm(who) != _norm(player_name) and mentions(text, player_name)
	var ink_box: = "[color=%s]" % MENTION_BOX if called else INK
	var ink_game: = "[color=%s]" % MENTION_GAME if called else INK
	if called:
		mentioned.emit(who)


	var nf: = RankFx.name_rank(rank, nc)
	var tf: = RankFx.title_rank(title)
	var fx_box: Texture2D = null
	var fx_game: Texture2D = null
	if nf > 0 or tf > 0:
		var badge: = rank_texture(rank)
		var helm: = rank_icon(tag)
		fx_game = RankFx.piece(badge, helm, title, tf, who if nf > 0 else "", nf, false)
		fx_box = fx_game
	if fx_box != null and fx_game != null:
		var rest_box: = "[color=#000000]:[/color]" if nf > 0 else " " + _name_mark(who_safe, rank, nc, true)
		var rest_game: = "[color=#ffffff]:[/color]" if nf > 0 else " " + _name_mark(who_safe, rank, nc, false)
		var game_bb: = "%s %s%s[/color]" % [rest_game, ink_game, safe]
		_record(channel, "%s %s%s[/color]" % [rest_box, ink_box, safe], game_bb, rank, tag, "", fx_box)
		_recent.append([game_bb, Time.get_ticks_msec(), rank, tag, channel, "", fx_game])
	else:
		var game_line: = "%s%s %s%s[/color]" % [_title_mark(title, false), _name_mark(who_safe, rank, nc, false), ink_game, safe]
		_record(channel, "%s%s %s%s[/color]" % [_title_mark(title, true), _name_mark(who_safe, rank, nc, true), ink_box, safe], game_line, rank, tag)
		_recent.append([game_line, Time.get_ticks_msec(), rank, tag, channel])
	if _recent.size() > 20:
		_recent.pop_front()
	if not open:
		_refresh_float()





func _name_mark(who_safe: String, rank: int, nc: int, on_box: bool) -> String:
	var staff: Dictionary = STAFF_NAME_BOX if on_box else STAFF_NAME_GAME
	var plain: = "#000000" if on_box else "#ffffff"
	if staff.has(nc):
		return "[color=%s]%s:[/color]" % [staff[nc], who_safe]
	if nc == 1:
		return "[color=%s]%s:[/color]" % [plain, who_safe]
	var bb: = Supporter.name_bb(who_safe + ":", nc, on_box)
	if bb != "":
		return bb
	return "[color=%s]%s:[/color]" % [staff.get(rank, plain), who_safe]



func _title_mark(title: String, on_box: bool) -> String:
	if title == "":
		return ""
	var b: = Supporter.title_badge(title) if not Supporter.plain else 0
	var col: String = ((Supporter.BOX if on_box else Supporter.GAME) as Dictionary).get(b, "#8a6410" if on_box else "#ffdf00")
	if not Supporter.plain:
		col = String(((Supporter.CUSTOM_BOX if on_box else Supporter.CUSTOM_GAME) as Dictionary).get(title, col))
	return "[color=%s][lb]%s[rb][/color] " % [col, title.replace("[", "[lb]")]





func _row_click(view: RichTextLabel, rows: Array, ev: InputEvent) -> void :
	if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
		return
	var link: = _row_link(view, rows, ev.position.y)
	if link != "":
		view.accept_event()
		_on_meta(link)



func _row_link(view: RichTextLabel, rows: Array, at: float) -> String:
	var y: float = at + (view.get_v_scroll_bar().value if view.scroll_active else 0.0)
	if y < 0.0 or y > view.get_content_height():
		return ""
	for i in range(mini(rows.size(), view.get_paragraph_count()) - 1, -1, -1):
		if y >= view.get_paragraph_offset(i):
			return String(rows[i])
	return ""



func _on_meta(meta) -> void :
	var m: = str(meta)
	if m.begins_with("trade:"):
		trade_clicked.emit(m.substr(6))



func touch_typing() -> void :
	touch = true
	input.placeholder_text = _hint()
	for v: RichTextLabel in [log_view, name_label]:
		v.mouse_filter = Control.MOUSE_FILTER_STOP
		v.gui_input.connect(_tap.bind(v))
	input.gui_input.connect(_tap_line)



func _tap(ev: InputEvent, v: RichTextLabel) -> void :
	if not ev is InputEventScreenTouch:
		return
	if ev.pressed:
		_tap_at = ev.position
		return
	var still: bool = _tap_at.distance_to(ev.position) < 14.0
	_tap_at = Vector2.INF
	if still and not (v == log_view and _row_link(log_view, _log_rows, ev.position.y) != ""):
		start_typing.call_deferred()



func _tap_line(ev: InputEvent) -> void :
	if ev is InputEventScreenTouch and not ev.pressed and is_typing() and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.virtual_keyboard_get_height() <= 0:
		DisplayServer.virtual_keyboard_show(input.text, input.get_global_rect(), DisplayServer.KEYBOARD_TYPE_DEFAULT, input.max_length, 
			input.caret_column, input.caret_column)


func _hint() -> String:
	return "Say something" if touch else "Say something (Enter sends, Esc cancels)"



func prompting() -> bool:
	return _prompt_cb.is_valid()


func _refresh_float() -> void :
	float_view.text = ""
	var now: = Time.get_ticks_msec()
	var shown: Array = _recent.filter( func(r): return now - int(r[1]) < 9000 and (selected_channel == "All" or r[4] == selected_channel)).slice(-6)

	_float_rows = shown.map( func(r): return String(r[5]) if r.size() > 5 else "")
	float_view.mouse_filter = Control.MOUSE_FILTER_STOP if _float_rows.any( func(m): return m != "") else Control.MOUSE_FILTER_IGNORE
	for i in shown.size():
		if i > 0:
			float_view.append_text("\n")
		var fx: Texture2D = shown[i][6] if shown[i].size() > 6 else null
		if fx != null:
			float_view.add_image(fx, fx.get_width(), fx.get_height() / 2)
		elif shown[i].size() > 2:
			var crown: = rank_texture(shown[i][2])
			if crown != null:
				float_view.add_image(crown)
				float_view.append_text(" ")
			_add_rank_icon(float_view, shown[i][3])
		preload("res://emojis.gd").append(float_view, inked(shown[i][0], shown[i][4], true))


func _sprite(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	_tex_cache[name] = t
	return t


func apply_scale() -> void :
	root.scale = Vector2(US.s, US.s)



func place(viewport_size: Vector2) -> void :
	apply_scale()
	var tabs_w: float = preload("res://tabs.gd").strip_width()
	var wanted: = (viewport_size.x - tabs_w - 12.0) / US.s
	var w: = clampf(wanted, 280.0, 519.0)
	if absf(w - box_w) > 0.5 and log_view != null:
		box_w = w
		_layout()
	position = preload("res://ui_layout.gd").pos("chat", home(viewport_size), block_size(), viewport_size)



func home(viewport_size: Vector2) -> Vector2:
	return Vector2(0, viewport_size.y - (BOX_H + BUTTON_H) * US.s)


func block_size() -> Vector2:
	return Vector2(box_w, BOX_H + BUTTON_H) * US.s


func set_player_name(n: String) -> void :
	player_name = n
	if name_label != null:
		name_label.text = ""
		name_label.append_text("%s: [color=%s]*[/color]" % [n, "#7fa0ff" if see_through() else "#0000ff"])



func select_channel(channel: String) -> void :
	if not channel in ["All", "Game", "Public", "Private", "Channel", "Clan", "Trade"]:
		return
	selected_channel = channel
	if channel == "Private":
		_pm_read()
	set_open(true)
	for i in TABS.size():
		_tab_face(i, TABS[i][0] == channel)
	_refresh_log()
	_refresh_float()



func _record(channel: String, bb: String, bb_game: String, rank: = 0, tag: = "", link: = "", fx: Texture2D = null, at: = 0) -> void :

	channel = channel.capitalize()
	if not channel in ["Game", "Public", "Private", "Channel", "Clan", "Trade"]:
		channel = "Public"
	_history.append({"channel": channel, "bb": bb, "bbg": bb_game, "stamp": _timestamp(), "rank": rank, "tag": tag, "link": link, "fx": fx, "at": at})

	var private: = channel == "Private"
	var alike: = _history.filter( func(e): return (e["channel"] == "Private") == private)
	var dropped: = 0
	if alike.size() > MAX_LINES:
		_history.remove_at(_history.find(alike[0]))
		dropped = 1 if selected_channel == "All" or alike[0]["channel"] == selected_channel else 0
	_refresh_log(true, dropped)




func _refresh_log(keep: = false, dropped: = 0) -> void :
	var bar: = log_view.get_v_scroll_bar()
	var held: = keep and _reading and log_view.is_visible_in_tree()
	var at: = bar.value - (log_view.get_line_offset(1) if dropped > 0 and _lines > 1 else 0.0)
	log_view.scroll_following = not held
	_rebuilding = true
	log_view.clear()
	_lines = 0
	_log_rows.clear()
	var dark: = see_through()
	for entry in _history:
		if selected_channel != "All" and entry["channel"] != selected_channel:
			continue
		if _lines > 0:
			log_view.append_text("\n")
		log_view.append_text("[color=%s]%s[/color]" % ["#ffffff" if dark else "#000000", entry["stamp"]])
		_log_rows.append(entry.get("link", ""))
		var fx: Texture2D = entry.get("fx")
		if fx != null:
			log_view.add_image(fx, fx.get_width(), fx.get_height() / 2)
		else:
			var crown: = rank_texture(entry["rank"])
			if crown != null:
				log_view.add_image(crown)
				log_view.append_text(" ")
			_add_rank_icon(log_view, entry["tag"])
		preload("res://emojis.gd").append(log_view, inked(entry["bbg"] if dark else entry["bb"], entry["channel"], dark))
		_lines += 1
	if held:
		log_view.get_content_height()
		bar.value = maxf(at, 0.0)
		( func(): bar.value = maxf(at, 0.0)).call_deferred()
	_rebuilding = false


func add_message(text: String, kind: = 0) -> void :
	var ink_box: = INK if kind == 0 else "[color=#7f007f]"
	var safe: = preload("res://ui_style.gd").tags_bb(text.replace("[", "[lb]"))
	var game_bb: = "%s%s[/color]" % [INK if kind == 0 else "[color=#d58cff]", safe]
	_record("Game", "%s%s[/color]" % [ink_box, safe], game_bb)
	_recent.append([game_bb, Time.get_ticks_msec(), 0, "", "Game"])
	if _recent.size() > 20:
		_recent.pop_front()
	if not open:
		_refresh_float()




func add_supporter_news(who: String, rank_name: String, badge: int) -> void :
	var safe: = who.replace("[", "[lb]")
	var tail: = " is now a %s supporter!" % rank_name.replace("[", "[lb]")
	var on_box: = "%s%s" % [Supporter.name_bb(safe, badge, true), Supporter.name_bb(tail, badge, true)]
	var on_game: = "%s%s" % [Supporter.name_bb(safe, badge, false), Supporter.name_bb(tail, badge, false)]
	if not Supporter.letters(badge, false).is_empty():
		on_box = Supporter.name_bb(safe, badge, true) + "[color=%s]%s[/color]" % [Supporter.BOX[badge], tail]
		on_game = Supporter.name_bb(safe, badge, false) + "[color=%s]%s[/color]" % [Supporter.GAME[badge], tail]
	var nf: = RankFx.name_rank(badge, badge) if badge >= 5 and badge <= 12 else 0
	var fx_game: Texture2D = RankFx.piece(rank_texture(badge), null, "", 0, who, nf, false) if nf > 0 else null
	var fx_box: Texture2D = fx_game
	if fx_box != null and fx_game != null:
		_record("Game", "[color=%s]%s[/color]" % [Supporter.BOX[badge], tail], "[color=%s]%s[/color]" % [Supporter.GAME[badge], tail], badge, "", "", fx_box)
		_recent.append(["[color=%s]%s[/color]" % [Supporter.GAME[badge], tail], Time.get_ticks_msec(), badge, "", "Game", "", fx_game])
	else:
		_record("Game", on_box, on_game, badge)
		_recent.append([on_game, Time.get_ticks_msec(), badge, "", "Game"])
	if _recent.size() > 20:
		_recent.pop_front()
	if not open:
		_refresh_float()




func _build_levelup() -> void :
	levelup_box = Control.new()
	levelup_box.mouse_filter = Control.MOUSE_FILTER_STOP
	levelup_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	levelup_box.visible = false
	var back: = NinePatchRect.new()
	back.texture = _sprite("chat_background")
	for side in ["left", "right", "top", "bottom"]:
		back.set("patch_margin_" + side, 9)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levelup_box.add_child(back)
	_lu_icon = TextureRect.new()
	_lu_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lu_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lu_icon.size = Vector2(56, 56)
	_lu_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levelup_box.add_child(_lu_icon)
	for colour in [Color(0, 0, 1), Color(0, 0, 0), Color(0, 0, 1)]:
		var l: = Label.new()
		var ls: = LabelSettings.new()
		ls.font = UiFont.get_font("p12")
		ls.font_size = CHAT_SIZE
		ls.font_color = colour
		l.label_settings = ls
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		levelup_box.add_child(l)
		_lu_lines.append(l)
	levelup_box.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_levelup())
	root.add_child(levelup_box)



func show_levelup(icon: Texture2D, first: String, second: String) -> void :
	if levelup_box == null:
		return
	_lu_icon.texture = icon
	(_lu_lines[0] as Label).text = first
	(_lu_lines[1] as Label).text = second
	(_lu_lines[2] as Label).text = "Click here to continue"
	if not levelup_box.visible:
		_lu_was_open = open
	if not open:
		set_open(true)
	levelup_box.size = Vector2(box_w, BOX_H)
	_layout()
	levelup_box.visible = true




func _input(event: InputEvent) -> void :
	if (event is InputEventMouseMotion and not event.relative.is_zero_approx()) or event is InputEventScreenDrag\
	or ((event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton) and event.pressed)\
	or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pm_back()
	if levelup_box == null or not levelup_box.visible:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode not in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]) or (event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE])
	if pressed:
		dismiss_levelup()


func dismiss_levelup() -> void :
	if levelup_box != null and levelup_box.visible:
		_close_levelup()


func _close_levelup() -> void :
	levelup_box.visible = false
	if not _lu_was_open:
		set_open(false)




func add_private(dir: String, who: String, rank: int, text: String) -> void :
	var head: = ("From " if dir == "from" else "To ") + who.replace("[", "[lb]")
	var safe: = text.replace("[", "[lb]")
	var pm: Array = RANK_PM_BADGES.get(rank, RANK_PM_BADGES[3]) if rank > 1 else []
	var badge: String = "" if pm.is_empty() else "[color=%s][lb]%s[rb][/color] " % [pm[1], pm[0]]
	if dir == "from" and rank >= 4 and rank <= 12 and not pm.is_empty() and Supporter.effects:
		var fx_game: Texture2D = RankFx.piece(null, null, String(pm[0]), RankFx.FOUNDER if rank == 4 else rank - 4, "", 0, false)
		var fx_box: Texture2D = fx_game
		if fx_box != null and fx_game != null:
			_add_pm_line(" %s: %s" % [head, safe], true, fx_box, fx_game)
			return
	_add_pm_line("%s%s: %s" % [badge if dir == "from" else "", head, safe], dir == "from")



func add_trade_request(who: String) -> void :
	if shows("Trade", who) < 2:
		return
	var safe: = who.replace("[", "[lb]")
	var game_bb: = "[url=trade:%s]%s%s wishes to trade with you.[/color][/url]" % [who, INK, safe]
	_record("Trade", game_bb, game_bb, 0, "", "trade:" + who)
	_recent.append([game_bb, Time.get_ticks_msec(), 0, "", "Trade", "trade:" + who])
	if _recent.size() > 20:
		_recent.pop_front()
	if not open:
		_refresh_float()



func add_pm_note(text: String) -> void :
	_add_pm_line(text.replace("[", "[lb]"), false, null, null, true)



func _add_pm_line(bb: String, incoming: = false, fx_box: Texture2D = null, fx_game: Texture2D = null, note: = false) -> void :
	var at: = PM_WAITING if incoming else Time.get_ticks_msec()
	var line: = "%s%s[/color]" % [INK, bb]
	_record("Private", line, line, 0, "", "", fx_box, at)
	_pm.append([bb, at, fx_game, note])
	if _pm.size() > PM_LINES:
		var notes: = _pm.filter( func(r): return r[3])
		_pm.remove_at(0 if notes.is_empty() else _pm.find(notes[0]))
	if incoming:
		_pm_unread = true
		_pm_wait = true
	_refresh_pm()



func _pm_back() -> void :
	if _pm_unread and open and selected_channel == "Private":
		_pm_read()
	if not _pm_wait:
		return
	_pm_wait = false
	var now: = Time.get_ticks_msec()
	for r in _pm:
		if r[1] == PM_WAITING:
			r[1] = now
	for e in _history:
		if e["at"] == PM_WAITING:
			e["at"] = now


func _pm_read() -> void :
	_pm_unread = false
	_flash_pm()



func _flash_pm() -> void :
	var on: = _pm_unread and (Time.get_ticks_msec() / PM_FLASH_MS) % 2 == 0
	if on != _pm_flash:
		_pm_flash = on
		_tab_face(PM_TAB, open and selected_channel == "Private")



func _expire_private() -> void :
	var now: = Time.get_ticks_msec()
	var kept: = _history.filter( func(e): return e["channel"] != "Private" or e["at"] == PM_WAITING or now - int(e["at"]) < PM_HISTORY_MS)
	if kept.size() == _history.size():
		return
	_history = kept
	if not _history.any( func(e): return e["channel"] == "Private"):
		_pm_read()
	_refresh_log(true)


func _refresh_pm() -> void :
	var now: = Time.get_ticks_msec()
	_pm = _pm.filter( func(r): return r[1] == PM_WAITING or now - int(r[1]) < (PM_NOTE_MS if r[3] else PM_MS))
	pm_view.text = ""

	for i in _pm.size():
		if i > 0:
			pm_view.append_text("\n")
		var fx: Texture2D = _pm[i][2]
		if fx != null:
			pm_view.add_image(fx, fx.get_width(), fx.get_height() / 2)
		pm_view.append_text(inked("%s%s[/color]" % [INK, String(_pm[i][0])], "Private", true))
	pm_view.visible = not _pm.is_empty()
	pm_view.size.y = 0.0
	_position_pm()



func _build_pace() -> void :
	_pace = Panel.new()
	_pace.name = "MovementMode"
	_pace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pace.size = Vector2(26, 26)
	_pace.hide()
	var plate: = StyleBoxFlat.new()
	plate.bg_color = Color("211b15eb")
	plate.border_color = Color("998363")
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(6)
	_pace.add_theme_stylebox_override("panel", plate)
	_boot = TextureRect.new()
	_boot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boot.position = Vector2(3, 3)
	_boot.size = Vector2(20, 20)
	_boot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pace.add_child(_boot)
	root.add_child(_pace)


func show_controller_pace(on: bool) -> void :
	_controller_active = on
	if _pace != null:
		_update_pace()


func _update_pace() -> void :
	_pace.visible = _controller_active and is_instance_valid(movement_player) and not movement_player.swimming
	if not _pace.visible:
		return
	var walking: bool = movement_player.requested_walking()
	if _boot.texture == null or walking != _walking:
		_walking = walking
		_boot.texture = _sprite("orb_icon_2" if walking else "orb_icon_3")
	var top: = pm_view.position.y if pm_view.visible else 0.0
	_pace.position = Vector2(5, top - _pace.size.y - 4.0)

	if _pace.get_global_rect().position.y < 0.0:
		_pace.position = Vector2(box_w + 4.0, 0.0)
		if _pace.get_global_rect().end.x > get_viewport_rect().size.x:
			_pace.position.x = - _pace.size.x - 4.0


func _position_pm() -> void :
	pm_view.position = Vector2(6, - pm_view.size.y - 4.0)



func shows(channel: String, who: String) -> int:
	if _norm(who) == _norm(player_name):
		return 2
	match str(filters.get(channel, "On")):
		"Off":
			return 0
		"Hide":
			return 1
		"Friends":
			return 2 if is_friend.is_valid() and bool(is_friend.call(who)) else 0
	return 2



static func mentions(text: String, me: String) -> bool:
	var t: = text.to_lower().replace("_", " ")
	var tag: = "@" + _norm(me)
	var at: = t.find(tag) if tag.length() > 1 else -1
	while at >= 0:
		var next: = t.substr(at + tag.length(), 1)
		if next == "" or not (next.is_valid_int() or next.to_upper() != next.to_lower()):
			return true
		at = t.find(tag, at + 1)
	return false


static func _norm(n: String) -> String:
	return n.to_lower().replace("_", " ").strip_edges()



func _tab_menu(tab: String) -> void :
	var opts: Array = [["Show all", "on"], ["Show friends", "friends"], ["Show none", "off"]] if tab == "Private" else FILTER_OPTIONS.get(tab, [])
	if opts.is_empty():
		return
	if not menu.is_valid():
		if tab == "Private":
			pm_status.emit({"On": "friends", "Friends": "off"}.get(private_status, "on"))
		else:
			var at: int = opts.map( func(o): return o[1]).find(filters[tab])
			set_filter(tab, opts[(at + 1) % opts.size()][1])
		return
	menu.call(opts.map( func(o): return [o[0], "", ( func(): pm_status.emit(o[1])) if tab == "Private" else ( func(): set_filter(tab, o[1]))]))


func set_filter(tab: String, status: String) -> void :
	if not filters.has(tab):
		return
	filters[tab] = status
	var cf: = ConfigFile.new()
	for k in filters:
		cf.set_value("filters", k, filters[k])
	cf.save(FILTER_PATH)
	_layout()


func load_filters() -> void :
	var cf: = ConfigFile.new()
	if cf.load(FILTER_PATH) != OK:
		return
	for k in filters:
		var v: = str(cf.get_value("filters", k, "On"))
		if FILTER_OPTIONS[k].any( func(o): return o[1] == v):
			filters[k] = v



func set_private_status(pc: int) -> void :
	private_status = ["On", "Friends", "Off"][clampi(pc, 0, 2)]
	_layout()



func _timestamp() -> String:
	var time: = Time.get_time_dict_from_system()
	return "[lb]%02d:%02d[rb] " % [time["hour"], time["minute"]]


func _process(_delta: float) -> void :
	if _controller_active and _pace != null:
		_update_pace()
	_refresh_emoji_list()
	if open:

		var bar: = log_view.get_v_scroll_bar()
		var scrollable: = bar.max_value - bar.page
		thumb.visible = scrollable > 1.0
		if thumb.visible:
			var th: = maxf(track.size.y * bar.page / bar.max_value, 14.0)
			thumb.size = Vector2(track.size.x, th)
			thumb.position = Vector2(track.position.x, track.position.y + (track.size.y - th) * clampf(bar.value / scrollable, 0.0, 1.0))
	elif Engine.get_process_frames() % 20 == 0:
		_refresh_float()
	if Engine.get_process_frames() % 20 == 0:
		if not _pm.is_empty():
			_refresh_pm()
		_expire_private()
	_flash_pm()
	var secs: = (Time.get_ticks_msec() - _started) / 1000
	timer_label.text = ("%02d:%02d" % [secs / 3600, (secs / 60) % 60]) if timer_short else "%02d:%02d:%02d" % [secs / 3600, (secs / 60) % 60, secs % 60]
