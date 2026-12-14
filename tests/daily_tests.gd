extends Node
# Today's path end to end: the plan for a day, opening a stop and coming back, swapping a stop,
# the surprise that stays on the friends' meadow; the new home screen, the little break, the
# numbers clearing and the spoken switch labels inside games.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(900, true, false, true).timeout.connect(func() -> void: print("FAIL: daily tests timed out"); get_tree().quit(1))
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

func heard(key: String) -> bool:
	return spoken.has(key) or AudioManager.voice_queue.has(key)

func press(node: Node) -> void:
	if node == null:
		expect(false, "Button exists")
		return
	(node as BaseButton).pressed.emit()
	await frames(4)

func run() -> void:
	var folder := "user://test-runs/daily-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	check_plan()
	check_recordings()
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	await check_path()
	await check_break_and_map()
	await check_spoken_switches()
	app.queue_free()
	await frames()
	print("DAILY TESTS: %d checks, %d failures" % [checks, failures.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_plan() -> void:
	var stops: Array = DailyPlan.make_stops("2026-12-20")
	expect(stops.size() == 6 and stops.map(func(s: Dictionary) -> String: return s.kind) == ["learn", "think", "again", "create", "learn", "think"], "A day has six stops: learn, think, again, create, learn, think")
	expect(stops == DailyPlan.make_stops("2026-12-20"), "The same day always gets the same path")
	var routes := {}
	for stop: Dictionary in stops:
		routes[stop.route] = true
		expect(GameManager.games.has(stop.route) and DailyPlan.ART.has(stop.route), "A stop is a real game with a picture: " + str(stop.route))
	expect(routes.size() == 6, "No game twice on one path")
	var different := false
	for day: int in range(21, 28):
		if DailyPlan.make_stops("2026-12-%d" % day) != stops:
			different = true
	expect(different, "Other days bring other paths")
	for route: String in DailyPlan.LEARN + DailyPlan.THINK + DailyPlan.CREATE:
		expect(GameManager.games.has(route), "Path games exist: " + route)
	SettingsManager.set_value("session_minutes", 15)
	expect(DailyPlan.make_stops("2026-12-20").size() == 4, "A 15-minute limit makes a shorter path of four")
	SettingsManager.set_value("session_minutes", 0)
	ProgressManager.document.games["memory"] = {"attempts": 10, "correct": 4, "topics": {}}
	ProgressManager.document.games["counting"] = {"attempts": 10, "correct": 9, "topics": {}}
	var used: Array[String] = []
	expect(DailyPlan.hardest(used) == "memory", "The 'again' stop is the game that went hardest")
	ProgressManager.document.games.erase("memory")
	ProgressManager.document.games.erase("counting")
	var plan := DailyPlan.current()
	expect(plan.day == DailyPlan.today() and plan.stops.size() == 6 and not plan.surprise, "Today's plan is made once and kept")
	expect(DailyPlan.current().stops == plan.stops, "Opening the path again keeps the plan")
	var short: Dictionary = ProgressManager.document.daily.duplicate(true)
	short.stops = short.stops.slice(0, 4)
	ProgressManager.document.daily = short
	var grown := DailyPlan.current()
	var grown_routes := {}
	for stop: Dictionary in grown.stops:
		grown_routes[stop.route] = true
	expect(grown.stops.size() == 6 and grown_routes.size() == 6, "Today's older four-stop path grows to six without repeats")
	expect(DailyPlan.open_surprise().is_empty(), "No surprise before the path is walked")
	var broken := ProgressManager.document.duplicate(true)
	broken.daily = {"day": "x", "stops": [{"kind": "dance", "route": "a", "done": false}], "surprise": false}
	expect(not ProgressManager.is_valid_document(broken), "A broken path is not loaded")
	broken = ProgressManager.document.duplicate(true)
	broken.rewards = ["dragon"]
	expect(not ProgressManager.is_valid_document(broken), "Unknown surprises are not loaded")

func check_recordings() -> void:
	var keys := ["DAILY_TITLE", "DAILY_HELLO", "DAILY_NEXT", "DAILY_SWAP", "DAILY_OPEN_SURPRISE", "DAILY_SURPRISE", "DAILY_ALL_DONE",
		"BREAK_TITLE", "BREAK_HELLO", "MAP_SAY_NUMBERS", "CLOTHES_SCARVES", "CLOTHES_BOOTS", "CLOTHES_HINT", "CLOTHES_DONE",
		"TRAIL_BEE", "TRAIL_FROG", "TRAIL_BUTTERFLY", "TRAIL_HINT", "TRAIL_DONE"]
	for key: String in keys:
		for locale: String in ["en", "uk"]:
			expect(AudioManager.local_voice_available(key, locale), "Spoken line has a recording %s:%s" % [key, locale])

func check_path() -> void:
	SettingsManager.set_value("companion", "cat")
	GameManager.navigate("home"); await frames(4)
	var home: Variant = app.current_view
	expect(home.find_child("DailyButton", true, false) != null and home.find_child("PlayButton", true, false) != null, "Home offers today's path and all games")
	expect(home.find_child("WonderPreviewButton", true, false) == null and home.find_child("StickersButton", true, false) == null, "Home is simpler: the album and the playroom live in the catalog")
	spoken.clear()
	await press(home.find_child("DailyButton", true, false))
	expect(GameManager.current_route == "daily" and heard("DAILY_HELLO"), "The path opens with the fox's hello")
	var view: Variant = app.current_view
	var walker := view.find_child("PathFox", true, false) as TextureRect
	expect(walker != null and walker.texture == UiKit.trimmed("res://assets/objects/animals/cat.svg"), "The chosen friend (the cat) walks the path, not the fox")
	var stops: Array = DailyPlan.current().stops
	for index: int in range(stops.size()):
		expect(view.find_child("StopCard_%d" % index, true, false) != null, "Stop %d is on the path" % index)
	var surprise: Control = view.find_child("Surprise", true, false)
	expect(surprise != null and not surprise.visible, "The surprise waits until the path is walked")
	# Only the next stone can be swapped, for another game of the same kind, once.
	expect(view.find_child("Swap_0", true, false) != null and view.find_child("Swap_1", true, false) == null, "Only the next stone has a swap button")
	var before: String = stops[0].route
	spoken.clear()
	await press(view.find_child("Swap_0", true, false))
	view = app.current_view
	var after: String = DailyPlan.current().stops[0].route
	expect(after != before and after in DailyPlan.LEARN and heard("DAILY_SWAP"), "The next stone can be swapped for another learning game")
	expect(view.find_child("Swap_0", true, false) == null, "Each stop is swapped at most once")
	# Open the first stop, finish its game, come back to the path.
	var first: String = DailyPlan.current().stops[0].route
	await press(view.find_child("StopCard_0", true, false))
	expect(GameManager.current_route == first and GameManager.daily_stop == first, "A stop opens its game")
	expect(GameManager.parent_route() == "daily", "Back from a path game leads to the path")
	ProgressManager.record_creation(first)
	expect(DailyPlan.current().stops[0].done, "Finishing the game ticks its stop")
	await get_tree().create_timer(3.4).timeout
	await frames(4)
	expect(GameManager.current_route == "daily", "After the game the child is back on the path")
	view = app.current_view
	expect(view.find_child("StopCard_0", true, false).find_child("Done", true, false) != null, "The finished stop shows a tick")
	# Games played from the catalog count too.
	for stop: Dictionary in DailyPlan.current().stops:
		if not stop.done:
			GameManager.daily_stop = ""
			ProgressManager.record_creation(stop.route)
	expect(DailyPlan.all_done(), "Every stop is done")
	GameManager.navigate("home"); await frames(2)
	spoken.clear()
	GameManager.navigate("daily"); await frames(5)
	view = app.current_view
	expect(heard("DAILY_OPEN_SURPRISE") and view.find_child("Surprise", true, false).visible, "The surprise opens when the path is walked")
	spoken.clear()
	await press(view.find_child("Surprise", true, false))
	expect(ProgressManager.document.get("rewards", []) == ["flowers"] and DailyPlan.current().surprise, "The first surprise is kept")
	expect(view.find_child("Reward", true, false).visible and heard("DAILY_SURPRISE"), "The surprise is shown and named")
	expect(DailyPlan.open_surprise().is_empty(), "One surprise a day")
	await press(view.find_child("ToMeadow", true, false))
	expect(GameManager.current_route == "meadow", "The surprise leads to the meadow")
	var garden: Node = app.current_view.find_child("MeadowGarden", true, false)
	expect(garden != null and garden.get_child_count() == 1, "The surprise grows on the friends' meadow")
	ProgressManager.reload()
	expect(ProgressManager.document.get("rewards", []) == ["flowers"], "The meadow keeps its surprises after a restart")
	GameManager.navigate("home"); await frames(3)
	expect(str(app.current_view.find_child("DailyButton", true, false).text).contains("6"), "Home shows how much of the path is done")

func check_break_and_map() -> void:
	GameManager.navigate("activities"); await frames(4)
	var view: Variant = app.current_view
	view.apply_filter("all"); await frames(2)
	view.ensure_activity("break_time"); await frames(2)
	expect(view.find_child("BreakTimeButton", true, false) != null and view.find_child("MoveWithFoxButton", true, false) == null, "Movement and breathing share one tile")
	expect(view.find_child("Clearing_numbers", true, false) != null and view.section_of("counting") == "numbers" and view.section_of("shapes") == "numbers", "Numbers have their own clearing")
	expect(view.find_child("WonderPreviewButton", true, false) != null and view.find_child("StickersButton", true, false) != null, "The album and the playroom are in the catalog")
	spoken.clear()
	view.set_filter("numbers"); await frames(2)
	expect(heard("MAP_SAY_NUMBERS"), "The numbers clearing says its name")
	GameManager.navigate("home"); await frames(2)
	GameManager.navigate("activities"); await frames(4)
	expect(app.current_view.filter == "numbers", "The catalog remembers the clearing")
	app.current_view.set_filter("all")
	spoken.clear()
	GameManager.navigate("break_time"); await frames(4)
	expect(heard("BREAK_HELLO"), "The break asks: move or breathe?")
	await press(app.current_view.find_child("Break_breathing", true, false))
	expect(GameManager.current_route == "breathing" and GameManager.parent_route() == "break_time", "Breathing opens from the break and leads back to it")
	GameManager.navigate("activities"); await frames(2)

func check_spoken_switches() -> void:
	GameManager.navigate("color_trails"); await frames(4)
	spoken.clear()
	app.current_view.select_trail("frog"); await frames(2)
	expect(heard("TRAIL_FROG") and heard("TRAIL_HINT"), "Choosing a trail says its name and what to do")
	expect((app.current_view.find_child("Trail_frog", true, false) as Button).icon != null, "Trail switches show their animal")
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("clothes_pairs"); await frames(4)
	spoken.clear()
	app.current_view.select_category("boots"); await frames(2)
	expect(heard("CLOTHES_BOOTS") and heard("CLOTHES_HINT"), "Choosing boots says it")
	expect((app.current_view.find_child("ClothesMode_boots", true, false) as Button).icon != null, "Clothes switches show a picture")
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("meadow"); await frames(4)
	spoken.clear()
	app.current_view.choose_tool("food"); await frames(2)
	expect(heard("PET_FEED_HINT"), "A meadow tool says what to do")
	GameManager.navigate("home"); await frames(2)
