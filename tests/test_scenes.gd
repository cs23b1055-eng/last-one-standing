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

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Main menu
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.get_node("%StartButton") != null, "Main menu Play button exists")
	check(menu.get_node("%HowButton") != null, "Main menu How to Play button exists")
	check(menu.get_node("%SettingsButton") != null, "Main menu Settings button exists")
	check(menu.get_node("%CreditsButton") != null, "Main menu Credits button exists")
	menu.get_node("%HowButton").emit_signal("pressed")
	check(menu.get_node("%InfoPanel").visible, "How to Play panel opens")
	menu.get_node("%SettingsButton").emit_signal("pressed")
	check(menu.get_node("%SettingsPanel").visible, "Settings panel opens")
	menu.queue_free()
	await process_frame

	# Intro
	var intro: Node = load("res://scenes/intro.tscn").instantiate()
	root.add_child(intro)
	await process_frame
	await create_timer(1.5).timeout
	check(intro.get_node("%SkipButton") != null, "Intro skip button exists")
	check(intro.get_node("%NarratorLabel").text.length() > 0, "Intro typewriter narration active")
	check(intro.get("contestants").size() == 20, "Intro shows 20 contestants entering")
	check(intro.get_node_or_null("Doll") != null, "Intro shows giant doll")
	intro.queue_free()
	await process_frame

	# Game keyboard input
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var player = game.get("player")
	Input.action_press("move_forward")
	await create_timer(0.8).timeout
	Input.action_release("move_forward")
	check(player.global_position.z < 2.0, "Keyboard WASD/Arrow movement works (z=%.2f)" % player.global_position.z)
	check(game.get_node("%PauseButton") != null, "Pause button exists")
	game.get_node("%PauseButton").emit_signal("pressed")
	check(game.get_node("%PausePanel").visible, "Pause panel opens")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print(e)
	quit(errors.size() > 0)
