extends Control






const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const HpBar: = preload("res://hp_bar.gd")
const Win: = preload("res://osrs_window.gd")
const Bundle: = preload("res://asset_bundle.gd")



const RUNES: = [556, 555, 557, 554]
const STYLE_ICONS: = ["combaticons_7", "combaticons_5", "combaticons_9"]
const RUNE_SIZE: = Vector2(22, 20)
const STYLE_SIZE: = Vector2(34, 24)

var npcs: Node3D
var net: Node
var items_ui: Control
var bar: Control
var bar_mat: ShaderMaterial
var _bar_state: = {"shown": 1.0, "trail": 1.0, "delay": 0.0, "flash": 0.0}
var _shown_key: = -2
var _delta: = 0.016
var bar_label: Label
var fight_key: = -1
var fight_name: = ""
var in_fight: = false

var bar2: Control
var bar2_mat: ShaderMaterial
var bar2_label: Label
var _bar2_state: = {"shown": 1.0, "trail": 1.0, "delay": 0.0, "flash": 0.0}
var fight_key2: = -1
var fight_name2: = ""
var fill: = false
var shield: Control
var fill_rect: ColorRect
var fill_label: Label
var notches: Array = []
var rune: TextureRect
var style_icon: TextureRect


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	var made: = _build_bar()
	bar = made[0]
	bar_mat = made[1]
	bar_label = made[2]
	rune = _icon(bar)
	style_icon = _icon(bar)
	made = _build_bar()
	bar2 = made[0]
	bar2_mat = made[1]
	bar2_label = made[2]
	_build_shield()


func _icon(parent: Control) -> TextureRect:
	var t: = TextureRect.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.visible = false
	parent.add_child(t)
	return t



func on_bossinfo(msg: Dictionary) -> void :
	if int(msg.get("k", -2)) != fight_key:
		return
	notches = msg.get("ph", [])
	HpBar.boss_style(bar_mat, notches)
	var element: = int(msg.get("wk", -1))
	var style: = int(msg.get("st", -1))
	style_icon.visible = style >= 0 and style < STYLE_ICONS.size()
	if style_icon.visible:
		style_icon.texture = Win.sprite(STYLE_ICONS[style])
		style_icon.size = STYLE_SIZE
		style_icon.position = Vector2(420.0 - STYLE_SIZE.x - 6.0, - STYLE_SIZE.y - 3.0)
	rune.visible = element >= 0 and element < RUNES.size()
	if rune.visible:
		var img: = Bundle.image("res://assets/ui/items/%d.png" % RUNES[element])
		rune.texture = ImageTexture.create_from_image(img) if img != null else null
		rune.size = RUNE_SIZE
		var right: = style_icon.position.x - 4.0 if style_icon.visible else 420.0 - 6.0
		rune.position = Vector2(right - RUNE_SIZE.x, - RUNE_SIZE.y - 3.0)


func place(vp: Vector2) -> void :
	if bar == null:
		return
	bar.position = Vector2((vp.x - 420.0 * US.s) / 2.0, 34.0)
	bar.scale = Vector2(US.s, US.s)
	bar2.position = bar.position + Vector2(0, 36.0 * US.s)
	bar2.scale = bar.scale
	shield.position = bar.position
	shield.scale = bar.scale


func on_boss(msg: Dictionary) -> void :
	fight_key = int(msg.get("k", -1))
	in_fight = fight_key >= 0
	fight_name = String(msg.get("name", fight_name))
	fight_key2 = int(msg.get("k2", -1))
	fight_name2 = String(msg.get("name2", ""))
	fill = int(msg.get("fill", 0)) == 1
	_bar2_state = {"shown": 1.0, "trail": 1.0, "delay": 0.0, "flash": 0.0}
	if not in_fight and not msg.has("name"):
		bar.visible = false



func _mark(n: Dictionary) -> void :
	if not bool(n.get("boss_bar", false)):
		n["boss_bar"] = true
		npcs._update_bar(n)


func _process(delta: float) -> void :
	_delta = delta
	bar2.visible = false
	shield.visible = false
	if not in_fight or npcs == null:
		bar.visible = false
		return
	var n2 = npcs.npcs.get(fight_key2) if fight_key2 >= 0 else null
	if n2 != null:
		_mark(n2)
		var hp2: = int(n2.get("hp", 0))
		var mx2: = maxi(int(n2.get("maxhp", 1)), 1)
		bar2.visible = true
		HpBar.tick(bar2_mat, _bar2_state, clampf(float(hp2) / float(mx2), 0.0, 1.0), _delta)
		HpBar.boss_colour(bar2_mat, clampf(float(hp2) / float(mx2), 0.0, 1.0))
		bar2_label.text = "%s   %d / %d" % [fight_name2, hp2, mx2]
	var n = npcs.npcs.get(fight_key)
	if n == null:
		bar.visible = false
		return
	_mark(n)
	var hp: = int(n.get("hp", 0))
	var mx: = maxi(int(n.get("maxhp", 1)), 1)
	bar.visible = true
	if fight_key != _shown_key:
		_shown_key = fight_key
		_bar_state = {"shown": 1.0, "trail": 1.0, "delay": 0.0, "flash": 0.0}
		notches = []
		HpBar.boss_style(bar_mat, notches)
		rune.visible = false
		style_icon.visible = false
		if net != null:
			net.send_bossinfo(fight_key)
	shield.visible = fill
	if fill:
		bar.visible = false
		var done: = clampf(1.0 - float(hp) / float(mx), 0.0, 1.0)
		fill_rect.size.x = (SHIELD_W - 4.0) * done
		fill_label.text = "%d%% (%.1f%%)" % [floori(done * 100.0), done * 100.0]
		(shield.get_node("name") as Label).text = fight_name
		return
	HpBar.tick(bar_mat, _bar_state, clampf(float(hp) / float(mx), 0.0, 1.0), _delta)
	HpBar.boss_colour(bar_mat, clampf(float(hp) / float(mx), 0.0, 1.0))
	bar_label.text = "%s   %d / %d" % [fight_name, hp, mx]


const SHIELD_W: = 420.0
const SHIELD_DARK: = Color(0.16, 0.15, 0.05)
const SHIELD_EDGE: = Color(0.05, 0.05, 0.02)
const SHIELD_YELLOW: = Color(0.9, 0.86, 0.05)
const SHIELD_NAME: = Color(1.0, 0.6, 0.12)



func _build_shield() -> void :
	shield = Control.new()
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.visible = false
	var edge: = ColorRect.new()
	edge.color = SHIELD_EDGE
	edge.size = Vector2(SHIELD_W, 44)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.add_child(edge)
	var top: = ColorRect.new()
	top.color = SHIELD_DARK
	top.position = Vector2(2, 2)
	top.size = Vector2(SHIELD_W - 4, 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.add_child(top)
	var back: = ColorRect.new()
	back.color = SHIELD_DARK
	back.position = Vector2(2, 21)
	back.size = Vector2(SHIELD_W - 4, 21)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.add_child(back)
	fill_rect = ColorRect.new()
	fill_rect.color = SHIELD_YELLOW
	fill_rect.position = Vector2(2, 21)
	fill_rect.size = Vector2(0, 21)
	fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.add_child(fill_rect)
	var name_label: = _shield_label(SHIELD_NAME, Color(0, 0, 0), Vector2(0, 2), 18)
	name_label.name = "name"
	shield.add_child(name_label)
	fill_label = _shield_label(Color(0, 0, 0), Color(0, 0, 0, 0), Vector2(0, 22), 20)
	shield.add_child(fill_label)
	add_child(shield)


func _shield_label(colour: Color, shadow: Color, at: Vector2, height: float) -> Label:
	var l: = Label.new()
	l.add_theme_font_override("font", UiFont.get_font("p12"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", shadow)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	l.size = Vector2(SHIELD_W, height)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l



func _build_bar() -> Array:
	var box: = Control.new()
	box.size = Vector2(420, 30)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	var back: = ColorRect.new()
	back.color = Color(1, 1, 1)
	back.size = Vector2(420, 30)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: = HpBar.hud_material(true, back.size)
	HpBar.boss_style(mat, [])
	back.material = mat
	box.add_child(back)
	var lbl: = Label.new()
	lbl.add_theme_font_override("font", UiFont.get_font("p12"))
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.position = Vector2(0, 4)
	lbl.size = Vector2(420, 22)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl)
	add_child(box)
	return [box, mat, lbl]
