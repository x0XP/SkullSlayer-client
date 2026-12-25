extends Node

var main: Node
var _lights_off: = 0


func _ready() -> void :
	name = "WebQuality"
	get_tree().node_added.connect( func(n: Node):
		if _lights_off > 0 and (n is OmniLight3D or n is SpotLight3D):
			_light(n))
	main.gfx.changed.connect(_lights_follow)
	_lights_follow()








func _lights_follow() -> void :
	var q: = int(main.gfx.quality)
	var off: = 2 if q == 0 else (1 if q == 1 else 0)
	if off == _lights_off:
		return
	_lights_off = off
	print("[lights] small lights ", ["on", "minor ones off (Medium)", "off (Low)"][off])
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		_light(n)


func _light(n: Node) -> void :
	if not (n is OmniLight3D or n is SpotLight3D) or n.get_parent() == main.lights:
		return
	var l: = n as Light3D
	var out: = _lights_off == 2 or (_lights_off == 1 and l.has_meta("web_minor"))
	if out and l.light_cull_mask != 0:
		l.set_meta("web_mask", l.light_cull_mask)
		l.light_cull_mask = 0
	elif not out and l.has_meta("web_mask"):
		l.light_cull_mask = int(l.get_meta("web_mask"))
		l.remove_meta("web_mask")
