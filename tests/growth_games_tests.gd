extends Node
# Growth roadmap, stage 2 games end to end in both languages and every level: Sound meadow,
# Clap the syllables, What comes next?, What happens first?, Move with the fox, Breathe with
# the balloon. Every spoken line has a recording; finishing a game earns its sticker.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(1400, true, false, true).timeout.connect(func() -> void: print("FAIL: growth games tests timed out"); get_tree().quit(1))
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		if failures.size() < 200:
			print("FAIL: " + message)

func frames(count := 3) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func until(condition: Callable, limit := 20.0) -> bool:
	var start := Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec() - start < limit * 1000:
		await get_tree().process_frame
	return condition.call()

func open(route: String) -> Variant:
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate(route); await frames(4)
	return app.current_view

func run() -> void:
	var folder := "user://test-runs/growth-games-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	check_recordings()
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale)
		for level: String in ["easy", "normal", "advanced"]:
			SettingsManager.set_value("difficulty", level)
			await check_first_sound(locale, level)
			await check_claps(locale, level)
			await check_patterns(level)
			await check_sequences(level)
	await check_move_and_breathe()
	for id: String in ["first_sound", "syllable_claps", "patterns", "sequences", "move_with_fox", "breathing"]:
		expect(ProgressManager.has_sticker(id), "Finishing %s earns its sticker" % id)
		expect(GameManager.theme_for_route(id) == {"first_sound": "learning", "syllable_claps": "learning", "patterns": "thinking", "sequences": "thinking", "move_with_fox": "movement", "breathing": "lullaby"}[id], "Music fits " + id)
	print("GROWTH GAMES TESTS: %d checks, %d failures" % [checks, failures.size()])
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_recordings() -> void:
	var keys := ["FIRST_SOUND_TITLE", "FIRST_SOUND_ASK", "FIRST_SOUND_DONE", "CLAPS_TITLE", "CLAPS_ASK", "CLAPS_LISTEN", "CLAPS_DONE",
		"PATTERN_TITLE", "PATTERN_ASK", "PATTERN_DONE", "SEQ_TITLE", "SEQ_ASK", "SEQ_DONE", "MOVE_TITLE", "MOVE_INTRO", "MOVE_DONE",
		"BREATHE_TITLE", "BREATHE_INTRO", "BREATHE_IN", "BREATHE_OUT", "BREATHE_DONE"]
	for story: String in ["PLANT", "SNOWMAN", "DAY", "ICECREAM", "EGG", "BALLOON", "CAKE"]:
		keys.append("SEQ_STORY_" + story)
	for move: String in ["JUMP", "STRETCH", "STOMP", "FLAP", "SPIN", "REST"]:
		keys.append("MOVE_" + move)
	for locale: String in ["en", "uk"]:
		for key: String in keys:
			expect(AudioManager.local_voice_available(key, locale), "Recording %s:%s" % [key, locale])
	var sound: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/first_sound.json"))
	var claps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/syllable_claps.json"))
	for locale: String in ["en", "uk"]:
		expect(sound.locales[locale].rounds.size() >= 20, "Enough first-sound rounds " + locale)
		for entry: Dictionary in sound.locales[locale].pool:
			expect(AudioManager.local_voice_available(entry.key, locale) and load(entry.art) is Texture2D, "First-sound word is spoken and drawn %s:%s" % [entry.word, locale])
		for entry: Dictionary in claps.locales[locale]:
			expect(AudioManager.local_voice_available(entry.key, locale), "Clap word is spoken %s:%s" % [entry.word, locale])

func check_first_sound(locale: String, level: String) -> void:
	var game: Variant = await open("first_sound")
	var tag := "%s/%s" % [locale, level]
	for round: int in range(game.ROUNDS):
		await frames(2)
		var wanted: int = {"easy": 2, "normal": 3, "advanced": 4}[level]
		expect(game.cards.size() == wanted, "First sound shows %d pictures @%s" % [wanted, tag])
		var matches: Array = game.options.filter(func(o: Dictionary) -> bool: return o.sound == game.current.sound)
		expect(matches.size() == 1, "Exactly one picture starts with the sound @" + tag)
		var arts := {}
		for o: Dictionary in game.options:
			arts[o.art] = true
		expect(arts.size() == game.options.size() and not arts.has(game.current.target.art), "No picture repeats in a round @" + tag)
		expect(heard("FIRST_SOUND_ASK") or round > 0, "The question is spoken @" + tag)
		if round == 0 and wanted > 1:
			var wrong: int = game.options.find(game.options.filter(func(o: Dictionary) -> bool: return o.sound != game.current.sound)[0])
			spoken.clear()
			game.cards[wrong].pressed.emit(); await frames(2)
			expect(game.cards[wrong].disabled and heard_prefix("RETRY_SOFT_"), "A wrong picture is gently set aside @" + tag)
		var right: int = game.options.find(matches[0])
		game.cards[right].pressed.emit()
		await until(func() -> bool: return game.round_index > round or game.finish_actions.visible, 6.0)
	expect(game.finish_actions.visible and game.won == game.ROUNDS, "Sound meadow finishes with five stars @" + tag)

func check_claps(locale: String, level: String) -> void:
	var game: Variant = await open("syllable_claps")
	var tag := "%s/%s" % [locale, level]
	var limit: int = {"easy": 2, "normal": 3, "advanced": 4}[level]
	expect(game.words.all(func(w: Dictionary) -> bool: return w.syllables <= limit), "Claps words fit the level @" + tag)
	for round: int in range(game.words.size()):
		await frames(2)
		var count: int = game.current.syllables
		if round == 0:
			for i: int in range(count + 1):
				game.drum.button_down.emit()
			spoken.clear()
			game.check()
			expect(heard("CLAPS_LISTEN"), "A wrong count gets a drum demonstration @" + tag)
			await until(func() -> bool: return not game.busy, 8.0)
			expect(game.taps == 0, "After the demonstration the child tries again @" + tag)
		for i: int in range(count):
			game.drum.button_down.emit()
		expect(game.beats.get_child_count() >= count, "Every tap shows a beat @" + tag)
		game.ready_button.pressed.emit()
		await until(func() -> bool: return game.round_index > round or game.finish_actions.visible, 6.0)
	expect(game.finish_actions.visible and game.won == game.ROUNDS, "Clap the syllables finishes @" + tag)

func check_patterns(level: String) -> void:
	var game: Variant = await open("patterns")
	for round: int in range(game.ROUNDS):
		await frames(2)
		var wanted: int = {"easy": 2, "normal": 3, "advanced": 4}[level]
		expect(game.option_cards.size() == wanted, "Pattern offers %d choices @%s" % [wanted, level])
		expect(game.missing.size() == (2 if level == "advanced" else 1), "Pattern leaves the right number of gaps @" + level)
		if round == 0:
			var wrong: int = game.option_ids.find(game.option_ids.filter(func(v: int) -> bool: return v != game.sequence[game.missing[0]])[0])
			var before: int = game.missing.size()
			game.option_cards[wrong].pressed.emit(); await frames(2)
			expect(game.missing.size() == before, "A wrong bead does not fill the gap @" + level)
		while not game.missing.is_empty():
			var right: int = game.option_ids.find(game.sequence[game.missing[0]])
			game.option_cards[right].pressed.emit(); await frames(2)
		await until(func() -> bool: return game.round_index > round or game.finish_actions.visible, 6.0)
	expect(game.finish_actions.visible and game.won == game.ROUNDS, "Patterns finish @" + level)

func check_sequences(level: String) -> void:
	var game: Variant = await open("sequences")
	for round: int in range(game.ROUNDS):
		await frames(2)
		var size: int = 4 if level == "advanced" else 3
		expect(game.frames_used.size() == size, "Story has %d pictures @%s" % [size, level])
		expect(game.placed.size() == (1 if level == "easy" else 0), "Easy shows the first picture in place @" + level)
		if round == 0:
			var last: int = game.card_frames.find(game.frames_used[-1])
			game.cards[last].pressed.emit(); await frames(2)
			expect(not game.cards[last].disabled, "The last picture cannot go first @" + level)
		while game.placed.size() < game.frames_used.size():
			var next: int = game.card_frames.find(game.frames_used[game.placed.size()])
			game.cards[next].pressed.emit(); await frames(2)
		expect(heard("SEQ_STORY_" + game.story.to_upper()), "The finished story is told @" + level)
		await until(func() -> bool: return game.round_index > round or game.finish_actions.visible, 7.0)
	expect(game.finish_actions.visible and game.won == game.ROUNDS, "Stories finish @" + level)

func check_move_and_breathe() -> void:
	var move: Variant = await open("move_with_fox")
	expect(heard("MOVE_INTRO"), "Movement break introduces itself")
	move.seconds_per_move = 0.3
	spoken.clear()
	move.start_button.pressed.emit()
	await until(func() -> bool: return move.finish_actions.visible, 10.0)
	for id: String in ["JUMP", "STRETCH", "STOMP", "FLAP", "SPIN", "REST"]:
		expect(heard("MOVE_" + id), "Movement break says " + id)
	expect(move.finish_actions.visible and heard("MOVE_DONE"), "Movement break finishes")
	var breathe: Variant = await open("breathing")
	breathe.in_seconds = 0.15
	breathe.out_seconds = 0.15
	spoken.clear()
	breathe.start_button.pressed.emit()
	await until(func() -> bool: return breathe.finish_actions.visible, 10.0)
	expect(spoken.count("BREATHE_IN") == breathe.BREATHS and spoken.count("BREATHE_OUT") == breathe.BREATHS, "Five slow breaths in and out")
	expect(breathe.finish_actions.visible and heard("BREATHE_DONE"), "Breathing finishes calmly")

# Lines queued after the current one count as heard: headless audio never finishes a clip.
func heard(key: String) -> bool:
	return spoken.has(key) or AudioManager.voice_queue.has(key)

func heard_prefix(prefix: String) -> bool:
	return (spoken + AudioManager.voice_queue).any(func(k: String) -> bool: return k.begins_with(prefix))
