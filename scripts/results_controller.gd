extends Control

# Standalone results screen reading GameManager.last_result.
# Can be used by external wrappers or opened directly for inspection.

@onready var title_label: Label = %ResultTitle
@onready var stats_label: Label = %ResultStats
@onready var retry_button: Button = %PlayAgainButton
@onready var menu_button: Button = %BackToMenuButton

func _ready() -> void:
	var res: Dictionary = GameManager.last_result
	if res.is_empty():
		title_label.text = "NO RESULTS YET"
		stats_label.text = "Start a game to see your survival statistics."
	else:
		var won: bool = bool(res.get("won", false))
		title_label.text = "LAST ONE STANDING!" if won else "ELIMINATED"
		stats_label.text = "Progress: %d%%\nAlive: %d / %d\nTime survived: %s\nGreen lights: %d\nEliminations: %d" % [
			int(res.get("player_progress", 0.0)),
			int(res.get("alive_contestants", 0)),
			int(res.get("total_contestants", 20)),
			GameManager.format_time(float(res.get("time_survived", 0.0))),
			int(res.get("successful_green_phases", 0)),
			int(res.get("total_eliminations", 0))
		]
	retry_button.pressed.connect(func(): AudioManager.play_sfx("button"); get_tree().change_scene_to_file("res://scenes/game.tscn"))
	menu_button.pressed.connect(func(): AudioManager.play_sfx("button"); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
