extends Node3D






const Mods: = preload("res://mods.gd")
const MOD: = "mod_did_i_compost"
const ICONS: = [0, 6032, 6034, 21483]
const SHOW_RANGE: = 40.0
const LIFT: = 0.35
const PIXEL: = 0.02
const SIZES: = [1.3, 1.0, 0.7]

var main: Node
var _patches: = {}
var _grey: Texture2D
var _wait: = 0.0


func _init(m: Node = null) -> void :
	main = m



func on_farm(msg: Dictionary) -> void :
	for e in msg.get("list", []):
		if (e as Array).size() < 11:
			continue
		var key: = int(e[0])
		var tiles: Array = e[8]
		if tiles.size() < 2:
			continue
		var p: Dictionary = _patches.get(key, {})
		if p.is_empty():
			var sx: = 0.0
			var sz: = 0.0
			for i in range(0, tiles.size() - 1, 2):
				sx += float(tiles[i])
				sz += float(tiles[i + 1])
			var n: = tiles.size() / 2.0
			p = {"x": sx / n + 0.5, "z": sz / n + 0.5, "icon": null}
			_patches[key] = p
		p["compost"] = clampi(int(e[9]), 0, 3)

		p["needs"] = int(e[9]) == 0 and (int(e[10]) == 1 or String(e[4]) == "grow")
		_icon(p)
	_wait = 0.0


func clear() -> void :
	for k in _patches:
		var s = _patches[k].get("icon")
		if s != null and is_instance_valid(s):
			(s as Sprite3D).queue_free()
	_patches.clear()



func _icon(p: Dictionary) -> void :
	var tex: Texture2D = null
	var c: = int(p.get("compost", 0))
	if c > 0:
		tex = _item(ICONS[c])
	elif bool(p.get("needs", false)):
		tex = _grey_icon()
	var s: Sprite3D = p.get("icon")
	if tex == null:
		if s != null:
			s.visible = false
		return
	if s == null:
		s = Sprite3D.new()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.render_priority = 2
		s.visible = false
		add_child(s)
		p["icon"] = s
	s.texture = tex


func _item(id: int) -> Texture2D:
	if main == null or main.items_ui == null:
		return null
	return main.items_ui.icon_for(id, 1)


func _grey_icon() -> Texture2D:
	if _grey != null:
		return _grey
	var t: = _item(ICONS[1])
	if t == null:
		return null
	var img: = t.get_image()
	if img == null:
		return null
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var col: = img.get_pixel(x, y)
			var l: = col.r * 0.3 + col.g * 0.59 + col.b * 0.11
			img.set_pixel(x, y, Color(l, l, l, col.a))
	_grey = ImageTexture.create_from_image(img)
	return _grey



func _process(delta: float) -> void :
	if _patches.is_empty() or main.side == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var side = main.side
	var on: bool = Mods.on(side, MOD) and main.player != null
	var applied: bool = Mods.on(side, "dc_applied")
	var needs: bool = Mods.on(side, "dc_needs")
	var mul: float = SIZES[clampi(int(side.settings.get("dc_size", 1)), 0, 2)]
	var me: Vector2 = main.player.pos if main.player != null else Vector2.ZERO
	var ground: bool = main.player != null and int(main.player.level) == 0
	for k in _patches:
		var p: Dictionary = _patches[k]
		var s: Sprite3D = p.get("icon")
		if s == null:
			continue
		var c: = int(p.get("compost", 0))
		var want: bool = on and ground and ((c > 0 and applied) or (c == 0 and bool(p.get("needs", false)) and needs))
		if want:
			want = Vector2(float(p["x"]), - float(p["z"])).distance_to(me) <= SHOW_RANGE
		s.visible = want
		if want:
			s.pixel_size = PIXEL * mul
			s.position = Vector3(float(p["x"]), main.player.height_at(float(p["x"]), float(p["z"]), 0) + LIFT, - float(p["z"]))
