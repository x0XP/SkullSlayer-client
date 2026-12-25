extends CanvasLayer



















signal logout_requested
signal quit_requested
signal help_requested
signal closed
signal support_requested
signal perks_requested
signal store_requested
signal hiscores_requested
signal achievements_requested
signal collection_log_requested

const MainMenu: = preload("res://main_menu.gd")
const UiFont: = preload("res://ui_font.gd")
const UiStyle: = preload("res://ui_style.gd")
const Binds: = preload("res://binds.gd")
const Polished: = preload("res://polished_ui.gd")
const Classic: = preload("res://osrs_window.gd")
const Store: = preload("res://cosmetics_ui.gd")
const AchUi: = preload("res://achievements_ui.gd")
const RankFx: = preload("res://rank_fx.gd")
const Chat: = preload("res://chat.gd")

const OLD_PAGES: = {"controls": "keybinds", "sound": "audio", "mods": "plugins", "graphics": "graphics"}

const NAV: = [
	["play", "Resume", "Back to the game", "play"], 
	["settings", "Settings", "Graphics, sound, keys", "settings"], 
	["hiscores", "Hiscores", "Ranks and records", "leaderboards"], 
	["achievements", "Achievements", "Points and titles", "item:1141"], 
	["clog", "Collection log", "Uniques you have found", "item:22711"], 
	["help", "How to play", "And what's new", "help"], 
	["support", "Donate", "Ranks and bonds", "leaderboards"], 
	["perks", "My Perks", "Looks and badge", "practice"], 
	["store", "Store", "Cosmetics for tokens", "store"], 
	["party", "Leave party", "Back to playing solo", "exit"], 
]
const FOOT: = [["exit", "Log out", "exit"], ["power", "Exit game", "power"]]


const Settings: = preload("res://settings_ui.gd")
const W: = 640.0
const PANE: = Rect2(15, 45, 260, 219)
const W_LARGE: = 740.0
const PANE_LARGE_W: = 300.0
const GAP: = 8.0
const ROW_GAP: = 4.0
const BLUR_SHADER: = "\r\nshader_type canvas_item;\r\n// The game behind the Esc menu: its picture a few mip levels down (cheap: one copy of the screen), five taps to soften the steps, a light dim.\r\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;\r\nuniform float lod = 3.0;\r\nuniform vec4 dim : source_color = vec4(0.024, 0.024, 0.02, 0.47);\r\nvoid fragment() {\r\n\tvec2 d = SCREEN_PIXEL_SIZE * exp2(lod) * 0.6;\r\n\tvec3 c = textureLod(screen_tex, SCREEN_UV, lod).rgb * 0.36;\r\n\tc += textureLod(screen_tex, SCREEN_UV + vec2(d.x, d.y), lod).rgb * 0.16;\r\n\tc += textureLod(screen_tex, SCREEN_UV + vec2(-d.x, d.y), lod).rgb * 0.16;\r\n\tc += textureLod(screen_tex, SCREEN_UV + vec2(d.x, -d.y), lod).rgb * 0.16;\r\n\tc += textureLod(screen_tex, SCREEN_UV + vec2(-d.x, -d.y), lod).rgb * 0.16;\r\n\tCOLOR = vec4(mix(c, dim.rgb, dim.a), 1.0);\r\n}\r\n"
















var main: Node
var side: Control
var open_immersive_skilling: Callable
var open_loot_tracker: Callable
var hotkeys: Node
var duel_ui: Node
var is_admin: Callable
var settings_only: = false
var from_menu: = false
var settings_win: Control
var login_ms: = -1
var me: = {}
var labels: Array = []
var _root: Control
var _blur: ColorRect
var _win: Control
var _nav: = {}
var _session: Label
var _secs: = -1
var _bp: = 16
var _pp: = 16
var _w: = W
var _pane: = PANE
var _built_sig: = ""
static var _rule_tex: Texture2D
static var _item_tex_cache: = {}


func _ready() -> void :
	layer = 110
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = Theme.new()
	add_child(_root)
	_blur = ColorRect.new()
	var sh: = Shader.new()
	sh.code = BLUR_SHADER
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	_blur.material = mat
	_blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blur.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_blur)
	_win = Control.new()
	_win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_win)
	settings_win = Settings.new()
	settings_win.menu = self
	_root.add_child(settings_win)
	settings_win.closed.connect(close)
	settings_win.back_requested.connect(_show_buttons)
	get_viewport().size_changed.connect(_layout)
	_build()


func is_open() -> bool:
	return visible



func open(tab: = "") -> void :
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if tab != "":
		_open_settings(tab, true)
	_ask()
	if _sig() != _built_sig:
		_build()
	_layout()



func open_settings(tab: = "graphics") -> void :
	settings_only = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_open_settings(tab, false)
	_layout()



func open_from_menu() -> void :
	from_menu = true
	layer = 125
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_open_settings("graphics", false)
	_layout()


func _open_settings(tab: String, with_back: bool) -> void :
	settings_win.is_admin = is_admin
	settings_win.open(OLD_PAGES.get(tab, tab), with_back)


func pad_scope() -> Control:
	if not visible:
		return null
	return settings_win if settings_win.visible else _win


func pad_first() -> Control:
	return _nav.get("play") if visible and _win.visible else null


func back() -> void :
	if settings_win.visible and settings_win.back_shown:
		settings_win.close(false)
		_show_buttons()
	else:
		close()


func close() -> void :
	if not visible:
		return
	settings_win.close(false)
	from_menu = false
	settings_only = false
	layer = 110
	visible = false
	var f: = get_viewport().gui_get_focus_owner()
	if f != null:
		f.release_focus()
	closed.emit()


func _on_nav(kind: String) -> void :
	match kind:
		"play":
			close()
		"settings":
			_open_settings("", true)
			_layout()
		"exit":
			close()
			logout_requested.emit()
		"power":
			quit_requested.emit()
		"hiscores":
			close()
			hiscores_requested.emit()
		"achievements":
			close()
			achievements_requested.emit()
		"clog":
			close()
			collection_log_requested.emit()
		"help":
			close()
			help_requested.emit()
		"party":
			close()
			if duel_ui != null:
				duel_ui.leave_party()
		"support":
			close()
			support_requested.emit()
		"perks":
			close()
			perks_requested.emit()
		"store":
			close()
			store_requested.emit()





func _ask() -> void :
	if main != null and bool(main.get("online")) and main.get("net") != null:
		main.net.send_line("me")



func on_me(msg: Dictionary) -> void :
	me = msg
	if _sig() == _built_sig:
		return
	_build()
	_layout()



func _sig() -> String:
	var party: bool = duel_ui != null and duel_ui.in_party()
	return "%s|%s|%s|%s|%s|%s" % [str(me), _total_level(), _total_xp(), UiFont.large, party, str(main.get("player_name")) if main != null else ""]



func prepare() -> void :
	_ask()





func _build() -> void :
	for c in _win.get_children():
		_win.remove_child(c)
		c.queue_free()
	_built_sig = _sig()
	_nav.clear()
	labels.clear()
	_session = null
	_secs = -1
	_bp = 20 if UiFont.large else 16
	_pp = 20 if UiFont.large else 16
	_w = W_LARGE if UiFont.large else W
	_pane = Rect2(PANE.position, Vector2(PANE_LARGE_W if UiFont.large else PANE.size.x, PANE.size.y))
	var rx: = _pane.end.x + 11.0
	var step: = float(_pp + 8)

	var strip_h: = float(_bp + 12)
	var rule1: = _pane.position.y + 3.0 + strip_h + 2.0
	var fy: = rule1 + 12.0

	var inner: = _pane.size.x - 24.0
	var p12: = UiFont.get_scaled("p12")
	var place: = _place()
	var place_lines: Array = []
	if p12.get_string_size("Location", HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x + 8.0 + p12.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x > inner:
		place_lines = _wrap(place, inner, _pp)
	var ay: = fy + (4 + place_lines.size()) * step + 3.0
	var hy: = ay + 5.0 + _pp + 6.0
	var tag_h: = float(_bp + 3)
	var by: = hy + 1.0 + tag_h + 5.0
	var pane_end: = maxf(_pane.end.y, by + 10.0 + _pp + 2.0 + 10.0)

	var rows: Array = []
	for d in NAV:
		if d[0] == "party" and not (duel_ui != null and duel_ui.in_party()):
			continue
		rows.append(d)
	var rh: = maxf(31.0, float(_bp + 15))
	var extra: = maxf(0.0, _pane.position.y + rh * rows.size() + ROW_GAP * (rows.size() - 1) - pane_end)
	pane_end += extra
	ay += extra
	hy += extra
	by += extra
	var foot_y: = pane_end + 9.0
	var foot_h: = maxf(52.0, float(_bp + _pp) + 24.0)
	var size: = Vector2(_w, foot_y + foot_h)
	_win.size = size
	_win.set_meta("design_size", size)
	Polished.frame(_win, size, "Skull Slayer", close, foot_y)

	var pane: = Panel.new()
	pane.position = _pane.position
	pane.size = Vector2(_pane.size.x, pane_end - _pane.position.y)
	pane.add_theme_stylebox_override("panel", Polished.box(false, true))
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(pane)
	var strip: = ColorRect.new()
	strip.color = Color(0.36, 0.31, 0.24, 0.42)
	strip.position = _pane.position + Vector2(3, 3)
	strip.size = Vector2(_pane.size.x - 6.0, strip_h)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(strip)
	_name_strip(Rect2(strip.position, strip.size))
	_rule(Rect2(_pane.position.x + 8.0, rule1, _pane.size.x - 16.0, 2.0))
	var facts: = [["Location", "" if not place_lines.is_empty() else place], ["Session time", _session_text()], ["Total level", _total_level()], ["Total XP", _total_xp()]]
	var y: = fy
	for i in facts.size():
		var k: = _text(String(facts[i][0]), Rect2(_pane.position.x + 12.0, y, 0, _pp + 2.0), UiStyle.MUTED, "p12", _pp)
		var kx: = _pane.position.x + 12.0 + k.size.x + 8.0
		var v: = _text(String(facts[i][1]), Rect2(kx, y, _pane.end.x - 12.0 - kx, _pp + 2.0), UiStyle.TEXT, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
		if i == 1:
			_session = v
		y += step
		if i == 0:
			for line in place_lines:
				_text(String(line), Rect2(_pane.position.x + 12.0, y, inner, _pp + 2.0), UiStyle.TEXT, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
				y += step
	_rule(Rect2(_pane.position.x + 8.0, ay - 3.0, _pane.size.x - 16.0, 2.0))
	_text("Achievement rank", Rect2(_pane.position.x + 12.0, ay + 5.0, _pane.size.x - 24.0, _pp + 2.0), UiStyle.MUTED, "p12", _pp)
	_ach(hy, tag_h, by)

	var rw: = _w - _pane.position.x - rx
	var span: = pane_end - _pane.position.y
	var gap: = (span - rh * rows.size()) / maxf(rows.size() - 1, 1)
	for i in rows.size():
		var d: Array = rows[i]
		_plate(String(d[0]), String(d[1]), String(d[2]), String(d[3]), Rect2(rx, _pane.position.y + (rh + gap) * i, rw, rh))

	var fy2: = foot_y + 11.0
	var bh: = rh
	var bw: = 115.0
	for f in FOOT:
		bw = maxf(bw, ceilf(bh * 1.3 + UiFont.get_scaled("b12").get_string_size(String(f[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x + bh * 0.4))
	var bx: = _w - 17.0
	var by2: = foot_y + floorf((foot_h - 4.0 - bh) * 0.5)
	for f in [FOOT[1], FOOT[0]]:
		if f[0] == "power" and OS.has_feature("web"):
			continue
		bx -= bw
		var p: = _plate(String(f[0]), String(f[1]), "", String(f[2]), Rect2(bx, by2, bw, bh))
		p.red = f[0] == "power"
		bx -= 7.0
	var tok: = _tokens()
	var icon: = _icon(_item_tex(_token_id(maxi(tok, 0))), Rect2(18, fy2 - 1.0, 31, 28))
	icon.visible = tok >= 0
	var tx: = 52.0
	_text(("%s Skull Tokens" % Store.commas(tok)) if tok >= 0 else "Skull Tokens", Rect2(tx, fy2 - 1.0, bx - tx - 4.0, _bp + 2.0), UiStyle.HEAD, "b12", _bp)
	_text("Esc closes this menu", Rect2(tx, fy2 + _bp + 2.0, bx - tx - 4.0, _pp + 2.0), UiStyle.MUTED, "p12", _pp)




func _name_strip(r: Rect2) -> void :
	var who: = str(main.get("player_name")) if main != null else "You"
	var rank: = int(me.get("rank", 0))
	var nc: = int(me.get("nc", 0))
	var title: = str(me.get("title", ""))
	var tag: = str(me.get("tag", ""))
	var font: = UiFont.get_scaled("b12")
	var parts: Array = []
	var nf: = RankFx.name_rank(rank, nc)
	var tf: = RankFx.title_rank(title)
	var fx: Texture2D = RankFx.piece(Chat.rank_texture(rank), Chat.rank_icon(tag), title, tf, who if nf > 0 else "", nf, false, "b12") if nf > 0 or tf > 0 else null
	if fx != null:
		var t: = TextureRect.new()
		t.texture = fx
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.material = RankFx.material()
		t.size = Vector2(fx.get_width(), fx.get_height() / 2)
		parts.append([t, float(fx.get_width() - RankFx.PAD * 2)])
	else:
		for tex in [Chat.rank_texture(rank), Chat.rank_icon(tag)]:
			if tex != null:
				var b: = TextureRect.new()
				b.texture = tex
				b.size = Vector2(tex.get_width(), tex.get_height())
				parts.append([b, float(tex.get_width()) + 4.0])
		if title != "":
			parts.append([_text("[%s]" % title, Rect2(0, 0, 0, _bp + 2.0), preload("res://supporter_ranks.gd").title_colour(title, RankFx.TITLE_COLOUR), "b12", _bp, HORIZONTAL_ALIGNMENT_LEFT, null, false), 0.0])
	if fx == null or nf == 0:
		var staff: Dictionary = Chat.STAFF_NAME_GAME
		var col: = Color(staff[nc]) if staff.has(nc) else (Color.WHITE if nc == 1 else Color(staff.get(rank, "#ffffff")))
		if not staff.has(nc) and nc != 1:
			col = preload("res://supporter_ranks.gd").name_colour(nc, col)
		parts.append([_text(who, Rect2(0, 0, 0, _bp + 2.0), col, "b12", _bp, HORIZONTAL_ALIGNMENT_LEFT, null, false), 0.0])
	var total: = 0.0
	var space: = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x
	for p in parts:
		if p[1] == 0.0:
			p[1] = (p[0] as Control).size.x + space
		total += float(p[1])
	total -= space
	var x: = r.position.x + maxf(0.0, floorf((r.size.x - total) * 0.5))
	for p in parts:
		var c: Control = p[0]
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = Vector2(x - (RankFx.PAD if c.material != null else 0.0), r.position.y + floorf((r.size.y - c.size.y) * 0.5))
		if c.get_parent() == null:
			_win.add_child(c)
		x += float(p[1])



func _ach(hy: float, tag_h: float, by: float) -> void :
	var pts: = int(me.get("pts", side.get("ach_points_value") if side != null and side.get("ach_points_value") != null else 0))
	var idx: = 0
	for i in AchUi.RANKS.size():
		if pts >= int(AchUi.RANKS[i][1]):
			idx = i
	var r: Array = AchUi.RANKS[idx]
	_icon(_item_tex(int(AchUi.RANK_HELMS[idx])), Rect2(_pane.position.x + 12.0, hy, 36, 32))
	var tx: = _pane.position.x + 56.0
	var tw: = maxf(54.0, UiFont.get_scaled("b12").get_string_size(String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x + 14.0)
	var tag: = Control.new()
	tag.position = Vector2(tx, hy + 1.0)
	tag.size = Vector2(tw, tag_h)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.draw.connect( func():
		var n: = int(tag_h)
		for j in n:
			tag.draw_rect(Rect2(0, j, tw, 1), (r[2] as Color).lerp(r[3], float(j) / maxf(n - 1, 1)))
		tag.draw_rect(Rect2(Vector2.ZERO, tag.size), (r[3] as Color).darkened(0.6), false, 1.0))
	_win.add_child(tag)
	_text(String(r[0]), Rect2(0, 0, tw, tag_h), UiStyle.GOLD, "b12", _bp, HORIZONTAL_ALIGNMENT_CENTER, tag)
	var px: = tx + tw + 6.0
	_text("%s points" % Store.commas(pts), Rect2(px, hy + 1.0 + floorf((tag_h - _pp - 2.0) * 0.5), _pane.end.x - 12.0 - px, _pp + 2.0), UiStyle.TEXT, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
	var frac: = 1.0
	var line: = "The top rank"
	if idx + 1 < AchUi.RANKS.size():
		var lo: int = AchUi.RANKS[idx][1]
		var hi: int = AchUi.RANKS[idx + 1][1]
		frac = float(pts - lo) / float(hi - lo)
		line = "%s points to %s" % [Store.commas(hi - pts), AchUi.RANKS[idx + 1][0]]
	var bar: = Control.new()
	bar.position = Vector2(tx, by)
	bar.size = Vector2(_pane.end.x - 12.0 - tx, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect( func():
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), UiStyle.BG_SLOT)
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color("1d1913"), false, 1.0)
		bar.draw_rect(Rect2(1, 1, (bar.size.x - 2.0) * clampf(frac, 0.0, 1.0), bar.size.y - 2.0), r[2]))
	_win.add_child(bar)
	_text(line, Rect2(tx, by + 10.0, _pane.end.x - 12.0 - tx, _pp + 2.0), UiStyle.MUTED, "p12", _pp)


func _plate(kind: String, title: String, sub: String, icon: String, r: Rect2) -> MainMenu.Plate:
	var p: = MainMenu.Plate.new()
	p.polished = true
	p.kind = "sprite" if icon.begins_with("item:") else icon
	p.title = title
	p.sub = sub
	p.s = 0.5
	p.row_px = Vector2i(_bp, _pp)
	p.position = r.position
	p.size = r.size
	p.pressed.connect(_on_nav.bind(kind))
	_win.add_child(p)
	_nav[kind] = p
	var tex: = _item_tex(int(icon.trim_prefix("item:"))) if icon.begins_with("item:") else null
	if tex != null:
		var t: = TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var side: float = p.size.y * 0.62
		t.size = Vector2(side, side)
		t.position = Vector2(p.size.y * 0.62 - side * 0.5, (p.size.y - side) * 0.5).round()
		p.add_child(t)
	return p




func _place() -> String:
	return str(me.get("place", "...")) if not me.is_empty() else "..."


func _session_text() -> String:
	if login_ms < 0:
		return "..."
	var secs: = (Time.get_ticks_msec() - login_ms) / 1000
	if secs >= 3600:
		return "%d h %d m" % [secs / 3600, (secs % 3600) / 60]
	return "%d m %d s" % [secs / 60, secs % 60]


func _skills() -> Object:
	var s: Object = main.get("skills_ui") if main != null else null
	return s if s != null and bool(s.get("have_stats")) else null


func _total_level() -> String:
	var s: = _skills()
	if s == null:
		return "..."
	var t: = 0
	for v in s.get("bases"):
		t += int(v)
	return Store.commas(t)


func _total_xp() -> String:
	var s: = _skills()
	if s == null:
		return "..."
	var t: = 0
	for v in s.get("xps"):
		t += int(v)
	return Store.commas(t)



func _tokens() -> int:
	return int(me.get("tokens", -1))



func _token_id(n: int) -> int:
	var id: = Store.TOKENS_ID
	for pile in Store.TOKEN_PILES:
		if n >= int(pile[1]):
			id = int(pile[0])
	return id






func _text(text: String, r: Rect2, col: Color, kind: String, px: int, align: = HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null, add: = true) -> Label:
	var l: = Label.new()
	var ls: = LabelSettings.new()
	ls.font = UiFont.get_scaled(kind)
	ls.font_size = px
	ls.font_color = col
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("px", px)
	l.position = r.position
	l.size = Vector2(r.size.x if r.size.x > 0.0 else ceilf(ls.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 1.0, r.size.y)
	if add:
		(parent if parent != null else _win).add_child(l)
	labels.append(l)
	return l



func _wrap(text: String, width: float, px: int) -> Array:
	var f: = UiFont.get_scaled("p12")
	var out: Array = []
	var cur: = ""
	for word in text.split(" ", false):
		var t: = word if cur == "" else cur + " " + word
		if cur != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _icon(tex: Texture2D, r: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(t)
	return t


func _item_tex(id: int) -> Texture2D:
	if not _item_tex_cache.has(id):
		var img: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % id)
		_item_tex_cache[id] = ImageTexture.create_from_image(img) if img != null else null
	return _item_tex_cache[id]



func _rule(r: Rect2) -> void :
	if _rule_tex == null:
		_rule_tex = ImageTexture.create_from_image(preload("res://asset_bundle.gd").image("res://assets/ui/slayer/selector_reference.png"))
	var c: = Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect( func(): c.draw_texture_rect_region(_rule_tex, Rect2(Vector2.ZERO, c.size), Rect2(64, 845, 820, 8)))
	_win.add_child(c)



func _filter(px: int) -> CanvasItem.TextureFilter:
	var k: = _win.scale.x * px / 16.0
	return CanvasItem.TEXTURE_FILTER_NEAREST if absf(k - roundf(k)) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR



func _show_buttons() -> void :
	_build()
	_layout()






func _layout() -> void :
	if not visible:
		return
	var vp: = get_viewport().get_visible_rect().size
	(_blur.material as ShaderMaterial).set_shader_parameter("lod", 3.0 + log(maxf(vp.y, 270.0) / 1080.0) / log(2.0))
	var column: bool = not (settings_win.visible or from_menu or settings_only)
	_win.visible = column
	for kind in _nav:
		_nav[kind].visible = column
	if not column:
		return
	var size: Vector2 = _win.get_meta("design_size", Vector2(_w, 325))
	var s: = Settings.scale_at(vp)
	var room: = minf((vp.y - 48.0) / size.y, (vp.x - 16.0) / size.x)
	if s > room:
		s = room
	_win.scale = Vector2(s, s)
	Classic.place_draggable(_win, ((vp - size * s) * 0.5).round())
	for l in labels:
		if is_instance_valid(l):
			(l as Label).texture_filter = _filter(int(l.get_meta("px", 16)))
	for kind in _nav:
		var p: MainMenu.Plate = _nav[kind]
		p.texture_filter = _filter(_bp)
		p.sub_filter = _filter(_pp)


func _process(_delta: float) -> void :
	if not visible or _session == null or not _win.visible:
		return
	var secs: = (Time.get_ticks_msec() - login_ms) / 1000 if login_ms >= 0 else -1
	if secs != _secs:
		_secs = secs
		_session.text = _session_text()




func _val(key: String) -> Variant:
	return side.settings.get(key) if side != null else null



func _put(key: String, value: Variant) -> void :
	if side == null:
		return
	side.settings[key] = value
	side._refresh(key)
	side._save_settings()
	side.setting_changed.emit(key, value)






func _input(event: InputEvent) -> void :
	if not visible:
		return
	if settings_win.visible and settings_win.capture != "":
		var pad_wait: bool = str(settings_win.capture).begins_with("pad:")
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed and not pad_wait):
			get_viewport().set_input_as_handled()
			settings_win.take_capture(event)
		return
	if event is InputEventKey:
		if event.pressed and not event.echo and Binds.is_menu(event):
			back()
			get_viewport().set_input_as_handled()
		elif not ((get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)):
			get_viewport().set_input_as_handled()
