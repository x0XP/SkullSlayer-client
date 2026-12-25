extends RefCounted



const FX: = preload("res://fx.gd")

var main: Node3D
var duel_serial: = 0


func _init(game: Node3D) -> void :
	main = game



func on_knockout(killer: int, victim: int, killer_kills: int, victim_kills: int) -> void :
	if main.duel_ui != null and main.duel_ui.in_match:
		return
	var kname: = name_of_slot(killer)
	var vname: = name_of_slot(victim)
	main.duel_label.text = "%s knocked out %s     %s %d - %d %s" % [kname, vname, kname, killer_kills, victim_kills, vname]
	main.duel_label.visible = true
	duel_serial += 1
	var mine: = duel_serial
	await main.get_tree().create_timer(6.0).timeout
	if mine == duel_serial:
		main.duel_label.visible = false


func name_of_slot(slot: int) -> String:
	if slot == main.npcs.my_slot:
		return main.player_name
	return str(main.npcs.player_info.get(slot, {}).get("name", "Player"))


func on_hit_landed(dmg: int, _at: Vector3) -> void :
	if dmg <= 0 or (main.impact != null and main.impact.is_on()):
		return
	main.player.shake(0.08, 0.12)




func on_me_dodged(perfect: bool) -> void :
	if perfect:
		main.sfx.play_ui("c_perfect", -1.0)
	var at: Vector3 = main.player.position + Vector3(0, 2.1, 0)
	if perfect:
		FX.damage_number(main.npcs, at, "Perfect dodge!", Color(0.45, 0.9, 1.0))
		main.flash.color = Color(0.3, 0.7, 1.0, 0.22)
		main.flash.create_tween().tween_property(main.flash, "color:a", 0.0, 0.4)
		if main.impact == null or main.impact.is_on():
			main.npcs.hold_others(main.impact.cfg["general"]["dodge_hold"] / 1000.0 if main.impact != null else 0.22)
	else:
		FX.damage_number(main.npcs, at, "Dodge", Color(0.85, 0.95, 1.0))



func on_me_blocked(parry: bool, stam: float) -> void :
	main.sfx.play_ui("c_parry" if parry else "c_block", -1.0)
	main.player.stamina = stam
	FX.hit_spark(main.npcs, main.player.position + Vector3(0, 1.3, 0))
	main.player.shake(0.12 if parry else 0.08, 0.15)
	if parry:
		FX.damage_number(main.npcs, main.player.position + Vector3(0, 2.1, 0), "Parry!", Color(1.0, 0.9, 0.4))
		main.flash.color = Color(1.0, 0.85, 0.4, 0.2)
		main.flash.create_tween().tween_property(main.flash, "color:a", 0.0, 0.35)
	else:
		FX.damage_number(main.npcs, main.player.position + Vector3(0, 2.1, 0), "Block", Color(0.85, 0.9, 1.0))


func on_me_hit(dmg: int) -> void :
	main.sfx.player_hurt(dmg)
	main.player.play_block()
	if dmg <= 0:
		return
	if main.impact == null or not main.impact.is_on():
		main.player.shake(0.2, 0.25)
	main.flash.color = Color(1, 0, 0, 0.32)
	main.flash.create_tween().tween_property(main.flash, "color:a", 0.0, 0.35)
