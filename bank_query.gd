extends RefCounted




const NUMBER: = "[0-9]+(\\.[0-9]+)?[kmb]?"
static var _re: RegEx


static func _pattern() -> RegEx:
	if _re == null:
		_re = RegEx.create_from_string("(?i)^(?<mode>qty|ge|ha|alch)? *(?<individual>i|iv|individual|per)? *(((?<op>>=|<=|[<>=]) *(?<num>" + NUMBER + "))|((?<num1>" + NUMBER + ") *- *(?<num2>" + NUMBER + ")))$")
	return _re



static func parse(text: String) -> RegExMatch:
	return _pattern().search(text.strip_edges())



static func amount(text: String) -> int:
	var t: = text.to_lower()
	var mult: = 1
	match t.right(1):
		"k": mult = 1000
		"m": mult = 1000000
		"b": mult = 1000000000
	if mult > 1:
		t = t.left(-1)
	return int(round(float(t) * mult))



static func matches(m: RegExMatch, count: int, ge_each: int, ha_each: int) -> bool:
	var qty: = 1 if m.get_string("individual") != "" else count
	var ge: = ge_each * qty
	var ha: = ha_each * qty
	var value: = maxi(ge, ha)
	match m.get_string("mode").to_lower():
		"qty": value = qty if count > 0 else 0
		"ge": value = ge
		"ha", "alch": value = ha
	var op: = m.get_string("op")
	if op != "":
		var n: = amount(m.get_string("num"))
		match op:
			">": return value > n
			"<": return value < n
			"=": return value == n
			">=": return value >= n
			"<=": return value <= n
	if m.get_string("num1") != "" and m.get_string("num2") != "":
		return amount(m.get_string("num1")) <= value and value <= amount(m.get_string("num2"))
	return false
