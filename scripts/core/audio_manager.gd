extends Node
signal speech_requested(key: String,locale: String)
signal sfx_played(id: String)

var music := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var effects: Array[AudioStreamPlayer] = []
var effect_cursor := 0
var resting := false
var instrument_active := false
# Music theme of the current area (home, learning, thinking, creative, meadow, lullaby, movement).
var theme := ""
var theme_fade := 0.0
var theme_tween: Tween
# Lines that follow the current one (for example an animal's name, then its voice).
var voice_queue: Array[String] = []
var queue_locale := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name: String in ["Music", "Voice", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	music.bus = "Music"
	voice.bus = "Voice"
	add_child(music)
	add_child(voice)
	voice.finished.connect(_update_music_level)
	voice.finished.connect(_next_in_queue)
	for index: int in range(6):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		effects.append(player)
	music.stream = _theme_stream("home")
	theme = "home"
	SettingsManager.changed.connect(_settings_changed)
	apply_settings()

func apply_settings() -> void:
	for pair: Array in [["Music", "music_volume"], ["Voice", "voice_volume"], ["SFX", "sfx_volume"]]:
		var volume: float = SettingsManager.values[pair[1]]
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(AudioServer.get_bus_index(pair[0]), volume <= 0)
	_update_music_level()
	if SettingsManager.values.music_enabled:
		if not music.playing and music.stream != null:
			music.play()
	else:
		music.stop()
	if SettingsManager.values.voice_volume == 0:
		stop_voice()
	elif not SettingsManager.values.system_voice_enabled and DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()

func _theme_stream(id: String) -> AudioStreamWAV:
	var path := ContentManager.audio_path("music", id)
	if path.is_empty():
		path = ContentManager.audio_path("music", "meadow")
	var stream := load(path) as AudioStreamWAV if not path.is_empty() else null
	if stream != null:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream

# Switch the background music to another area's theme with a short fade.
func play_theme(id: String) -> void:
	if id == theme or id.is_empty():
		return
	theme = id
	var stream := _theme_stream(id)
	if stream == null:
		return
	if theme_tween != null:
		theme_tween.kill()
	if not music.playing or SettingsManager.values.reduced_motion:
		music.stream = stream
		theme_fade = 0.0
		_update_music_level()
		if SettingsManager.values.music_enabled:
			music.play()
		return
	theme_tween = create_tween()
	theme_tween.tween_method(_set_theme_fade, theme_fade, -30.0, 0.35)
	theme_tween.tween_callback(func() -> void:
		music.stream = stream
		if SettingsManager.values.music_enabled:
			music.play())
	theme_tween.tween_method(_set_theme_fade, -30.0, 0.0, 0.6)

func _set_theme_fade(value: float) -> void:
	theme_fade = value
	_update_music_level()

func play_sfx(id: String, pitch_scale := 1.0) -> void:
	var path := ContentManager.audio_path("sfx", id)
	if path.is_empty():
		return
	var player := effects[effect_cursor]
	effect_cursor = (effect_cursor + 1) % effects.size()
	player.stream = load(path) as AudioStream
	player.pitch_scale = pitch_scale
	player.play()
	sfx_played.emit(id)

func say(key: String, locale_override: String = "") -> bool:
	stop_voice()
	var locale: String = SettingsManager.values.locale if locale_override.is_empty() else locale_override
	speech_requested.emit(key,locale)
	if SettingsManager.values.voice_volume <= 0:
		return false
	var path := ContentManager.voice_path(key, locale)
	if not path.is_empty() and ResourceLoader.exists(path):
		voice.stream = load(path) as AudioStream
		voice.play()
		_update_music_level()
		return true
	if not SettingsManager.values.system_voice_enabled or DisplayServer.get_name() == "headless":
		return false
	var voices := DisplayServer.tts_get_voices_for_language(locale)
	if voices.is_empty():
		return false
	var text: String = LocalizationManager.messages.get(locale, {}).get(key, "")
	if text.is_empty():
		return false
	DisplayServer.tts_speak(text, voices[0], int(SettingsManager.values.voice_volume * 100), 1.0, 0.9, 0, true)
	return true

# Say several lines one after another; stop_voice() or a new say() clears the rest.
func say_sequence(keys: Array, locale_override: String = "") -> bool:
	var rest: Array[String] = []
	for key: Variant in keys:
		if not str(key).is_empty():
			rest.append(str(key))
	if rest.is_empty():
		return false
	var first: String = rest.pop_front()
	var started := say(first, locale_override)
	voice_queue = rest
	queue_locale = locale_override
	_skip_if_silent(started)
	return started

# Say a line after the one that is playing now (or at once when nothing is playing).
func say_after(key: String) -> void:
	if voice.playing:
		voice_queue.append(key)
	else:
		say(key)

func _next_in_queue() -> void:
	if voice_queue.is_empty():
		return
	var key: String = voice_queue.pop_front()
	var rest := voice_queue.duplicate()
	var started := say(key, queue_locale)
	voice_queue = rest
	_skip_if_silent(started)

# A line without a recording must not block the lines queued after it.
func _skip_if_silent(started: bool) -> void:
	if not started and not voice_queue.is_empty() and SettingsManager.values.voice_volume > 0:
		_next_in_queue.call_deferred()

func stop_voice() -> void:
	voice_queue.clear()
	voice.stop()
	_update_music_level()
	if DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()

func voice_available(locale: String) -> bool:
	return DisplayServer.get_name() != "headless" and not DisplayServer.tts_get_voices_for_language(locale).is_empty()

func local_voice_available(key: String, locale: String) -> bool:
	var path := ContentManager.voice_path(key, locale)
	return not path.is_empty() and ResourceLoader.exists(path)

func _update_music_level() -> void:
	music.volume_db = (-9.0 if resting else 0.0) - (8.0 if voice.playing else 0.0) + theme_fade
	# Free play has its own pitches: keep the meadow loop silent while playing.
	music.volume_db = -80.0 if instrument_active else music.volume_db

func set_instrument_active(value: bool) -> void:
	instrument_active = value
	_update_music_level()

func set_resting(value: bool) -> void:
	resting = value
	apply_settings()

func suspend() -> void:
	stop_voice()
	music.stream_paused = true
	for effect: AudioStreamPlayer in effects:
		effect.stop()

func resume() -> void:
	music.stream_paused = false
	apply_settings()

func shutdown() -> void:
	stop_voice()
	music.stop()
	for effect: AudioStreamPlayer in effects:
		effect.stop()
	# Allow the audio mixer to release queued playback references before exit.
	await get_tree().create_timer(0.15).timeout
	music.stream = null
	voice.stream = null
	for effect: AudioStreamPlayer in effects:
		effect.stream = null
	await get_tree().process_frame

func _settings_changed(_key: String) -> void:
	apply_settings()
