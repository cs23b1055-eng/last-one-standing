extends Node

# Procedural soundtrack, sound effects and environmental "action" sounds.
# Everything is synthesized into AudioStreamWAV at runtime (no external audio files).

var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var crowd_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index: int = 0
const SFX_CHANNELS := 12

# cached generated streams
var snd_tick: AudioStream
var snd_go: AudioStream
var snd_stop: AudioStream
var snd_elim: AudioStream
var snd_elim_sting: AudioStream
var snd_win: AudioStream
var snd_lose: AudioStream
var snd_button: AudioStream
var snd_step: AudioStream
var snd_step_heavy: AudioStream
var snd_crowd_step: AudioStream
var snd_count: AudioStream
var snd_type: AudioStream
var snd_servo: AudioStream
var ambient_wind: AudioStream
var crowd_murmur: AudioStream
var count_voices: Array[AudioStream] = [] # index 1..10
var music_menu: AudioStream
var music_game: AudioStream
var music_tense: AudioStream

var crowd_level: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = "Master"
	add_child(music_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	ambient_player.bus = "Master"
	add_child(ambient_player)

	crowd_player = AudioStreamPlayer.new()
	crowd_player.name = "CrowdPlayer"
	crowd_player.bus = "Master"
	add_child(crowd_player)

	for i in SFX_CHANNELS:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = "Master"
		add_child(p)
		sfx_players.append(p)
	_generate_sounds()

func _generate_sounds() -> void:
	# Core gameplay SFX
	snd_tick = _make_tone(880.0, 0.06, 0.25, "square")
	snd_go = _make_chirp(300.0, 700.0, 0.25, 0.35, "sine")
	snd_stop = _make_alarm(220.0, 0.45, 0.45)
	snd_elim = _make_noise_burst(0.35, 0.35)
	snd_elim_sting = _make_elim_sting()
	snd_win = _make_fanfare()
	snd_lose = _make_descending(400.0, 120.0, 0.7, 0.35)
	snd_button = _make_tone(660.0, 0.05, 0.2, "sine")
	snd_step = _make_noise_burst(0.04, 0.08)
	snd_step_heavy = _make_heavy_step()
	snd_crowd_step = _make_crowd_step()
	snd_count = _make_tone(520.0, 0.12, 0.25, "triangle")
	snd_type = _make_typewriter_click()
	snd_servo = _make_servo_turn()

	# Robotic countdown voices for 10..1
	count_voices.resize(11)
	for n in range(1, 11):
		count_voices[n] = _make_robot_count(n)

	# Looping environment layers
	ambient_wind = _make_wind_loop()
	crowd_murmur = _make_crowd_loop()

	# Background music loops
	music_menu = _make_music_loop([220.0, 277.18, 329.63, 277.18], 0.35, 0.18)
	music_game = _make_music_loop([110.0, 110.0, 138.59, 146.83, 110.0, 164.81, 146.83, 138.59], 0.28, 0.16)
	music_tense = _make_music_loop([196.0, 196.0, 233.08, 196.0, 174.61, 196.0, 233.08, 261.63], 0.22, 0.16)

func _db_for_volume(linear: float) -> float:
	if linear <= 0.001:
		return -40.0
	return linear_to_db(clampf(linear, 0.0, 1.0))

func play_music(kind: String) -> void:
	var stream: AudioStream = null
	match kind:
		"menu": stream = music_menu
		"game": stream = music_game
		"tense": stream = music_tense
		_: stream = null
	if stream == null:
		music_player.stop()
		return
	if music_player.stream == stream and music_player.playing:
		music_player.volume_db = _db_for_volume(GameManager.music_volume)
		return
	music_player.stream = stream
	music_player.volume_db = _db_for_volume(GameManager.music_volume)
	music_player.play()

func stop_music() -> void:
	music_player.stop()

func start_ambience(enabled: bool = true) -> void:
	if enabled:
		if ambient_player.stream == null:
			ambient_player.stream = ambient_wind
		ambient_player.volume_db = _db_for_volume(GameManager.music_volume * 0.32)
		if not ambient_player.playing:
			ambient_player.play()
		if crowd_player.stream == null:
			crowd_player.stream = crowd_murmur
		crowd_player.volume_db = _db_for_volume(GameManager.sfx_volume * 0.22 * crowd_level)
		if not crowd_player.playing:
			crowd_player.play()
	else:
		ambient_player.stop()
		crowd_player.stop()

func set_crowd_level(fraction: float) -> void:
	crowd_level = clampf(fraction, 0.0, 1.0)
	if crowd_player and crowd_player.playing:
		crowd_player.volume_db = _db_for_volume(GameManager.sfx_volume * 0.22 * crowd_level)

func update_music_volume() -> void:
	music_player.volume_db = _db_for_volume(GameManager.music_volume)
	if ambient_player:
		ambient_player.volume_db = _db_for_volume(GameManager.music_volume * 0.32)
	if crowd_player:
		crowd_player.volume_db = _db_for_volume(GameManager.sfx_volume * 0.22 * crowd_level)

func update_sfx_volume() -> void:
	update_music_volume()

func play_sfx(kind: String, volume_scale: float = 1.0) -> void:
	var stream: AudioStream = null
	match kind:
		"tick": stream = snd_tick
		"go": stream = snd_go
		"stop": stream = snd_stop
		"elim": stream = snd_elim
		"elim_sting": stream = snd_elim_sting
		"win": stream = snd_win
		"lose": stream = snd_lose
		"button": stream = snd_button
		"step": stream = snd_step
		"step_heavy": stream = snd_step_heavy
		"crowd_step": stream = snd_crowd_step
		"count": stream = snd_count
		"type": stream = snd_type
		"servo": stream = snd_servo
		_: return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % SFX_CHANNELS
	p.stream = stream
	p.volume_db = _db_for_volume(GameManager.sfx_volume * volume_scale)
	p.play()

func play_count(seconds_left: int) -> void:
	if seconds_left > 0 and seconds_left <= 10:
		var p := sfx_players[sfx_index]
		sfx_index = (sfx_index + 1) % SFX_CHANNELS
		p.stream = count_voices[seconds_left]
		p.volume_db = _db_for_volume(GameManager.sfx_volume * 0.55)
		p.play()
	if seconds_left > 0 and seconds_left <= 3:
		play_sfx("tick", 0.9)

# --- Procedural audio generation ---

func _make_wav(samples: PackedFloat32Array, sample_rate: int = 22050) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		var s := int(v * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _make_loop(stream: AudioStreamWAV, sample_count: int) -> AudioStreamWAV:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream

func _make_tone(freq: float, duration: float, volume: float, wave: String = "sine") -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var phase := t * freq * TAU
		var v := 0.0
		match wave:
			"sine":
				v = sin(phase)
			"square":
				v = 1.0 if sin(phase) > 0.0 else -1.0
			"triangle":
				v = 2.0 * abs(2.0 * (t * freq - floor(t * freq + 0.5))) - 1.0
			_:
				v = sin(phase)
		# envelope
		var env := 1.0
		var attack := 0.01
		var release := 0.05
		if t < attack:
			env = t / attack
		elif t > duration - release:
			env = maxf(0.0, (duration - t) / release)
		samples[i] = v * volume * env
	return _make_wav(samples, rate)

func _make_chirp(f0: float, f1: float, duration: float, volume: float, wave: String = "sine") -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var k := t / duration
		var freq := lerpf(f0, f1, k)
		var phase := t * freq * TAU
		var v := sin(phase) if wave == "sine" else (1.0 if sin(phase) > 0.0 else -1.0)
		var env := 1.0
		if t < 0.01:
			env = t / 0.01
		elif t > duration - 0.08:
			env = maxf(0.0, (duration - t) / 0.08)
		samples[i] = v * volume * env
	return _make_wav(samples, rate)

func _make_alarm(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var f := freq * (1.0 + 0.5 * (1.0 if fmod(t * 10.0, 1.0) > 0.5 else 0.0))
		var v := sin(t * f * TAU) * 0.7 + sin(t * f * 2.0 * TAU) * 0.3
		var env := 1.0
		if t > duration - 0.1:
			env = maxf(0.0, (duration - t) / 0.1)
		samples[i] = v * volume * env
	return _make_wav(samples, rate)

func _make_noise_burst(duration: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in count:
		var t := float(i) / rate
		var env := exp(-t * 12.0)
		samples[i] = rng.randf_range(-1.0, 1.0) * volume * env
	return _make_wav(samples, rate)

func _make_descending(f0: float, f1: float, duration: float, volume: float) -> AudioStreamWAV:
	return _make_chirp(f0, f1, duration, volume, "sine")

func _make_fanfare() -> AudioStreamWAV:
	var rate := 22050
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var note_len := 0.15
	var total := note_len * notes.size() + 0.2
	var count := int(total * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var idx := int(t / note_len)
		if idx >= notes.size():
			idx = notes.size() - 1
		var freq: float = float(notes[idx])
		var local_t := t - idx * note_len
		var env := 1.0
		if local_t < 0.01:
			env = local_t / 0.01
		elif local_t > note_len - 0.03:
			env = maxf(0.0, (note_len - local_t) / 0.03)
		samples[i] = (sin(t * freq * TAU) * 0.7 + sin(t * freq * 2.0 * TAU) * 0.2) * 0.35 * env
	return _make_wav(samples, rate)

func _make_music_loop(notes: Array, note_len: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var total := note_len * notes.size()
	var count := int(total * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var idx := int(fmod(t / note_len, notes.size()))
		var freq: float = float(notes[idx])
		var local_t := fmod(t, note_len)
		var env := 1.0
		var attack := 0.01
		var release := 0.04
		if local_t < attack:
			env = local_t / attack
		elif local_t > note_len - release:
			env = maxf(0.0, (note_len - local_t) / release)
		# simple bass + tone
		var v := sin(t * freq * TAU) * 0.6 + sin(t * freq * 0.5 * TAU) * 0.25 + sin(t * freq * 2.0 * TAU) * 0.15
		samples[i] = v * volume * env
	return _make_loop(_make_wav(samples, rate), count)

# --- Action / environmental sounds ---

func _make_typewriter_click() -> AudioStreamWAV:
	# Mechanical key clack: short attack noise + metallic resonant ping + key release
	var rate := 22050
	var duration := 0.045
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for i in count:
		var t := float(i) / rate
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 140.0) * 0.55
		var ping := sin(t * 1650.0 * TAU) * exp(-t * 95.0) * 0.3
		var body := sin(t * 380.0 * TAU) * exp(-t * 110.0) * 0.25
		var release_click := 0.0
		if t > 0.028:
			var rt := t - 0.028
			release_click = rng.randf_range(-1.0, 1.0) * exp(-rt * 220.0) * 0.18
		samples[i] = (click + ping + body + release_click) * 0.55
	return _make_wav(samples, rate)

func _make_servo_turn() -> AudioStreamWAV:
	# Giant doll head motor: rising servo whine, gear teeth and final mechanical clunk
	var rate := 22050
	var duration := 0.42
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3301
	for i in count:
		var t := float(i) / rate
		var k := t / duration
		var motor_freq := lerpf(140.0, 340.0, sin(k * PI * 0.5))
		var motor := sin(t * motor_freq * TAU) * 0.32 + sin(t * motor_freq * 2.0 * TAU) * 0.14
		var gear := (1.0 if fmod(t * 42.0, 1.0) > 0.55 else -1.0) * 0.06
		var friction := rng.randf_range(-1.0, 1.0) * 0.07
		var env := clampf(t / 0.03, 0.0, 1.0) * clampf((duration - t) / 0.1, 0.0, 1.0)
		var clunk := 0.0
		if t > duration - 0.1:
			var ct := t - (duration - 0.1)
			clunk = sin(ct * 95.0 * TAU) * exp(-ct * 35.0) * 0.45 + rng.randf_range(-1.0, 1.0) * exp(-ct * 75.0) * 0.2
		samples[i] = (motor + gear + friction) * env * 0.75 + clunk
	return _make_wav(samples, rate)

func _make_heavy_step() -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.1
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9081
	for i in count:
		var t := float(i) / rate
		var thump := sin(t * lerpf(115.0, 55.0, t / duration) * TAU) * exp(-t * 32.0) * 0.65
		var grit := rng.randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.3
		samples[i] = (thump + grit) * 0.55
	return _make_wav(samples, rate)

func _make_crowd_step() -> AudioStreamWAV:
	# Distant muffled footsteps from the pack of NPC runners
	var rate := 22050
	var duration := 0.065
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4412
	var lp := 0.0
	for i in count:
		var t := float(i) / rate
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		samples[i] = (lp * 0.7 + sin(t * 90.0 * TAU) * 0.2) * exp(-t * 38.0) * 0.35
	return _make_wav(samples, rate)

func _make_elim_sting() -> AudioStreamWAV:
	# Dramatic impact + descending synthetic shriek for an elimination
	var rate := 22050
	var duration := 0.75
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	for i in count:
		var t := float(i) / rate
		var k := t / duration
		var sub := sin(t * lerpf(105.0, 34.0, k) * TAU) * exp(-t * 4.0) * 0.65
		var screech := sin(t * lerpf(720.0, 180.0, k) * TAU) * exp(-t * 5.0) * 0.22
		var burst := rng.randf_range(-1.0, 1.0) * exp(-t * 9.0) * 0.35
		var env := clampf(t / 0.005, 0.0, 1.0)
		samples[i] = (sub + screech + burst) * env * 0.7
	return _make_wav(samples, rate)

func _make_robot_count(n: int) -> AudioStreamWAV:
	# Synthesized robotic number call: two vowel-like formants + glitchy consonant attack
	var rate := 22050
	var duration := 0.24 if n == 10 or n == 1 else 0.2
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + n
	var base := 190.0 + (10 - n) * 9.0
	var f1 := 420.0 + float(n % 3) * 90.0
	var f2 := 950.0 + float(n % 4) * 130.0
	for i in count:
		var t := float(i) / rate
		var k := t / duration
		var pitch := base * (1.12 - 0.2 * k)
		var env := clampf(t / 0.015, 0.0, 1.0) * clampf((duration - t) / 0.05, 0.0, 1.0)
		var consonant := rng.randf_range(-1.0, 1.0) * exp(-t * 70.0) * 0.3
		var voice := sin(t * pitch * TAU) * 0.35
		voice += sin(t * (pitch * 3.0) * TAU) * (0.3 + 0.25 * sin(t * f1 * TAU))
		voice += sin(t * (pitch * 6.0) * TAU) * (0.15 + 0.2 * sin(t * f2 * TAU))
		# robotic ring modulation
		voice *= 0.75 + 0.25 * sin(t * 28.0 * TAU)
		samples[i] = (voice + consonant) * env * 0.55
	return _make_wav(samples, rate)

func _make_wind_loop() -> AudioStreamWAV:
	var rate := 22050
	var duration := 4.0
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5050
	var lp := 0.0
	for i in count:
		var t := float(i) / rate
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.012)
		var gust := 0.55 + 0.45 * sin(t * 1.57) * sin(t * 0.785)
		var drone := sin(t * 55.0 * TAU) * 0.12 + sin(t * 82.4 * TAU) * 0.07
		var edge := clampf(minf(t, duration - t) / 0.08, 0.0, 1.0)
		samples[i] = (lp * 1.8 * gust + drone) * edge * 0.35
	return _make_loop(_make_wav(samples, rate), count)

func _make_crowd_loop() -> AudioStreamWAV:
	var rate := 22050
	var duration := 3.0
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8181
	var lp := 0.0
	for i in count:
		var t := float(i) / rate
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.09)
		var swell := 0.6 + 0.4 * sin(t * 2.1 + sin(t * 0.9))
		var murmur := sin(t * 148.0 * TAU) * 0.12 * swell + sin(t * 213.0 * TAU) * 0.08 * swell
		var edge := clampf(minf(t, duration - t) / 0.06, 0.0, 1.0)
		samples[i] = (lp * 0.85 * swell + murmur) * edge * 0.45
	return _make_loop(_make_wav(samples, rate), count)
