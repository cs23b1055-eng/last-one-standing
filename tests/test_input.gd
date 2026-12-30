extends SceneTree

var errors: Array[String] = []
var checks: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		checks.append("PASS: " + label)
		print("PASS: " + label)
	else:
		errors.append("FAIL: " + label)
		print("FAIL: " + label)

func wait_until(cond: Callable, max_seconds: float = 10.0) -> bool:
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
	var GM: Node = root.get_node("/root/GameManager")
	var scene: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var base: Control = scene.get_node("%JoystickBase")
	var knob: Control = scene.get_node("%JoystickKnob")
	var center: Vector2 = base.get_global_rect().get_center()
	check(base.get_global_rect().position.x < 250 and base.get_global_rect().position.y > 950,
		"Joystick positioned lower-left (%s)" % str(base.get_global_rect().position))
	var run_btn: Button = scene.get_node("%RunButton")
	check(run_btn.get_global_rect().position.x > 450 and run_btn.get_global_rect().position.y > 950,
		"RUN button positioned lower-right (%s)" % str(run_btn.get_global_rect().position))

	# Simulate touch press + drag upward on virtual joystick
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = center
	base.emit_signal("gui_input", touch)
	check(bool(scene.get("joystick_active")), "ScreenTouch activates joystick")
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = center + Vector2(0, -60)
	base.emit_signal("gui_input", drag)
	check(scene.get("joystick_output").y > 0.7, "ScreenDrag maps upward to forward (%.2f)" % float(scene.get("joystick_output").y))

	run_btn.button_down.emit()
	check(bool(scene.get("run_pressed")), "RUN button press registers")
	var player = scene.get("player")
	var z0: float = player.global_position.z
	await create_timer(1.3).timeout
	check(player.global_position.z < z0 - 5.0,
		"Sprint moves player forward (%.2f -> %.2f)" % [z0, player.global_position.z])
	check(player.move_speed > 6.0, "RUN boosts speed (%.1f)" % player.move_speed)

	var release := InputEventScreenTouch.new()
	release.index = 1
	release.pressed = false
	release.position = drag.position
	base.emit_signal("gui_input", release)
	check(not bool(scene.get("joystick_active")) and scene.get("joystick_output") == Vector2.ZERO,
		"Touch release stops joystick")
	run_btn.button_up.emit()
	check(not bool(scene.get("run_pressed")), "RUN button release registers")

	# Pause / resume / restart buttons
	scene.get_node("%PauseButton").emit_signal("pressed")
	check(paused and scene.get_node("%PausePanel").visible, "Pause freezes the game")
	scene.get_node("%ResumeButton").emit_signal("pressed")
	check(not paused and not scene.get_node("%PausePanel").visible, "Resume unfreezes the game")
	current_scene = scene
	scene.get_node("%RestartButton").emit_signal("pressed")
	await process_frame
	await process_frame
	check(current_scene != null and current_scene != scene and is_instance_valid(current_scene),
		"Restart reloads the gameplay scene")

	# Results screen
	var results: Node = load("res://scenes/results.tscn").instantiate()
	root.add_child(results)
	await process_frame
	check(results.get_node("%ResultTitle").text.length() > 0, "Standalone results screen loads")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print(e)
	quit(errors.size() > 0)
