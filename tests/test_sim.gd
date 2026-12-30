extends SceneTree

var results := []
var matches_to_run := 3
var matches_done := 0

func _initialize() -> void:
	print("=== SIM TEST (new spec) ===")
	await create_timer(0.2).timeout
	_run_next()

func _run_next() -> void:
	if matches_done >= matches_to_run:
		_report()
		quit(0)
		return
	matches_done += 1
	var gm = root.get_node_or_null("/root/GameManager")
	if gm:
		gm.match_seed = 1000 + matches_done
		gm.set_difficulty("Nightmare")
	var scene = load("res://scenes/game.tscn")
	var game = scene.instantiate()
	game.name = "GameSim%d" % matches_done
	root.add_child(game)
	await create_timer(0.5).timeout
	var t := 0.0
	var max_t := 120.0
	while t < max_t:
		await process_frame
		t += 1.0/60.0
		gm = root.get_node_or_null("/root/GameManager")
		if gm == null or not gm.game_running:
			break
		var p = game.get("player")
		if p != null and is_instance_valid(p) and p.has_method("set_input") and p.is_alive():
			if gm.is_green():
				# move toward finish, occasional strafe
				p.call("set_input", Vector2(0, -1), true, false, false, 0.0)
				if int(t * 10) % 25 == 0 and p.has_method("try_attack"):
					p.call("try_attack", false)
			else:
				p.call("set_input", Vector2.ZERO, false, false, false, 0.0)
	gm = root.get_node_or_null("/root/GameManager")
	var res = {}
	if gm and gm.last_result is Dictionary:
		res = gm.last_result.duplicate(true)
	res["sim_time"] = t
	results.append(res)
	print("MATCH %d: won=%s alive=%s reason=%s rounds=%s t=%.1f" % [matches_done, str(res.get("won", false)), str(res.get("alive_contestants", -1)), str(res.get("elimination_reason","")), str(res.get("rounds", -1)), t])
	game.queue_free()
	await create_timer(0.3).timeout
	_run_next()

func _report() -> void:
	var wins := 0
	for r in results:
		if r.get("won", false):
			wins += 1
	print("=== SIM SUMMARY: %d/%d wins ===" % [wins, results.size()])
	for i in range(results.size()):
		var r = results[i]
		print("  #%d seed=%s won=%s reason=%s progress=%.1f rounds=%s" % [i+1, str(r.get("seed")), str(r.get("won")), str(r.get("elimination_reason")), float(r.get("player_progress", 0.0)), str(r.get("rounds"))])
