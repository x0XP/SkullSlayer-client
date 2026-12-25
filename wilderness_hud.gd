extends RefCounted



const UiFont: = preload("res://ui_font.gd")
const FX: = preload("res://fx.gd")
const OsrsWindow: = preload("res://osrs_window.gd")

const ZONES: = [["Single", "overlay_singleway"], ["Singles-plus", "overlay_singleway_plus"], ["Multi", "overlay_multiway"]]

var main: Node3D
var _label: Label
var _panel: Control
var _range: Label
var _zone: Label
var _zone_icon: TextureRect


func _init(game: Node3D) -> void :
	main = game



func build() -> void :
	_panel = Control.new()
	_panel.position = Vector2(main.orbs.CENTRE.x - 56.0, main.orbs.BLOCK.y + 4.0)
	_panel.size = Vector2(112, 87)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	main.orbs.root.add_child(_panel)
	main.orbs.wild_panel = _panel
	var skull: = TextureRect.new()
	skull.texture = load("res://branding/wilderness_skull.png")
	skull.position = Vector2(28, 0)
	skull.size = Vector2(26, 26)
	skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(skull)
	_label = Label.new()
	UiFont.hud(_label, 16, Color(1, 1, 0))
	_label.position = Vector2(0, 28)
	_label.size = Vector2(112, 18)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)
	_range = Label.new()
	UiFont.hud(_range, 16, Color(1, 1, 0))
	_range.position = Vector2(0, 47)
	_range.size = Vector2(112, 18)
	_range.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_range.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_range)
	_zone_icon = TextureRect.new()
	_zone_icon.position = Vector2(58, 0)
	_zone_icon.size = Vector2(25, 25)
	_zone_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zone_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_zone_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_zone_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_zone_icon)
	_zone = Label.new()
	UiFont.hud(_zone, 16, Color(1, 1, 0))
	_zone.position = Vector2(0, 66)
	_zone.size = Vector2(112, 18)
	_zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_zone)



func on_wild(msg: Dictionary) -> void :
	var level: = int(msg.get("lvl", 0))
	if _panel != null:
		_panel.visible = level > 0
		_label.text = "Level: %d" % level
		_range.text = "%d-%d" % [int(msg.get("min", 3)), int(msg.get("max", 126))]
		var Mods = preload("res://mods.gd")
		_range.visible = not Mods.on(main.side, "mod_combat_level") or bool(main.side.settings.get("cl_wild", true))
		var zone: Array = ZONES[clampi(int(msg.get("zone", 0)), 0, 2)]
		_zone.text = str(zone[0])
		_zone.position.y = 66.0 if _range.visible else 47.0
		_zone_icon.texture = OsrsWindow.sprite(str(zone[1]))
	if main.player != null:
		main.player.wild_level = level
		FX.skull(main.player, int(msg.get("skull", 0)) == 1, 2.3)
