extends RefCounted




const DUNGEON_NORTH: = 8000.0
const STRONGHOLD_BOX: = Rect2(1840, 5080, 540, 230)

const LAIR_BOXES: = [Rect2(2240, 4672, 64, 64), 
	Rect2(2864, 5351, 13, 19), Rect2(2824, 5296, 19, 13), Rect2(2918, 5318, 19, 14), Rect2(2889, 5258, 19, 18), 
	Rect2(2048, 5632, 128, 64), Rect2(1728, 5120, 64, 128), 
	Rect2(2905, 5186, 40, 34), 
	Rect2(3968, 5504, 256, 320), 
	Rect2(1024, 5568, 192, 192)]

var main: Node3D
var torch: OmniLight3D
var cave_fx: Node3D
var cave_wave: = 0
var cave_left: = 0
var _map_missing: = false


func _init(game: Node3D) -> void :
	main = game


func on_cave(msg: Dictionary) -> void :
	cave_wave = int(msg.get("wave", 0))
	cave_left = int(msg.get("left", 0))
	if main.cave_label == null:
		return
	main.cave_label.visible = cave_wave > 0
	if cave_wave >= 63:
		main.cave_label.text = "Fight Caves: TzTok-Jad"
	else:
		main.cave_label.text = "Fight Caves: wave %d / 62   (monsters left: %d)" % [cave_wave, cave_left]
	main.cave_label.reset_size()
	main.hud.place_cave_label()


func in_dungeon() -> bool:
	var north: = Vector2(main.player.pos.x, - main.player.pos.y)
	if north.x >= 6656 and north.x < 6784 and north.y >= 6784 and north.y < 6912:
		return true
	if preload("res://pvp_arena.gd").contains(north.x, north.y):
		return true
	for b in LAIR_BOXES:
		if (b as Rect2).has_point(north):
			return true
	return - main.player.pos.y >= DUNGEON_NORTH or STRONGHOLD_BOX.has_point(north)




func off_surface() -> bool:
	var WM: = preload("res://world_map_data.gd")
	if WM.meta.is_empty():
		if _map_missing or not WM.load_map():
			_map_missing = true
			return false
	return WM.beyond.has(Vector2i(floori(main.player.pos.x / 64.0), floori( - main.player.pos.y / 64.0)))



func music_ctx() -> Dictionary:
	var ctx: = {"menu": main.menu != null and main.menu.visible}
	if main.boss_ui != null and main.boss_ui.in_fight:
		ctx["boss"] = main.boss_ui.fight_name
	if main.player == null or bool(ctx["menu"]):
		return ctx
	var at: = Vector2(main.player.pos.x, - main.player.pos.y)
	ctx["east"] = at.x
	ctx["north"] = at.y
	ctx["level"] = main.player.level
	ctx["cave"] = main.CAVE_BOX.has_point(at)
	ctx["ring"] = preload("res://pvp_arena.gd").contains(at.x, at.y)
	ctx["skull"] = main.skull_arena != null and main.skull_arena.visible and main.skull_arena.contains(at.x, at.y)
	ctx["hub"] = main.hub != null and main.hub.contains(at.x, at.y)
	ctx["dungeon"] = in_dungeon()
	return ctx



func update_torch() -> void :
	if torch == null:
		torch = OmniLight3D.new()
		torch.light_color = Color(1.0, 0.78, 0.5)
		torch.omni_range = 13.0
		torch.omni_attenuation = 1.2
		torch.shadow_enabled = false
		main.add_child(torch)
	var on: bool = in_dungeon() and not main.VOLCANIC_BOX.has_point(Vector2(main.player.pos.x, - main.player.pos.y))
	torch.visible = on
	torch.light_energy = 2.2
	torch.position = main.player.position + Vector3(0, 2.2, 0)


func update_cave_look() -> void :
	var inside: bool = main.VOLCANIC_BOX.has_point(Vector2(main.player.pos.x, - main.player.pos.y))
	main.gfx.set_cave(inside)
	preload("res://fx.gd").ember_floor = inside
	main.gfx.set_dungeon( not inside and in_dungeon())
	main.gfx.set_sheltered(off_surface())
	update_torch()
	if cave_fx == null:
		cave_fx = preload("res://cave_fx.gd").new()
		main.add_child(cave_fx)
	cave_fx.update(inside, main.player.position, main.gfx.quality)
