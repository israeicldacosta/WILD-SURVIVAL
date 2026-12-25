extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	for sprite_path in [
		"res://assets/player.svg",
		"res://assets/wolf.svg",
		"res://assets/bear.svg",
		"res://assets/tree.svg",
		"res://assets/rock.svg",
		"res://assets/berry_bush.svg",
		"res://assets/branch.svg",
		"res://assets/campfire.svg",
		"res://assets/wall.svg",
		"res://assets/door.svg",
		"res://assets/roof.svg"
	]:
		assert(ResourceLoader.exists(sprite_path), "Sprite asset must exist: " + sprite_path)
		assert(load(sprite_path) is Texture2D, "Sprite must import as a texture: " + sprite_path)

	var packed: PackedScene = load("res://scenes/main.tscn")
	assert(packed != null, "Main scene must load")
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame

	assert(game.get("hud") != null, "HUD must be created")
	game.set("joystick_vector", Vector2.RIGHT)
	assert(bool(game.call("_is_player_moving")), "Touch movement must activate the player walk animation")
	game.set("joystick_vector", Vector2.ZERO)
	assert(is_equal_approx(float(game.call("_hud_scale_for_size", Vector2(720, 1280))), 0.75), "HUD must scale down for portrait/narrow displays")
	assert(is_equal_approx(float(game.call("_hud_scale_for_size", Vector2(1280, 720))), 4.0 / 3.0), "HUD must scale up for wider displays")
	var spawned_animals: Array = game.get("wolves")
	var has_bear := false
	for animal in spawned_animals:
		if animal.get("kind", "wolf") == "bear": has_bear = true
	assert(has_bear, "Forest must spawn at least one bear")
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

	inventory["wood"] = 2
	inventory["branch"] = 4
	game.call("_build_fire")
	var fire_structures: Array = game.get("structures")
	assert(fire_structures.size() == 2, "Building a campfire must add a fire structure")
	assert(inventory["wood"] == 0 and inventory["branch"] == 2, "Campfire must consume its materials")

	inventory["stone"] = 2
	game.call("_craft_axe")
	assert(bool(game.get("has_axe")), "Crafting must unlock the axe")
	assert(inventory["branch"] == 0 and inventory["stone"] == 0, "Crafting the axe must consume materials")

	inventory["wood"] = 4
	inventory["branch"] = 1
	game.call("_build_door")
	var door_structures: Array = game.get("structures")
	assert(door_structures.size() == 3 and door_structures[2].kind == "door", "Building a door must add a door structure")
	assert(inventory["wood"] == 0 and inventory["branch"] == 0, "Door must consume four wood and one branch")

	inventory["wood"] = 5
	inventory["branch"] = 2
	game.call("_build_roof")
	var roof_structures: Array = game.get("structures")
	assert(roof_structures.size() == 4 and roof_structures[3].kind == "roof", "Building a roof must add a roof structure")
	assert(inventory["wood"] == 0 and inventory["branch"] == 0, "Roof must consume five wood and two branches")
	assert(bool(game.call("_is_player_under_roof")), "A nearby roof must shelter the player")
	var roof_test_structures: Array = game.get("structures")
	var saved_structures_for_roof_test: Array = roof_test_structures.duplicate(true)
	roof_test_structures.clear()
	assert(not bool(game.call("_is_player_under_roof")), "Player must not be sheltered without a roof")
	roof_test_structures.append_array(saved_structures_for_roof_test)

	var shelter_test_pos: Vector2 = game.get("player_pos")
	var shelter_wolves: Array = game.get("wolves")
	var shelter_structures: Array = game.get("structures")
	var saved_shelter_structures: Array = shelter_structures.duplicate(true)
	shelter_structures.clear()
	shelter_structures.append({"kind": "door", "pos": shelter_test_pos + Vector2(42, 0)})
	shelter_wolves.clear()
	shelter_wolves.append({"kind": "wolf", "pos": shelter_test_pos + Vector2(77, 0), "alive": true, "health": 40.0})
	game.set("elapsed", 150.0)
	var wolf_before_door: Vector2 = shelter_wolves[0].pos
	game.call("_update_wolves", 0.1)
	assert(shelter_wolves[0].pos == wolf_before_door, "Closed shelter door must block animal movement")
	game.call("_toggle_nearest_door")
	assert(bool(shelter_structures[0].get("open", false)), "Nearby door must open when toggled")
	game.call("_update_wolves", 0.1)
	assert(shelter_wolves[0].pos != wolf_before_door, "Open shelter door must allow animal movement")
	game.call("_toggle_nearest_door")
	assert(not bool(shelter_structures[0].get("open", false)), "Nearby door must close when toggled again")
	shelter_structures.clear()
	shelter_structures.append_array(saved_shelter_structures)

	var player_position: Vector2 = game.get("player_pos")
	var resources: Array = game.get("resources")
	resources.clear()
	resources.append({"kind": "berry", "pos": player_position + Vector2(10, 0), "alive": true})
	game.call("_gather")
	assert(inventory["berries"] == 4, "Gathering a berry bush must add three berries")

	game.set("hunger", 70.0)
	var eat_key := InputEventKey.new()
	eat_key.keycode = KEY_C
	eat_key.pressed = true
	game.call("_unhandled_input", eat_key)
	assert(inventory["berries"] == 3, "C keyboard shortcut must eat one berry")
	assert(is_equal_approx(float(game.get("hunger")), 98.0), "Keyboard eating must restore hunger")

	var all_structures: Array = game.get("structures")
	var fire_position := Vector2.ZERO
	var found_fire := false
	for structure in all_structures:
		if structure.get("kind", "") == "fire":
			fire_position = structure.pos
			found_fire = true
			break
	assert(found_fire, "Campfire structure must still exist before testing predator repulsion")
	var wolves: Array = game.get("wolves")
	wolves.clear()
	wolves.append({"pos": fire_position + Vector2(20, 0), "alive": true})
	var before_fire_distance: float = wolves[0].pos.distance_to(fire_position)
	game.call("_update_wolves", 0.5)
	var after_fire_distance: float = wolves[0].pos.distance_to(fire_position)
	assert(after_fire_distance > before_fire_distance, "Wolves must move away from a nearby campfire")

	var mutable_structures: Array = game.get("structures")
	mutable_structures.clear()
	wolves.clear()
	game.set("elapsed", 150.0)
	var bear_start: Vector2 = player_position + Vector2(200, 0)
	wolves.append({"kind": "bear", "pos": bear_start, "alive": true})
	game.call("_update_wolves", 1.0)
	var bear_end: Vector2 = wolves[0].pos
	assert(bear_end.distance_to(player_position) < bear_start.distance_to(player_position), "Bear must pursue player at night")

	inventory["berries"] = 2
	inventory["branch"] = 2
	game.call("_craft_bandage")
	assert(int(inventory.get("bandages", 0)) == 1, "Crafting must create one bandage")
	assert(inventory["berries"] == 0 and inventory["branch"] == 0, "Bandage crafting must consume two berries and two branches")
	game.set("health", 60.0)
	game.call("_use_bandage")
	assert(is_equal_approx(float(game.get("health")), 95.0), "Using a bandage must restore 35 health")
	assert(int(inventory["bandages"]) == 0, "Using a bandage must consume one bandage")
	game.set("health", 80.0)
	inventory["bandages"] = 1
	game.call("_use_bandage")
	assert(is_equal_approx(float(game.get("health")), 100.0), "Bandage healing must not exceed maximum health")
	assert(int(inventory["bandages"]) == 0, "Bandage must be consumed when healing below max health")

	inventory["branch"] = 3
	inventory["stone"] = 2
	game.call("_craft_spear")
	assert(bool(game.get("has_spear")), "Crafting must unlock the spear")
	assert(inventory["branch"] == 0 and inventory["stone"] == 0, "Spear crafting must consume materials")
	wolves.clear()
	wolves.append({"kind": "wolf", "pos": player_position + Vector2(30, 0), "alive": true, "health": 40.0})
	game.call("_attack")
	assert(float(game.get("attack_effect_timer")) > 0.0, "A successful attack must trigger a visible hit effect")
	assert(not bool(wolves[0]["alive"]), "Spear attack must defeat a nearby wolf")
	assert(int(inventory.get("meat", 0)) == 2, "Defeating a wolf must drop two meat")
	game.set("hunger", 40.0)
	game.call("_eat_meat")
	assert(int(inventory["meat"]) == 1, "Eating meat must consume one piece")
	assert(is_equal_approx(float(game.get("hunger")), 80.0), "Eating meat must restore 40 hunger")

	game.call("_save_game")
	game.set("health", 12.0)
	game.call("_load_game")
	assert(is_equal_approx(float(game.get("health")), 100.0), "Loading must restore saved health")

	var legacy_save := ConfigFile.new()
	legacy_save.set_value("player", "inventory", {"wood": 4, "branch": 1, "stone": 2})
	legacy_save.set_value("player", "position", Vector2(-100, 9999))
	legacy_save.set_value("player", "health", 150.0)
	legacy_save.set_value("player", "hunger", -5.0)
	assert(legacy_save.save("user://wild_survival_save.cfg") == OK, "Legacy test save must write")
	game.call("_load_game")
	var migrated_inventory: Dictionary = game.get("inventory")
	assert(migrated_inventory.has("berries") and migrated_inventory["berries"] == 0, "Old saves must migrate missing berries")
	assert(is_equal_approx(float(game.get("health")), 100.0), "Loaded health must be clamped")
	assert(is_equal_approx(float(game.get("hunger")), 0.0), "Loaded hunger must be clamped")
	var migrated_position: Vector2 = game.get("player_pos")
	assert(migrated_position.x >= 30.0 and migrated_position.y <= 1470.0, "Loaded position must stay inside world bounds")

	game.call("_restart_game")
	assert(not bool(game.get("game_over")), "Restart must clear game-over state")
	assert(is_equal_approx(float(game.get("health")), 100.0), "Restart must restore health")
	assert(is_equal_approx(float(game.get("hunger")), 100.0), "Restart must restore hunger")
	print("WILD SURVIVAL SMOKE TESTS: PASS")
	game.queue_free()
	quit(0)
