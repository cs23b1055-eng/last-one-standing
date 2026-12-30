extends SceneTree

var GM: Node = null
var scene: Node = null
var errors: Array[String] = []
var checks: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		checks.append("PASS: " + label)
		print("PASS: " + label)
	else:
		errors.append("FAIL: " + label)
		print("FAIL: " + label)

func wait_until(cond: Callable, max_seconds: float = 20.0) -> bool:
	var t := 0.0
	while t < max_seconds:
		if cond.call():
			return true
		await process_frame
		t += root.get_process_delta_time()
	return false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	GM = root.get_node("/root/GameManager")
	scene = load("res://scenes/game.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	check(scene != null, "game.tscn instantiated")
	var npcs = scene.get("npcs")
	check(npcs.size() == 19, "19 NPCs spawned (got %d)" % npcs.size())
	check(scene.get("player") != null, "Player spawned")
	check(scene.get("doll") != null, "Doll spawned")
	check(GM.total_contestants == 20, "20 total contestants")
	check(GM.is_green(), "Starts on GREEN LIGHT")
	check(absf(GM.phase_timer - 10.0) < 0.3, "Green light begins at 10 seconds (got %.2f)" % GM.phase_timer)

	var player = scene.get("player")
	var anim = player.get_node_or_null("Model/AnimationPlayer")
	check(anim != null and anim.has_animation("run") and anim.has_animation("idle"), "Player animations built")
	var doll_anim = scene.get("doll").get_node_or_null("Model/AnimationPlayer")
	check(doll_anim != null and doll_anim.has_animation("idle"), "Doll animations built")

	# Run forward during green light
	scene.set("joystick_active", true)
	scene.set("joystick_output", Vector2(0, 1))
	await create_timer(1.5).timeout
	var z_after: float = player.global_position.z
	check(z_after < 2.0, "Player moved forward on green light (z=%.2f)" % z_after)
	check(GM.player_progress > 0.0, "Player progress tracked (%.1f%%)" % GM.get_player_progress_percent())
	var npc_moved := 0
	for npc in npcs:
		if npc.global_position.z < 3.0:
			npc_moved += 1
	check(npc_moved > 10, "NPCs move independently (%d moved)" % npc_moved)

	# Wait for RED LIGHT
	var got_red := await wait_until(func(): return GM.is_red(), 15.0)
	check(got_red, "RED LIGHT started after 10 seconds")
	check(scene.get("doll").get_is_looking_at_players(), "Doll turned toward contestants")

	# Release player; survive red light
	scene.set("joystick_active", false)
	scene.set("joystick_output", Vector2.ZERO)
	var got_green2 := await wait_until(func(): return GM.is_green(), 8.0)
	check(got_green2, "Second GREEN LIGHT started after 3 seconds")
	check(not scene.get("doll").get_is_looking_at_players(), "Doll turned away on green light")
	check(GM.player_alive, "Player survived red light while still")
	check(GM.eliminated_contestants > 0, "NPCs eliminated on red light (%d)" % GM.eliminated_contestants)
	check(GM.successful_green_phases >= 1, "Successful green phases tracked (%d)" % GM.successful_green_phases)

	# Wait for second RED LIGHT
	var got_red2 := await wait_until(func(): return GM.is_red(), 15.0)
	check(got_red2, "Second RED LIGHT started")
	await create_timer(0.55).timeout # grace period
	scene.set("joystick_active", true)
	scene.set("joystick_output", Vector2(0, 1))
	var eliminated_player := await wait_until(func(): return not GM.player_alive, 3.0)
	check(eliminated_player, "Player eliminated when moving during red light")
	var panel_shown := await wait_until(func(): return scene.get("game_over_panel").visible, 4.0)
	check(panel_shown, "Game Over panel shown")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print(e)
	quit(errors.size() > 0)
