extends RefCounted


const Prop: = preload("res://skilling_prop.gd")
const Mods: = preload("res://mods.gd")
const Surface: = preload("res://cooking_surface.gd")
const FADE: = 0.15
const RESULT_SECONDS: = 1.2
const GAP_SECONDS: = 0.6
var owner: Node3D
var food: Node3D
var raw: = 0
var shown: = 0
var at: = Vector3.ZERO
var anchor: = Vector2.ZERO
var active: = false
var result_until: = -1.0
var next_raw: = -1.0
var clock: = 0.0
var stop_until: = -1.0
var results: = 0
var burns: = 0
var tween: Tween
var choices: Array = []

const FOODS: = {
	6006: [6008, 6008], 
	401: [1781, 1781], 
	2132: [2142, 2146], 
	2134: [2142, 2146], 
	2138: [2140, 2144], 
	3226: [3228, 2146], 
	2307: [2309, 2311], 
	317: [315, 7954], 
	321: [319, 323], 
	327: [325, 369], 
	3150: [21394, 592], 
	1859: [1861, 2146], 
	345: [347, 357], 
	25652: [25654, 25656], 
	353: [355, 357], 
	2321: [2325, 2329], 
	9978: [9980, 9982], 
	3363: [3369, 3375], 
	33106: [33109, 33112], 
	335: [333, 343], 
	6293: [6297, 6301], 
	6295: [6299, 6303], 
	3365: [3371, 3375], 
	341: [339, 343], 
	349: [351, 343], 
	25658: [25660, 25662], 
	2319: [2327, 2329], 
	9986: [9988, 9990], 
	7518: [7521, 7520], 
	31686: [31689, 31698], 
	3367: [3373, 3375], 
	331: [329, 343], 
	3379: [3381, 3383], 
	7168: [7170, 2329], 
	359: [361, 367], 
	3142: [3144, 3148], 
	2876: [2878, 7226], 
	2317: [2323, 2329], 
	25664: [25666, 25668], 
	7176: [7178, 2329], 
	10138: [10136, 10140], 
	2287: [2289, 2305], 
	5001: [5003, 5002], 
	377: [379, 381], 
	7566: [7568, 7570], 
	363: [365, 367], 
	371: [373, 375], 
	25670: [25672, 25674], 
	7186: [7188, 2329], 
	31692: [31695, 31698], 
	19656: [19662, 2329], 
	2148: [2149, 3383], 
	31553: [31556, 31559], 
	1863: [1865, 1867], 
	21684: [21690, 2329], 
	7944: [7946, 7948], 
	32309: [32312, 32315], 
	7196: [7198, 2329], 
	31561: [31564, 31567], 
	32317: [32320, 32323], 
	22789: [22795, 2329], 
	31700: [31703, 31706], 
	32325: [32328, 32331], 
	383: [385, 387], 
	395: [397, 399], 
	32333: [32336, 32339], 
	13439: [13441, 13443], 
	7206: [7208, 2329], 
	32341: [32344, 32347], 
	11934: [11936, 11938], 
	389: [391, 393], 
	32349: [32352, 32355], 
	7216: [7218, 2329], 
	20855: [20856, 20854], 
	20857: [20858, 20854], 
	20859: [20860, 20854], 
	20861: [20862, 20854], 
	20863: [20864, 20854], 
	20865: [20866, 20854], 
	20867: [20868, 20854], 
	20870: [20871, 20869], 
	20872: [20873, 20869], 
	20874: [20875, 20869], 
	20876: [20877, 20869], 
	20878: [20879, 20869], 
	20880: [20881, 20869], 
	20882: [20883, 20869], 
	2202: [2201, 2199], 
	9576: [2092, 2092], 
	9581: [9582, 2199], 
	9577: [9578, 2199], 
	2250: [2249, 2247], 
	9482: [2255, 2247], 
	9483: [9484, 2247], 
	9579: [9580, 2199], 
	9583: [9584, 2199], 
	9478: [9479, 2247], 
	9480: [9481, 2247], 
	9485: [9486, 2247], 
	2136: [2142, 2146], 
	25833: [2142, 2146], 
	10816: [2142, 2146], 
	33821: [2142, 2146], 
	24782: [24785, 2146], 
	338: [337, 343], 
	7529: [7530, 7531], 
	2341: [2343, 2345], 
	29104: [29128, 29155], 
	29122: [29146, 29157], 
	29101: [29131, 29155], 
	29119: [29149, 29157], 
	29125: [29152, 29157], 
	29110: [29137, 29161], 
	29116: [29140, 29159], 
	29107: [29134, 29155], 
	29113: [29143, 29159], 
	1942: [6701, 6699], 
	7076: [7078, 7090], 
	2001: [2003, 2005], 
	5986: [5988, 5990], 
	1889: [1891, 1903], 
	1871: [7084, 7092], 
	7080: [7082, 7094], 
	2009: [2011, 2013], 
	403: [1781, 1781], 
	10978: [1781, 1781], 
	21504: [1781, 1781], 
}

func _init(host: Node3D) -> void : owner = host

func enabled() -> bool:
	return Mods.on(owner.game.side, "mod_immersive_cooking")

func on_line(args: PackedStringArray) -> void :
	if args[0] in ["walk", "walkto", "bank", "trade", "shop", "ge", "eq", "eqop", "kitsave", "kitrestore", "devkit", "devgive", "devlevel", "devmax", "take"]:
		clear()
	if args[0] == "make" and args.size() >= 2:
		var index: = int(args[1])
		if index < 0 or index >= choices.size(): return
		var selected: = int(choices[index][0])
		for id in FOODS:
			if (int(FOODS[id][0]) == selected or int(id) == selected) and owner.inventory.has(id):
				raw = int(id)
				break

func on_make(msg: Dictionary) -> void :
	choices = msg.get("items", []) if "cook" in String(msg.get("title", "")).to_lower() else []

func on_act(msg: Dictionary) -> void :
	var anim: = String(msg.get("anim", ""))

	if anim not in ["a896", "a897"]:
		if active: stop_until = clock + 1.2
		active = false
		return
	if not enabled() or not msg.has("fx"): return
	active = true
	anchor = Vector2(float(msg["fx"]), float(msg["fy"]))
	at = _surface(anchor)
	if raw == 0 or not owner.inventory.has(raw):
		var choices: = []
		for id in owner.inventory:
			if FOODS.has(id): choices.append(id)
		raw = int(choices[0]) if choices.size() == 1 else 0
	if raw > 0: show_food(raw)

func _surface(point: Vector2) -> Vector3:
	var game = owner.game
	var fallback: = Vector3(point.x, game.player.height_at(point.x, point.y) + 20.0 / 128.0, - point.y)
	if game.world_pack == null: return fallback
	var x: = floori(point.x)
	var z: = floori(point.y)
	var loc: = -1
	for target in game.interact.targets(game.player.pos, game.player.level, true):
		if target["kind"] != "loc": continue
		var tx: = int(target["x"])
		var tz: = int(target["z"])
		if point.x >= tx and point.x <= tx + float(target["w"]) and point.y >= tz and point.y <= tz + float(target["l"]):
			x = tx
			z = tz
			loc = int(target.get("id", -1))
			break
	var mesh: ArrayMesh = game.world_pack.highlight_mesh(x, z, game.player.level, 1, 1, loc, true)
	if mesh == null: return fallback
	var surface: = Surface.find(mesh)
	if surface == Vector3.INF: return fallback
	return surface + Vector3(floori(x / 64.0) * 64, 0, - floori(z / 64.0) * 64)

func inventory_changed(before: Dictionary, now: Dictionary) -> void :
	if not enabled(): return

	if not active and stop_until < clock: return
	for id in before:
		if not FOODS.has(id) or int(now.get(id, 0)) >= int(before[id]): continue
		var row: Array = FOODS[id]
		for result in row:
			if int(now.get(result, 0)) <= int(before.get(result, 0)): continue
			raw = int(id)
			results += 1
			var burnt: = int(result) == int(row[1]) and int(row[0]) != int(row[1])
			if burnt: burns += 1

			if shown == 0:
				show_food(raw)
				owner.get_tree().create_timer(0.25).timeout.connect( func():
					if enabled() and raw == int(id) and is_instance_valid(food): _result(int(result), burnt))
			else: _result(int(result), burnt)
			return

func _result(id: int, burnt: bool) -> void :
	show_food(id)
	result_until = clock + RESULT_SECONDS
	next_raw = result_until + GAP_SECONDS
	if burnt and bool(owner.setting("ic_smoke", true)): owner.smoke(at)

func show_food(id: int) -> void :
	var was_visible: = is_instance_valid(food)
	if tween != null and tween.is_valid(): tween.kill()
	if was_visible: food.queue_free()
	food = Prop.create(id, 0.42)
	shown = id
	if food == null: return
	owner.add_child(food)
	food.global_position = at
	if owner.game.player.deck_boat != null: food.reparent(owner.game.player.deck_boat, true)
	if not was_visible:
		food.scale = Vector3.ONE * 0.04
		tween = food.create_tween()
		tween.tween_property(food, "scale", Vector3.ONE, FADE)

func hide_food() -> void :
	shown = 0
	if not is_instance_valid(food): return
	if tween != null and tween.is_valid(): tween.kill()
	var old: = food
	food = null
	tween = old.create_tween()
	tween.tween_property(old, "scale", Vector3.ONE * 0.04, FADE)
	tween.tween_callback(old.queue_free)

func clear() -> void :
	active = false
	raw = 0
	result_until = -1
	next_raw = -1
	stop_until = -1
	hide_food()

func update(delta: float) -> void :
	clock += delta
	if not enabled() or owner._blocked():
		clear()
		return
	if is_instance_valid(food) and Vector2(food.global_position.x, food.global_position.z).distance_to(owner.game.player.pos) > 4:
		clear()
		return
	if not active and stop_until >= 0 and clock > stop_until and result_until < 0:
		clear()
	if result_until >= 0 and clock >= result_until:
		hide_food()
		result_until = -1
	if next_raw >= 0 and clock >= next_raw:
		next_raw = -1
		if active and raw > 0 and owner.inventory.has(raw): show_food(raw)
		else: clear()

func preview() -> void :
	if not enabled(): return
	clear()
	at = owner._hands()
	raw = 317
	show_food(raw)
	owner.get_tree().create_timer(0.6).timeout.connect( func():
		if enabled() and raw == 317 and is_instance_valid(food): _result(315, false))
