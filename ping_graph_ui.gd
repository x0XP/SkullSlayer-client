extends Control








signal command(line: String)
signal resized_box

const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const Boosts: = preload("res://boosts_ui.gd")
const MOD: = "mod_ping_graph"
const FIRST_ID: = 1000000
const CELLS: = 100
const EVERY: = [1.0, 2.0, 5.0]
const SIZES: = [Vector2(140, 34), Vector2(180, 44), Vector2(260, 80)]
const FONTS: = ["p12", "p11", "b12"]
const PAD: = 5.0
const GAP: = 12.0
enum {BOTH, TEXT, PING_ONLY, GRAPH}
enum {NONE, PING, LATENCY, MAX, MIN, AVG, UPDATE, UPDATE_MAX, FPS}
const NAMES: = ["Blank", "Ping", "Latency", "Max ping", "Min ping", "Average ping", "Update gap", "Max update gap", "FPS"]
const PREFIX: = ["", "Ping: ", "Latency: ", "Max: ", "Min: ", "Avg: ", "Gap: ", "Max gap: ", ""]
const CORNERS: = ["pg_tl", "pg_tr", "pg_bl", "pg_br"]

var side: Node
var pings: Array = []
var gaps: Array = []
var ping: = -1
var missed: = 0
var _live: = false
var _t: = 0.0
var _id: = FIRST_ID
var _sent: = {}
var _world_at: = 0
var _gap: = 0.0
var _k: = 0.0
var _box: = StyleBoxFlat.new()
var _back: Panel
var _graph: Control
var _labels: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_theme_stylebox_override("panel", _box)
	add_child(_back)
	_graph = Control.new()
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_graph)
	add_child(_graph)
	for i in 4:
		var l: = UiStyle.label("", "caption", Color.WHITE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_labels.append(l)
	if side != null:
		side.setting_changed.connect( func(k, _v):
			if str(k).begins_with("pg_") or k == MOD:
				refresh())
	refresh()


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults()[key]) if side != null else Mods.defaults()[key]


func _col(key: String) -> Color:
	return Color.from_string(str(_val(key)), Color.YELLOW)





func start(_msg: = {}) -> void :
	clear()
	_live = true



func clear() -> void :
	_live = false
	_forget()
	refresh()


func _forget() -> void :
	pings.clear()
	gaps.clear()
	_sent.clear()
	ping = -1
	missed = 0
	_gap = 0.0
	_world_at = 0
	_t = 0.0


func _process(delta: float) -> void :
	if not _live:
		return
	if not Mods.on(side, MOD):
		if visible or not pings.is_empty() or not _sent.is_empty():
			_forget()
			visible = false
		return
	_t -= delta
	if _t <= 0.0:
		_t = EVERY[clampi(int(_val("pg_every")), 0, EVERY.size() - 1)]
		sample(Time.get_ticks_usec())
	elif _k != US.overlay():
		refresh()



func sample(now: int) -> void :
	if not _sent.is_empty():
		missed += 1
		if bool(_val("pg_spikes")):
			_push(pings, -1)
		if _sent.size() > 20:
			_sent.erase(_sent.keys()[0])
	if _world_at != 0:
		_push(gaps, int(round(maxf(_gap, (now - _world_at) / 1000.0))))
		_gap = 0.0
	_id += 1
	_sent[_id] = now
	command.emit("ping %d" % _id)
	refresh()


func on_pong(m: Dictionary) -> void :
	var id: = int(m.get("id", 0))
	if not _sent.has(id):
		return
	ping = maxi(1, int(round((Time.get_ticks_usec() - int(_sent[id])) / 1000.0)))
	for k in _sent.keys():
		if k <= id:
			_sent.erase(k)
	missed = 0
	_push(pings, ping)
	refresh()


func on_world(_m: Dictionary) -> void :
	if not _live or not Mods.on(side, MOD):
		return
	var now: = Time.get_ticks_usec()
	if _world_at != 0:
		_gap = maxf(_gap, (now - _world_at) / 1000.0)
	_world_at = now


static func _push(a: Array, v: int) -> void :
	a.append(v)
	if a.size() > CELLS:
		a.pop_front()



static func stats(a: Array) -> Array:
	var lo: = -1
	var hi: = -1
	var sum: = 0
	var n: = 0
	for v in a:
		if v > 0:
			lo = v if lo < 0 else mini(lo, v)
			hi = maxi(hi, v)
			sum += v
			n += 1
	return [lo, hi, int(round(float(sum) / n)) if n > 0 else -1]




static func span(lo: int, hi: int, tight: bool) -> Vector2:
	if hi <= 0:
		return Vector2(0, 100)
	if tight:
		return Vector2(lo, hi) if hi > lo else Vector2(lo - 1, hi + 1)
	var step: = 50 if hi > 50 else 10
	var top: = int(ceil(float(hi) / step)) * step
	if top - hi <= 0.2 * top:
		top += step
	return Vector2(0, top)



func warning() -> bool:
	if missed > 0 and ping >= 0:
		return true
	var hold: = bool(_val("pg_warn_hold"))
	var p: int = stats(pings)[1] if hold else ping
	var g: int = stats(gaps)[1] if hold else _last_gap()
	return p > int(_val("pg_warn_ping")) or g > int(_val("pg_warn_gap"))


func _last_gap() -> int:
	return -1 if gaps.is_empty() else gaps[-1]




func _value(kind: int) -> int:
	match kind:
		PING, LATENCY:
			return -1 if missed >= maxi(1, int(_val("pg_limit"))) else ping
		MIN:
			return stats(pings)[0]
		MAX:
			return stats(pings)[1]
		AVG:
			return stats(pings)[2]
		UPDATE:
			return _last_gap()
		UPDATE_MAX:
			return stats(gaps)[1]
		FPS:
			return int(Engine.get_frames_per_second())
	return -1


func _text(kind: int, number: String) -> String:
	if kind == NONE:
		return ""
	if kind == FPS:
		return number + " FPS"
	return ("" if bool(_val("pg_simple")) else PREFIX[kind]) + (number if number == "-" else number + " ms")



func ping_colour(v: int) -> Color:
	if v < 0 or v > int(_val("pg_warn_ping")):
		return Boosts.DOWN
	return Boosts.UP if v <= int(_val("pg_good")) else Boosts.LOW


func box_size() -> Vector2:
	return size if size.x > 0.0 else SIZES[1] * US.overlay()



static func home(_vp: Vector2) -> Vector2:
	return Vector2(12.0 + 378.0 * US.overlay(), 10.0 + 44.0 * US.overlay())


func refresh() -> void :
	if _graph == null:
		return
	_k = US.overlay()
	var warn: = warning()
	visible = _live and Mods.on(side, MOD) and (warn or not bool(_val("pg_warn_only")))
	if not visible and size.x > 0.0:
		return
	var mode: = clampi(int(_val("pg_display")), 0, 3)
	var kinds: = [NONE, NONE, NONE, NONE]
	if mode == PING_ONLY:
		kinds[0] = PING
	elif mode != GRAPH:
		for i in 4:
			kinds[i] = clampi(int(_val(CORNERS[i])), 0, NAMES.size() - 1)

	var px: = UiStyle.size_of("caption", _k)
	var pad: = roundf(PAD * _k)
	var widths: = [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var l: Label = _labels[i]
		var kind: int = kinds[i]
		l.visible = kind != NONE
		if kind == NONE:
			continue
		var v: = _value(kind)
		l.text = _text(kind, "-" if v < 0 else str(v))
		UiStyle.apply_px(l, FONTS[clampi(int(_val("pg_font")), 0, FONTS.size() - 1)], px)
		var col: = _col("pg_text_col")
		if warn and bool(_val("pg_warn_text")):
			col = _col("pg_warn_col")
		elif int(_val("pg_by_ping")) > 0 and kind in [PING, LATENCY, MIN, MAX, AVG] and (v >= 0 or ping >= 0):
			col = ping_colour(v)
		l.add_theme_color_override("font_color", col)
		var wide: = _text(kind, "8".repeat(maxi(3, str(v).length())))
		widths[i] = ceilf(l.get_theme_font("font").get_string_size(wide, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + maxi(1, px / 16)
	var row: = float(px) + 2.0
	var top: = row if kinds[0] != NONE or kinds[1] != NONE else 0.0
	var bottom: = row if kinds[2] != NONE or kinds[3] != NONE else 0.0
	var need: = 0.0
	for r in [0, 2]:
		need = maxf(need, widths[r] + widths[r + 1] + (roundf(GAP * _k) if widths[r] > 0.0 and widths[r + 1] > 0.0 else 0.0))
	var has_graph: = mode == BOTH or mode == GRAPH
	_graph.visible = has_graph
	var area: Vector2 = (SIZES[clampi(int(_val("pg_size")), 0, SIZES.size() - 1)] * _k).round() if has_graph else Vector2.ZERO
	var edge: = 1.0 if has_graph and bool(_val("pg_margin")) else pad
	var w: = maxf(maxf(area.x, need + pad * 2.0), row)
	var up: = top + (2.0 if top > 0.0 else edge)
	var h: = up + (area.y if has_graph else 0.0) + bottom + (2.0 if bottom > 0.0 else edge)
	if not has_graph:
		up = 2.0
		h = maxf(top + bottom, row) + 4.0
	if has_graph:
		_graph.position = Vector2(edge, up)
		_graph.size = Vector2(w - edge * 2.0, area.y)
		_graph.queue_redraw()
	for i in 4:
		var l: Label = _labels[i]
		if l.visible:
			l.size = Vector2(widths[i], row)
			l.position = Vector2(pad if i % 2 == 0 else w - pad - widths[i], 1.0 if i < 2 else h - bottom - 1.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i % 2 == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var show_box: = bool(_val("pg_box"))
	var hot: = warn and bool(_val("pg_warn_box"))
	_box.bg_color = Color(Color(0.09, 0.08, 0.06).lerp(_col("pg_warn_col"), 0.18), 0.8) if hot else Color(0.09, 0.08, 0.06, 0.72)
	_box.border_color = _col("pg_warn_col") if hot else Color(0.32, 0.27, 0.18, 0.9)
	_box.set_border_width_all(1)
	_back.visible = show_box or hot
	_back.size = Vector2(w, h)
	if size != Vector2(w, h):
		size = Vector2(w, h)
		resized_box.emit()



func _draw_graph() -> void :
	var sz: = _graph.size
	if bool(_val("pg_graph_box")):
		_graph.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.0, 0.0, 0.0, 0.45))
		_graph.draw_rect(Rect2(Vector2(0.5, 0.5), sz - Vector2.ONE), Color(0.32, 0.27, 0.18, 0.9), false, 1.0)
	var data: Array = gaps if bool(_val("pg_updates")) else pings
	if data.size() < 2:
		return
	var st: = stats(data)
	var sp: = span(st[0], st[1], bool(_val("pg_range")))
	var line: = maxf(1.0, roundf(_k))
	var inner: = Rect2(Vector2.ONE * (1.0 + line * 0.5), sz - Vector2.ONE * (2.0 + line))
	var pts: = PackedVector2Array()
	for i in data.size():
		var v: float = data[i] if data[i] > 0 else sp.y
		pts.append(inner.position + Vector2(inner.size.x * float(CELLS - data.size() + i) / (CELLS - 1), 
			inner.size.y * (1.0 - (v - sp.x) / (sp.y - sp.x))))
	if line < 2.0:
		line = -1.0
	if warning() and bool(_val("pg_warn_line")):
		_graph.draw_polyline(pts, _col("pg_warn_col"), line)
	elif int(_val("pg_by_ping")) == 2 and not bool(_val("pg_updates")):
		var cols: = PackedColorArray()
		for i in data.size() - 1:
			cols.append(ping_colour(data[i + 1]))
		for i in cols.size():
			_graph.draw_line(pts[i], pts[i + 1], cols[i], line)
	else:
		_graph.draw_polyline(pts, _col("pg_line_col"), line)
