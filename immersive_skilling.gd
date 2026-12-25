extends Node3D



const Activity: = preload("res://immersive_activity.gd")
const Prop: = preload("res://skilling_prop.gd")
const Mods: = preload("res://mods.gd")
const MATCH_SECONDS: = 1.2
const MAX_PROPS: = 48
const MAX_PARTICLES: = 160
const PILE_SKILLS: = ["Woodcutting", "Fishing", "Mining", "Farming"]
var game: Node3D
var pending: Array = []
var experience: = {}
var inventory: = {}
var have_inventory: = false
var props: Array = []
var particles: Array = []
var popups: Array[Label3D] = []
var panel: Control
var piles: = {}
var rare_log: = {}
var rare_recent: Array = []
var cooking: RefCounted
var last_spell: = ""
var _skilling_was_enabled: = true
var played: = 0
var context: = {}
var _clock: = 0.0
var _source_time: = -100.0
var _ambient_time: = 0.0
var _last_gather: = ""
var _ignore_until: = 0.0
var _last_items: = {}
var _last_level: = -1
var _last_position: = Vector2.INF
var _last_phase: = -1
var _account: = ""
var _rng: = RandomNumberGenerator.new()
var _particle_mesh: BoxMesh
var _particle_material: StandardMaterial3D

func _init(host: Node3D = null) -> void :
	game = host
	_rng.randomize()
	name = "ImmersiveSkilling"
	cooking = preload("res://immersive_cooking.gd").new(self)

func enabled() -> bool:
	return game != null and (Mods.on(game.side, "mod_immersive_skilling") or cooking.enabled()) and not bool(game.side.settings.get("isk_pause", false))

func setting(key: String, fallback: Variant) -> Variant:
	return game.side.settings.get(key, fallback) if game != null and game.side != null else fallback

func skill_on(skill: String) -> bool:
	if skill == "Cooking": return cooking.enabled()
	return Mods.on(game.side, "mod_immersive_skilling") and bool(setting("isk_" + skill.to_lower(), true))

func reset(_msg: Dictionary = {}) -> void :
	clear_props(true)
	pending.clear()
	experience.clear()
	inventory.clear()
	have_inventory = false
	context.clear()
	_last_gather = ""
	_last_items.clear()
	played = 0
	if panel != null: panel.hide()
	_last_position = Vector2.INF
	if game != null:
		_account = String(game.player_name).to_lower().validate_filename()
		var cfg: = ConfigFile.new()
		rare_log = {}
		rare_recent = []
		if cfg.load("user://immersive_skilling.cfg") == OK:
			rare_log = cfg.get_value(_account, "rare", {})
			rare_recent = cfg.get_value(_account, "recent", [])

func on_line(line: String) -> void :
	var args: = line.split(" ", false)
	if args.is_empty(): return
	cooking.on_line(args)
	var word: = String(args[0])
	if word in ["bank", "trade", "shop", "ge", "eq", "eqop", "kitsave", "kitrestore", "devkit", "devgive", "devlevel", "devmax", "take"]:
		pending.clear()
		experience.clear()
		_ignore_until = _clock + MATCH_SECONDS
		if word == "bank" and int(setting("isk_clear_when", 0)) <= 1: clear_props()
		return
	if word in ["gather", "cook", "locop", "locuse"] and args.size() >= 3:
		var first: = 1
		if args.size() > first + 1:
			var x: = float(args[first])
			var z: = float(args[first + 1])
			context = _context_at(x, z)
			_source_time = _clock
	elif word == "fish" and args.size() >= 4 and args[1] == "w":
		context = _context_at(float(args[2]), float(args[3]))
		context["name"] = "Water"
		_source_time = _clock
	elif word in ["fish", "npcop", "npcuse"] and args.size() >= 2:
		var key: = int(args[1])
		var npc = game.npcs.npcs.get(key) if game != null and game.npcs != null else null
		if npc != null:
			var node = npc.get("node")
			if node != null:
				context = {"at": node.global_position, "name": String(game.npcs.names.get(int(npc.get("id", -1)), "")), "key": "npc:%d" % key}
				_source_time = _clock
	elif word in ["useinv", "inv", "make", "cast", "spell"]:
		_source_time = _clock

func _context_at(x: float, z: float) -> Dictionary:
	var result: = {"at": Vector3(x + 0.5, game.player.height_at(x + 0.5, z + 0.5) + 0.55, - z - 0.5), "name": "", "key": "%d,%d,%d" % [x, z, game.player.level]}
	for t in game.interact.targets(game.player.pos, game.player.level, true):
		if t["kind"] == "loc" and int(t["x"]) == int(x) and int(t["z"]) == int(z):
			result["name"] = String(t["name"])
			result["at"] = Vector3(x + float(t["w"]) * 0.5, game.player.height_at(x, z) + 0.55, - z - float(t["l"]) * 0.5)
			break
	var resources = game.get("resources")
	if resources is Dictionary:
		var resource = resources.get("%d,%d,%d" % [x, z, game.player.level])
		if resource is Dictionary:
			result["name"] = String(resource.get("name", ""))
			result["verb"] = String(resource.get("verb", ""))
	return result

func on_gear(_msg: Dictionary) -> void :
	pending.clear()
	experience.clear()
	_ignore_until = _clock + MATCH_SECONDS

func on_inv(msg: Dictionary) -> void :
	var now: = {}
	var raw: Array = msg.get("items", [])
	for i in range(0, raw.size() - 1, 2):
		var id: = int(raw[i])
		if id > 0 and int(raw[i + 1]) > 0: now[id] = int(now.get(id, 0)) + int(raw[i + 1])
	if have_inventory and enabled() and _clock >= _ignore_until and not _blocked():
		var lost: = []
		for id in inventory:
			if int(inventory[id]) > int(now.get(id, 0)): lost.append(id)
		for id in now:
			var delta: = int(now[id]) - int(inventory.get(id, 0))
			if delta > 0:
				pending.append({"item": id, "count": delta, "used": false, "lost": lost.duplicate(), "time": _clock})
		for id in lost:
			pending.append({"item": id, "count": int(inventory[id]) - int(now.get(id, 0)), "used": true, "lost": [], "time": _clock})
		while pending.size() > 56: pending.pop_front()
	if have_inventory and enabled() and _clock >= _ignore_until and not _blocked(): cooking.inventory_changed(inventory, now)
	inventory = now
	have_inventory = true

func on_xp(skill: int, amount: int, _xp: int, _base: int) -> void :
	if not enabled() or _blocked() or _clock < _ignore_until: return
	if skill < 0 or skill >= game.skills_ui.SKILL_NAMES.size(): return
	var nm: String = game.skills_ui.SKILL_NAMES[skill]
	if nm not in Activity.SKILLS or not skill_on(nm): return
	experience[nm] = {"time": _clock, "amount": amount, "matched": false, "source": context.duplicate()}

func _blocked() -> bool:
	if game == null: return true
	return not game.online or game.player.dead or game.player.watching or game.player.spectate != null or game.player.sky != null or game.items_ui.bank_open or game.items_ui.shop_open or (game.trade_ui != null and game.trade_ui.is_open())

func on_act(msg: Dictionary) -> void :
	cooking.on_act(msg)
	var anim: = String(msg.get("anim", ""))
	if enabled() and anim != "" and msg.has("fx"):
		var at: = _context_at(float(msg["fx"]), float(msg["fy"]))
		if at.get("name", "") != "": context = at
	_last_gather = anim

func on_res(msg: Dictionary) -> void :
	if not enabled() or _blocked() or not bool(setting("isk_particles", true)): return
	for row in msg.get("list", []):
		if row.size() < 3 or bool(row[1]) or String(row[0]) != String(context.get("key", "")): continue
		var verb: = String(context.get("verb", ""))
		var skill: = "Woodcutting" if verb == "Chop down" else "Mining" if verb == "Mine" else ""
		if skill != "" and skill_on(skill): _burst(context.get("at", _hands()), Activity.colour(skill), skill, true)

func _ambient() -> void :
	if not Mods.on(game.side, "mod_immersive_skilling") or _clock - _ambient_time < 0.7 or _last_gather == "" or not bool(setting("isk_particles", true)): return
	_ambient_time = _clock
	var verb: = String(context.get("verb", ""))
	var skill: = "Woodcutting" if verb == "Chop down" else "Mining" if verb == "Mine" else "Fishing" if "ishing spot" in String(context.get("name", "")) else ""
	if skill != "" and skill_on(skill):
		var at: Vector3 = context.get("at", _hands())
		if Vector2(at.x, at.z).distance_to(game.player.pos) < 5: _burst(at, Activity.colour(skill), skill, false)

func _match() -> void :
	for gain in pending.duplicate():
		if _clock - float(gain["time"]) < 0.12: continue
		if _clock - float(gain["time"]) > MATCH_SECONDS:
			pending.erase(gain)
			continue
		var nm: String = game.items_ui.item_name(int(gain["item"]))
		if not bool(gain["used"]) and experience.has("Magic") and skill_on("Magic"):
			var magic: Dictionary = experience["Magic"]
			var lost_names: = []
			for id in gain["lost"]: lost_names.append(game.items_ui.item_name(int(id)))
			var kind: = Activity.spell(nm, lost_names)
			if kind != "" and absf(float(magic["time"]) - float(gain["time"])) <= MATCH_SECONDS:
				magic["matched"] = true
				for secondary in ["Smithing", "Crafting"]:
					if experience.has(secondary): experience[secondary]["matched"] = true
				pending.erase(gain)
				play_spell(kind, int(gain["item"]), gain["lost"])
				continue

		if not bool(gain["used"]) and _is_sip(nm, gain["lost"]):
			pending.erase(gain)
			continue
		for skill in experience:
			if skill == "Cooking": continue
			var xp: Dictionary = experience[skill]
			if absf(float(xp["time"]) - float(gain["time"])) > MATCH_SECONDS: continue
			var source: Dictionary = xp["source"]
			var station: = String(source.get("name", "")).to_lower()
			if skill == "Smithing" and not ("anvil" in station or "furnace" in station or "dispenser" in station):
				source = _station(["anvil", "furnace", "bar dispenser"])
				station = String(source.get("name", "")).to_lower()
			var activity: = Activity.classify(skill, nm, bool(gain["used"]), station)
			if activity == "" or not skill_on(skill): continue

			if bool(gain["used"]) and skill not in ["Prayer", "Firemaking", "Construction"]: continue
			xp["matched"] = true
			pending.erase(gain)
			_last_items[skill] = {"item": gain["item"], "key": source.get("key", "")}
			play(activity, int(gain["item"]), int(gain["count"]), source, gain["lost"])
			break
	for skill in experience.keys():
		var xp: Dictionary = experience[skill]
		if _clock - float(xp["time"]) < 0.65: continue
		if not bool(xp["matched"]):
			if skill in ["Agility", "Sailing"]:
				play(skill, 0, int(xp["amount"]), xp["source"], [])
			elif skill in PILE_SKILLS and _last_items.has(skill) and game.player.gather_srv != "":
				var remembered: Dictionary = _last_items[skill]
				if String(remembered["key"]) != "" and remembered["key"] == context.get("key", ""):
					play(skill, int(remembered["item"]), 1, xp["source"], [])
		experience.erase(skill)

func _is_sip(name: String, lost: Array) -> bool:
	var base: = name.get_slice("(", 0).strip_edges()
	if not name.ends_with(")"): return false
	for id in lost:
		var old: String = game.items_ui.item_name(int(id))
		if old.ends_with(")") and old.get_slice("(", 0).strip_edges() == base: return true
	return false

func _station(names: Array) -> Dictionary:
	for t in game.interact.targets(game.player.pos, game.player.level, true):
		for nm in names:
			if String(nm) in String(t["name"]).to_lower() and t["kind"] == "loc":
				return _context_at(float(t["x"]), float(t["z"]))
	return {}

func _hands() -> Vector3:
	var p = game.player
	var direction: = Vector3( - sin(p.cam_yaw), 0, - cos(p.cam_yaw))
	return Vector3(p.pos.x, p.height_at(p.pos.x, - p.pos.y) + 0.85, p.pos.y) + direction * 0.65

func _origin(activity: String, source: Dictionary) -> Vector3:
	var at: Vector3 = source.get("at", _hands())
	if Vector2(at.x, at.z).distance_to(game.player.pos) > 5.0: at = _hands()
	if activity in ["Fletching", "Herblore", "Crafting", "Alching"]: return _hands()
	if activity in ["Prayer", "Firemaking", "Runecrafting"]:
		var station: = _station(["altar"] if activity != "Firemaking" else ["fire", "brazier", "campfire"])
		if not station.is_empty(): return station["at"]
	return at

func play(activity: String, id: int, count: int, source: Dictionary = {}, ingredients: Array = [], preview: = false, force_rare: = false) -> void :
	if not enabled() or _blocked() or not Mods.on(game.side, "mod_immersive_skilling"): return
	played += 1
	var start: = _origin(activity, source)
	var rare: = force_rare or (bool(setting("isk_rare", true)) and _rng.randi_range(1, [128, 512, 1024][clampi(int(setting("isk_odds", 1)), 0, 2)]) == 1)
	if rare and not preview: _record_rare(activity, id)
	var colour: = Color("ffd75c") if rare else Activity.colour(activity)
	if bool(setting("isk_particles", true)): _burst(start, colour, activity, rare)
	if id > 0 and bool(setting("isk_props", true)):
		var target: = _hands()
		var pile_key: = ""
		if activity in PILE_SKILLS and bool(setting("isk_piles", true)):
			pile_key = _pile(activity)
			if pile_key != "": target = _pile_target(pile_key, activity)
		elif activity in ["Prayer", "Firemaking", "Construction"]:
			start = _hands()
			target = _origin(activity, source) - Vector3(0, 0.3, 0)
		else:
			target = start + Vector3.UP * 0.15
		var entry: = _launch(id, start, target, 0.7, pile_key, activity, rare)
		if not entry.is_empty() and not ingredients.is_empty() and activity not in PILE_SKILLS:
			for ingredient in ingredients.slice(0, 2): _launch(int(ingredient), _hands() - Vector3(0, 0.3, 0), start, 0.35, "", "Ingredient", false)
	if bool(setting("isk_pops", true)):
		var nm: String = game.items_ui.item_name(id) if id > 0 else activity + " XP"
		_pop(start, ("Golden " if rare else "+%d " % count) + nm, colour)

func play_spell(kind: String, id: int, lost: Array, preview_only: = false) -> void :
	if not enabled() or _blocked() or not skill_on("Magic"): return
	var key: = "enchant" if kind == "bolts" else kind
	if not bool(setting("isk_" + key, true)): return
	played += 1
	last_spell = kind
	var at: = _hands()
	var names: String = game.items_ui.item_name(id)
	var used: = 0
	for ingredient in lost:
		var nm: String = game.items_ui.item_name(int(ingredient))
		names += " " + nm
		if used == 0 and not nm.to_lower().ends_with(" rune") and nm.to_lower() != "coins": used = int(ingredient)
	var colour: = Activity.gem_colour(names)
	if kind == "superheat": colour = Color("ff8c28")
	elif kind == "plank": colour = Color("ffe6b4")
	elif kind == "string": colour = Color("f0f0ff")
	if bool(setting("isk_particles", true)):
		_burst(at, colour, "Fletching" if kind == "plank" else kind, false)

		glow(at, colour)
	if bool(setting("isk_props", true)):
		if used > 0:
			var before: = _launch(used, at - Vector3.UP * 0.15, at + Vector3.UP * 0.1, 0.25, "", "Spell ingredient", false)
			if not before.is_empty():
				before["life"] = 0.25
				before["spin"] = deg_to_rad(900)
		var after: = _launch(id, at + Vector3.UP * 0.15, at, 0.6, "", kind, false)
		if not after.is_empty():
			after["delay"] = 0.2
			after["life"] = 1.65
			after["spin"] = deg_to_rad(500)
	if bool(setting("isk_pops", true)): _pop(at, game.items_ui.item_name(id), colour)

	if preview_only: return

func glow(at: Vector3, colour: Color) -> void :
	if particles.size() >= MAX_PARTICLES: return
	var node: = MeshInstance3D.new()
	var sphere: = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	node.mesh = sphere
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(colour, 0.22)
	mat.emission_enabled = true
	mat.emission = colour
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at
	if game.player.deck_boat != null: node.reparent(game.player.deck_boat, true)
	particles.append({"node": node, "velocity": Vector3.ZERO, "gravity": 0.0, "age": 0.0, "life": 0.45})

func smoke(at: Vector3) -> void :

	if particles.size() >= MAX_PARTICLES: return
	var node: Node3D = preload("res://fx.gd").gfx_node(self, 86)
	if node == null: return
	node.global_position = at
	if game.player.deck_boat != null: node.reparent(game.player.deck_boat, true)
	node.call("play_once", "loop", 1.0)
	particles.append({"node": node, "velocity": Vector3.UP * 0.12, "gravity": 0.0, "age": 0.0, "life": 1.0})


func _pile(activity: String) -> String:
	var key: = activity
	if piles.has(key): return key
	var p = game.player
	var location: = Vector3.INF
	var deck: Node3D = p.deck_boat
	if deck != null:
		location = Vector3(p.pos.x, p.height_at(p.pos.x, - p.pos.y), p.pos.y)
	else:
		var forward: = Vector2( - sin(p.cam_yaw), cos(p.cam_yaw)).normalized()
		var side: = Vector2( - forward.y, forward.x)
		for d in [ - forward + side, - forward - side, side, - side, - forward]:
			var tile: = Vector2(floorf(p.pos.x + d.x) + 0.5, floorf( - p.pos.y + d.y) + 0.5)
			if p._resolve(tile.x, tile.y).distance_to(tile) > 0.05: continue
			if game.world_pack != null and game.world_pack.nearest_water(tile.x, tile.y, p.level, 0.5).x >= 0: continue
			var height: float = p.height_at(tile.x, tile.y)
			if absf(height - p.height_at(p.pos.x, - p.pos.y)) > 0.5: continue
			location = Vector3(tile.x, height, - tile.y)
			break
	if location == Vector3.INF: return ""
	var root: = Node3D.new()
	root.name = "SkillingPile"
	add_child(root)
	root.global_position = location
	if deck != null: root.reparent(deck, true)
	if activity == "Fishing":
		var basket: = Prop.create(5376, 0.65)
		if basket != null: root.add_child(basket)
	piles[key] = {"node": root, "count": 0, "last": _clock, "level": p.level, "deck": deck}
	return key

func _pile_target(key: String, activity: String) -> Vector3:
	var pile: Dictionary = piles[key]
	var cap: int = [3, 6, 10][clampi(int(setting("isk_pile_size", 1)), 0, 2)]
	var index: int = int(pile["count"]) % cap
	if int(pile["count"]) >= cap:
		for entry in props.duplicate():
			if entry.get("pile", "") == key and int(entry.get("slot", -1)) == index: _expire(entry)
	var slot: = Activity.pile_slot(activity, index, cap)
	pile["count"] = int(pile["count"]) + 1
	pile["last"] = _clock
	return (pile["node"] as Node3D).to_global(Vector3(slot.x, slot.y + (0.15 if activity == "Fishing" else 0.0), slot.z))

func _launch(id: int, start: Vector3, target: Vector3, duration: float, pile: String, activity: String, rare: bool) -> Dictionary:
	while props.size() >= MAX_PROPS: _expire(props[0])
	var node: = Prop.create(id, 0.48 if pile != "" else 0.28)
	if node == null:

		var texture: Texture2D = game.items_ui.icon_for(id, 1)
		if texture == null: return {}
		node = Node3D.new()
		var icon: = Sprite3D.new()
		icon.texture = texture
		icon.pixel_size = 0.008
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = false
		node.add_child(icon)
	add_child(node)
	node.global_position = start
	var deck: Node3D = game.player.deck_boat
	if deck != null:
		node.reparent(deck, true)
		start = deck.to_local(start)
		target = deck.to_local(target)
	var slot: int = (int(piles[pile]["count"]) - 1) % [3, 6, 10][clampi(int(setting("isk_pile_size", 1)), 0, 2)] if pile != "" else -1
	var entry: = {"node": node, "start": start, "target": target, "age": 0.0, "duration": duration, "life": 60.0 if pile != "" else 2.3, "pile": pile, "activity": activity, "rare": rare, "slot": slot, "landed": false, "deck": deck}
	props.append(entry)
	return entry

func _burst(at: Vector3, colour: Color, activity: String, rare: bool) -> void :
	if _particle_mesh == null:
		_particle_mesh = BoxMesh.new()
		_particle_mesh.size = Vector3.ONE * 0.025
		_particle_material = StandardMaterial3D.new()
		_particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_particle_material.vertex_color_use_as_albedo = true
	var count: int = [4, 8, 14][clampi(int(setting("isk_amount", 1)), 0, 2)] * (3 if rare else 1)
	for i in count:
		if particles.size() >= MAX_PARTICLES: break
		var mi: = MeshInstance3D.new()
		mi.mesh = _particle_mesh
		var mat: = _particle_material.duplicate() as StandardMaterial3D
		mat.albedo_color = colour
		if activity in ["enchant", "bolts", "string", "superheat"]:
			mat.emission_enabled = true
			mat.emission = colour
			mat.emission_energy_multiplier = 1.5
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = at
		if game.player.deck_boat != null: mi.reparent(game.player.deck_boat, true)
		mi.scale = Vector3(1.7, 0.35, 0.6) if activity in ["Woodcutting", "Fletching", "Construction"] else Vector3.ONE
		particles.append({"node": mi, "velocity": Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.5, 1.1), _rng.randf_range(-0.5, 0.5)), "gravity": 1.6, "age": 0.0, "life": _rng.randf_range(0.45, 0.9)})

func _pop(at: Vector3, text: String, colour: Color) -> void :
	popups = popups.filter( func(n): return is_instance_valid(n))
	while popups.size() >= 12:
		popups.pop_front().queue_free()
	var label: = Label3D.new()
	label.font = preload("res://ui_font.gd").get_font("p12")
	label.font_size = 16
	label.pixel_size = 0.006
	label.text = text
	label.modulate = colour
	label.outline_size = 3
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	add_child(label)
	popups.append(label)
	label.global_position = at + Vector3.UP * 0.25
	if game.player.deck_boat != null: label.reparent(game.player.deck_boat, true)
	var tween: = create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 0.45, 1.2)
	tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.2)
	tween.chain().tween_callback(label.queue_free)

func _record_rare(activity: String, id: int) -> void :
	var skill: = "Smithing" if activity == "Smelting" else "Magic" if activity == "Alching" else activity
	rare_log[skill] = int(rare_log.get(skill, 0)) + 1
	var cfg: = ConfigFile.new()
	cfg.load("user://immersive_skilling.cfg")
	rare_recent.push_front({"skill": skill, "item": id})
	rare_recent = rare_recent.slice(0, 5)
	cfg.set_value(_account, "recent", rare_recent)
	cfg.set_value(_account, "rare", rare_log)
	cfg.save("user://immersive_skilling.cfg")
	var total: = 0
	for value in rare_log.values(): total += int(value)
	var title: = ""
	if total in [1, 5, 25, 100]: title = {1: "First gleam", 5: "Lucky five", 25: "Golden touch", 100: "Midas"}[total]
	if int(rare_log[skill]) == 1 and rare_log.size() in [5, 10, Activity.SKILLS.size()]: title = "All-rounder" if rare_log.size() == 5 else "Gilded hands" if rare_log.size() == 10 else "Gilded everything"
	if title != "": _pop(_hands(), title, Color("ffd75c"))

func _expire(entry: Dictionary) -> void :
	props.erase(entry)
	var node: Node3D = entry["node"]
	if not is_instance_valid(node): return
	var tween: = node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.001, 0.25)
	tween.tween_callback(node.queue_free)

func clear_props(immediate: = false, include_cooking: = true) -> void :
	if include_cooking: cooking.clear()
	for label in popups:
		if is_instance_valid(label): label.queue_free()
	popups.clear()
	for entry in props:
		var prop_node: Node3D = entry["node"]
		if is_instance_valid(prop_node) and prop_node.get_parent() != self: prop_node.reparent(self, true)
	for entry in props.duplicate():
		if immediate:
			var node: Node3D = entry["node"]
			if is_instance_valid(node): node.queue_free()
		else: _expire(entry)
	props.clear()
	for pile in piles.values():
		var node: Node3D = pile["node"]
		if is_instance_valid(node): node.queue_free()
	piles.clear()
	for particle in particles:
		if is_instance_valid(particle["node"]): particle["node"].queue_free()
	particles.clear()

func _process(delta: float) -> void :
	_clock += delta
	if game == null: return
	if not enabled() or _blocked():
		cooking.clear()
		if not props.is_empty() or not piles.is_empty() or not particles.is_empty() or not popups.is_empty(): clear_props(true)
		pending.clear()
		experience.clear()
		return
	var p = game.player
	var phase: = int(game.npcs._me.get("viewPhase", game.npcs._me.get("phase", 0)))
	if p.level != _last_level or phase != _last_phase or (_last_position != Vector2.INF and _last_position.distance_to(p.pos) > 8.0):
		clear_props(true)
		pending.clear()
		experience.clear()
		context.clear()
		_last_items.clear()
	_last_level = p.level
	_last_phase = phase
	_last_position = p.pos
	var skilling_on: = Mods.on(game.side, "mod_immersive_skilling")
	if _skilling_was_enabled and not skilling_on: clear_props(true, false)
	_skilling_was_enabled = skilling_on
	cooking.update(delta)
	_match()
	_ambient()
	for key in piles.keys():
		var pile: Dictionary = piles[key]
		var root: Node3D = pile["node"]
		if not is_instance_valid(root) or (int(setting("isk_clear_when", 0)) == 0 and root.global_position.distance_to(p.global_position) > 4.0) or _clock - float(pile["last"]) > 60.0:
			for entry in props.duplicate():
				if entry["pile"] == key: _expire(entry)
			if is_instance_valid(root): root.queue_free()
			piles.erase(key)
	for entry in props.duplicate():
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			props.erase(entry)
			continue
		entry["age"] = float(entry["age"]) + delta
		var age: = float(entry["age"])
		var duration: = float(entry["duration"])
		var delay: = float(entry.get("delay", 0))
		if age < delay:
			node.visible = false
			continue
		node.visible = true
		age -= delay
		var u: = clampf(age / duration, 0, 1)
		if not bool(entry["landed"]):
			var point: = (entry["start"] as Vector3).lerp(entry["target"], smoothstep(0, 1, u)) + Vector3.UP * (4 * 0.35 * u * (1 - u))
			if entry["deck"] != null and is_instance_valid(entry["deck"]):
				node.global_position = (entry["deck"] as Node3D).to_global(point)
			else:
				node.global_position = point
			if u >= 1:
				entry["landed"] = true
				var key: String = entry["pile"]
				if key != "" and piles.has(key):
					node.reparent(piles[key]["node"], true)
					var slot: = Activity.pile_slot(entry["activity"], int(entry["slot"]), [3, 6, 10][clampi(int(setting("isk_pile_size", 1)), 0, 2)])
					node.rotation.y = slot.w
			node.rotation.y += delta * float(entry.get("spin", 2.2)) * (1 - u)
		if String(entry["pile"]) == "" and age > duration + 0.6:
			var target: Vector3 = entry["target"]
			if entry["deck"] != null and is_instance_valid(entry["deck"]): target = (entry["deck"] as Node3D).to_global(target)
			node.global_position = target.lerp(_hands(), clampf((age - duration - 0.6) / 0.6, 0, 1))
		var size: = minf(1.0, age / 0.18)
		if age > float(entry["life"]) - 0.25: size *= maxf(0, (float(entry["life"]) - age) / 0.25)
		node.scale = Vector3.ONE * maxf(0.001, size)
		for child in node.get_children():
			if child is MeshInstance3D:
				for i in child.mesh.get_surface_count():
					var mat: ShaderMaterial = child.get_surface_override_material(i)
					mat.set_shader_parameter("heat", maxf(0, 1 - age / 1.6) if entry["activity"] in ["Smelting", "Smithing", "superheat"] else 0.0)
					mat.set_shader_parameter("gold", 1.0 if entry["rare"] else 0.0)
		if age > float(entry["life"]): _expire(entry)
	for particle in particles.duplicate():
		particle["age"] = float(particle["age"]) + delta
		var node: Node3D = particle["node"]
		if float(particle["age"]) >= float(particle["life"]):
			node.queue_free()
			particles.erase(particle)
			continue
		particle["velocity"] = (particle["velocity"] as Vector3) - Vector3.UP * delta * float(particle.get("gravity", 1.6))
		node.position += (particle["velocity"] as Vector3) * delta
		node.scale *= pow(0.3, delta)


func preview(activity: String, golden: = false) -> void :
	if activity == "Cooking":
		cooking.preview()
		return
	if activity == "Magic":
		var spells: = ["", "enchant", "bolts", "superheat", "plank", "string"]
		var choice: int = clampi(int(setting("isk_spell_preview", 1)), 0, 5)
		if choice > 0:
			var products: = [995, 2550, 9242, 2351, 960, 1692]
			var used: = [0, 1637, 9339, 440, 1511, 1673]
			play_spell(spells[choice], products[choice], [used[choice]], true)
			return
	var ids: = {"Woodcutting": 1511, "Fishing": 317, "Mining": 438, "Smithing": 2349, "Smelting": 2349, "Fletching": 52, "Firemaking": 1511, "Runecrafting": 556, "Thieving": 995, "Herblore": 91, "Crafting": 1741, "Prayer": 526, "Magic": 995, "Alching": 995, "Farming": 1942, "Hunter": 10006, "Construction": 960, "Cooking": 317}
	var kind: = "Alching" if activity == "Magic" else activity
	play(kind, int(ids.get(activity, 0)), 1, {}, [], true, golden)

func show_panel() -> void :
	if panel == null:
		panel = preload("res://immersive_skilling_ui.gd").new()
		panel.effects = self
		game.hud_layer.add_child(panel)
	panel.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
