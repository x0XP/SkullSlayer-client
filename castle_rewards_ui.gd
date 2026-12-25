extends "res://slayer_rewards_ui.gd"





const BUY_TAB: = 2
const SELL_TAB: = 3
var _cmd: = "cw"
var _unit: = "ticket"

func _build() -> void :
	super._build()
	for button in _tab_buttons: button.hide()
	_tab_buttons[BUY_TAB].show()
	_tab_buttons[SELL_TAB].text = "Sell"
	_tab_buttons[SELL_TAB].show()
	_points.size.x = 440
	tab = BUY_TAB

func on_shop(msg: Dictionary) -> void :
	data = msg
	_cmd = str(msg.get("cmd", "cw"))
	_unit = str(msg.get("unit", "ticket"))
	_tab_buttons[BUY_TAB].text = str(msg.get("buy_tab", "Buy"))
	_tab_buttons[SELL_TAB].text = str(msg.get("tab", "Sell"))
	title.text = str(msg.get("shop_title", "Castle Wars Ticket Exchange"))
	_points.text = "%s: %s" % [str(msg.get("points_label", "Castle wars tickets")), _commas(int(msg.get("tickets", 0)))]
	_armed = ""
	visible = true
	place(get_viewport_rect().size)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_rows()

func _refresh_rows() -> void :
	for i in _tab_buttons.size():
		_tab_buttons[i].add_theme_stylebox_override("normal", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("hover", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("pressed", _tiles["red"])
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_list.hide()
	_cards.show()
	if tab == SELL_TAB:
		var sell: Array = data.get("sell", [])
		_hint.text = str(data.get("sell_hint", "Click a reward twice to sell it back.")) if not sell.is_empty() else str(data.get("empty", "You carry nothing Lanthus buys back."))
		for row in sell:

			var note: = str(row[4]) if row.size() > 4 else "Sells for %s." % _cost_text(int(row[3]))
			var line: = str(row[5]) if row.size() > 5 else "say /%s sell %d" % [_cmd, int(row[0])]
			_item_card([row[1], row[2], row[3], note, 1, line], int(data.get("tickets", 0)) if row.size() > 4 else 1 << 30)
		return
	_hint.text = str(data.get("hint", "Hover for details. Click twice to buy."))
	for row in data.get("shop", []):
		var note: = str(row[4]) if row.size() > 4 else "Costs %s." % _cost_text(int(row[3]))
		var line: = str(row[5]) if row.size() > 5 else "say /%s buy %d" % [_cmd, int(row[0])]
		_item_card([row[1], row[2], row[3], note, 1, line], int(data.get("tickets", 0)))

func _pick(line: String, name: String, cost: int) -> void :
	if bool(data.get("one_click", false)):
		command.emit(line)
		return
	super._pick(line, name, cost)
	if _armed == line and line.begins_with("say /cw sell"):
		_hint.text = "Click %s again to sell it for %s." % [name, _cost_text(cost)]
	elif _armed == line and line.begins_with("say /fog "):
		_hint.text = "Click %s again to %s it%s." % [name, line.split(" ")[1], "" if cost == 0 else " for " + _cost_text(cost)]

func _cost_text(cost: int) -> String:
	if data.has("cost_text"):
		return str(data["cost_text"]) % cost
	return "%d %s%s" % [cost, _unit, "" if cost == 1 else "s"]

func close() -> void :
	_hide()
