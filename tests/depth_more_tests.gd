extends Node
# Depth plan, steps 5-6: the parent's skill report and weekly idea, several children on one
# tablet, six books, fourteen puzzles and the xylophone's "repeat after me".

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []
var folder := ""

func _ready() -> void:
	get_tree().create_timer(600, true, false, true).timeout.connect(func() -> void: print("FAIL: depth tests timed out"); get_tree().quit(1))
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL: " + message)

func frames(count := 3) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func heard(key: String) -> bool:
	return spoken.has(key) or AudioManager.voice_queue.has(key)

func run() -> void:
	folder = "user://test-runs/depth-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	BalloonRecords.storage_path = folder + "/balloons.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	Profiles.forget()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	check_content()
	check_echo_model()
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	await check_report()
	await check_books()
	await check_echo_game()
	await check_children()
	app.queue_free()
	await frames()
	print("DEPTH MORE TESTS: %d checks, %d failures" % [checks, failures.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_content() -> void:
	expect(ContentManager.puzzles.size() == 14, "Fourteen puzzle pictures")
	for entry: Dictionary in ContentManager.puzzles:
		expect(ResourceLoader.exists(entry.illustration), "Puzzle picture exists: " + str(entry.id))
	var books: Array = load("res://scripts/games/fox_books.gd").BOOKS
	expect(books.size() == 6, "Six books on the shelf")
	for book: Dictionary in books:
		expect(ResourceLoader.exists(book.cover), "Book cover exists: " + str(book.id))
		for page: int in range(book.pages.size()):
			var data: Dictionary = book.pages[page]
			for art: String in data.art:
				expect(ResourceLoader.exists(art), "Book picture exists: " + art)
			expect(int(data.tap) < data.art.size(), "Book page has a picture to tap: %s %d" % [book.id, page])
			for locale: String in ["en", "uk"]:
				expect(AudioManager.local_voice_available("BOOK_%s_%d" % [book.id, page + 1], locale), "Book page is read aloud %s %d %s" % [book.id, page + 1, locale])
	for key: String in ["ECHO_LISTEN", "ECHO_YOUR_TURN", "ECHO_AGAIN", "ECHO_LONGER", "ECHO_DONE", "WHO_PLAYS_SAY"]:
		for locale: String in ["en", "uk"]:
			expect(AudioManager.local_voice_available(key, locale), "Spoken line has a recording %s:%s" % [key, locale])
	for index: int in range(1, 9):
		expect(LocalizationManager.text("TIP_%d" % index) != "TIP_%d" % index, "Weekly idea %d has text" % index)

func check_echo_model() -> void:
	var echo := EchoPractice.new()
	echo.start("easy", 7)
	expect(echo.phrase.size() == 2, "An easy tune starts with two notes")
	for index: int in range(echo.phrase.size() - 1):
		expect(echo.phrase[index] != echo.phrase[index + 1] and absi(echo.phrase[index] - echo.phrase[index + 1]) <= 2, "Easy tunes move in small steps")
	var first: int = echo.phrase[0]
	expect(echo.submit((first + 1) % 8) == "wrong" and echo.index == 0, "A wrong note starts the tune again")
	var results: Array[String] = []
	for note: int in echo.phrase.duplicate():
		results.append(echo.submit(note))
	expect(results == ["ok", "tune"] and echo.phrase.size() == 3, "A right tune brings a longer one")
	var last := ""
	while not echo.done():
		for note: int in echo.phrase.duplicate():
			last = echo.submit(note)
	expect(last == "done" and echo.solved == EchoPractice.ROUNDS, "Three tunes make a round")
	echo.start("expert", 3)
	expect(echo.phrase.size() == 4, "Expert tunes start with four notes")

func check_report() -> void:
	ProgressManager.document.games["counting"] = {"attempts": 10, "correct": 9, "topics": {}}
	ProgressManager.document.games["letters"] = {"attempts": 10, "correct": 3, "topics": {}}
	ProgressManager.document.games["memory"] = {"attempts": 4, "correct": 0, "topics": {}}
	var report := SkillLevels.report()
	expect(report.easy == ["numbers"], "Numbers go well")
	expect(report.practice == ["letters"], "Letters are worth practising; a few answers say nothing yet")
	GameManager.parents_unlocked = true
	GameManager.navigate("settings"); await frames(4)
	var view: Variant = app.current_view
	var easy := view.find_child("SkillsEasy", true, false) as Label
	var practice := view.find_child("SkillsPractice", true, false) as Label
	expect(easy != null and easy.text.contains(LocalizationManager.text("SKILL_NUMBERS")), "Parents see what goes well")
	expect(practice != null and practice.text.contains(LocalizationManager.text("SKILL_LETTERS")), "Parents see what to practise")
	expect(view.find_child("WeeklyTip", true, false) != null, "A weekly idea without a screen")
	expect(view.find_child("Children_1", true, false) != null and view.find_child("Children_3", true, false) != null, "Parents choose how many children play")
	for id: String in ["counting", "letters", "memory"]:
		ProgressManager.document.games.erase(id)
	GameManager.navigate("home"); await frames()
	GameManager.navigate("settings"); await frames(4)
	expect(app.current_view.find_child("SkillsNotYet", true, false) != null or app.current_view.find_child("SkillsEasy", true, false) == null, "No report before there are answers")

func check_books() -> void:
	GameManager.navigate("home"); await frames()
	GameManager.start_game("fox_books"); await frames(4)
	var view: Variant = app.current_view
	var shelf := view.find_child("BookShelf", true, false) as Control
	expect(shelf != null and shelf.get_child_count() == 6, "The shelf shows six books")
	for id: String in ["RAIN", "SNOW", "NEST"]:
		var cover := view.find_child("Book_" + id, true, false) as Control
		expect(cover != null and Rect2(Vector2.ZERO, Vector2(1280, 800)).encloses(cover.get_global_rect()), "Book fits on screen: " + id)
	spoken.clear()
	view.open_book(3); await frames(4)
	expect(heard("BOOK_SNOW_1"), "The snowy book is read aloud")

func check_echo_game() -> void:
	GameManager.navigate("home"); await frames()
	GameManager.start_game("xylophone"); await frames(4)
	var music: Variant = app.current_view
	music.focus_paused = false
	expect(music.find_child("MusicEcho", true, false) != null, "The xylophone has 'repeat after me'")
	spoken.clear()
	music.set_echo(); await frames()
	expect(music.mode == "echo" and music.demonstration and heard("ECHO_LISTEN"), "Foxie plays a tune first")
	expect(music.keyboard.paused, "Keys wait while Foxie plays")
	var guard := 0
	while music.demonstration and guard < 40:
		music._process(0.7); guard += 1
	expect(not music.demonstration and heard("ECHO_YOUR_TURN"), "Then it's the child's turn")
	var wrong: int = (music.echo.phrase[0] + 3) % 8
	spoken.clear()
	music.on_key(wrong)
	expect(music.demonstration and heard("ECHO_AGAIN"), "A wrong note: Foxie plays it once more")
	for tune: int in range(EchoPractice.ROUNDS):
		guard = 0
		while music.demonstration and guard < 40:
			music._process(0.7); guard += 1
		for note: int in music.echo.phrase.duplicate():
			music.on_key(note)
	expect(music.echo.done() and heard("ECHO_DONE"), "Three tunes repeated: a real musician")
	music.set_learning(true); await frames()
	expect(music.mode == "learn" and music.practice_controls.visible, "Learning mode still works")
	music.set_learning(false); await frames()
	expect(music.mode == "free" and not music.practice_label.visible, "Free play still works")

func check_children() -> void:
	SettingsManager.set_value("companion", "fox")
	ProgressManager.record_answer("counting", "one", true)
	GameManager.navigate("home"); await frames(4)
	expect(app.current_view.find_child("WhoPlays", true, false) == null, "One child: no question who plays")
	Profiles.set_count(2)
	expect(Profiles.count() == 2 and Profiles.current() == 0, "Two children; the first keeps playing")
	expect(Profiles.paths(0).settings == folder + "/settings.json", "The first child keeps the old files")
	expect(str(Profiles.paths(1).progress).contains("/profiles/2/"), "The second child has a folder of its own")
	GameManager.navigate("activities"); await frames(); GameManager.navigate("home"); await frames(4)
	var home: Variant = app.current_view
	expect(home.find_child("Child_0", true, false) != null and home.find_child("Child_1", true, false) != null, "Home asks who is playing")
	(home.find_child("Child_1", true, false) as BaseButton).pressed.emit(); await frames(6)
	expect(Profiles.current() == 1, "Tapping a friend switches the child")
	expect(not ProgressManager.document.games.has("counting"), "The second child starts with their own progress")
	expect(SettingsManager.storage_path.contains("/profiles/2/"), "The second child's settings are their own")
	SettingsManager.set_value("companion", "cat")
	ProgressManager.record_answer("letters", "a", true)
	expect(Profiles.switch_to(0), "Back to the first child")
	expect(SettingsManager.values.companion == "fox" and ProgressManager.document.games.has("counting") and not ProgressManager.document.games.has("letters"), "Each child keeps their own friend and progress")
	expect(Profiles.companion_of(1) == "cat", "The second child's friend is shown on the chip")
	Profiles.switch_to(1)
	Profiles.set_count(1)
	expect(Profiles.count() == 1 and Profiles.current() == 0 and SettingsManager.values.companion == "fox", "Back to one child: the first child plays")
	Profiles.set_count(2)
	expect(Profiles.companion_of(1) == "cat", "Turning children off keeps the second child's files")
	Profiles.set_count(1)
	Profiles.forget()
