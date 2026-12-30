extends RefCounted

# Helper functions for formatting gameplay and results UI.

static func update_hud(alive_label: Label, progress_bar: ProgressBar, progress_label: Label, status_label: Label, contestants: Array, total: int, round_number: int, is_green: bool) -> void:
	var alive := 0
	for c in contestants:
		if is_instance_valid(c) and not bool(c.get("is_eliminated")):
			alive += 1
	if alive_label:
		alive_label.text = "Alive: %d / %d" % [alive, total]
	var prog: float = clampf(GameManager.get_player_progress_percent(), 0.0, 100.0)
	if progress_bar:
		progress_bar.value = prog
	if progress_label:
		progress_label.text = "%d%% to finish" % int(prog)
	if status_label:
		status_label.text = ("RUN!  |  Round %d" if is_green else "FREEZE!  |  Round %d") % round_number

static func format_game_over_stats() -> String:
	return "Progress: %d%%\nSurvivors left: %d / %d\nTime: %s\nRounds survived: %d" % [
		int(GameManager.get_player_progress_percent()),
		max(0, GameManager.alive_contestants),
		GameManager.total_contestants,
		GameManager.format_time(GameManager.time_survived),
		max(0, GameManager.round_number - 1)
	]

static func format_victory_stats() -> String:
	return "You reached safety!\n\nEliminated: %d contestants\nTime: %s\nGreen lights survived: %d\nRounds: %d" % [
		GameManager.eliminated_contestants,
		GameManager.format_time(GameManager.time_survived),
		GameManager.successful_green_phases,
		GameManager.round_number
	]
