extends Control






const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const Skills: = preload("res://skills_ui.gd")
const MOD: = "mod_xp_globes"
const SIZE: = 38.0
const GAP: = 6.0
const MAX_GLOBES: = 8
const TIMEOUT: = 10.0
const FADE: = 1.0
const MAX_LEVEL: = 99


class Globe extends Control:
	var skill: = 0
	var icon: Texture2D
	var progress: = 0.0

	func _draw() -> void :
		var r: = minf(size.x, size.y) * 0.5
		var c: = size * 0.5
		draw_circle(c, r, Color("1c1b1a"))
		draw_arc(c, r - 2.0, 0.0, TAU, 48, Color("544d45"), 3.0, true)
		if progress > 0.0:
			draw_arc(c, r - 2.0, - PI / 2.0, - PI / 2.0 + TAU * clampf(progress, 0.0, 1.0), 48, Color("f2cc6b"), 3.0, true)
		draw_arc(c, r - 0.5, 0.0, TAU, 48, Color("665733"), 1.0, true)
		if icon != null:
			var box: = r * 1.15
			var s: = icon.get_size()
			var f: = minf(box / s.x, box / s.y)
			var sz: = s * f
			draw_texture_rect(icon, Rect2(c - sz * 0.5, sz), false)

var side: Node
var icon: = Callable()
var _state: = {}
var _globes: Array = []
var _hover: Globe
var _tip: PanelContainer
var _tip_label: Label


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.2, 0.15, 0.97)
	sb.border_color = Color(0.0, 0.0, 0.0)
	sb.set_border_width_all(1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_tip.add_theme_stylebox_override("panel", sb)
	_tip_label = UiStyle.label("", "caption", Color(1, 1, 1), _k())
	_tip.add_child(_tip_label)
	_tip.visible = false
	var layer: = CanvasLayer.new()
	layer.layer = 64
	add_child(layer)
	layer.add_child(_tip)
	visible = false


func _k() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2(MAX_GLOBES * (SIZE + GAP) - GAP, SIZE) * _k()



static func home(vp: Vector2) -> Vector2:
	var k: = US.overlay()
	return Vector2(vp.x * 0.5 - (MAX_GLOBES * (SIZE + GAP) - GAP) * k * 0.5, 6.0)



func on_xp(skill: int, amount: int, xp: int, base: int) -> void :
	if not Mods.on(side, MOD):
		return
	var now: = Time.get_ticks_msec() / 1000.0
	var s: Dictionary = _state.get(skill, {})
	s["last"] = now
	s["xp"] = xp
	s["base"] = base
	s["amount"] = amount
	_state[skill] = s
	var globe: = _globe_of(skill)
	if globe == null:
		globe = Globe.new()
		globe.skill = skill
		globe.icon = icon.call(skill) if icon.is_valid() else null
		globe.mouse_filter = Control.MOUSE_FILTER_STOP
		globe.mouse_entered.connect( func(): _hover = globe)
		globe.mouse_exited.connect( func(): if _hover == globe: _hover = null)
		add_child(globe)
		_globes.append(globe)
		while _globes.size() > MAX_GLOBES:
			_drop(_globes[0])
	globe.progress = _progress(base, xp)
	globe.modulate.a = 1.0
	_layout()


func _globe_of(skill: int) -> Globe:
	for g in _globes:
		if g.skill == skill:
			return g
	return null


func _drop(g: Globe) -> void :
	_globes.erase(g)
	_state.erase(g.skill)
	if _hover == g:
		_hover = null
	g.queue_free()


func _progress(base: int, xp: int) -> float:
	if base >= MAX_LEVEL:
		return 1.0
	var a: = Skills.xp_for_level(base)
	var b: = Skills.xp_for_level(base + 1)
	return clampf(float(xp - a) / float(maxi(b - a, 1)), 0.0, 1.0)


func _layout() -> void :
	var k: = _k()
	var n: = _globes.size()
	var w: = box_size().x
	var x: = (w - (n * (SIZE + GAP) - GAP) * k) * 0.5
	for g in _globes:
		g.size = Vector2(SIZE, SIZE) * k
		g.position = Vector2(x, 0.0)
		g.queue_redraw()
		x += (SIZE + GAP) * k


static func _fmt(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if n < 0 else "") + out



func _tip_text(g: Globe) -> String:
	var s: Dictionary = _state.get(g.skill, {})
	if s.is_empty():
		return ""
	var base: = int(s["base"])
	var xp: = int(s["xp"])
	var lines: Array = [Skills.SKILL_NAMES[g.skill], "Level: %d" % base, "XP: %s" % _fmt(xp)]
	if base < MAX_LEVEL:
		var left: = Skills.xp_for_level(base + 1) - xp
		if Mods.on(side, "xg_xp_left"):
			lines.append("XP left: %s" % _fmt(left))
		if Mods.on(side, "xg_actions") and int(s["amount"]) > 0:
			lines.append("Actions left: %s" % _fmt(int(ceil(float(left) / float(s["amount"])))))
	if Mods.on(side, "xg_rate"):
		lines.append("XP/hr: %s" % _fmt(preload("res://xp_session.gd").xp_hr(g.skill)))
	return "\n".join(lines)


func _process(_delta: float) -> void :
	var on: = Mods.on(side, MOD)
	if not on:
		for g in _globes.duplicate():
			_drop(g)
	var now: = Time.get_ticks_msec() / 1000.0
	var changed: = false
	for g in _globes.duplicate():
		var left: = TIMEOUT - (now - float(_state[g.skill]["last"]))
		if left <= 0.0:
			_drop(g)
			changed = true
		else:
			g.modulate.a = clampf(left / FADE, 0.0, 1.0)
	if changed:
		_layout()
	visible = on and not _globes.is_empty()
	_tip.visible = false
	if _hover == null or not Mods.on(side, "xg_tooltip") or not visible:
		return
	var text: = _tip_text(_hover)
	if text == "":
		return
	_tip_label.text = text
	_tip.reset_size()
	var vp: = get_viewport_rect().size
	var at: = _hover.global_position + Vector2(0.0, _hover.size.y + 4.0)
	at.x = clampf(at.x + (_hover.size.x - _tip.size.x) * 0.5, 2.0, vp.x - _tip.size.x - 2.0)
	_tip.global_position = at
	_tip.visible = true
