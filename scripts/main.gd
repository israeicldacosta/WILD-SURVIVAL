extends Node2D
## First playable vertical slice. Kept self-contained while the prototype is small.

const WORLD_SIZE := Vector2(2200, 1500)
const DAY_LENGTH := 180.0
const INTERACT_RANGE := 78.0
const SAVE_PATH := "user://wild_survival_save.cfg"
const PLAYER_SPRITE: Texture2D = preload("res://assets/player.svg")
const WOLF_SPRITE: Texture2D = preload("res://assets/wolf.svg")
const BEAR_SPRITE: Texture2D = preload("res://assets/bear.svg")
const TREE_SPRITE: Texture2D = preload("res://assets/tree.svg")
const ROCK_SPRITE: Texture2D = preload("res://assets/rock.svg")
const BERRY_SPRITE: Texture2D = preload("res://assets/berry_bush.svg")
const BRANCH_SPRITE: Texture2D = preload("res://assets/branch.svg")
const CAMPFIRE_SPRITE: Texture2D = preload("res://assets/campfire.svg")
const WALL_SPRITE: Texture2D = preload("res://assets/wall.svg")
const DOOR_SPRITE: Texture2D = preload("res://assets/door.svg")
const ROOF_SPRITE: Texture2D = preload("res://assets/roof.svg")

var player_pos := Vector2(480, 270)
var move_input := Vector2.ZERO
var inventory := {"wood": 0, "branch": 0, "stone": 0, "berries": 0}
var resources: Array[Dictionary] = []
var structures: Array[Dictionary] = []
var wolves: Array[Dictionary] = []
var elapsed := 35.0
var health := 100.0
var hunger := 100.0
var has_axe := false
var has_spear := false
var attack_cooldown := 0.0
var attack_effect_timer := 0.0
var attack_effect_start := Vector2.ZERO
var attack_effect_end := Vector2.ZERO
var game_over := false
var restart_button: Button
var message := "Explore the forest. Gather materials before nightfall."
var message_timer := 5.0
var autosave_timer := 0.0
var hud: CanvasLayer
var hud_layout_nodes: Array[Control] = []
var hud_design_positions: Array[Vector2] = []
var world_camera: Camera2D
var status_label: Label
var inventory_label: Label
var clock_label: Label
var message_label: Label
var health_bar: ProgressBar
var hunger_bar: ProgressBar
var night_overlay: ColorRect
var joystick_vector := Vector2.ZERO
var held_dirs := {"up": false, "down": false, "left": false, "right": false}

func _ready() -> void:
	randomize()
	world_camera = Camera2D.new()
	world_camera.position = player_pos
	world_camera.position_smoothing_enabled = true
	world_camera.position_smoothing_speed = 6.0
	world_camera.limit_left = 0
	world_camera.limit_top = 0
	world_camera.limit_right = int(WORLD_SIZE.x)
	world_camera.limit_bottom = int(WORLD_SIZE.y)
	add_child(world_camera)
	world_camera.make_current()
	_generate_forest()
	_create_wolves()
	_load_game()
	_build_hud()
	if game_over:
		restart_button.visible = true
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	attack_effect_timer = maxf(0.0, attack_effect_timer - delta)
	message_timer = maxf(0.0, message_timer - delta)
	autosave_timer += delta
	if autosave_timer >= 10.0:
		_save_game()
		autosave_timer = 0.0
	if game_over:
		_update_hud()
		return
	var direction := move_input + joystick_vector
	if Input.is_action_pressed("ui_up"): direction.y -= 1.0
	if Input.is_action_pressed("ui_down"): direction.y += 1.0
	if Input.is_action_pressed("ui_left"): direction.x -= 1.0
	if Input.is_action_pressed("ui_right"): direction.x += 1.0
	if direction.length() > 1.0: direction = direction.normalized()
	hunger = maxf(0.0, hunger - 0.55 * delta)
	if hunger <= 0.0:
		health = maxf(0.0, health - 2.5 * delta)
	player_pos += direction * 205.0 * delta
	player_pos.x = clampf(player_pos.x, 30.0, WORLD_SIZE.x - 30.0)
	player_pos.y = clampf(player_pos.y, 30.0, WORLD_SIZE.y - 30.0)
	if is_instance_valid(world_camera): world_camera.position = player_pos
	_update_wolves(delta)
	_update_hud()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if game_over or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	match key_event.keycode:
		KEY_E:
			_gather()
		KEY_Q:
			_craft_axe()
		KEY_R:
			_build_wall()
		KEY_F:
			_build_fire()
		KEY_C:
			_eat_berries()
		KEY_V:
			_craft_spear()
		KEY_X:
			_attack()
		KEY_G:
			_build_door()
		KEY_T:
			_build_roof()
		KEY_H:
			_toggle_nearest_door()
		KEY_B:
			_craft_bandage()
		KEY_N:
			_use_bandage()

func _is_night() -> bool:
	return fposmod(elapsed, DAY_LENGTH) >= DAY_LENGTH * 0.62

func _is_player_under_roof() -> bool:
	for structure in structures:
		if structure.get("kind", "") == "roof" and player_pos.distance_to(structure.pos) <= 65.0:
			return true
	return false

func _time_text() -> String:
	var phase := fposmod(elapsed, DAY_LENGTH) / DAY_LENGTH
	var hour := int(6.0 + phase * 24.0) % 24
	return "%02d:00" % hour

func _generate_forest() -> void:
	for i in range(105):
		var p := Vector2(randf_range(55, WORLD_SIZE.x - 55), randf_range(55, WORLD_SIZE.y - 55))
		if p.distance_to(player_pos) < 100: continue
		var kind: String = ["tree", "tree", "tree", "rock", "branch"][randi_range(0, 4)]
		resources.append({"kind": kind, "pos": p, "alive": true})
	for i in range(28):
		var p := Vector2(randf_range(45, WORLD_SIZE.x - 45), randf_range(45, WORLD_SIZE.y - 45))
		resources.append({"kind": "branch", "pos": p, "alive": true})
	for i in range(14):
		var p := Vector2(randf_range(65, WORLD_SIZE.x - 65), randf_range(65, WORLD_SIZE.y - 65))
		resources.append({"kind": "berry", "pos": p, "alive": true})

func _create_wolves() -> void:
	for i in range(3):
		wolves.append({"kind": "wolf", "pos": Vector2(randf_range(850, 1900), randf_range(250, 1200)), "alive": true, "health": 40.0})
	wolves.append({"kind": "bear", "pos": Vector2(randf_range(1500, 2050), randf_range(950, 1380)), "alive": true, "health": 100.0})

func _update_wolves(delta: float) -> void:
	for wolf in wolves:
		if not wolf.alive: continue
		var p: Vector2 = wolf.pos
		var animal_kind: String = wolf.get("kind", "wolf")
		var chase_speed: float = 58.0 if animal_kind == "bear" else 92.0
		var attack_damage: float = 28.0 if animal_kind == "bear" else 18.0
		var nearest_fire := 99999.0
		var nearest_fire_pos := Vector2.ZERO
		for structure in structures:
			if structure.kind == "fire":
				var fire_distance: float = p.distance_to(structure.pos)
				if fire_distance < nearest_fire:
					nearest_fire = fire_distance
					nearest_fire_pos = structure.pos
		var next_pos := p
		if nearest_fire < 145.0:
			var away_from_fire := (p - nearest_fire_pos).normalized()
			if away_from_fire == Vector2.ZERO:
				away_from_fire = Vector2.RIGHT
			next_pos += away_from_fire * 105.0 * delta
		elif _is_night() and p.distance_to(player_pos) < 520.0:
			var toward_player := (player_pos - p).normalized()
			next_pos += toward_player * chase_speed * delta
			if next_pos.distance_to(player_pos) < 34.0 and not _is_player_under_roof():
				health = maxf(0.0, health - attack_damage * delta)
		else:
			var wander := Vector2(sin(elapsed + p.x), cos(elapsed + p.y)).normalized()
			next_pos += wander * 18.0 * delta
		var blocked := false
		for structure in structures:
			if (structure.kind == "wall" or (structure.kind == "door" and not structure.get("open", false))) and next_pos.distance_to(structure.pos) < 29.0:
				blocked = true
				break
		if not blocked:
			wolf.pos = next_pos
	if health <= 0.0 and not game_over:
		game_over = true
		move_input = Vector2.ZERO
		joystick_vector = Vector2.ZERO
		_notify("Você não sobreviveu à noite. Tente outra estratégia!")
		if is_instance_valid(restart_button):
			restart_button.visible = true
		_save_game()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#456b3b"))
	# Subtle grass flecks
	for i in range(180):
		var x := fposmod(float(i * 173), WORLD_SIZE.x)
		var y := fposmod(float(i * 97), WORLD_SIZE.y)
		draw_circle(Vector2(x, y), 1.5, Color("#5d8249"))
	# Crash-site landmark
	draw_rect(Rect2(350, 210, 110, 42), Color("#59636a"))
	draw_line(Vector2(355, 215), Vector2(445, 245), Color("#c4c7bd"), 5.0)
	draw_line(Vector2(390, 210), Vector2(425, 252), Color("#c4c7bd"), 4.0)
	for node in resources:
		if not node.alive: continue
		var p: Vector2 = node.pos
		match node.kind:
			"tree":
				draw_texture_rect(TREE_SPRITE, Rect2(p - Vector2(24, 24), Vector2(48, 48)), false)
			"rock":
				draw_texture_rect(ROCK_SPRITE, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false)
			"branch":
				draw_texture_rect(BRANCH_SPRITE, Rect2(p - Vector2(16, 8), Vector2(32, 16)), false)
			"berry":
				draw_texture_rect(BERRY_SPRITE, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false)
	for s in structures:
		var p: Vector2 = s.pos
		match s.kind:
			"wall": draw_texture_rect(WALL_SPRITE, Rect2(p - Vector2(24, 12), Vector2(48, 24)), false)
			"door": draw_texture_rect(DOOR_SPRITE, Rect2(p - Vector2(18, 25), Vector2(36, 50)), false)
			"roof": draw_texture_rect(ROOF_SPRITE, Rect2(p - Vector2(38, 28), Vector2(76, 56)), false)
			"fire": draw_texture_rect(CAMPFIRE_SPRITE, Rect2(p - Vector2(18, 18), Vector2(36, 36)), false)
	for wolf in wolves:
		if wolf.alive:
			var p: Vector2 = wolf.pos
			var animal_texture: Texture2D = BEAR_SPRITE if wolf.get("kind", "wolf") == "bear" else WOLF_SPRITE
			var animal_size := Vector2(44, 44) if wolf.get("kind", "wolf") == "bear" else Vector2(36, 36)
			var animal_bob := sin(elapsed * 8.0 + p.x * 0.03) * 1.5
			draw_texture_rect(animal_texture, Rect2(p - animal_size * 0.5 + Vector2(0, animal_bob), animal_size), false)
	# Player
	var player_bob := sin(elapsed * 13.0) * 2.0 if _is_player_moving() else 0.0
	draw_texture_rect(PLAYER_SPRITE, Rect2(player_pos - Vector2(20, 20) + Vector2(0, player_bob), Vector2(40, 40)), false)
	if attack_effect_timer > 0.0:
		var effect_alpha := clampf(attack_effect_timer / 0.18, 0.0, 1.0)
		draw_line(attack_effect_start, attack_effect_end, Color(1.0, 0.88, 0.42, effect_alpha), 6.0, true)
		draw_line(attack_effect_start + Vector2(-4, -7), attack_effect_end + Vector2(-4, -7), Color(1.0, 1.0, 0.82, effect_alpha * 0.8), 2.0, true)
		draw_circle(attack_effect_end, 7.0 * effect_alpha, Color(1.0, 0.55, 0.2, effect_alpha))
	# Night ambience darkens the terrain while keeping characters and objects readable.
	if _is_night():
		draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.035, 0.045, 0.12, 0.34), true)
	# Repaint interactable objects above the night tint for visibility.
	for s in structures:
		var p: Vector2 = s.pos
		match s.kind:
			"wall": draw_texture_rect(WALL_SPRITE, Rect2(p - Vector2(24, 12), Vector2(48, 24)), false)
			"door": draw_texture_rect(DOOR_SPRITE, Rect2(p - Vector2(18, 25), Vector2(36, 50)), false)
			"roof": draw_texture_rect(ROOF_SPRITE, Rect2(p - Vector2(38, 28), Vector2(76, 56)), false)
			"fire": draw_texture_rect(CAMPFIRE_SPRITE, Rect2(p - Vector2(18, 18), Vector2(36, 36)), false)
	for wolf in wolves:
		if wolf.alive:
			var animal_texture: Texture2D = BEAR_SPRITE if wolf.get("kind", "wolf") == "bear" else WOLF_SPRITE
			var animal_size := Vector2(44, 44) if wolf.get("kind", "wolf") == "bear" else Vector2(36, 36)
			var animal_bob := sin(elapsed * 8.0 + wolf.pos.x * 0.03) * 1.5
			draw_texture_rect(animal_texture, Rect2(wolf.pos - animal_size * 0.5 + Vector2(0, animal_bob), animal_size), false)
	draw_texture_rect(PLAYER_SPRITE, Rect2(player_pos - Vector2(20, 20) + Vector2(0, player_bob), Vector2(40, 40)), false)
	if attack_effect_timer > 0.0:
		var effect_alpha := clampf(attack_effect_timer / 0.18, 0.0, 1.0)
		draw_line(attack_effect_start, attack_effect_end, Color(1.0, 0.88, 0.42, effect_alpha), 6.0, true)
		draw_line(attack_effect_start + Vector2(-4, -7), attack_effect_end + Vector2(-4, -7), Color(1.0, 1.0, 0.82, effect_alpha * 0.8), 2.0, true)
		draw_circle(attack_effect_end, 7.0 * effect_alpha, Color(1.0, 0.55, 0.2, effect_alpha))

func _is_player_moving() -> bool:
	if move_input.length() > 0.05 or joystick_vector.length() > 0.05:
		return true
	return Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down") or Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right")

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(292, 142)
	hud.add_child(panel)
	_register_hud_layout(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	clock_label = Label.new()
	inventory_label = Label.new()
	status_label = Label.new()
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(260, 13)
	health_bar.max_value = 100
	health_bar.show_percentage = false
	hunger_bar = ProgressBar.new()
	hunger_bar.custom_minimum_size = Vector2(260, 13)
	hunger_bar.max_value = 100
	hunger_bar.show_percentage = false
	column.add_child(clock_label)
	column.add_child(inventory_label)
	column.add_child(status_label)
	column.add_child(health_bar)
	column.add_child(hunger_bar)
	message_label = Label.new()
	message_label.position = Vector2(300, 12)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	hud.add_child(message_label)
	_register_hud_layout(message_label)
	_add_button("▲", Vector2(82, 350), Vector2(54, 48), func(): _set_dir("up", true), func(): _set_dir("up", false))
	_add_button("▼", Vector2(82, 452), Vector2(54, 48), func(): _set_dir("down", true), func(): _set_dir("down", false))
	_add_button("◀", Vector2(25, 401), Vector2(54, 48), func(): _set_dir("left", true), func(): _set_dir("left", false))
	_add_button("▶", Vector2(139, 401), Vector2(54, 48), func(): _set_dir("right", true), func(): _set_dir("right", false))
	_add_button("COLETAR", Vector2(760, 420), Vector2(175, 48), _gather, func(): pass)
	_add_button("MACHADO", Vector2(760, 474), Vector2(175, 48), _craft_axe, func(): pass)
	_add_button("PAREDE", Vector2(575, 474), Vector2(175, 48), _build_wall, func(): pass)
	_add_button("FOGUEIRA", Vector2(575, 420), Vector2(175, 48), _build_fire, func(): pass)
	_add_button("COMER", Vector2(575, 366), Vector2(175, 48), _eat_berries, func(): pass)
	_add_button("LANÇA", Vector2(390, 474), Vector2(175, 48), _craft_spear, func(): pass)
	_add_button("ATACAR", Vector2(390, 420), Vector2(175, 48), _attack, func(): pass)
	_add_button("CARNE", Vector2(390, 366), Vector2(175, 48), _eat_meat, func(): pass)
	_add_button("PORTA", Vector2(205, 474), Vector2(175, 48), _build_door, func(): pass)
	_add_button("TELHADO", Vector2(205, 420), Vector2(175, 48), _build_roof, func(): pass)
	_add_button("ABRIR/FECHAR", Vector2(205, 366), Vector2(175, 48), _toggle_nearest_door, func(): pass)
	_add_button("CURATIVO", Vector2(205, 312), Vector2(175, 48), _craft_bandage, func(): pass)
	_add_button("USAR CURATIVO", Vector2(390, 312), Vector2(175, 48), _use_bandage, func(): pass)
	restart_button = Button.new()
	restart_button.text = "RECOMEÇAR"
	restart_button.position = Vector2(390, 260)
	restart_button.custom_minimum_size = Vector2(180, 58)
	restart_button.size = Vector2(180, 58)
	restart_button.visible = false
	restart_button.pressed.connect(_restart_game)
	hud.add_child(restart_button)
	_register_hud_layout(restart_button)
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()

func _register_hud_layout(control: Control) -> void:
	hud_layout_nodes.append(control)
	hud_design_positions.append(control.position)

func _hud_scale_for_size(view_size: Vector2) -> float:
	return minf(view_size.x / 960.0, view_size.y / 540.0)

func _layout_hud() -> void:
	if not is_instance_valid(hud):
		return
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var ui_scale := _hud_scale_for_size(view_size)
	var offset := (view_size - Vector2(960.0, 540.0) * ui_scale) * 0.5
	for i in range(hud_layout_nodes.size()):
		var control := hud_layout_nodes[i]
		if not is_instance_valid(control):
			continue
		control.scale = Vector2.ONE * ui_scale
		control.position = hud_design_positions[i] * ui_scale + offset

func _restart_game() -> void:
	player_pos = Vector2(480, 270)
	inventory = {"wood": 0, "branch": 0, "stone": 0, "berries": 0}
	hunger = 100.0
	structures.clear()
	resources.clear()
	wolves.clear()
	elapsed = 35.0
	health = 100.0
	has_axe = false
	has_spear = false
	attack_cooldown = 0.0
	game_over = false
	held_dirs = {"up": false, "down": false, "left": false, "right": false}
	joystick_vector = Vector2.ZERO
	_generate_forest()
	_create_wolves()
	world_camera.position = player_pos
	restart_button.visible = false
	_save_game()
	_notify("Nova tentativa! Prepare seu abrigo antes da noite.")

func _add_button(caption: String, pos: Vector2, size: Vector2, pressed: Callable, released: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.custom_minimum_size = size
	b.size = size
	b.button_down.connect(pressed)
	b.button_up.connect(released)
	hud.add_child(b)
	_register_hud_layout(b)

func _set_dir(dir: String, value: bool) -> void:
	held_dirs[dir] = value
	var v := Vector2.ZERO
	if held_dirs.up: v.y -= 1
	if held_dirs.down: v.y += 1
	if held_dirs.left: v.x -= 1
	if held_dirs.right: v.x += 1
	joystick_vector = v.normalized() if v.length() > 1 else v

func _update_hud() -> void:
	if not is_instance_valid(clock_label): return
	clock_label.text = "WILD SURVIVAL  |  " + _time_text() + ("  🌙 NOITE" if _is_night() else "  ☀ DIA")
	inventory_label.text = "🪵 %d   Galhos %d   Pedra %d   Frutas %d   Carne %d" % [inventory.wood, inventory.branch, inventory.stone, inventory.berries, inventory.get("meat", 0)]
	status_label.text = "Machado: %s | Lança: %s | Curativos: %d" % ["SIM" if has_axe else "NÃO", "SIM" if has_spear else "NÃO", int(inventory.get("bandages", 0))]
	health_bar.value = health
	hunger_bar.value = hunger
	message_label.text = message if message_timer > 0 else "Volte para o abrigo antes da noite!"

func _notify(text: String) -> void:
	message = text
	message_timer = 3.5

func _nearest_resource() -> int:
	var best := -1
	var best_dist := INTERACT_RANGE
	for i in range(resources.size()):
		if not resources[i].alive: continue
		var d: float = player_pos.distance_to(resources[i].pos)
		if d < best_dist:
			best = i
			best_dist = d
	return best

func _gather() -> void:
	var index := _nearest_resource()
	if index < 0:
		_notify("Chegue mais perto de uma árvore, pedra ou galho.")
		return
	var node: Dictionary = resources[index]
	match node.kind:
		"tree":
			if not has_axe:
				_notify("Você precisa fabricar um machado para cortar árvores.")
				return
			inventory.wood += 4
			inventory.branch += 1
			_notify("Árvore derrubada: +4 madeira, +1 galho.")
		"rock":
			inventory.stone += 2
			_notify("Pedras coletadas: +2.")
		"branch":
			inventory.branch += 2
			_notify("Galhos coletados: +2.")
		"berry":
			inventory.berries += 3
			_notify("Frutas silvestres coletadas: +3.")
	resources[index].alive = false
	_save_game()

func _eat_berries() -> void:
	if inventory.berries <= 0:
		_notify("Você não tem frutas. Procure arbustos vermelhos.")
		return
	if hunger >= 100.0:
		_notify("Você não está com fome.")
		return
	inventory.berries -= 1
	hunger = minf(100.0, hunger + 28.0)
	_save_game()
	_notify("Você comeu frutas e recuperou um pouco de fome.")

func _craft_bandage() -> void:
	if inventory.get("berries", 0) < 2 or inventory.get("branch", 0) < 2:
		_notify("Curativo: precisa de 2 frutas e 2 galhos.")
		return
	inventory["berries"] -= 2
	inventory["branch"] -= 2
	inventory["bandages"] = int(inventory.get("bandages", 0)) + 1
	_save_game()
	_notify("Curativo improvisado fabricado! Use USAR CURATIVO para recuperar vida.")

func _use_bandage() -> void:
	var bandages := int(inventory.get("bandages", 0))
	if bandages <= 0:
		_notify("Você não tem curativos. Fabrique um com frutas e galhos.")
		return
	if health >= 100.0:
		_notify("Sua vida já está cheia.")
		return
	inventory["bandages"] = bandages - 1
	health = minf(100.0, health + 35.0)
	_save_game()
	_notify("Curativo usado: +35 de vida.")

func _craft_spear() -> void:
	if has_spear:
		_notify("Você já possui uma lança.")
	elif inventory.branch >= 3 and inventory.stone >= 2:
		inventory.branch -= 3
		inventory.stone -= 2
		has_spear = true
		_save_game()
		_notify("Lança improvisada fabricada! Use ATACAR perto de um animal.")
	else:
		_notify("Lança: precisa de 3 galhos e 2 pedras.")

func _attack() -> void:
	if attack_cooldown > 0.0:
		_notify("Aguarde um instante para atacar novamente.")
		return
	var target_index := -1
	var target_distance := 88.0
	for i in range(wolves.size()):
		if not wolves[i].get("alive", false):
			continue
		var distance: float = player_pos.distance_to(wolves[i].pos)
		if distance < target_distance:
			target_distance = distance
			target_index = i
	if target_index < 0:
		_notify("Nenhum animal ao alcance. Chegue mais perto.")
		return
	var target: Dictionary = wolves[target_index]
	attack_effect_start = player_pos + (target.pos - player_pos).normalized() * 12.0
	attack_effect_end = target.pos
	attack_effect_timer = 0.18
	var damage := 45.0 if has_spear else 12.0
	target["health"] = maxf(0.0, float(target.get("health", 40.0)) - damage)
	attack_cooldown = 0.65
	if target["health"] <= 0.0:
		target["alive"] = false
		inventory["meat"] = int(inventory.get("meat", 0)) + (3 if target.get("kind", "wolf") == "bear" else 2)
		_notify("Animal derrotado! Você coletou carne.")
	else:
		_notify("Acertou o animal! Vida restante: %d" % int(target["health"]))
	_save_game()
	queue_redraw()

func _eat_meat() -> void:
	var meat_count := int(inventory.get("meat", 0))
	if meat_count <= 0:
		_notify("Você não tem carne.")
		return
	if hunger >= 100.0:
		_notify("Você não está com fome.")
		return
	inventory["meat"] = meat_count - 1
	hunger = minf(100.0, hunger + 40.0)
	_save_game()
	_notify("Carne consumida: +40 de fome.")

func _craft_axe() -> void:
	if has_axe:
		_notify("Você já possui um machado.")
	elif inventory.branch >= 2 and inventory.stone >= 2:
		inventory.branch -= 2
		inventory.stone -= 2
		has_axe = true
		_save_game()
		_notify("Machado improvisado fabricado!")
	else:
		_notify("Machado: precisa de 2 galhos e 2 pedras.")

func _build_wall() -> void:
	if inventory.wood < 3:
		_notify("Parede: precisa de 3 madeiras.")
		return
	inventory.wood -= 3
	structures.append({"kind": "wall", "pos": player_pos + Vector2(42, 0)})
	_save_game()
	_notify("Barricada construída!")

func _build_fire() -> void:
	if inventory.wood < 2 or inventory.branch < 2:
		_notify("Fogueira: precisa de 2 madeiras e 2 galhos.")
		return
	inventory.wood -= 2
	inventory.branch -= 2
	structures.append({"kind": "fire", "pos": player_pos + Vector2(0, 42)})
	_save_game()
	_notify("Fogueira acesa. Ela vai ajudar a iluminar seu abrigo!")

func _build_door() -> void:
	if inventory.get("wood", 0) < 4 or inventory.get("branch", 0) < 1:
		_notify("Porta: precisa de 4 madeiras e 1 galho.")
		return
	inventory.wood -= 4
	inventory.branch -= 1
	structures.append({"kind": "door", "pos": player_pos + Vector2(42, 0)})
	_save_game()
	_notify("Porta instalada! Ela bloqueia a passagem dos animais.")

func _build_roof() -> void:
	if inventory.get("wood", 0) < 5 or inventory.get("branch", 0) < 2:
		_notify("Telhado: precisa de 5 madeiras e 2 galhos.")
		return
	inventory.wood -= 5
	inventory.branch -= 2
	structures.append({"kind": "roof", "pos": player_pos + Vector2(0, 48)})
	_save_game()
	_notify("Telhado construído! Seu abrigo ganhou cobertura.")

func _toggle_nearest_door() -> void:
	var nearest_index := -1
	var nearest_distance := 100.0
	for i in range(structures.size()):
		if structures[i].get("kind", "") != "door":
			continue
		var distance: float = player_pos.distance_to(structures[i].pos)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if nearest_index < 0:
		_notify("Nenhuma porta por perto.")
		return
	structures[nearest_index]["open"] = not structures[nearest_index].get("open", false)
	_save_game()
	_notify("Porta aberta." if structures[nearest_index]["open"] else "Porta fechada.")
	queue_redraw()


func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "position", player_pos)
	config.set_value("player", "inventory", inventory)
	config.set_value("player", "health", health)
	config.set_value("player", "hunger", hunger)
	config.set_value("player", "has_axe", has_axe)
	config.set_value("player", "has_spear", has_spear)
	config.set_value("player", "game_over", game_over)
	config.set_value("world", "elapsed", elapsed)
	config.set_value("world", "resources", resources)
	config.set_value("world", "structures", structures)
	config.set_value("world", "wolves", wolves)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a partida: %s" % error)

func _load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	player_pos = config.get_value("player", "position", player_pos)
	player_pos.x = clampf(player_pos.x, 30.0, WORLD_SIZE.x - 30.0)
	player_pos.y = clampf(player_pos.y, 30.0, WORLD_SIZE.y - 30.0)
	inventory = config.get_value("player", "inventory", inventory)
	# Migrate older save files created before food was introduced.
	for item_key in ["wood", "branch", "stone", "berries", "meat", "bandages"]:
		if not inventory.has(item_key):
			inventory[item_key] = 0
	health = clampf(float(config.get_value("player", "health", health)), 0.0, 100.0)
	hunger = clampf(float(config.get_value("player", "hunger", hunger)), 0.0, 100.0)
	has_axe = bool(config.get_value("player", "has_axe", has_axe))
	has_spear = bool(config.get_value("player", "has_spear", has_spear))
	game_over = bool(config.get_value("player", "game_over", game_over))
	elapsed = float(config.get_value("world", "elapsed", elapsed))
	var saved_resources: Variant = config.get_value("world", "resources", resources)
	var saved_structures: Variant = config.get_value("world", "structures", structures)
	var saved_wolves: Variant = config.get_value("world", "wolves", wolves)
	resources.clear()
	structures.clear()
	wolves.clear()
	if saved_resources is Array:
		for item in saved_resources:
			if item is Dictionary: resources.append(item)
	if saved_structures is Array:
		for item in saved_structures:
			if item is Dictionary: structures.append(item)
	if saved_wolves is Array:
		for item in saved_wolves:
			if item is Dictionary:
				if not item.has("kind"): item["kind"] = "wolf"
				if not item.has("health"): item["health"] = 40.0 if item["kind"] == "wolf" else 100.0
				wolves.append(item)
	world_camera.position = player_pos
