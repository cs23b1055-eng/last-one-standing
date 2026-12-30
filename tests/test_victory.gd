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

	scene.set("run_pressed", true)
	for cycle in range(6):
		if not GM.game_running or GM.player_finished or not GM.player_alive:
			break
		# Green light: run forward
		scene.set("joystick_active", true)
		scene.set("joystick_output", Vector2(0, 1))
		var red := await wait_until(func(): return GM.is_red() or not GM.game_running, 13.0)
		# Immediately release
		scene.set("joystick_active", false)
		scene.set("joystick_output", Vector2.ZERO)
		if not red:
			break
		print("  cycle ", cycle+1, " red: alive=", GM.player_alive, " prog=", GM.get_player_progress_percent(), " rounds=", GM.round_number)
		check(GM.player_alive or GM.player_finished, "Cycle %d: survived green and released before red" % (cycle + 1))
		var green := await wait_until(func(): return GM.is_green() or not GM.game_running, 6.0)
		print("  cycle ", cycle+1, " green2: alive=", GM.player_alive, " prog=", GM.get_player_progress_percent(), " phase=", GM.phase, " timer=", GM.phase_timer)
		if not green:
			break

	check(GM.player_finished, "Player reached the finish line and won (progress=%.1f%%)" % GM.get_player_progress_percent())
	check(GM.player_alive, "Player alive at victory")
	var shown := await wait_until(func(): return scene.get("victory_panel").visible, 4.0)
	check(shown, "Victory panel shown")
	var stats: Label = scene.get("victory_panel").get_node("%VictoryStats")
	check(stats != null and stats.text.length() > 10, "Victory stats populated")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print(e)
	quit(errors.size() > 0)
