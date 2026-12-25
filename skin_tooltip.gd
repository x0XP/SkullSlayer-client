extends TextureRect



var colour: = Color(0, 0, 0, 0)


func _make_custom_tooltip(for_text: String) -> Object:
	return tip(for_text, colour)



static func tip(text: String, colour: Color, wrap_width: = 0.0) -> Label:
	var l: = Label.new()
	l.theme_type_variation = "TooltipLabel"
	l.text = text
	if wrap_width > 0.0:
		l.custom_minimum_size.x = wrap_width
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if colour.a > 0.0:
		l.add_theme_color_override("font_color", colour)
	return l
