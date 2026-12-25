extends Control




const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Skills: = preload("res://skills_ui.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(246, 346)
const CELL: = Vector2(61, 29)
const ORIGIN: = Vector2(31, 42)
const FOOT_Y: = 304.0
const YELLOW: = Color(1.0, 1.0, 0.0)

var main
var _cells: Array = []
var _total: Label
var _caption: Label
var _tex: = {}


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_caption = Polished.frame(self, SIZE, "Stat Spy", close, FOOT_Y - 4)
	for i in Skills.LAYOUT.size():
		var skill: int = Skills.LAYOUT[i]
		var origin: = ORIGIN + Vector2((i % 3) * CELL.x, (i / 3) * CELL.y)
		if skill < 0:
			var box: = Panel.new()
			var sb: = StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0)
			sb.set_border_width_all(1)
			sb.border_color = Color(0.23, 0.21, 0.17)
			sb.set_corner_radius_all(3)
			box.add_theme_stylebox_override("panel", sb)
			box.position = origin + Vector2(0, 1)
			box.size = Vector2(CELL.x * 3, 20)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(box)
			_total = _text("Total level: 24", Rect2(origin + Vector2(0, 4), Vector2(CELL.x * 3, 14)))
			continue
		var plate: = TextureRect.new()
		plate.texture = _sprite("stat_plate")
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.position = origin + Vector2(-1, 1)
		plate.size = Vector2(64, 30)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
		var icon: = TextureRect.new()
		icon.texture = _icon("skill_%s.png" % Skills.FILE_NAMES[skill])
		icon.position = origin + Vector2(3, 5)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		var slash: = Line2D.new()
		slash.points = PackedVector2Array([origin + Vector2(34, 27), origin + Vector2(54, 7)])
		slash.width = 1.0
		slash.default_color = Color(0, 0, 0)
		slash.antialiased = false
		add_child(slash)
		var cur: = _text("1", Rect2(origin + Vector2(29, 2), Vector2(20, 12)))
		var base: = _text("1", Rect2(origin + Vector2(41, 15), Vector2(20, 12)))
		_cells.append([skill, cur, base])
	var done: = Button.new()
	done.text = "Close"
	done.position = Vector2((SIZE.x - 96) * 0.5, FOOT_Y + 6)
	done.size = Vector2(96, 28)
	done.focus_mode = Control.FOCUS_NONE
	Polished.button(done)
	done.pressed.connect(close)
	add_child(done)


func is_open() -> bool:
	return visible


func close() -> void :
	visible = false


func _text(text: String, rect: Rect2) -> Label:
	var l: = Win.label(text, rect, YELLOW, "p11", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _sprite(name: String) -> Texture2D:
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
	return ImageTexture.create_from_image(img) if img != null else null


func _icon(file: String) -> Texture2D:
	if not _tex.has(file):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/" + file))
		_tex[file] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[file]



func on_statspy(msg: Dictionary) -> void :
	var lv: Array = msg.get("lv", [])
	var base: Array = msg.get("base", [])
	for c in _cells:
		var s: int = c[0]
		var cur_v: = int(lv[s]) if s < lv.size() else 1
		var base_v: = int(base[s]) if s < base.size() else 1
		(c[1] as Label).text = str(cur_v)
		(c[2] as Label).text = str(base_v)
		(c[1] as Label).label_settings.font_color = Color(0, 1, 0) if cur_v > base_v else (Color(1, 0, 0) if cur_v < base_v else YELLOW)
	var total: = 0
	for v in base:
		total += int(v)
	_total.text = "Total level: %d" % total
	_caption.text = "Stat Spy: %s" % String(msg.get("name", ""))
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((vp - SIZE * fit) * 0.5).round()
	visible = true
