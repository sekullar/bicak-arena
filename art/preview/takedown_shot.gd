extends Node
## A hunter with its prey: from the side, out of the eyes of the prey, out of those of the hunter.
## godot --path . --fixed-fps 60 res://art/preview/takedown_shot.tscn -- FOLDER side|prey|wolf [wolf|witch|mimic] [film]

const TIMES := [
	[0.03, 0.12, 0.22, 0.34, 0.55, 0.73, 0.97, 1.24, 1.4, 1.5, 1.7, 1.87, 2.08, 2.29, 2.48, 2.66, 2.85, 3.0, 3.08, 3.2, 3.35, 3.7, 3.9, 4.05, 4.13, 4.18, 4.3, 4.45, 4.65, 4.9],
	[0.03, 0.12, 0.25, 0.45, 0.7, 0.95, 1.15, 1.35, 1.6, 1.85, 2.0, 2.15, 2.3, 2.5, 2.7, 2.9, 3.12, 3.35, 3.6, 3.72, 3.8, 3.86, 3.95, 4.1, 4.3, 4.42, 4.5, 4.62, 4.8, 4.95],
	[0.03, 0.15, 0.35, 0.6, 0.9, 1.2, 1.38, 1.5, 1.58, 1.7, 1.85, 2.05, 2.15, 2.25, 2.45, 2.6, 2.8, 2.95, 3.15, 3.3, 3.45, 3.7, 4.0, 4.16, 4.25, 4.4, 4.55, 4.65, 4.8, 4.95]]
const KINDS := ["wolf", "witch", "mimic"]

var game: Node3D
var folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var view := args[1]
	var film := "film" in args
	var kind := maxi(KINDS.find(args[2]) if args.size() > 2 else 0, 0)
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _frames(40)
	game.forced_kind = kind
	game._open_test_room()
	await _frames(20)
	game._restart_test(1 if view == "wolf" else 0)
	await _frames(80)
	game._bot.passive = true
	game._bot.frozen = view != "prey" or kind == HorrorRules.Kind.MIMIC
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	var prey := 1
	if view == "wolf":
		prey = game.BOT
	game.ui.visible = view != "side"
	# The keys are explained at the start of a round, not in the middle of it.
	game.ui.hud._intro = 0.0
	if view == "side":
		# Two others, watched by the own player.
		game._solo = false
		game._bot.frozen = true
		game._body.teleport(spot + Vector3(-2.0, 0, 1.0))
		game._add_body(77, HorrorRules.Role.SURVIVOR, spot)
		prey = 77
		var hunter: Dictionary = game._bodies[game.BOT]
		hunter.pos = spot + Vector3(-1.5, 0, 0)
		hunter.shown = hunter.pos
		hunter.yaw = -PI / 2
		await _frames(20)
		game._bodies[77].state = HorrorRules.State.PINNED
		game.rules.players[game.BOT].stunned_until = game.rules.clock + 5.2
		var lens := Camera3D.new()
		lens.fov = 50.0
		add_child(lens)
		if kind == HorrorRules.Kind.WOLF:
			lens.look_at_from_position(spot + Vector3(1.3, 1.15, 2.9), spot + Vector3(0.45, 0.75, 0))
		else:
			lens.look_at_from_position(spot + Vector3(0.9, 1.35, 3.4), spot + Vector3(0.2, 1.05, 0))
		lens.make_current()
		game._light_on = false
		game._knife.scale = Vector3.ONE * 0.001
		var lamp := OmniLight3D.new()
		lamp.light_energy = 1.6
		lamp.omni_range = 7.0
		lamp.shadow_enabled = true
		add_child(lamp)
		lamp.global_position = spot + Vector3(2.2, 2.3, 2.2)
	else:
		game._body.teleport(spot)
		game._yaw = PI / 2
		game._pitch = 0.0
		var other: Vector3 = spot + Vector3(-1.5, 0, 0)
		game._bodies[game.BOT].pos = other
		game._bot.place(other)
		await _frames(30)
		if view == "prey":
			game._on_dev("pin_me")
		else:
			game.rules.players[game.BOT].safe_until = 0.0
			game.rules.players[1].stunned_until = 0.0
			game.rules.pin(1, game.BOT)
	var me: int = game.multiplayer.get_unique_id()
	var times: Array = TIMES[kind]
	var next := 0
	var shot := 0
	for i in 480:
		await get_tree().process_frame
		var held: float = game._pinned_for if prey == me else game._bodies[prey].get("held", 0.0) if game._bodies.has(prey) else 9.0
		if held <= 0.0 and i < 150 and not (film and kind == HorrorRules.Kind.WITCH):
			continue
		if view == "side" and held >= 5.0:
			game._bodies[77].state = HorrorRules.State.DEAD
		if film:
			if i % 2 == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [folder, view, shot], 0.88)
				shot += 1
			if held > 5.3 or held <= 0.0 and i > 330:
				break
		elif next < times.size() and held >= times[next]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [folder, view, next])
			next += 1
		elif next >= times.size():
			break
	print("SCENE ", view, " ", next, " ", shot)
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
