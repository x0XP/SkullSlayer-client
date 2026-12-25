extends Control






const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Record: = preload("res://crash_record.gd")
const SIZE: = Vector2(400, 188)
const PIC: = 48.0
const TEXT: = "Skull Slayer closed by itself last time. Send the crash details to the team so we can fix it?"

var main
var _panel: Control
var _exit: = {}
var _slow: = {}
var _title: Label
var _pic: TextureRect
var _words: Label


func _ready() -> void :
	visible = false
	z_index = 100
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel = Control.new()
	_panel.size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_title = Polished.frame(_panel, SIZE, "The game crashed", _answer.bind(false), SIZE.y - 44, false)
	var pic: = TextureRect.new()
	_pic = pic
	pic.texture = Win.sprite("options_icons_56")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(24, 52)
	pic.size = Vector2(PIC, PIC)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(pic)
	var words: = Win.label("", Rect2(92, 40, SIZE.x - 108, 96), Color.WHITE, "p12")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = TEXT
	words.size = Vector2(SIZE.x - 108, 96)
	_panel.add_child(words)
	_words = words
	for b in [["Send", true, 0], ["Don't send", false, 1]]:
		var btn: = Button.new()
		btn.position = Vector2(SIZE.x * 0.5 - 126 + 136 * b[2], SIZE.y - 36)
		btn.size = Vector2(116, 26)
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE
		Polished.button(btn)
		btn.pressed.connect(_answer.bind(b[1]))
		_panel.add_child(btn)



func check() -> void :
	if visible:
		return
	_exit = Record.unseen()
	if _exit.is_empty():
		return
	_show("The game crashed", "options_icons_56", TEXT)



func ask_slow(report: Dictionary) -> void :
	if visible:
		return
	_slow = report
	_show("The game is running slowly", "options_icons_57", "The game is running very slowly on this phone. Send its details to the team so we can make it run better?")


func _show(title: String, picture: String, text: String) -> void :
	_title.text = title
	_pic.texture = Win.sprite(picture)
	_words.text = text
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	_panel.scale = Vector2(fit, fit)
	_panel.position = ((vp - SIZE * fit) * 0.5).round()
	visible = true


func is_open() -> bool:
	return visible


func _answer(send: bool) -> void :
	visible = false
	if not _slow.is_empty():
		if send:
			main.net.send_line("bugsend " + JSON.stringify(_slow))
		_slow = {}
		return
	if _exit.is_empty():
		return
	Record.mark_seen(_exit)
	if send:
		var r: = Record.report(_exit)
		var client: Dictionary = main.bug_report._client() if main.bug_report != null else {}
		client.merge(r["client"], true)
		main.net.send_line("bugsend " + JSON.stringify({"type": "crash", "title": r["title"], "text": r["text"], "shots": 0, "client": client, "log": r["lines"]}))
	_exit = {}
