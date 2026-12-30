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
	var AM: Node = root.get_node("/root/AudioManager")
	await process_frame
	await process_frame

	# Music tracks
	for k in ["music_menu", "music_game", "music_tense"]:
		var s: AudioStreamWAV = AM.get(k)
		check(s != null and s.data.size() > 1000, "%s generated (%d bytes)" % [k, s.data.size() if s else 0])
		check(s != null and s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops" % k)

	# Environmental loops
	for k in ["ambient_wind", "crowd_murmur"]:
		var s: AudioStreamWAV = AM.get(k)
		check(s != null and s.data.size() > 10000, "%s generated (%d bytes)" % [k, s.data.size() if s else 0])
		check(s != null and s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops" % k)

	# Action / "doing things" sounds
	for k in ["snd_tick", "snd_go", "snd_stop", "snd_elim", "snd_elim_sting", "snd_win",
			"snd_lose", "snd_button", "snd_step", "snd_step_heavy", "snd_crowd_step",
			"snd_count", "snd_type", "snd_servo"]:
		var s: AudioStreamWAV = AM.get(k)
		check(s != null and s.data.size() > 100, "%s generated" % k)

	# Robotic count voices 1..10
	var voices: Array = AM.get("count_voices")
	check(voices.size() == 11, "10 robotic count voices + index 0")
	var all_voices := true
	for n in range(1, 11):
		if voices[n] == null or voices[n].data.size() < 100:
			all_voices = false
	check(all_voices, "All countdown voice streams populated")

	# Playback paths (no runtime errors)
	AM.play_music("menu")
	AM.play_music("tense")
	AM.play_music("game")
	AM.start_ambience(true)
	AM.set_crowd_level(0.5)
	AM.update_music_volume()
	AM.update_sfx_volume()
	for kind in ["tick", "go", "stop", "elim", "elim_sting", "win", "lose", "button",
			"step", "step_heavy", "crowd_step", "count", "type", "servo"]:
		AM.play_sfx(kind, 0.5)
	for n in range(10, 0, -1):
		AM.play_count(n)
	await process_frame
	check(AM.music_player.playing, "Music player active")
	check(AM.ambient_player.playing and AM.crowd_player.playing, "Ambient wind + crowd players active")
	check(AM.sfx_players.size() >= 8 and AM.sfx_players[0].playing, "SFX channel playback active")
	AM.start_ambience(false)
	AM.stop_music()
	check(not AM.ambient_player.playing, "Ambience stops cleanly")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print(e)
	quit(errors.size() > 0)
