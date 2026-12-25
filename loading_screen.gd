extends CanvasLayer










const UiStyle: = preload("res://ui_style.gd")

const GIVE_UP: = 20.0
const WEB_GIVE_UP: = 120.0
const ARRIVAL_GIVE_UP: = 12.0
const WEB_SLOW: = 10.0
const QUIET: = 0.4
const SMOOTH: = 0.5
const SMOOTH_MS: = 40.0
const NEAR: = 64.0
const PLAIN_FADE: = 1.2
const FADE: = 0.25
const BAR: = Vector2(400, 36)
const MONITORS: = [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, 
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var main: Node
var active: = false
var _arrival: = false
var _arrival_key: = Vector2i.ZERO

var _t: = 0.0
var _fade: = 0.0
var _plain: = false
var _fade_len: = FADE
var _into: = true
var _plain_min: = 0.4
var _squares_max: = 0
var _squares_at: = -1.0
var _shaders_at: = -1.0
var _smooth_at: = -1.0
var _compiles: = -1
var _compiles0: = 0
var _quiet: = 0.0
var _smooth: = 0.0
var _worst: = 0.0
var _shown: = 0.0

var _back: ColorRect
var _title: Label
var _rim: ColorRect
var _well: ColorRect
var _fill: ColorRect
var _pct: Label


func _ready() -> void :
	layer = 126
	_back = ColorRect.new()
	_back.color = UiStyle.BG_WINDOW
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_back)
	_title = Label.new()
	_title.text = "Loading - please wait."
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_rim = ColorRect.new()
	_rim.color = Color.BLACK
	add_child(_rim)
	_well = ColorRect.new()
	_well.color = UiStyle.BG_SLOT
	add_child(_well)
	_fill = ColorRect.new()
	_fill.color = UiStyle.CRIMSON
	add_child(_fill)
	_pct = Label.new()
	_pct.add_theme_color_override("font_color", Color.WHITE)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_pct)
	visible = false
	get_viewport().size_changed.connect(_layout)




func arrive(key: Vector2i, title: = "", plain: = false, into: = true) -> void :
	start()
	_arrival = true
	_arrival_key = key
	if title != "":
		_title.text = title
	if plain:
		_plain = true
		_into = into
		_plain_min = 0.4 if into else 0.8
		_fade_len = PLAIN_FADE
		_back.color = Color.BLACK
		for c in [_title, _rim, _well, _fill, _pct]:
			(c as CanvasItem).visible = false



func start() -> void :
	_arrival = false
	_plain = false
	_fade_len = FADE
	_back.color = UiStyle.BG_WINDOW
	for c in [_title, _rim, _well, _fill, _pct]:
		(c as CanvasItem).visible = true
	active = true
	visible = true
	_title.text = "Loading - please wait."
	_t = 0.0
	_fade = 0.0
	_squares_max = 0
	_squares_at = -1.0
	_shaders_at = -1.0
	_smooth_at = -1.0
	_compiles = _compilations()
	_compiles0 = _compiles
	_quiet = 0.0
	_smooth = 0.0
	_worst = 0.0
	_shown = 0.0
	_set_alpha(1.0)
	_layout()
	_draw_bar(0)
	if OS.has_feature("web") and _fps_was < 0:
		_fps_was = Engine.max_fps
		Engine.max_fps = 30 if _fps_was == 0 or _fps_was > 30 else _fps_was


var _fps_was: = -1
var _web_log: = 0.0






const PREPARED: = "user://graphics_ready.txt"
const PREP_GIVE_UP: = 240.0
const PREP_QUIET: = 2.0
const PREP_SQUARES: = [Vector2i(50, 50), Vector2i(50, 53), Vector2i(50, 52), Vector2i(51, 53)]
var _prepare: = false
var _prep_asked: = false
var _prep_next: = 0


static func needs_prepare() -> bool:
	return (OS.has_feature("android") or OS.has_feature("web")) and FileAccess.get_file_as_string(PREPARED).strip_edges() != Engine.get_version_info()["string"]


func prepare() -> void :
	start()
	_prepare = true
	_prep_asked = false
	_prep_next = 0
	_title.text = "Preparing graphics - first visit only." if OS.has_feature("web") else "Preparing graphics for this phone - first start only."


func _compilations() -> int:
	var n: = 0
	for m in MONITORS:
		n += int(Performance.get_monitor(m))
	return n


func _process(delta: float) -> void :
	if not visible:
		return
	if not active:
		_fade += delta
		_set_alpha(1.0 - _fade / _fade_len)
		if _fade >= _fade_len:
			visible = false
		return
	_t += delta
	if OS.has_feature("web") and _t - _web_log >= 5.0:
		_web_log = _t
		print("[loading] %d s: squares left %d of %d, shaders %s (quiet %.1f s), smooth frames %.1f s, longest frame %d ms" % [int(_t), 
			main.squares_left(_near()) if main != null else 0, _squares_max, "done" if _shaders_at >= 0.0 else "waiting", _quiet, _smooth, int(_worst)])
	var ms: = delta * 1000.0
	_worst = maxf(_worst, ms)
	if _prepare and _prep_next < PREP_SQUARES.size() and main != null and main.world_pack != null and main.world_pack.ok:
		_prep_asked = true
		if OS.has_feature("nothreads"):
			main.warm_sky([PREP_SQUARES[_prep_next]])
			_prep_next += 1
		else:
			main.warm_sky(PREP_SQUARES)
			_prep_next = PREP_SQUARES.size()

	var left: int = main.squares_left(_near()) if main != null else 0
	if _arrival and _plain:
		left = 1
		if main != null and main.player != null and main.world_pack != null:
			var at: = Vector2i(floori(main.player.pos.x / 64.0), floori( - main.player.pos.y / 64.0))
			var sc = main.world_pack.chambers_scene
			if (sc != null and sc.owns(at)) == _into and main.region_nodes.has(at) and main._reveal.is_empty():
				left = 0
	elif _arrival:
		left = 0 if main == null or main.region_nodes.has(_arrival_key) else 1
		if left > 0:
			_smooth = 0.0
	if OS.has_feature("web") and main != null and main.player != null and main.player._scenery_shapes.web_waiting(main.player.pos.x, - main.player.pos.y):
		left += 1
	if OS.has_feature("web") and main != null and main.get("npcs") != null and main.npcs.has_method("web_waiting"):
		left += main.npcs.web_waiting()
	if _prepare:
		left += main._warm.size() + PREP_SQUARES.size() - _prep_next
		get_viewport().disable_3d = false
	_squares_max = maxi(_squares_max, left)
	if left == 0 and _squares_at < 0.0:
		_squares_at = _t

	var c: = _compilations()
	if c != _compiles:
		_compiles = c
		_quiet = 0.0
	else:
		_quiet += delta
	var quiet: = PREP_QUIET if _prepare else QUIET
	if _squares_at >= 0.0 and _quiet >= quiet and _shaders_at < 0.0:
		_shaders_at = _t
	elif _shaders_at >= 0.0 and _quiet < quiet:
		_shaders_at = -1.0

	_smooth = _smooth + delta if ms < SMOOTH_MS else 0.0
	if _shaders_at >= 0.0 and _smooth >= SMOOTH and _smooth_at < 0.0:
		_smooth_at = _t
	if _plain and _squares_at >= 0.0 and _t >= _plain_min:
		_finish(false)
		return
	_draw_bar(left)
	var give_up: = PREP_GIVE_UP if _prepare else (ARRIVAL_GIVE_UP if _arrival else (WEB_GIVE_UP if OS.has_feature("web") else GIVE_UP))
	if OS.has_feature("web") and not _prepare and not _arrival and _shaders_at >= 0.0 and _smooth_at < 0.0 and _t - _shaders_at >= WEB_SLOW:

		print("[loading] the frames stay slow %d s after the squares and shaders: in game as it is" % int(WEB_SLOW))
		give_up = _t
	if _smooth_at >= 0.0 or _t >= give_up:
		_finish(_t >= give_up and _smooth_at < 0.0)



func _draw_bar(left: int) -> void :
	var sq: = 1.0 if _squares_at >= 0.0 else (1.0 - float(left) / float(maxi(_squares_max, 1)))
	var sh: = 1.0 if _shaders_at >= 0.0 else clampf(_quiet / QUIET, 0.0, 1.0) * (1.0 if _squares_at >= 0.0 else 0.0)
	var sm: = clampf(_smooth / SMOOTH, 0.0, 1.0) * (1.0 if _shaders_at >= 0.0 else 0.0)
	_shown = maxf(_shown, 0.05 + 0.6 * sq + 0.25 * sh + 0.1 * sm)
	_fill.size.x = _well.size.x * clampf(_shown, 0.0, 1.0)
	_pct.text = "%d%%" % int(clampf(_shown, 0.0, 1.0) * 100.0)


func _finish(gave_up: bool) -> void :
	active = false
	_web_log = 0.0
	if _fps_was >= 0:
		Engine.max_fps = _fps_was
		_fps_was = -1
	if _prepare:
		_prepare = false
		if main != null and main.menu != null and main.menu.has_method("_hide_world"):
			main.menu._hide_world()
		var f: = FileAccess.open(PREPARED, FileAccess.WRITE)
		if f != null:
			f.store_line(Engine.get_version_info()["string"])
		print("[loading] first start's graphics %s after %d ms (%d pipeline compilations)" % ["gave up" if gave_up else "ready", int(_t * 1000.0), _compilations() - _compiles0])
		return
	_fade = 0.0
	_shown = 1.0
	_fill.size.x = _well.size.x
	_pct.text = "100%"
	if _arrival:
		print("[loading] arrival %s after %d ms: square %s in %s, smooth frames %s; the longest frame %d ms" % ["gave up" if gave_up else "ready", 
			int(_t * 1000.0), str(_arrival_key), _when(_squares_at), _when(_smooth_at), int(_worst)])
		return
	print("[loading] %s after %d ms: squares near me %s (%d to build), shaders %s (%d pipeline compilations), smooth frames %s; the longest frame %d ms; %s" % [
		"gave up" if gave_up else "ready", int(_t * 1000.0), _when(_squares_at), _squares_max, _when(_shaders_at), _compiles - _compiles0, 
		_when(_smooth_at), int(_worst), main.session.preload_note if main != null and main.session != null and main.session.preload_note != "" else "no lobby preload"])





func _near() -> float:
	if OS.has_feature("web") and main != null and main.gfx != null:
		return minf(NEAR, float(main.gfx.p.get("view_distance", 130.0)) * 0.9)
	return NEAR


static func _when(at: float) -> String:
	return "at %d ms" % int(at * 1000.0) if at >= 0.0 else "not done"


func _set_alpha(a: float) -> void :
	for c in [_back, _title, _rim, _well, _fill, _pct]:
		(c as CanvasItem).modulate.a = clampf(a, 0.0, 1.0)



func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	var k: = vp.y / 1080.0
	_back.position = Vector2.ZERO
	_back.size = vp
	UiStyle.apply(_title, "subheading", k)
	UiStyle.apply(_pct, "body", k)
	var text_h: = float(UiStyle.size_of("body", k))
	var bar: = Vector2(maxf(BAR.x * k, text_h * 10.0), maxf(BAR.y * k, text_h + 8.0)).round()
	bar.x = minf(bar.x, vp.x - 32.0)
	var title_h: = float(UiStyle.size_of("subheading", k)) * 1.4
	var top: = roundf((vp.y - title_h - 12.0 - bar.y) * 0.5)
	_title.position = Vector2(0, top)
	_title.size = Vector2(vp.x, title_h)
	var at: = Vector2(roundf((vp.x - bar.x) * 0.5), top + title_h + 12.0)
	_rim.position = at - Vector2(2, 2)
	_rim.size = bar + Vector2(4, 4)
	_well.position = at
	_well.size = bar
	_fill.position = at
	_fill.size = Vector2(bar.x * clampf(_shown, 0.0, 1.0), bar.y)
	_pct.position = at
	_pct.size = bar
