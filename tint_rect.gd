extends ColorRect




func _process(_delta: float) -> void :
	visible = color.a > 0.002
