extends Control

const Win: = preload("res://osrs_window.gd")
const P: = preload("res://polished_ui.gd")
const Style: = preload("res://ui_style.gd")
const Activity: = preload("res://immersive_activity.gd")
const EXTENT: = Vector2(460, 396)
var effects
var status: Label
var recent: Label
var totals: Array[Label] = []
var golden: = false

func _ready() -> void :
	size = EXTENT
	z_index = 85
	mouse_filter = Control.MOUSE_FILTER_STOP
	P.frame(self, EXTENT, "Immersive Skilling", close, 365)
	status = _label("", Rect2(18, 38, 424, 24), Win.ORANGE)
	recent = _label("Preview an effect; numbers count golden moments.", Rect2(18, 63, 424, 20))
	recent.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for i in Activity.SKILLS.size():
		var skill: String = Activity.SKILLS[i]
		var at: = Vector2(18 + (i % 2) * 216, 92 + floori(i / 2.0) * 27)
		var index: int = effects.game.skills_ui.SKILL_NAMES.find(skill)
		if index >= 0:
			var icon: = TextureRect.new()
			icon.texture = effects.game.skills_ui._tex("skill_%s.png" % effects.game.skills_ui.FILE_NAMES[index])
			icon.position = at
			icon.size = Vector2(20, 20)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			add_child(icon)
		_label(skill, Rect2(at + Vector2(24, 0), Vector2(92, 22)))
		var total: = _label("0", Rect2(at + Vector2(117, 0), Vector2(28, 22)), Color("ffd75c"))
		totals.append(total)
		_button("Preview", Rect2(at + Vector2(147, 0), Vector2(60, 22)), func(): effects.preview(skill, golden))
	_button("Clear props", Rect2(18, 340, 128, 24), func(): effects.clear_props())
	var mode: = _button("Normal preview", Rect2(156, 340, 142, 24), func(): pass)
	mode.pressed.connect( func():
		golden = not golden
		mode.text = "Golden preview" if golden else "Normal preview")
	_button("Done", Rect2(308, 340, 134, 24), close)
	_label("Cosmetic only. Previews never count towards your log.", Rect2(12, 371, 436, 18))
	visible = false

func _label(text: String, rect: Rect2, colour: = Color.WHITE) -> Label:
	var label: = Win.label(text, rect, colour, "p12")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _button(text: String, rect: Rect2, callback: Callable) -> Button:
	var button: = Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	Style.apply(button, "label")
	P.button(button, false, true)
	button.pressed.connect(callback)
	add_child(button)
	return button

func open() -> void :
	visible = true
	place(get_viewport_rect().size)
	_refresh()

func close() -> void :
	hide()
	if effects.game.has_method("_restore_mouse"): effects.game._restore_mouse()

func place(vp: Vector2) -> void :
	var fit: = preload("res://window_fit.gd").fit(EXTENT, vp)
	position = fit["pos"]
	scale = Vector2.ONE * float(fit["scale"])

func _refresh() -> void :
	var total: = 0
	for value in effects.rare_log.values(): total += int(value)
	status.text = "%d props   %d piles   %d golden moments" % [effects.props.size(), effects.piles.size(), total]
	for i in totals.size():
		var count: int = effects.rare_log.get(Activity.SKILLS[i], 0)
		totals[i].text = str(count) if count < 1000 else "%dK" % (count / 1000)
	if not effects.rare_recent.is_empty():
		var entry: Dictionary = effects.rare_recent[0]
		recent.text = "Last golden: %s (%s)" % [effects.game.items_ui.item_name(int(entry["item"])), entry["skill"]]
		recent.tooltip_text = "\n".join(effects.rare_recent.map( func(r): return "%s: %s" % [r["skill"], effects.game.items_ui.item_name(int(r["item"]))]))

func _process(_delta: float) -> void :
	if visible: _refresh()

func _unhandled_input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
