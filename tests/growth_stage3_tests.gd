extends Node
# Growth roadmap, stage 3: How do friends feel?, Foxie's books, Make a friend and the seasonal
# layer, in both languages; every spoken line has a recording.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(900, true, false, true).timeout.connect(func() -> void: print("FAIL: growth stage 3 tests timed out"); get_tree().quit(1))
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
	var folder := "user://test-runs/growth-three-" + str(Time.get_ticks_usec())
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
	check_recordings_and_seasons()
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale)
		for level: String in ["easy", "normal", "advanced"]:
			SettingsManager.set_value("difficulty", level)
			await check_feelings(locale, level)
		await check_books(locale)
	await check_friend()
	for id: String in ["feelings", "fox_books", "make_friend"]:
		expect(ProgressManager.has_sticker(id), "Finishing %s earns its sticker" % id)
	print("GROWTH STAGE 3 TESTS: %d checks, %d failures" % [checks, failures.size()])
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_recordings_and_seasons() -> void:
	var keys := ["FEEL_TITLE", "FEEL_DONE", "BOOKS_TITLE", "BOOKS_PICK", "BOOKS_END", "FRIEND_TITLE", "FRIEND_HINT", "FRIEND_INTRO", "FRIEND_HELLO"]
	for mood: String in ["HAPPY", "SAD", "ANGRY", "SCARED", "SURPRISED", "SLEEPY"]:
		keys.append("FEEL_FIND_" + mood)
		keys.append("FEEL_NAME_" + mood)
	for help: String in ["SAD", "SCARED", "ANGRY"]:
		keys.append("FEEL_HELP_" + help)
	for story: String in ["ICECREAM", "GIFT", "THUNDER", "TOY", "POP", "NIGHT"]:
		keys.append("FEEL_STORY_" + story)
	for book: String in ["RAIN", "SEED", "PARTY"]:
		for page: int in range(1, 7):
			keys.append("BOOK_%s_%d" % [book, page])
	for locale: String in ["en", "uk"]:
		for key: String in keys:
			expect(AudioManager.local_voice_available(key, locale), "Recording %s:%s" % [key, locale])
	var expected := {1: "winter", 2: "winter", 3: "spring", 5: "spring", 6: "summer", 8: "summer", 9: "autumn", 11: "autumn", 12: "winter"}
	for month: int in expected:
		expect(SeasonLayer.season_for_month(month) == expected[month], "Month %d shows %s" % [month, expected[month]])
	expect(app.find_child("SeasonLayer", true, false) != null, "The season is visible over the meadow")
	for mood: String in ["happy", "sad", "angry", "scared", "surprised", "sleepy"]:
		expect(load("res://assets/ui/feelings/%s.svg" % mood) is Texture2D, "Feeling face drawn: " + mood)

func check_feelings(locale: String, level: String) -> void:
	var game: Variant = await open("feelings")
	var tag := "%s/%s" % [locale, level]
	for round: int in range(game.ROUNDS):
		await frames(2)
		var wanted: int = {"easy": 2, "normal": 3, "advanced": 4}[level]
		expect(game.cards.size() == wanted, "Feelings shows %d faces @%s" % [wanted, tag])
		expect(game.faces.count(game.target) == 1, "Exactly one face fits @" + tag)
		if level == "easy":
			expect(game.faces.all(func(m: String) -> bool: return m in game.GENTLE), "Easy uses gentle feelings only @" + tag)
		if level == "advanced":
			expect(game.kind == "story", "Advanced tells little stories @" + tag)
		if round == 0:
			var wrong: int = game.faces.find(game.faces.filter(func(m: String) -> bool: return m != game.target)[0])
			spoken.clear()
			game.cards[wrong].pressed.emit(); await frames(2)
			expect(game.cards[wrong].disabled and heard("FEEL_NAME_" + game.faces[wrong].to_upper()), "A wrong face is named and set aside @" + tag)
		var mood: String = game.target
		spoken.clear()
		game.cards[game.faces.find(mood)].pressed.emit(); await frames(2)
		if mood in ["sad", "scared", "angry"]:
			expect(AudioManager.voice_queue.has("FEEL_HELP_" + mood.to_upper()), "A hard feeling gets a kind idea @" + tag)
		await until(func() -> bool: return game.round_index > round or game.finish_actions.visible, 6.0)
	expect(game.finish_actions.visible and game.won == game.ROUNDS, "Feelings finishes @" + tag)

func check_books(locale: String) -> void:
	var game: Variant = await open("fox_books")
	expect(heard("BOOKS_PICK"), "The shelf invites to read")
	for index: int in range(game.BOOKS.size()):
		game.open_book(index); await frames(2)
		for page: int in range(game.BOOKS[index].pages.size()):
			expect(heard(game.page_key()), "Page is read aloud %s @%s" % [game.page_key(), locale])
			expect(not (game.find_child("PageText", true, false) as Label).text.is_empty(), "Page text is shown @" + locale)
			var target: int = game.BOOKS[index].pages[page].tap
			game.pictures[target].pressed.emit(); await frames(2)
			expect(game.tapped, "Tapping the wiggling picture brings the page alive @" + locale)
			spoken.clear()
			game.next_button.pressed.emit(); await frames(3)
		expect(game.book == -1 and heard("BOOKS_END"), "A book ends back on the shelf @" + locale)

func check_friend() -> void:
	var game: Variant = await open("make_friend")
	(game.find_child("Animal_lion", true, false) as BaseButton).pressed.emit(); await frames(2)
	(game.find_child("Colour_2", true, false) as BaseButton).pressed.emit(); await frames(2)
	(game.find_child("Wear_1", true, false) as BaseButton).pressed.emit(); await frames(2)
	expect(game.animal == "lion" and game.tint == 2 and game.wear == 1 and game.accessory.visible, "The friend takes the chosen look")
	spoken.clear()
	(game.find_child("FriendDone", true, false) as BaseButton).pressed.emit(); await frames(2)
	expect(ProgressManager.document.get("friend", {}).get("animal", "") == "lion", "The new friend is kept")
	expect(heard("FRIEND_HELLO"), "The new friend says hello")
	GameManager.navigate("stickers"); await frames(4)
	expect(app.current_view.find_child("MyFriend", true, false) != null, "The friend lives in the sticker album")

# Lines queued after the current one count as heard: headless audio never finishes a clip.
func heard(key: String) -> bool:
	return spoken.has(key) or AudioManager.voice_queue.has(key)

func heard_prefix(prefix: String) -> bool:
	return (spoken + AudioManager.voice_queue).any(func(k: String) -> bool: return k.begins_with(prefix))
