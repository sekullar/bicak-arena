extends Node
## Bots fight for some simulated minutes; only errors, lost fighters and leaks count. Exit code is the failure count.
## Run: godot --headless --fixed-fps 60 --path . res://tests/soak.tscn -- MAP MODE MINUTES


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var game: Match = main.get_node("Match")
	main.get_node("Menus/MainMenu")._select_mode(int(arguments[1]), false)
	main.get_node("LocalPlayer").autopilot = BotBrain.new()
	main._on_practice_requested("Ben", 0, int(arguments[0]))
	main.get_node("Abilities").dev_mode = false
	game.add_bots(8)
	var failures := 0
	var rounds := [0]
	game.match_restarted.connect(func() -> void: rounds[0] += 1)
	var falls := [0]
	var deaths := [0]
	game.fighter_died.connect(func(_victim: Fighter, _attacker: Fighter) -> void: deaths[0] += 1)
	game.fighter_died.connect(func(victim: Fighter, _attacker: Fighter) -> void: falls[0] += int(victim.death_cause == Match.FELL))
	var dead_since: Dictionary[int, float] = {}
	var nodes := 0
	for second in int(float(arguments[2]) * 60.0):
		for i in 60:
			await get_tree().physics_frame
		if second == 60:
			nodes = get_tree().get_node_count()
		for fighter: Fighter in game.fighters.values():
			if not fighter.global_position.is_finite():
				print("FAIL lost ", fighter.player_name)
				failures += 1
			if fighter.alive or game.over:
				dead_since.erase(fighter.id)
			elif game.clock() - dead_since.get_or_add(fighter.id, game.clock()) > 6.0:
				print("FAIL stays dead ", fighter.player_name)
				failures += 1
			if fighter.alive and game.mode == Match.Mode.RACE and fighter.next_character != fighter.character \
					and game.clock() - fighter.change_at > 12.0:
				print("FAIL does not change: ", fighter.stats.display_name, " ", fighter.statuses.keys(), " idle ", main.get_node("Abilities").is_idle(fighter), " strike ", fighter.strike_at - game.clock())
				failures += 1
	print("SOAK map %s mode %s: %d rounds, deaths %d, falls %d, nodes %d -> %d, %s" % [arguments[0], arguments[1], rounds[0], deaths[0], falls[0], nodes, get_tree().get_node_count(),
			", ".join(game.ranking().map(func(f: Fighter) -> String: return "%s %d/%d" % [f.stats.display_name, f.kills, f.deaths]))])
	get_tree().quit(failures)
