extends Node

signal phase_changed(is_green: bool)
signal countdown_updated(seconds_left: int)
signal countdown_warning(seconds_left: int)
signal contestant_eliminated(id: String, cname: String, is_player: bool, reason: String)
signal player_eliminated(reason: String)
signal player_won()
signal game_started()
signal round_started(round_number: int)
signal round_ended(round_number: int)
signal showdown_started()
signal game_over(result: Dictionary)
signal stats_updated()
signal match_phase_changed(match_phase: String)

enum Phase { GREEN, RED, INTRO, ENDED, SHOWDOWN }
enum MatchPhase { EARLY, MIDDLE, FINAL5, FINAL2 }

var phase: Phase = Phase.INTRO
var match_phase: MatchPhase = MatchPhase.EARLY
var green_duration: float = 10.0
var red_duration: float = 4.0
var phase_timer: float = 0.0
var round_number: int = 1
var cycle_in_round: int = 0 # 1..6
var total_cycles_per_round: int = 6

var total_contestants: int = 20
var alive_contestants: int = 20
var eliminated_contestants: int = 0
var player_alive: bool = true
var player_finished: bool = false
var player_crossed_finish: bool = false
var player_rank: int = 0
var player_progress: float = 0.0
var finish_distance: float = 132.0
var start_z: float = 2.0
var finish_z: float = -130.0

var time_survived: float = 0.0
var successful_green_phases: int = 0
var total_eliminations: int = 0
var game_running: bool = false
var last_result: Dictionary = {}
var elimination_reason: String = ""

# settings / meta
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var skip_intro: bool = false
var difficulty_name: String = "Nightmare"
var difficulty: Dictionary = {}
var match_seed: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var showdown_active: bool = false

# stats
var npc_vs_npc_eliminations: int = 0
var player_kills: int = 0

func _ready() -> void:
	_apply_difficulty(DEFAULT_DIFFICULTY_SAFE())
	ensure_seed()

func DEFAULT_DIFFICULTY_SAFE() -> String:
	# avoid dependency issues at boot
	return "Nightmare"

func ensure_seed() -> void:
	if match_seed == 0:
		randomize()
		match_seed = randi()
	rng.seed = match_seed

func set_difficulty(name: String) -> void:
	_apply_difficulty(name)

func _apply_difficulty(name: String) -> void:
	difficulty_name = name
	var presets := {
		"Easy": {"reaction_delay":0.55,"aggression":0.35,"block_dodge_skill":0.25,"coordination":0.25,"mistake_rate":0.18,"label":"Easy"},
		"Nightmare": {"reaction_delay":0.20,"aggression":0.82,"block_dodge_skill":0.72,"coordination":0.78,"mistake_rate":0.04,"label":"Nightmare"},
		"No Mercy": {"reaction_delay":0.14,"aggression":0.9,"block_dodge_skill":0.85,"coordination":0.9,"mistake_rate":0.02,"label":"No Mercy"}
	}
	if presets.has(name):
		difficulty = presets[name].duplicate(true)
	else:
		difficulty = presets["Nightmare"].duplicate(true)
		difficulty_name = "Nightmare"

func get_difficulty_value(key: String, fallback: float = 0.0) -> float:
	if difficulty.has(key):
		return float(difficulty[key])
	return fallback

func reset() -> void:
	phase = Phase.INTRO
	match_phase = MatchPhase.EARLY
	green_duration = 10.0
	red_duration = 4.0
	phase_timer = 0.0
	round_number = 1
	cycle_in_round = 0
	total_cycles_per_round = 6
	total_contestants = 20
	alive_contestants = 20
	eliminated_contestants = 0
	player_alive = true
	player_finished = false
	player_crossed_finish = false
	player_rank = 0
	player_progress = 0.0
	time_survived = 0.0
	successful_green_phases = 0
	total_eliminations = 0
	game_running = false
	elimination_reason = ""
	showdown_active = false
	npc_vs_npc_eliminations = 0
	player_kills = 0
	ensure_seed()

func start_game() -> void:
	reset()
	game_running = true
	phase = Phase.GREEN
	round_number = 1
	cycle_in_round = 1
	phase_timer = green_duration
	_update_match_phase()
	emit_signal("game_started")
	emit_signal("round_started", round_number)
	emit_signal("phase_changed", true)
	emit_signal("countdown_updated", int(ceil(phase_timer)))
	emit_signal("match_phase_changed", get_match_phase_name())

func is_green() -> bool:
	return phase == Phase.GREEN

func is_red() -> bool:
	return phase == Phase.RED

func is_showdown() -> bool:
	return showdown_active

func get_match_phase_name() -> String:
	match match_phase:
		MatchPhase.EARLY: return "Early"
		MatchPhase.MIDDLE: return "Middle"
		MatchPhase.FINAL5: return "Final 5"
		MatchPhase.FINAL2: return "Final 2"
	return "Early"

func _update_match_phase() -> void:
	var prev := match_phase
	if showdown_active or alive_contestants <= 2:
		match_phase = MatchPhase.FINAL2
	elif alive_contestants <= 5:
		match_phase = MatchPhase.FINAL5
	elif round_number >= 2 or cycle_in_round >= 4:
		match_phase = MatchPhase.MIDDLE
	else:
		match_phase = MatchPhase.EARLY
	if prev != match_phase:
		emit_signal("match_phase_changed", get_match_phase_name())

func register_elimination(is_player: bool, reason: String = "Eliminated") -> void:
	if is_player:
		if not player_alive:
			return
		player_alive = false
		elimination_reason = reason
		eliminated_contestants += 1
		alive_contestants -= 1
		total_eliminations += 1
		emit_signal("contestant_eliminated", "player", "You", true, reason)
		emit_signal("player_eliminated", reason)
		emit_signal("stats_updated")
		_update_match_phase()
		_check_end_conditions()
	else:
		eliminated_contestants += 1
		alive_contestants = max(alive_contestants - 1, 0)
		total_eliminations += 1
		emit_signal("stats_updated")
		_update_match_phase()
		_check_end_conditions()

func register_npc_kill(by_player: bool) -> void:
	if by_player:
		player_kills += 1
	else:
		npc_vs_npc_eliminations += 1

func register_player_finish() -> void:
	if player_finished or not player_alive:
		return
	player_finished = true
	player_crossed_finish = true
	player_rank = (total_contestants - alive_contestants) + 1
	emit_signal("player_won")
	end_game(true)

func get_player_progress_percent() -> float:
	return clampf(player_progress, 0.0, 1.0) * 100.0

func end_game(won: bool) -> void:
	if not game_running:
		return
	game_running = false
	phase = Phase.ENDED
	var result := {
		"won": won,
		"player_alive": player_alive,
		"player_finished": player_finished,
		"player_crossed_finish": player_crossed_finish,
		"player_progress": get_player_progress_percent(),
		"alive_contestants": alive_contestants,
		"eliminated_contestants": eliminated_contestants,
		"total_contestants": total_contestants,
		"time_survived": time_survived,
		"successful_green_phases": successful_green_phases,
		"rounds": round_number,
		"cycles_completed": ((round_number - 1) * total_cycles_per_round) + max(cycle_in_round - 1, 0),
		"total_eliminations": total_eliminations,
		"player_kills": player_kills,
		"npc_vs_npc_eliminations": npc_vs_npc_eliminations,
		"elimination_reason": elimination_reason,
		"difficulty": difficulty_name,
		"seed": match_seed,
		"showdown": showdown_active,
	}
	last_result = result
	emit_signal("game_over", result)

func _check_end_conditions() -> void:
	if not game_running:
		return
	if not player_alive and not player_finished:
		# allow controller to show game over after a beat
		return
	# if player is last alive
	if player_alive and alive_contestants <= 1:
		register_player_finish()
		return
	# showdown trigger when 2 remain
	if alive_contestants == 2 and not showdown_active:
		start_showdown()

func start_showdown() -> void:
	if showdown_active or not game_running:
		return
	showdown_active = true
	match_phase = MatchPhase.FINAL2
	emit_signal("showdown_started")
	emit_signal("match_phase_changed", get_match_phase_name())

func format_time(seconds: float) -> String:
	var s := int(seconds)
	var m := s / 60
	var r := s % 60
	return "%02d:%02d" % [m, r]

func can_move() -> bool:
	return game_running and (phase == Phase.GREEN or phase == Phase.SHOWDOWN or (phase == Phase.RED and false)) and player_alive
