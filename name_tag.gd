extends RefCounted




const UiFont: = preload("res://ui_font.gd")
const RankFx: = preload("res://rank_fx.gd")

const PIXEL: = 0.0018
const LINE: = 16.0
const NAME_COLOUR: = Color(1, 1, 1)



static func make() -> Sprite3D:
	var spr: = Sprite3D.new()
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.fixed_size = true
	spr.pixel_size = PIXEL
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.no_depth_test = true
	spr.shaded = false
	spr.render_priority = 20
	var vp: = SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var ctl: = Control.new()
	ctl.draw.connect( func(): _draw_runs(ctl))
	vp.add_child(ctl)
	spr.add_child(vp)
	spr.texture = vp.get_texture()
	return spr



static func level_colour(level: int, mine: int) -> Color:
	var d: = level - mine
	if d >= 10:
		return Color("ff0000")
	if d >= 7:
		return Color("ff3000")
	if d >= 4:
		return Color("ff7000")
	if d >= 1:
		return Color("ffb000")
	if d == 0:
		return Color("ffff00")
	if d >= -3:
		return Color("c0ff00")
	if d >= -6:
		return Color("80ff00")
	if d >= -9:
		return Color("40ff00")
	return Color("00ff00")



static func draw_name(spr: Sprite3D, name: String, name_col: Color, level: int, mine: int, prefix: Variant = null) -> void :
	draw_runs(spr, [[name + " ", name_col], ["(level-%d)" % level, level_colour(level, mine)]], prefix)





static func draw_runs(spr: Sprite3D, runs: Array, prefix: Variant = null) -> void :
	if spr == null or spr.get_child_count() == 0:
		return
	var vp: SubViewport = spr.get_child(0)
	var ctl: Control = vp.get_child(0)
	var lead: = 0.0
	for r in runs:
		if r.size() > 2 and r[2] != null:
			lead = float(RankFx.PAD)
	var icons: Array = (prefix if prefix is Array else [prefix]).filter( func(x): return x is Texture2D)
	var prefix_width: = 0.0
	for tex: Texture2D in icons:
		prefix_width += tex.get_width() + 4
	var w: = prefix_width + lead * 2.0
	for r in runs:
		w += UiFont.get_font("b12").get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	ctl.set_meta("runs", runs)
	ctl.set_meta("prefix", icons)
	ctl.set_meta("prefix_width", prefix_width)
	ctl.set_meta("lead", lead)
	ctl.material = RankFx.material() if lead > 0.0 else null
	vp.size = Vector2i(int(ceil(w)) + 2, int(LINE) + 2)
	ctl.queue_redraw()
	if lead > 0.0:
		vp.add_to_group("rank_fx_vp")
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if RankFx.animated else SubViewport.UPDATE_ONCE
	else:
		if vp.is_in_group("rank_fx_vp"):
			vp.remove_from_group("rank_fx_vp")
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _draw_runs(ctl: Control) -> void :
	var font: = UiFont.get_font("b12")
	var lead: float = ctl.get_meta("lead", 0.0)
	var ix: = lead
	for tex: Texture2D in ctl.get_meta("prefix", []):
		ctl.draw_texture(tex, Vector2(ix, floorf((LINE - tex.get_height()) * 0.5)))
		ix += tex.get_width() + 4
	var x: float = ctl.get_meta("prefix_width", 0.0) + lead
	for r in ctl.get_meta("runs", []):
		var fx: Texture2D = r[2] if r.size() > 2 else null
		if fx != null:
			ctl.draw_texture_rect(fx, Rect2(x - RankFx.PAD, 0, fx.get_width(), fx.get_height() / 2), false)
			x += font.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			continue
		ctl.draw_string(font, Vector2(x + 1, 14), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0))
		ctl.draw_string(font, Vector2(x, 13), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, r[1])
		x += font.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
