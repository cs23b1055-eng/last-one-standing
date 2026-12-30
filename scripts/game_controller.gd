extends Node3D

const CharacterBuilder = preload("res://scripts/character_builder.gd")
const EliminationManager = preload("res://scripts/elimination_manager.gd")

@onready var phase_manager: Node = $PhaseManager
@onready var camera: Camera3D = $Camera3D
@onready var ui: CanvasLayer = $GameUI

var player: CharacterBody3D
var doll: Node3D
var npcs: Array = []
var all_contestants: Array = []

var finish_line_z: float = -130.0
var start_z: float = 2.0
var arena_half_width: float = 8.5

# UI
var countdown_label: Label
var phase_label: Label
var status_label: Label
var alive_label: Label
var round_label: Label
var progress_bar: ProgressBar
var progress_label: Label
var health_bar: ProgressBar
var stamina_bar: ProgressBar
var reason_label: Label
var stats_label: Label
var victory_stats_label: Label
var game_over_panel: Control
var victory_panel: Control
var pause_panel: Control

# camera
var cam_yaw: float = 0.0
var cam_pitch: float = -0.35
var cam_distance: float = 6.5
var cam_height: float = 2.4
var mouse_sensitivity: float = 0.003
var mouse_captured: bool = false

# game state
var game_ended: bool = false
var red_check_active: bool = false
var red_check_delay: float = 0.35
var post_red_grace: float = 0.35
var round_transition_pending: bool = false
var round_transition_timer: float = 0.0
var showdown_intro_pending: bool = false
var red_light_violation_reason := "Moved during RED LIGHT."

# input
var attack_hold_time: float = 0.0
var attack_holding: bool = false
var heavy_triggered: bool = false

func _ready() -> void:
	GameManager.reset()
	GameManager.finish_z = finish_line_z
	GameManager.start_z = start_z
	_cache_ui()
	_build_world()
	_build_doll()
	_spawn_contestants()
	_connect_phase_manager()
	_connect_signals()
	_capture_mouse(true)
	_start_game()

func _cache_ui() -> void:
	countdown_label = get_node_or_null("%CountdownLabel")
	phase_label = get_node_or_null("%PhaseLabel")
	status_label = get_node_or_null("%StatusLabel")
	alive_label = get_node_or_null("%AliveLabel")
	round_label = get_node_or_null("%RoundLabel")
	progress_bar = get_node_or_null("%ProgressBar")
	progress_label = get_node_or_null("%ProgressLabel")
	health_bar = get_node_or_null("%HealthBar")
	stamina_bar = get_node_or_null("%StaminaBar")
	reason_label = get_node_or_null("%ReasonLabel")
	stats_label = get_node_or_null("%StatsLabel")
	victory_stats_label = get_node_or_null("%VictoryStatsLabel")
	game_over_panel = get_node_or_null("%GameOverPanel")
	victory_panel = get_node_or_null("%VictoryPanel")
	pause_panel = get_node_or_null("%PausePanel")
	if game_over_panel: game_over_panel.visible = false
	if victory_panel: victory_panel.visible = false
	if pause_panel: pause_panel.visible = false

func _capture_mouse(capture: bool) -> void:
	mouse_captured = capture
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.07, 0.09, 0.14)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.5, 0.65)
	environment.ambient_light_energy = 0.7
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.25, 0.28, 0.38)
	environment.fog_density = 0.006
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -25, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)

	var red_light := OmniLight3D.new()
	red_light.position = Vector3(0, 6, finish_line_z + 5)
	red_light.light_color = Color(1.0, 0.25, 0.2)
	red_light.light_energy = 1.2
	red_light.omni_range = 25.0
	add_child(red_light)

	var track_end_z: float = finish_line_z - 8.0
	var track_start_z: float = start_z + 4.0
	var track_len: float = track_start_z - track_end_z
	var track_center_z: float = (track_start_z + track_end_z) * 0.5

	# Ground
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(34, 1, track_len + 10.0)
	ground.mesh = ground_mesh
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.22, 0.35, 0.2)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.5, track_center_z)
	add_child(ground)
	var ground_body := StaticBody3D.new()
	var ground_col := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(34, 1, track_len + 10.0)
	ground_col.shape = ground_shape
	ground_body.add_child(ground_col)
	ground_body.position = Vector3(0, -0.5, track_center_z)
	add_child(ground_body)

	# Track
	var track := MeshInstance3D.new()
	var track_mesh := BoxMesh.new()
	track_mesh.size = Vector3(18, 0.05, track_len)
	track.mesh = track_mesh
	var track_mat := StandardMaterial3D.new()
	track_mat.albedo_color = Color(0.45, 0.33, 0.24)
	track_mat.roughness = 0.9
	track.material_override = track_mat
	track.position = Vector3(0, 0.01, track_center_z)
	add_child(track)

	for i in range(-4, 5):
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.08, 0.06, track_len)
		line.mesh = line_mesh
		var line_mat := StandardMaterial3D.new()
		line_mat.albedo_color = Color(0.85, 0.8, 0.7, 0.6)
		line.material_override = line_mat
		line.position = Vector3(i * 2.0, 0.02, track_center_z)
		add_child(line)

	_make_line_marker(Vector3(0, 0.03, start_z), Color(0.9, 0.9, 0.9), "START")
	_make_finish_line(Vector3(0, 0.03, finish_line_z))

	# Walls
	for side in [-1, 1]:
		var fence := MeshInstance3D.new()
		var fence_mesh := BoxMesh.new()
		fence_mesh.size = Vector3(0.3, 2.0, track_len)
		fence.mesh = fence_mesh
		var fence_mat := StandardMaterial3D.new()
		fence_mat.albedo_color = Color(0.35, 0.28, 0.22)
		fence_mat.roughness = 0.9
		fence.material_override = fence_mat
		fence.position = Vector3(side * 9.5, 1.0, track_center_z)
		add_child(fence)
		# collision wall
		var wall_body := StaticBody3D.new()
		var wall_col := CollisionShape3D.new()
		var wall_shape := BoxShape3D.new()
		wall_shape.size = Vector3(0.3, 4.0, track_len)
		wall_col.shape = wall_shape
		wall_body.add_child(wall_col)
		wall_body.position = Vector3(side * 9.5, 2.0, track_center_z)
		add_child(wall_body)

	# Back wall
	var back_wall := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(22, 5, 1)
	back_wall.mesh = back_mesh
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.2, 0.22, 0.3)
	back_wall.material_override = back_mat
	back_wall.position = Vector3(0, 2.5, finish_line_z - 12)
	add_child(back_wall)

	# decorative trees (simple but not primitive placeholders in spirit? these are simple meshes; spec asked no primitives for missing assets - this is environment, keep simple)
	var tree_positions := [Vector3(-12,0,-10), Vector3(12,0,-25), Vector3(-12,0,-45), Vector3(12,0,-65), Vector3(-12,0,-90), Vector3(12,0,-110), Vector3(-5,0,finish_line_z-8), Vector3(5,0,finish_line_z-8), Vector3(0,0,finish_line_z-10)]
	for tp in tree_positions:
		_make_tree(tp)

func _make_line_marker(pos: Vector3, color: Color, text: String) -> void:
	var strip := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(18, 0.06, 0.6)
	strip.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.3
	strip.material_override = mat
	strip.position = pos
	add_child(strip)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.modulate = color
	label.position = pos + Vector3(0, 1.8, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _make_finish_line(pos: Vector3) -> void:
	for i in range(18):
		for j in range(2):
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(1.0, 0.06, 0.5)
			tile.mesh = mesh
			var mat := StandardMaterial3D.new()
			var is_white := ((i + j) % 2) == 0
			mat.albedo_color = Color(0.95, 0.95, 0.95) if is_white else Color(0.1, 0.1, 0.1)
			tile.material_override = mat
			tile.position = pos + Vector3(-8.5 + i * 1.0, 0, -0.25 + j * 0.5)
			add_child(tile)
	var label := Label3D.new()
	label.text = "FINISH"
	label.font_size = 72
	label.modulate = Color(1, 0.9, 0.3)
	label.position = pos + Vector3(0, 2.2, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _make_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.4, 0.25, 0.15)
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0, 1.1, 0)
	add_child(trunk)
	var leaves := MeshInstance3D.new()
	var leaves_mesh := SphereMesh.new()
	leaves_mesh.radius = 1.4
	leaves_mesh.height = 2.4
	leaves.mesh = leaves_mesh
	var leaves_mat := StandardMaterial3D.new()
	leaves_mat.albedo_color = Color(0.15, 0.42, 0.18)
	leaves.material_override = leaves_mat
	leaves.position = pos + Vector3(0, 3.0, 0)
	add_child(leaves)

func _build_doll() -> void:
	var doll_scene := load("res://scenes/doll.tscn")
	if doll_scene:
		doll = doll_scene.instantiate()
		doll.position = Vector3(0, 0, finish_line_z - 4.5)
		add_child(doll)

func _spawn_contestants() -> void:
	all_contestants.clear()
	npcs.clear()
	var names := [
		"Jax", "Mira", "Cole", "Rhea", "Dax", "Lena", "Troy", "Sable",
		"Vik", "Nova", "Bran", "Zara", "Kade", "Nyx", "Rook", "Ivy",
		"Finn", "Echo", "Slate"
	]
	var personalities := ["Aggressive", "Cautious", "Opportunist", "Defender", "Strategist", "Bully"]
	var player_scene := load("res://scenes/player.tscn")
	player = player_scene.instantiate()
	player.name = "Player"
	player.position = Vector3(0, 0, start_z)
	player.set("contestant_name", "You")
	player.set("is_player", true)
	add_child(player)
	all_contestants.append(player)

	var rng := RandomNumberGenerator.new()
	rng.seed = GameManager.match_seed
	for i in range(19):
		var npc_scene := load("res://scenes/npc.tscn")
		var npc = npc_scene.instantiate()
		var nm: String = names[i % names.size()]
		npc.name = "NPC_%d_%s" % [i, nm]
		npc.set("contestant_name", nm)
		npc.set("contestant_id", "npc_%d" % i)
		npc.set("personality_name", personalities[i % personalities.size()])
		var row := i / 5
		var col := i % 5
		var x := (col - 2) * 1.7 + rng.randf_range(-0.2, 0.2)
		var z := start_z + 3.0 + row * 1.8 + rng.randf_range(-0.1, 0.1)
		npc.position = Vector3(x, 0, z)
		add_child(npc)
		npcs.append(npc)
		all_contestants.append(npc)

	GameManager.total_contestants = all_contestants.size()
	GameManager.alive_contestants = all_contestants.size()
	_update_alive_ui()

func _connect_phase_manager() -> void:
	phase_manager.green_light_started.connect(_on_green_light_started)
	phase_manager.red_light_started.connect(_on_red_light_started)
	phase_manager.countdown_tick.connect(_on_countdown_tick)
	phase_manager.countdown_warning.connect(_on_countdown_warning)
	phase_manager.round_cycles_completed.connect(_on_round_cycles_completed)

func _connect_signals() -> void:
	GameManager.game_over.connect(_on_game_over)
	GameManager.player_won.connect(_on_player_won)

func _start_game() -> void:
	GameManager.ensure_seed()
	GameManager.start_game()
	phase_manager.start_match()
	_update_hud_status()

func _on_green_light_started(_duration: float) -> void:
	red_check_active = false
	if phase_label:
		phase_label.text = "GREEN LIGHT"
		phase_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.4))
	if status_label:
		status_label.text = "GO! Move and fight!  |  Round %d  |  Cycle %d/%d" % [GameManager.round_number, max(GameManager.cycle_in_round,1), GameManager.total_cycles_per_round]
	if doll and doll.has_method("set_green"):
		doll.call("set_green")
	_set_hud_flash(Color(0.2, 0.8, 0.2, 0.0))

func _on_red_light_started(_duration: float) -> void:
	red_check_active = false
	if phase_label:
		phase_label.text = "RED LIGHT"
		phase_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	if status_label:
		status_label.text = "FREEZE! No move, no attack!  |  Round %d" % GameManager.round_number
	if doll and doll.has_method("set_red"):
		doll.call("set_red")
	_set_hud_flash(Color(0.8, 0.1, 0.1, 0.0))
	# delay checks slightly to give grace, but spec says "very short grace window"
	await get_tree().create_timer(red_check_delay).timeout
	if GameManager.game_running and GameManager.is_red():
		red_check_active = true

func _on_countdown_tick(sec: int) -> void:
	if countdown_label:
		countdown_label.text = str(sec)
		if sec <= 3:
			countdown_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		else:
			countdown_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.85) if GameManager.is_green() else Color(1.0, 0.75, 0.75))
	_update_hud_status()

func _on_countdown_warning(sec: int) -> void:
	# visual/audio warning at 3,2,1
	if status_label:
		if GameManager.is_green():
			status_label.text = "WARNING %d... RED LIGHT SOON!" % sec
		else:
			status_label.text = "HOLD... %d" % sec
	_flash_warning()

func _flash_warning() -> void:
	var tween := create_tween()
	tween.tween_property(ui, "modulate", Color(1.2, 0.9, 0.9, 1.0), 0.05)
	tween.tween_property(ui, "modulate", Color(1, 1, 1, 1), 0.15)

func _set_hud_flash(_c: Color) -> void:
	pass

func _on_round_cycles_completed(_round_num: int) -> void:
	# end of round: anyone not across finish is eliminated; survivors restart
	if GameManager.showdown_active or not GameManager.game_running:
		return
	# eliminate non-safe contestants
	for c in all_contestants:
		if c == null or not is_instance_valid(c): continue
		if c.has_method("is_alive") and not c.is_alive(): continue
		var crossed: bool = c.get("has_crossed_finish") == true
		if not crossed:
			if c.has_method("eliminate"):
				c.call("eliminate", "Did not cross finish line in time")
	# check end conditions after eliminations
	_update_alive_ui()
	if not GameManager.game_running:
		return
	# survivors restart next round
	if GameManager.player_alive and GameManager.alive_contestants <= 1:
		GameManager.register_player_finish()
		return
	if GameManager.alive_contestants <= 0:
		GameManager.end_game(false)
		return
	_reset_survivors_for_next_round()

func _reset_survivors_for_next_round() -> void:
	# place survivors back at start
	var idx := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = GameManager.match_seed + GameManager.round_number * 100
	for c in all_contestants:
		if c == null or not is_instance_valid(c): continue
		if c.has_method("is_alive") and not c.is_alive(): continue
		var row := idx / 5
		var col := idx % 5
		var x := (col - 2) * 1.7 + rng.randf_range(-0.15, 0.15)
		var z := start_z + (row * 1.6)
		if c == player:
			c.global_position = Vector3(0, 0, start_z)
		else:
			c.global_position = Vector3(x, 0, z)
		if c.has_method("reset_for_round"):
			c.call("reset_for_round")
		idx += 1
	GameManager.cycle_in_round = 0
	_update_alive_ui()
	if status_label:
		status_label.text = "New round! Survivors reset.  |  Round %d" % GameManager.round_number

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured and not _is_paused():
		cam_yaw -= event.relative.x * mouse_sensitivity
		cam_pitch = clamp(cam_pitch - event.relative.y * mouse_sensitivity, -1.1, 0.35)
	if event.is_action_pressed("pause"):
		_toggle_pause()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				attack_holding = true
				attack_hold_time = 0.0
				heavy_triggered = false
			else:
				if attack_holding and not heavy_triggered:
					_try_player_light_attack()
				attack_holding = false
				attack_hold_time = 0.0
				heavy_triggered = false
	# allow recapture
	if event is InputEventMouseButton and event.pressed and not mouse_captured and not _is_paused():
		if not _ui_blocking_mouse():
			_capture_mouse(true)

func _ui_blocking_mouse() -> bool:
	return (game_over_panel and game_over_panel.visible) or (victory_panel and victory_panel.visible) or (pause_panel and pause_panel.visible)

func _process(delta: float) -> void:
	if not GameManager.game_running:
		return
	if _is_paused():
		return
	_update_camera(delta)
	_update_player_input(delta)
	_update_progress()
	_update_alive_ui()
	_update_bars()
	_check_finish_line()
	_check_red_light_violations(delta)
	_check_combat_hits()
	_check_npc_npc_combat()
	_check_end_conditions()
	_update_hud_status()

func _physics_process(_delta: float) -> void:
	pass

func _update_player_input(delta: float) -> void:
	if player == null or not is_instance_valid(player): return
	if not player.is_alive(): return
	# heavy attack hold
	if attack_holding:
		attack_hold_time += delta
		if not heavy_triggered and attack_hold_time >= 0.28:
			heavy_triggered = true
			_try_player_heavy_attack()
	# movement
	var input_dir := Vector2.ZERO
	input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	var sprinting := Input.is_action_pressed("sprint") and input_dir.length() > 0.1
	var blocking := Input.is_action_pressed("block")
	var dodging := Input.is_action_just_pressed("dodge")
	if player.has_method("set_input"):
		player.call("set_input", input_dir, sprinting, blocking, dodging, cam_yaw)

func _try_player_light_attack() -> void:
	if player == null or not player.is_alive(): return
	if GameManager.is_red() and red_check_active:
		# attacking on red is violation
		player.call("eliminate", "Attacked during RED LIGHT.")
		return
	if player.has_method("try_attack"):
		player.call("try_attack", false)

func _try_player_heavy_attack() -> void:
	if player == null or not player.is_alive(): return
	if GameManager.is_red() and red_check_active:
		player.call("eliminate", "Attacked during RED LIGHT.")
		return
	if player.has_method("try_attack"):
		player.call("try_attack", true)

func _update_camera(_delta: float) -> void:
	if player == null or not is_instance_valid(player): return
	var target: Vector3 = player.global_position
	var behind := Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * cam_distance
	var desired := target + behind + Vector3(0, cam_height - cam_pitch * 2.0, 0)
	camera.global_position = camera.global_position.lerp(desired, 0.12)
	var look_at := target + Vector3(0, 1.4, 0) + (-behind.normalized() * 2.0)
	camera.look_at(look_at, Vector3.UP)

func _update_progress() -> void:
	if player == null or not is_instance_valid(player): return
	var total: float = absf(start_z - finish_line_z)
	var prog: float = clampf((start_z - player.global_position.z) / total, 0.0, 1.0)
	GameManager.player_progress = prog
	if progress_bar:
		progress_bar.value = prog * 100.0
	if progress_label:
		progress_label.text = "Progress: %d%%" % int(prog * 100.0)

func _update_bars() -> void:
	if player == null or not is_instance_valid(player): return
	if health_bar and player.has_method("get_health"):
		health_bar.value = player.call("get_health")
	if stamina_bar and player.has_method("get_stamina"):
		stamina_bar.value = player.call("get_stamina")

func _update_alive_ui() -> void:
	var alive := 0
	for c in all_contestants:
		if c != null and is_instance_valid(c) and c.has_method("is_alive") and c.is_alive():
			alive += 1
	GameManager.alive_contestants = alive
	if alive_label:
		alive_label.text = "Alive: %d/%d" % [alive, GameManager.total_contestants]
	if round_label:
		round_label.text = "Round: %d" % GameManager.round_number

func _update_hud_status() -> void:
	if status_label == null: return
	var cycle: int = int(max(GameManager.cycle_in_round, 1))
	if GameManager.is_green():
		status_label.text = "GO! Move and fight!  |  Round %d  |  Cycle %d/%d" % [GameManager.round_number, cycle, GameManager.total_cycles_per_round]
	elif GameManager.is_red():
		status_label.text = "FREEZE! No move, no attack!  |  Round %d  |  Cycle %d/%d" % [GameManager.round_number, cycle, GameManager.total_cycles_per_round]

func _check_finish_line() -> void:
	if GameManager.showdown_active:
		return
	for c in all_contestants:
		if c == null or not is_instance_valid(c): continue
		if not c.has_method("is_alive") or not c.is_alive(): continue
		if c.global_position.z <= finish_line_z:
			if c == player:
				if not GameManager.player_finished:
					GameManager.register_player_finish()
			else:
				# NPC crossed - safe for round; mark crossed
				if c.has_method("mark_crossed_finish"):
					c.call("mark_crossed_finish")
				else:
					c.set("has_crossed_finish", true)

func _check_red_light_violations(_delta: float) -> void:
	if not GameManager.is_red() or not red_check_active:
		return
	# player
	if player != null and is_instance_valid(player) and player.is_alive():
		if player.has_method("is_violating_red_light") and player.call("is_violating_red_light"):
			var reason: String = player.call("get_red_light_reason") if player.has_method("get_red_light_reason") else "Moved during RED LIGHT."
			player.call("eliminate", reason)
	# npcs
	for npc in npcs:
		if npc == null or not is_instance_valid(npc): continue
		if not npc.is_alive(): continue
		if npc.has_method("is_violating_red_light") and npc.call("is_violating_red_light"):
			var reason: String = npc.call("get_red_light_reason") if npc.has_method("get_red_light_reason") else "Moved during RED LIGHT."
			npc.call("eliminate", reason)

func _check_combat_hits() -> void:
	# process pending hits from any contestant
	for attacker in all_contestants:
		if attacker == null or not is_instance_valid(attacker): continue
		if not attacker.has_method("consume_hit_targets"): continue
		var hits: Array = attacker.call("consume_hit_targets")
		for hit in hits:
			if hit == null or not is_instance_valid(hit): continue
			if not hit.has_method("is_alive") or not hit.is_alive(): continue
			if hit == attacker: continue
			var damage: float = attacker.call("get_current_attack_damage") if attacker.has_method("get_current_attack_damage") else 10.0
			var was_blocked := false
			if hit.has_method("receive_hit"):
				was_blocked = hit.call("receive_hit", damage, attacker)
			if hit.has_method("is_alive") and not hit.is_alive():
				if attacker == player:
					GameManager.register_npc_kill(true)
				else:
					GameManager.register_npc_kill(false)

func _check_npc_npc_combat() -> void:
	# NPCs may target each other; handled by their own AI calling try_attack + controller resolving hits
	pass

func _check_end_conditions() -> void:
	if not GameManager.game_running:
		return
	var alive := 0
	var alive_npc: Node = null
	for c in all_contestants:
		if c != null and is_instance_valid(c) and c.has_method("is_alive") and c.is_alive():
			alive += 1
			if c != player:
				alive_npc = c
	if alive <= 0:
		GameManager.end_game(false)
		return
	if player != null and player.is_alive() and alive == 1:
		GameManager.register_player_finish()
		return
	if alive == 2 and not GameManager.showdown_active:
		GameManager.start_showdown()
		if status_label:
			status_label.text = "FINAL SHOWDOWN!"
	if GameManager.showdown_active and player != null and not player.is_alive():
		# player lost showdown
		if not game_ended:
			GameManager.end_game(false)

func _on_player_won() -> void:
	# handled by game over
	pass

func _on_game_over(result: Dictionary) -> void:
	game_ended = true
	_capture_mouse(false)
	phase_manager.stop_cycle()
	if result.get("won", false):
		if victory_panel: victory_panel.visible = true
		if victory_stats_label:
			victory_stats_label.text = "Time: %s\nRounds: %d  |  KOs: %d\nSeed: %d  |  Difficulty: %s" % [
				GameManager.format_time(result.get("time_survived", 0.0)),
				result.get("rounds", 1),
				result.get("player_kills", 0),
				result.get("seed", 0),
				str(result.get("difficulty", ""))
			]
	else:
		if game_over_panel: game_over_panel.visible = true
		if reason_label:
			reason_label.text = str(result.get("elimination_reason", "Eliminated."))
		if stats_label:
			stats_label.text = "Time: %s  |  Progress: %d%%\nSurvivors: %d  |  Round: %d\nSeed: %d  |  Difficulty: %s" % [
				GameManager.format_time(result.get("time_survived", 0.0)),
				int(result.get("player_progress", 0.0)),
				result.get("alive_contestants", 0),
				result.get("rounds", 1),
				result.get("seed", 0),
				str(result.get("difficulty", ""))
			]

func _is_paused() -> bool:
	return pause_panel != null and pause_panel.visible

func _toggle_pause() -> void:
	if game_ended: return
	if pause_panel == null: return
	pause_panel.visible = not pause_panel.visible
	get_tree().paused = pause_panel.visible
	_capture_mouse(not pause_panel.visible)

func _on_pause_button_pressed() -> void:
	_toggle_pause()

func _on_resume_pressed() -> void:
	if pause_panel: pause_panel.visible = false
	get_tree().paused = false
	_capture_mouse(true)

func _on_retry_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
