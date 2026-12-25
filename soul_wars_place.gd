extends Control





const OsrsWindow: = preload("res://osrs_window.gd")
const BOX: = Vector2(38, 48)
const BLUE: = Color8(51, 102, 255)
const RED: = Color8(255, 50, 50)
const NOBODY: = Color8(165, 165, 165)
const ALIGN_MAX: = 120.0

static var _art: = {}

var place: = "west"
var holder: = 0
var alignment: = 60
var gaining: = 0


static func art(name: String) -> Texture2D:
	if not _art.has(name):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/minigames/soul_wars_%s.png" % name))
		_art[name] = ImageTexture.create_from_image(img) if img != null else null
	return _art[name]


func _init() -> void :
	custom_minimum_size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_state(row: Array) -> void :
	holder = int(row[0])
	alignment = int(row[1])
	gaining = int(row[2])
	set_process(gaining != 0)
	queue_redraw()


func _ready() -> void :
	set_process(gaining != 0)


func _process(_delta: float) -> void :
	queue_redraw()


func _draw() -> void :
	var back: = OsrsWindow.sprite("tradebacking")
	if back != null:
		draw_texture_rect(back, Rect2(Vector2.ZERO, BOX), true, Color(1, 1, 1, (255 - 80) / 255.0))
	var tint: Color = BLUE if holder == 1 else (RED if holder == 2 else NOBODY)
	tint.a = (255 - 110) / 255.0
	draw_rect(Rect2(3, 3, 32, 32), tint)
	var icon: = art("icon_" + place)
	if icon != null:
		draw_texture(icon, Vector2(3, 3))
	var w: = 32
	var red: = 0 if alignment <= 0 else (w if alignment >= ALIGN_MAX else clampi(int(w * alignment / ALIGN_MAX), 1, w - 1))
	draw_rect(Rect2(3, 38, w - red, 7), Color(BLUE, (255 - 110) / 255.0))
	draw_rect(Rect2(3 + w - red, 38, red, 7), Color(RED, (255 - 110) / 255.0))
	var frame: = "plain"
	if gaining != 0 and (Time.get_ticks_msec() / 20) % 20 >= 10:
		frame = "blue" if gaining == 1 else "red"
	var stone: = art("frame_" + frame)
	if stone != null:
		draw_texture(stone, Vector2.ZERO)
