extends CanvasLayer

@onready var pilot = get_parent()
var info := Label.new()
var panel := PanelContainer.new()

func _main():
    return pilot.get_parent()

func _ready() -> void:
    layer = 70
    panel.position = Vector2(20, 20)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var box := StyleBoxFlat.new()
    box.bg_color = Color("101723e8")
    box.set_corner_radius_all(8)
    box.border_color = Color("67dfcb")
    box.border_width_left = 3
    box.content_margin_left = 16
    box.content_margin_right = 16
    box.content_margin_top = 10
    box.content_margin_bottom = 10
    panel.add_theme_stylebox_override("panel", box)
    info.add_theme_font_size_override("font_size", 16)
    info.add_theme_color_override("font_color", Color("ebf8fa"))
    info.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(panel)
    panel.add_child(info)
    pilot.fly_speed = 12.0
    _process(0.0)
    print("Flight controls ready")

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    var focus := get_viewport().gui_get_focus_owner()
    if focus is LineEdit or focus is TextEdit or event.alt_pressed or event.meta_pressed:
        return
    match event.keycode:
        KEY_F5:
            if pilot.dead or pilot.free_camera or pilot.race_speed >= 0.0 or pilot.sailing_driven:
                return
            pilot.fly_mode = not pilot.fly_mode
            if _main().online:
                _main().net.send_line("devfly %d" % (1 if pilot.fly_mode else 0))
        KEY_F6, KEY_F7:
            var up: bool = event.keycode == KEY_F7
            if pilot.fly_mode:
                pilot.fly_speed = clampf(pilot.fly_speed * (1.25 if up else 0.8), 0.25, 200.0)
            else:
                pilot.ground_multiplier = clampf(pilot.ground_multiplier + (0.25 if up else -0.25), 0.25, 5.0)
        KEY_F8:
            pilot.ground_multiplier = 1.0
            pilot.fly_speed = 12.0
            pilot.fly_mode = false
        KEY_F9:
            panel.visible = not panel.visible
        _:
            return
    get_viewport().set_input_as_handled()
    _process(0.0)
    print(info.text)

func _process(_delta: float) -> void:
    if not panel.visible:
        return
    var status := ("ONLINE  /  GROUND    %.2fx" % pilot.ground_multiplier) if _main().online else ("OFFLINE /  GROUND    %.2fx" % pilot.ground_multiplier)
    if pilot.fly_mode:
        status = "FLIGHT    %.2f units/s    Height %.1f" % [pilot.fly_speed, pilot.fly_alt]
    info.text = status + "\nF5  Flight     F6 / F7  Speed - / +     F8  Reset     F9  Hide" + ("\nSpace  Rise     Ctrl  Descend     Shift  Boost" if pilot.fly_mode else "")
