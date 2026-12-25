extends Button



signal picked(id: int, label: String)

var names: = {}
var npc_id: = 0
var allow_default: = true
var default_label: = "Goblins (8 variants)"

var _popup: PopupPanel
var _search: LineEdit
var _list: ItemList
var _ids: Array = []


func _ready() -> void :
	custom_minimum_size = Vector2(260, 0)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	clip_text = true
	text = default_label if npc_id == 0 else "%s (%d)" % [String(names.get(npc_id, "npc")), npc_id]
	pressed.connect(_open)


func set_npc(id: int) -> void :
	npc_id = id
	text = default_label if id == 0 else "%s (%d)" % [String(names.get(id, "npc")), id]


func _open() -> void :
	if _popup == null:
		_popup = PopupPanel.new()
		var box: = VBoxContainer.new()
		box.custom_minimum_size = Vector2(400, 460)
		_search = LineEdit.new()
		_search.placeholder_text = "search every monster by name or id..."
		_search.clear_button_enabled = true
		_search.text_changed.connect( func(_t): _fill())
		_search.text_submitted.connect( func(_t): _pick_first())
		box.add_child(_search)
		_list = ItemList.new()
		_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_list.item_activated.connect(_pick)
		box.add_child(_list)
		_popup.add_child(box)
		add_child(_popup)
	_search.text = ""
	_fill()
	_popup.popup_on_parent(Rect2i(Vector2i(int(global_position.x), int(global_position.y + size.y)), Vector2i(420, 480)))
	_search.grab_focus()


func _fill() -> void :
	_list.clear()
	_ids.clear()
	var q: = _search.text.strip_edges().to_lower()
	if allow_default and q == "":
		_list.add_item(default_label)
		_ids.append(0)
	var ids: = names.keys()
	ids.sort()
	var shown: = 0
	for id in ids:
		var nm: = String(names[id])
		if nm == "" or nm == "null":
			continue
		if q != "" and not (q in nm.to_lower() or q == str(id)):
			continue
		_list.add_item("%s  (%d)" % [nm, int(id)])
		_ids.append(int(id))
		shown += 1
		if shown >= 400:
			break


func _pick_first() -> void :
	if _ids.size() > 0:
		_pick(1 if (allow_default and _search.text.strip_edges() == "" and _ids.size() > 1) else 0)


func _pick(index: int) -> void :
	if index < 0 or index >= _ids.size():
		return
	set_npc(int(_ids[index]))
	_popup.hide()
	picked.emit(npc_id, text)
