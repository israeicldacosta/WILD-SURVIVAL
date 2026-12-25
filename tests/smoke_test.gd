extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	assert(packed != null, "Main scene must load")
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame

	assert(game.get("hud") != null, "HUD must be created")
	var inventory: Dictionary = game.get("inventory")
	inventory["berries"] = 2
	game.set("hunger", 50.0)
	game.call("_eat_berries")
	assert(inventory["berries"] == 1, "Eating must consume one berry")
	assert(is_equal_approx(float(game.get("hunger")), 78.0), "Eating must restore 28 hunger")

	inventory["wood"] = 3
	game.call("_build_wall")
	var structures: Array = game.get("structures")
	assert(structures.size() == 1, "Building a wall must add one structure")
	assert(inventory["wood"] == 0, "Building a wall must consume three wood")

	game.call("_restart_game")
	assert(not bool(game.get("game_over")), "Restart must clear game-over state")
	assert(is_equal_approx(float(game.get("health")), 100.0), "Restart must restore health")
	assert(is_equal_approx(float(game.get("hunger")), 100.0), "Restart must restore hunger")
	print("WILD SURVIVAL SMOKE TESTS: PASS")
	game.queue_free()
	quit(0)
