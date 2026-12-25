extends RefCounted





const KINDS: = ["public", "private", "channel", "clan", "trade", "game"]
const NAMES: = {"public": "Public chat", "private": "Private messages", "channel": "Chat channel", "clan": "Clan chat", "trade": "Trade requests", "game": "Game messages"}
const DEFAULTS: = {
	"box": {"public": "#0000ff", "private": "#005a70", "channel": "#8a4200", "clan": "#005a00", "trade": "#7f007f", "game": "#000000"}, 
	"see": {"public": "#ffff00", "private": "#00ffff", "channel": "#ffa08c", "clan": "#40ff40", "trade": "#ff80ff", "game": "#ffffff"}}

const LISTS: = {
	"box": [["Black", "#000000"], ["Blue", "#0000ff"], ["Navy", "#1a1a80"], ["Teal", "#005a70"], ["Green", "#005a00"], ["Olive", "#4c4c00"], 
		["Brown", "#8a4200"], ["Dark red", "#7f0000"], ["Red", "#c00000"], ["Pink", "#a0206e"], ["Purple", "#7f007f"], ["Violet", "#5a1fb0"]], 
	"see": [["White", "#ffffff"], ["Yellow", "#ffff00"], ["Orange", "#ff981f"], ["Salmon", "#ffa08c"], ["Red", "#ff5a5a"], ["Pink", "#ff80ff"], 
		["Purple", "#d58cff"], ["Blue", "#90b0ff"], ["Cyan", "#00ffff"], ["Green", "#40ff40"], ["Lime", "#c0ff60"], ["Grey", "#c8c8c8"]]}


static func key(look: String, kind: String) -> String:
	return "chat_ink_%s_%s" % [look, kind]



static func defaults() -> Dictionary:
	var out: = {}
	for look in DEFAULTS:
		for kind in KINDS:
			out[key(look, kind)] = DEFAULTS[look][kind]
	return out
