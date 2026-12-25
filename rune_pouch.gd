extends Control





const Mods: = preload("res://mods.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_rune_pouch"
const IMAGE: = 11.0

var items_ui
var side: Node
var pouches: = []
var runes: = []
var _icons: = {}


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults().get(key)) if side != null else Mods.defaults().get(key)



func on_pouch(msg: Dictionary) -> void :
	pouches = (msg.get("ids", []) as Array).map( func(i): return int(i))
	runes = (msg.get("r", []) as Array).map( func(r): return [int(r[0]), int(r[1])])
	queue_redraw()



static func short(n: int) -> String:
	return str(n) if n < 1000 else "%dK" % (n / 1000)



func tooltip_lines(id: int) -> Array:
	if not Mods.on(side, MOD) or not pouches.has(id) or int(_val("rp_mode")) == 0:
		return []
	var out: = []
	for r in runes:
		out.append(["%d %s" % [int(r[1]), items_ui.item_name(int(r[0])) if items_ui != null else str(r[0])], Color.YELLOW])
	return out


func _process(_delta: float) -> void :
	queue_redraw()


func _draw() -> void :
	if items_ui == null or runes.is_empty() or not Mods.on(side, MOD) or int(_val("rp_mode")) == 1:
		return
	for i in mini(28, items_ui.inv_items.size()):
		if pouches.has(int(items_ui.inv_items[i][0])):
			var icon: TextureRect = items_ui.inv_icons[i]
			if icon.visible:
				_draw_pouch(icon.position)


func _draw_pouch(at: Vector2) -> void :
	var font: Font = UiFont.get_font("p11")
	var col: = Color.from_string(str(_val("rp_colour")), Color.YELLOW)
	if runes.size() < 4:
		for n in runes.size():
			var r: Array = runes[n]
			var y: = at.y + (IMAGE + 1.0) * n
			var tex: = _icon(int(r[0]))
			if tex != null:
				draw_texture_rect(tex, Rect2(at.x - 1, y - 1, IMAGE, IMAGE), false)
			draw_string(font, Vector2(at.x + 11 + 1, y + 10 + 1), short(int(r[1])), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			draw_string(font, Vector2(at.x + 11, y + 10), short(int(r[1])), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		return
	for c in runes.size():
		var r: Array = runes[c]
		var x: = at.x + 2 + (IMAGE + 2 + 2 if c % 2 == 1 else 0.0)
		var y: = at.y + 5 + (IMAGE + 2 if c >= 2 else 0.0)
		var tex: = _icon(int(r[0]))
		if tex != null:
			draw_texture_rect(tex, Rect2(x, y, IMAGE, IMAGE), false)
		var amount: = int(r[1])
		var h: = (amount / 100) if amount < 1000 else mini(10, amount / 1000)
		if h > 0:
			draw_rect(Rect2(x + 11, y + 10 - h, 2, h), Color.RED if amount < 1000 else Color.GREEN)


func _icon(id: int) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = items_ui.icon_for(id, 1) if items_ui != null else null
	return _icons[id]
