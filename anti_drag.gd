extends RefCounted





const Mods: = preload("res://mods.gd")
const MOD: = "mod_anti_drag"

static var side: Node
static var _pressed_at: = 0



static func saved_delay_ms(cfg: ConfigFile) -> int:
	if cfg.has_section_key("options", "ad_delay_ms"):
		return int(cfg.get_value("options", "ad_delay_ms"))
	if cfg.has_section_key("options", "ad_delay"):
		return int(cfg.get_value("options", "ad_delay")) * 20
	return int(Mods.defaults()["ad_delay_ms"])



static func press() -> void :
	_pressed_at = Time.get_ticks_msec()



static func holds(in_bank: = false) -> bool:
	if side == null or not Mods.on(side, MOD):
		return false
	if in_bank and Mods.on(side, "ad_bank_off"):
		return false
	if Mods.on(side, "ad_ctrl") and Input.is_key_pressed(KEY_CTRL):
		return false
	if Mods.on(side, "ad_shift") and not Input.is_key_pressed(KEY_SHIFT):
		return false
	return Time.get_ticks_msec() - _pressed_at < _delay()


static func _delay() -> int:
	var v = side.settings.get("ad_delay_ms")
	return int(Mods.defaults()["ad_delay_ms"] if v == null else v)



static func release_is_drag(in_bank: bool) -> bool:
	if not in_bank or side == null or not Mods.on(side, MOD) or not Mods.on(side, "ad_bank_off"):
		return false
	return Time.get_ticks_msec() - _pressed_at >= _delay()
