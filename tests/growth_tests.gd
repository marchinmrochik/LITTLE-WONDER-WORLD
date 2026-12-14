extends Node
# Growth roadmap, stage 1 and the sticker map: area music, the sound pack, effort praise without
# repeats, animal voices after their names, larger child buttons, the cheering companion,
# stickers earned on the first finished game, the album and the activity clearings.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []
var stickers_seen: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(900, true, false, true).timeout.connect(func() -> void: print("FAIL: growth tests timed out"); get_tree().quit(1))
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

func press(node: Node) -> void:
	expect(node is BaseButton, "Button exists: " + str(node))
	if node is BaseButton:
		(node as BaseButton).pressed.emit()
	await frames()

func run() -> void:
	var folder := "user://test-runs/growth-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	ProgressManager.sticker_earned.connect(func(id: String) -> void: stickers_seen.append(id))
	get_window().size = Vector2i(1280, 800)
	check_sounds()
	check_praise()
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	await check_music()
	await check_buttons_and_guide()
	await check_animals()
	await check_stickers()
	await check_map()
	await check_rest_and_parents()
	print("GROWTH TESTS: %d checks, %d failures" % [checks, failures.size()])
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_sounds() -> void:
	for id: String in ["pick", "drop", "snap", "correct", "try", "hint", "page", "star1", "star2", "star3", "confetti", "sticker",
			"whoosh", "bubble", "drum", "clap", "boing", "chalk", "breathe_in", "breathe_out", "rain", "wind", "snow", "open"]:
		var path := ContentManager.audio_path("sfx", id)
		expect(not path.is_empty() and load(path) is AudioStream, "Sound effect is bundled: " + id)
	for id: String in ["home", "learning", "thinking", "creative", "meadow", "lullaby", "movement"]:
		var stream := load(ContentManager.audio_path("music", id)) as AudioStreamWAV
		expect(stream != null and stream.get_length() >= (15.0 if id == "meadow" else 45.0), "Music theme is long enough to not nag: " + id)

func check_praise() -> void:
	var previous := ""
	var seen := {}
	for round: int in range(300):
		var key := Praise.success()
		expect(key != previous, "Praise never repeats twice in a row")
		previous = key
		seen[key] = true
	expect(seen.size() == Praise.SUCCESS_COUNT, "Every praise line is used over time")
	previous = ""
	for round: int in range(100):
		var key := Praise.retry()
		expect(key != previous, "Retry lines never repeat twice in a row")
		previous = key
	for locale: String in ["en", "uk"]:
		for i: int in range(1, Praise.SUCCESS_COUNT + 1):
			expect(AudioManager.local_voice_available("PRAISE_%d" % i, locale), "Praise has a recording %d:%s" % [i, locale])
		for i: int in range(1, Praise.RETRY_COUNT + 1):
			expect(AudioManager.local_voice_available("RETRY_SOFT_%d" % i, locale), "Retry has a recording %d:%s" % [i, locale])
		for key: String in ["STICKERS_TITLE", "STICKER_NEW", "STICKERS_LOCKED", "MAP_SAY_ALL", "MAP_SAY_WORDS", "MAP_SAY_LETTERS", "MAP_SAY_THINKING", "MAP_SAY_CREATING"]:
			expect(AudioManager.local_voice_available(key, locale), "Map and sticker line has a recording %s:%s" % [key, locale])
	# Ukrainian praise has no gendered past tense.
	for i: int in range(1, Praise.SUCCESS_COUNT + 1):
		var text: String = LocalizationManager.messages.uk.get("PRAISE_%d" % i, "")
		for ending: String in ["в!", "ла!", "ла.", "в."]:
			expect(not text.ends_with(ending), "Ukrainian praise fits every child: " + text)

func check_music() -> void:
	var expected := {"home": "home", "activities": "home", "letters": "learning", "animals": "learning", "memory": "thinking",
		"drawing": "creative", "meadow": "meadow", "world": "learning", "stickers": "home"}
	for route: String in expected:
		GameManager.navigate("activities"); await frames(2)
		GameManager.navigate(route); await frames(2)
		expect(AudioManager.theme == expected[route], "Area music for %s is %s (got %s)" % [route, expected[route], AudioManager.theme])
	GameManager.navigate("home"); await frames(2)

func check_buttons_and_guide() -> void:
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("memory"); await frames(4)
	var smallest := 1000.0
	for node: Node in app.current_view.find_children("*", "ChildButton", true, false):
		var button := node as Control
		if button.is_visible_in_tree() and button.get_global_rect().size.x > 0:
			smallest = minf(smallest, minf(button.get_global_rect().size.x, button.get_global_rect().size.y))
	expect(smallest >= 76.0, "Buttons a child presses are at least 76 px (got %s)" % smallest)
	var back := app.find_child("BackButton", true, false) as Control
	expect(back != null and back.size.y >= 64, "Back stays easy to hit")
	AudioManager.play_sfx("correct"); await frames(2)
	expect(app.companion_view.current_state == "celebrating", "The companion cheers for a right answer")
	AudioManager.play_sfx("try"); await frames(2)
	expect(app.companion_view.current_state == "encouraging", "The companion encourages after a miss")

func check_animals() -> void:
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("animals"); await frames(4)
	var game: Variant = app.current_view
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale); await frames(2)
		for entry: Dictionary in ContentManager.animals:
			expect(AudioManager.local_voice_available("ANIMAL_SAY_" + str(entry.id).to_upper(), locale), "Animal voice recording %s:%s" % [entry.id, locale])
	SettingsManager.set_value("locale", "en"); await frames(2)
	game = app.current_view
	game.show_explore(); await frames(2)
	spoken.clear()
	game._explore_animal("cow")
	expect(heard(game._entry("cow").word_key), "Tapping an animal says its name")
	expect(AudioManager.voice_queue.has("ANIMAL_SAY_COW"), "Its voice follows the name")
	AudioManager.stop_voice()
	expect(AudioManager.voice_queue.is_empty(), "Stopping the voice clears what was queued")

func check_stickers() -> void:
	GameManager.navigate("activities"); await frames(2)
	expect(not ProgressManager.has_sticker("memory"), "A fresh child has no stickers")
	ProgressManager.record_session_completed("memory"); await frames(2)
	expect(stickers_seen == ["memory"], "Finishing a game earns its sticker once")
	expect(app.find_child("StickerToast", true, false) != null, "A new sticker slides in")
	ProgressManager.record_session_completed("memory"); await frames(2)
	expect(stickers_seen.size() == 1, "Playing again does not repeat the sticker")
	GameManager.navigate("stickers"); await frames(4)
	var album: Variant = app.current_view
	expect(album.find_child("Sticker_memory", true, false) != null, "The album lists the sticker")
	expect((album.find_child("StickerCount", true, false) as Label).text.begins_with("1 /"), "The album counts collected stickers")
	spoken.clear()
	await press(album.find_child("Sticker_memory", true, false))
	expect(heard("MEMORY_TITLE"), "Tapping a sticker names its game")
	spoken.clear()
	await press(album.find_child("Sticker_drawing", true, false))
	expect(heard("STICKERS_LOCKED"), "A locked sticker says how to get it")
	expect(GameManager.parent_route() == "activities", "The album returns where it was opened")
	# Every game that ends marks a finished session (and so can earn its sticker).
	for entry: Dictionary in StickerBook.ITEMS:
		expect(load(str(entry.art)) is Texture2D, "Sticker art loads: " + str(entry.id))

func check_map() -> void:
	GameManager.navigate("activities"); await frames(4)
	var view: Variant = app.current_view
	var total: int = view.entries.size()
	for section: String in ["english", "learning", "numbers", "thinking", "creative"]:
		spoken.clear()
		await press(view.find_child("Clearing_" + section, true, false))
		expect(view.entries.size() > 0 and view.entries.size() < total, "Clearing %s shows part of the games" % section)
		expect(view.entries.all(func(e: Dictionary) -> bool: return view.section_of(str(e.route)) == section), "Clearing %s shows only its games" % section)
		expect(spoken.size() == 1 and spoken[0].begins_with("MAP_"), "The clearing says its name")
	await press(view.find_child("Clearing_all", true, false))
	expect(view.entries.size() == total, "All brings every game back")
	await press(view.find_child("Clearing_creative", true, false))
	view.ensure_activity("letters"); await frames(2)
	expect(view.filter == "all" and view.find_child("LettersButton", true, false) != null, "Finding a game outside the clearing shows all again")
	var memory_tile: Node = view.find_child("MemoryButton", true, false)
	if memory_tile == null:
		view.ensure_activity("memory"); await frames(2)
		memory_tile = view.find_child("MemoryButton", true, false)
	expect(memory_tile != null and (memory_tile.get_node("StickerBadge") as Control).visible, "A game with a sticker shows it on its tile")
	expect(view.find_child("StickersButton", true, false) != null, "The album is one tap away from the games")

func check_rest_and_parents() -> void:
	expect(not SettingsManager.set_value("session_minutes", 7), "Only offered play limits are accepted")
	expect(SettingsManager.set_value("session_minutes", 15), "A parent can set a 15 minute limit")
	var today := Time.get_date_string_from_system()
	var before := ProgressManager.seconds_on(today)
	ProgressManager.add_play_time(45.0)
	expect(ProgressManager.seconds_on(today) >= before + 45, "Play time is counted per day")
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("patterns"); await frames(4)
	spoken.clear()
	app.session_seconds = 15 * 60.0
	await frames(3)
	var rest: Node = app.find_child("RestScreen", true, false)
	expect(rest != null, "When the limit is reached the rest screen appears")
	expect(AudioManager.theme == "lullaby" and heard("REST_TIME"), "The friend falls asleep with a lullaby")
	expect(app.current_view.paused, "The game under the rest screen is paused")
	expect(AudioManager.local_voice_available("REST_TIME", "en") and AudioManager.local_voice_available("REST_TIME", "uk"), "The rest line has recordings")
	app.end_rest(); await frames(2)
	expect(app.find_child("RestScreen", true, false) == null and not app.current_view.paused, "A grown-up can let play continue")
	expect(AudioManager.theme == "thinking", "The game's music comes back")
	SettingsManager.set_value("session_minutes", 0)
	GameManager.parents_unlocked = true
	GameManager.navigate("settings"); await frames(4)
	var settings: Variant = app.current_view
	expect(settings.find_child("ParentOverview", true, false) != null, "Parents see an overview")
	expect((settings.find_child("WeekBars", true, false) as Node).get_child_count() == 7, "A week of play time is shown")
	expect(str((settings.find_child("TodayMinutes", true, false) as Label).text).contains(str(int(ProgressManager.seconds_on(today) / 60))), "Today's minutes are shown")
	await press(settings.find_child("Limit_20", true, false))
	expect(int(SettingsManager.values.session_minutes) == 20, "Choosing 20 minutes sets the limit")
	SettingsManager.set_value("session_minutes", 0)
	GameManager.navigate("home"); await frames(2)

# Lines queued after the current one count as heard: headless audio never finishes a clip.
func heard(key: String) -> bool:
	return spoken.has(key) or AudioManager.voice_queue.has(key)

func heard_prefix(prefix: String) -> bool:
	return (spoken + AudioManager.voice_queue).any(func(k: String) -> bool: return k.begins_with(prefix))
