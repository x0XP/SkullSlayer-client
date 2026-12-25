extends Node








signal changed

const Mods: = preload("res://mods.gd")
const ASK: = 64
const COINS: = 995
const NATURE_RUNE: = 561
const HIGH_ALCHEMY: = 142
const TEXT: = Color8(238, 238, 238)
const PROFIT: = Color(0, 1, 0)
const LOSS: = Color(1, 0, 0)

var main: Node
var prices: = {}
var _asked: = {}
var _waiting: Array = []


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)



func want(ids: Array) -> void :
	var ask: = []
	for id in ids:
		var i: = int(id)
		if i > 0 and not prices.has(i) and not _asked.has(i):
			_asked[i] = true
			ask.append(str(i))
	if main != null and main.net != null:
		for i in range(0, ask.size(), ASK):
			main.net.send_line("price " + " ".join(ask.slice(i, i + ASK)))



func reset_login() -> void :
	_asked.clear()
	_waiting.clear()
	prices.clear()



func on_price(msg: Dictionary) -> void :
	for r in msg.get("p", []):
		prices[int(r[0])] = [int(r[1]), int(r[2])]
		_asked.erase(int(r[0]))
	var still: = []
	for w in _waiting:
		if prices.has(int(w[0])):
			_say(int(w[0]), int(w[1]), str(w[2]))
		else:
			still.append(w)
	_waiting = still
	changed.emit()





func tooltip_lines(id: int, qty: int, inventory: bool) -> Array:
	var alching: bool = main != null and main.side != null and int(main.side.get("armed_util")) == HIGH_ALCHEMY
	if not Mods.on(main.side if main != null else null, "mod_item_prices") or id <= 0 or id == COINS:
		return []
	if inventory and bool(_val("ip_hide_inventory")) and not (bool(_val("ip_while_alching")) and alching):
		return []
	if not prices.has(id):
		want([id, NATURE_RUNE])
		return []
	qty = maxi(1, qty)
	var ge: int = prices[id][0]
	var ha: int = prices[id][1]
	var out: = []
	var each: = bool(_val("ip_each")) and qty > 1
	if bool(_val("ip_ge")) and ge > 0:
		out.append(["GE: %s gp%s" % [stack(ge * qty), " (%s ea)" % stack(ge) if each else ""], TEXT])
	if bool(_val("ip_ha")) and ha > 0:
		out.append(["HA: %s gp%s" % [stack(ha * qty), " (%s ea)" % stack(ha) if each else ""], TEXT])
	if bool(_val("ip_profit")) and ge > 0 and ha > 0:
		if not prices.has(NATURE_RUNE):
			want([NATURE_RUNE])
		else:
			var profit: int = ha - ge - int(prices[NATURE_RUNE][0])
			out.append(["HA Profit: %d gp%s" % [profit * qty, " (%d ea)" % profit if each else ""], PROFIT if profit >= 0 else LOSS])
	return out



static func stack(n: int) -> String:
	if absi(n) >= 10000000:
		return "%dM" % (n / 1000000)
	if absi(n) >= 100000:
		return "%dK" % (n / 1000)
	return str(n)



static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if n < 0 else "") + out





func examined(id: int, qty: int, name: String) -> void :
	if not Mods.on(main.side if main != null else null, "mod_examine") or id <= 0 or id == COINS:
		return
	if prices.has(id):
		_say(id, qty, name)
	else:
		_waiting.append([id, qty, name])
		want([id])


func _say(id: int, qty: int, name: String) -> void :
	var line: = price_line(id, qty, name)
	if line != "" and main.chat != null:
		main.chat.add_message(line)



func price_line(id: int, qty: int, name: String) -> String:
	var ge: int = prices.get(id, [0, 0])[0]
	var ha: int = prices.get(id, [0, 0])[1]
	if ge <= 0 and ha <= 0:
		return ""
	qty = maxi(1, qty)
	var s: = "Price of %s%s:" % ["%s x " % commas(qty) if qty > 1 else "", name]
	if ge > 0:
		s += " GE average %s" % commas(ge * qty) + (" (%sea)" % commas(ge) if qty > 1 else "")
	if ha > 0:
		s += " HA value %s" % commas(ha * qty) + (" (%sea)" % commas(ha) if qty > 1 else "")
	return s
