extends Node
## AudioManager: Memutar SFX (.wav/.mp3) dan BGM (.ogg) dengan fallback
## GBA Chiptune Synthesizer bawaan Godot (AudioStreamWAV + AudioStreamGenerator).

const SAMPLE_RATE := 22050
const BGM_MIX_RATE := 22050

var sfx_enabled := true
var bgm_enabled := true
var sfx_volume_db := -6.0
var bgm_volume_db := -12.0

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_file_player: AudioStreamPlayer
var _bgm_synth_player: AudioStreamPlayer
var _bgm_playback: AudioStreamGeneratorPlayback
var _current_track := ""
var _using_synth_bgm := false

# State synthesizer GBA Chiptune
var _bgm_time := 0.0
var _step_timer := 0.0
var _step_idx := 0
var _phase_lead := 0.0
var _phase_bass := 0.0
var _rng := RandomNumberGenerator.new()

const TRACKS := {
	"menu": {
		"bpm": 116.0,
		"lead": [64, 67, 71, 76, 74, 71, 67, 64, 60, 64, 67, 72, 71, 67, 64, 59],
		"bass": [40, 40, 47, 40, 43, 43, 47, 43, 36, 36, 43, 36, 35, 35, 43, 35],
	},
	"village": {
		"bpm": 104.0,
		"lead": [60, 64, 67, 64, 69, 67, 64, 62, 60, 62, 64, 67, 65, 64, 62, 60],
		"bass": [36, 43, 36, 43, 41, 48, 41, 48, 36, 43, 40, 47, 41, 43, 36, 36],
	},
	"battle": {
		"bpm": 144.0,
		"lead": [64, 64, 67, 69, 71, 69, 67, 64, 62, 64, 66, 69, 71, 74, 76, 71],
		"bass": [40, 52, 40, 52, 43, 55, 43, 55, 38, 50, 38, 50, 40, 47, 40, 47],
	},
	"victory": {
		"bpm": 130.0,
		"lead": [60, 64, 67, 72, 72, 71, 72, 76, 74, 72, 71, 69, 67, 71, 72, 76],
		"bass": [36, 43, 48, 43, 41, 48, 43, 48, 38, 45, 43, 47, 36, 43, 48, 36],
	},
	"gameover": {
		"bpm": 78.0,
		"lead": [64, 62, 60, 59, 57, 55, 57, 52, 55, 53, 52, 50, 48, 0, 48, 0],
		"bass": [33, 33, 36, 36, 29, 29, 28, 28, 33, 33, 29, 29, 24, 24, 24, 24],
	},
}


func _ready() -> void:
	_rng.randomize()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_file_player = AudioStreamPlayer.new()
	_bgm_file_player.bus = "Master"
	add_child(_bgm_file_player)

	_bgm_synth_player = AudioStreamPlayer.new()
	_bgm_synth_player.bus = "Master"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = BGM_MIX_RATE
	gen.buffer_length = 0.12
	_bgm_synth_player.stream = gen
	add_child(_bgm_synth_player)

	_preload_sfx()


func _process(delta: float) -> void:
	if _using_synth_bgm and bgm_enabled and _bgm_synth_player.playing:
		_fill_bgm_buffer(delta)


func play_sfx(sfx_name: String, pitch_jitter: float = 0.05) -> void:
	if not sfx_enabled:
		return
	var stream: AudioStream = _sfx_cache.get(sfx_name, null)
	if stream == null:
		stream = _build_synth_sfx(sfx_name)
		_sfx_cache[sfx_name] = stream
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.volume_db = sfx_volume_db
			p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
			p.play()
			return
	# Jika semua channel sibuk, timpa channel pertama
	var first := _sfx_players[0]
	first.stream = stream
	first.volume_db = sfx_volume_db
	first.pitch_scale = 1.0
	first.play()


func play_bgm(track_name: String) -> void:
	if _current_track == track_name:
		return
	_current_track = track_name
	if not bgm_enabled:
		return

	var ogg_path := "res://assets/audio/bgm/%s.ogg" % track_name
	if ResourceLoader.exists(ogg_path):
		var st := load(ogg_path)
		if st != null:
			_bgm_synth_player.stop()
			_using_synth_bgm = false
			_bgm_file_player.stream = st
			_bgm_file_player.volume_db = bgm_volume_db
			_bgm_file_player.play()
			return

	# Fallback chiptune synthesizer bawaan Godot
	_bgm_file_player.stop()
	_using_synth_bgm = true
	_step_idx = 0
	_step_timer = 0.0
	_bgm_synth_player.volume_db = bgm_volume_db
	_bgm_synth_player.play()
	_bgm_playback = _bgm_synth_player.get_stream_playback() as AudioStreamGeneratorPlayback


func stop_bgm() -> void:
	_current_track = ""
	_using_synth_bgm = false
	_bgm_file_player.stop()
	_bgm_synth_player.stop()


func set_bgm_enabled(enabled: bool) -> void:
	bgm_enabled = enabled
	if not enabled:
		_bgm_file_player.stop()
		_bgm_synth_player.stop()
		_using_synth_bgm = false
	elif _current_track != "":
		var t := _current_track
		_current_track = ""
		play_bgm(t)


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled


func _preload_sfx() -> void:
	var external_map := {
		"attack": "res://assets/tinyswords/Sounds/sword.mp3",
		"arrow": "res://assets/tinyswords/Sounds/arrow.mp3",
		"hit": "res://assets/tinyswords/Sounds/arrow_hit.mp3",
		"heal": "res://assets/tinyswords/Sounds/heal.mp3",
		"battle_horn": "res://assets/tinyswords/Sounds/battle.mp3",
		"step": "res://assets/tinyswords/Sounds/run.mp3",
	}
	for k in external_map:
		var wav_path := "res://assets/audio/sfx/%s.wav" % k
		if ResourceLoader.exists(wav_path):
			_sfx_cache[k] = load(wav_path)
		elif ResourceLoader.exists(external_map[k]):
			_sfx_cache[k] = load(external_map[k])


func _build_synth_sfx(sfx_name: String) -> AudioStreamWAV:
	var dur := 0.12
	var f0 := 520.0
	var f1 := 780.0
	var wave_type := "square"
	match sfx_name:
		"tap", "select":
			dur = 0.06; f0 = 660.0; f1 = 880.0; wave_type = "square"
		"command":
			dur = 0.11; f0 = 440.0; f1 = 660.0; wave_type = "square"
		"attack", "hit":
			dur = 0.10; f0 = 280.0; f1 = 90.0; wave_type = "noise_mix"
		"crit":
			dur = 0.18; f0 = 720.0; f1 = 220.0; wave_type = "noise_mix"
		"heal":
			dur = 0.24; f0 = 523.0; f1 = 1046.0; wave_type = "triangle"
		"chop":
			dur = 0.08; f0 = 190.0; f1 = 110.0; wave_type = "noise_mix"
		"mine":
			dur = 0.09; f0 = 920.0; f1 = 620.0; wave_type = "square"
		"gold_bonus":
			dur = 0.22; f0 = 880.0; f1 = 1320.0; wave_type = "square"
		"build", "upgrade":
			dur = 0.24; f0 = 330.0; f1 = 660.0; wave_type = "square"
		"evolve":
			dur = 0.42; f0 = 392.0; f1 = 1174.0; wave_type = "square"
		"throne":
			dur = 0.25; f0 = 440.0; f1 = 880.0; wave_type = "triangle"
		"alert":
			dur = 0.28; f0 = 620.0; f1 = 420.0; wave_type = "square"
		"gameover":
			dur = 0.50; f0 = 320.0; f1 = 110.0; wave_type = "square"
		"victory":
			dur = 0.45; f0 = 523.0; f1 = 1046.0; wave_type = "square"

	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		var env := (1.0 - t) * (1.0 - t)
		phase += freq / float(SAMPLE_RATE)
		if phase >= 1.0:
			phase -= 1.0
		var sample := 0.0
		if wave_type == "square":
			sample = 0.35 if phase < 0.25 else -0.35
		elif wave_type == "triangle":
			sample = (1.0 - 4.0 * absf(phase - 0.5)) * 0.45
		else:
			var sq := 0.3 if phase < 0.5 else -0.3
			sample = sq * 0.5 + randf_range(-0.35, 0.35)
		var val := int(clampf(sample * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _fill_bgm_buffer(_delta: float) -> void:
	if _bgm_playback == null:
		_bgm_playback = _bgm_synth_player.get_stream_playback() as AudioStreamGeneratorPlayback
		if _bgm_playback == null:
			return
	var track: Dictionary = TRACKS.get(_current_track, TRACKS["village"])
	var bpm: float = track["bpm"]
	var step_dur := 60.0 / bpm / 2.0
	var lead_notes: Array = track["lead"]
	var bass_notes: Array = track["bass"]

	var frames_avail := _bgm_playback.get_frames_available()
	var dt := 1.0 / float(BGM_MIX_RATE)
	for _i in frames_avail:
		_step_timer += dt
		if _step_timer >= step_dur:
			_step_timer -= step_dur
			_step_idx = (_step_idx + 1) % lead_notes.size()

		var l_midi: int = lead_notes[_step_idx]
		var b_midi: int = bass_notes[_step_idx]
		var env := clampf(1.0 - (_step_timer / step_dur) * 0.65, 0.15, 1.0)
		var s := 0.0

		if l_midi > 0:
			var l_freq := 440.0 * pow(2.0, float(l_midi - 69) / 12.0)
			_phase_lead = fmod(_phase_lead + l_freq * dt, 1.0)
			s += (0.18 if _phase_lead < 0.25 else -0.18) * env

		if b_midi > 0:
			var b_freq := 440.0 * pow(2.0, float(b_midi - 69) / 12.0)
			_phase_bass = fmod(_phase_bass + b_freq * dt, 1.0)
			s += (1.0 - 4.0 * absf(_phase_bass - 0.5)) * 0.22

		# Perkusi chiptune ringan tiap ketukan genap
		if (_step_idx % 2) == 0 and _step_timer < 0.035:
			s += _rng.randf_range(-0.10, 0.10) * (1.0 - _step_timer / 0.035)

		_bgm_playback.push_frame(Vector2(s, s))
