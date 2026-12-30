extends Node

signal green_light_started(duration: float)
signal red_light_started(duration: float)
signal countdown_tick(seconds_left: int)
signal countdown_warning(seconds_left: int)
signal phase_ended(was_green: bool)
signal round_cycles_completed(round_number: int)

@export var green_duration: float = 10.0
@export var red_duration_min: float = 3.0
@export var red_duration_max: float = 5.0
@export var cycles_per_round: int = 6

var timer: float = 0.0
var running: bool = false
var current_is_green: bool = true
var last_announced_second: int = -1
var cycle_count_this_round: int = 0
var round_number: int = 1
var rng := RandomNumberGenerator.new()

func configure(green: float, red_min: float, red_max: float, cycles: int = 6) -> void:
	green_duration = green
	red_duration_min = red_min
	red_duration_max = red_max
	cycles_per_round = cycles

func start_match() -> void:
	rng.seed = GameManager.match_seed if GameManager.match_seed != 0 else 12345
	running = true
	cycle_count_this_round = 0
	round_number = 1
	_start_green()

func start_cycle() -> void:
	start_match()

func stop_cycle() -> void:
	running = false

func _pick_red_duration() -> float:
	if GameManager.showdown_active:
		return rng.randf_range(3.0, 4.0)
	return rng.randf_range(red_duration_min, red_duration_max)

func _start_green() -> void:
	current_is_green = true
	timer = green_duration
	last_announced_second = int(ceil(green_duration))
	GameManager.phase = GameManager.Phase.GREEN
	GameManager.phase_timer = timer
	emit_signal("green_light_started", green_duration)
	emit_signal("countdown_tick", int(ceil(timer)))

func _start_red() -> void:
	current_is_green = false
	timer = _pick_red_duration()
	GameManager.red_duration = timer
	last_announced_second = int(ceil(timer))
	GameManager.phase = GameManager.Phase.RED
	GameManager.phase_timer = timer
	emit_signal("red_light_started", timer)
	emit_signal("countdown_tick", int(ceil(timer)))

func is_green() -> bool:
	return current_is_green

func is_red() -> bool:
	return not current_is_green

func get_time_left() -> float:
	return maxf(0.0, timer)

func _process(delta: float) -> void:
	if not running or not GameManager.game_running:
		return
	if GameManager.phase == GameManager.Phase.ENDED:
		running = false
		return

	timer -= delta
	GameManager.phase_timer = maxf(0.0, timer)
	GameManager.time_survived += delta

	var sec := int(ceil(maxf(0.0, timer)))
	if sec != last_announced_second:
		last_announced_second = sec
		emit_signal("countdown_tick", sec)
		GameManager.emit_signal("countdown_updated", sec)
		if sec <= 3 and sec >= 1:
			emit_signal("countdown_warning", sec)
			GameManager.emit_signal("countdown_warning", sec)
		if sec > 0:
			AudioManager.play_count(sec)

	if timer <= 0.0:
		emit_signal("phase_ended", current_is_green)
		if current_is_green:
			GameManager.successful_green_phases += 1
			_start_red()
		else:
			# completed one full green+red cycle
			cycle_count_this_round += 1
			GameManager.cycle_in_round = cycle_count_this_round
			if (not GameManager.showdown_active) and cycle_count_this_round >= cycles_per_round:
				cycle_count_this_round = 0
				round_number += 1
				GameManager.round_number = round_number
				emit_signal("round_cycles_completed", round_number - 1)
				# Controller decides whether to restart round or end; if still running, continue
				if GameManager.game_running and GameManager.phase != GameManager.Phase.ENDED:
					GameManager.emit_signal("round_started", round_number)
					_start_green()
			else:
				_start_green()
