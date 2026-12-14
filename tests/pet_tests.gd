extends Node
# The friends' meadow as a pet corner: the friend's needs over time, and every tool played
# with the finger the way a child would (press, drag, release in the meadow's own coordinates).

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(600, true, false, true).timeout.connect(func() -> void: print("FAIL: pet tests timed out"); get_tree().quit(1))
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
	var folder := "user://test-runs/pet-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	for pair: Array in [["music_enabled", false], ["voice_volume", 0.0], ["system_voice_enabled", false], ["reduced_motion", true]]:
		SettingsManager.set_value(pair[0], pair[1])
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	check_model()
	check_recordings()
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale)
		await check_meadow(locale)
	await check_every_friend()
	app.queue_free()
	await frames()
	print("PET TESTS: %d checks, %d failures" % [checks, failures.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_model() -> void:
	var start := 1_800_000_000
	var first := PetState.visit("rabbit", start)
	expect(not first.missed and is_equal_approx(float(first.food), 3.0), "A new friend starts content")
	var later := PetState.visit("rabbit", start + 6 * 3600)
	expect(is_equal_approx(float(later.food), 1.0) and not later.missed, "Needs fall slowly while away")
	var long := PetState.visit("rabbit", start + 6 * 3600 + 13 * 3600)
	expect(is_equal_approx(float(long.food), PetState.FLOOR) and long.missed, "Needs never fall below one; a long break is missed")
	var state := PetState.fresh()
	expect(PetState.toggle_wear(state, "wear_crown") and state.outfit == ["wear_crown"], "A crown goes on")
	PetState.toggle_wear(state, "wear_party_hat")
	expect(state.outfit == ["wear_party_hat"], "One thing on the head at a time")
	PetState.toggle_wear(state, "wear_scarf")
	expect(not PetState.toggle_wear(state, "wear_scarf") and state.outfit == ["wear_party_hat"], "Wearing it again takes it off")
	var rng := RandomNumberGenerator.new()
	for companion: String in CompanionCatalog.IDS:
		rng.seed = companion.hash()
		var menu := PetState.menu(companion, rng)
		expect(menu.size() == 4 and menu.has(PetState.FAVORITE[companion]), "The tray has the favourite of " + companion)
		expect(ResourceLoader.exists(PetState.food_art(PetState.FAVORITE[companion])), "Favourite food has a picture: " + companion)
	expect(PetState.is_valid({"fox": PetState.fresh()}), "A friend's state is valid")
	expect(not PetState.is_valid({"dragon": PetState.fresh()}), "Unknown friends are not loaded")
	var broken := PetState.fresh(); broken.food = 9
	expect(not PetState.is_valid({"fox": broken}), "Out-of-range needs are not loaded")
	broken = PetState.fresh(); broken.outfit = ["cape"]
	expect(not PetState.is_valid({"fox": broken}), "Unknown clothes are not loaded")
	for item: String in PetState.WEAR:
		expect(ResourceLoader.exists(PetState.art(item)), "Clothes picture exists: " + item)
	for item: String in ["tool_food", "tool_bath", "tool_ball", "tool_dress", "tool_sleep", "sponge", "shower", "ball"]:
		expect(ResourceLoader.exists(PetState.art(item)), "Tool picture exists: " + item)
	ProgressManager.document.erase("pet")

func check_recordings() -> void:
	for key: String in ["MEADOW_HINT", "PET_MISSED", "PET_TICKLE", "PET_LOVE", "PET_FEED_HINT", "PET_YUM", "PET_FAVORITE", "PET_FULL",
			"PET_WASH_SOAP", "PET_WASH_RINSE", "PET_WASH_DONE", "PET_BALL_HINT", "PET_CATCH", "PET_DRESS_HINT", "PET_DRESS_NICE", "PET_SLEEP", "PET_WAKE"]:
		for locale: String in ["en", "uk"]:
			expect(AudioManager.local_voice_available(key, locale), "Pet line has a recording %s:%s" % [key, locale])
	expect(not FileAccess.file_exists("res://data/game_content/companion_modes.json"), "The old mini-modes are gone")

func open_meadow(companion: String) -> Variant:
	SettingsManager.set_value("companion", companion)
	GameManager.navigate("home"); await frames()
	GameManager.navigate("meadow"); await frames(4)
	return app.current_view

func drag(view: Variant, from: Vector2, to: Vector2, steps := 8) -> void:
	view.press(from)
	for index: int in range(1, steps + 1):
		view.drag(from.lerp(to, float(index) / steps))
	view.release(to)

func check_meadow(locale: String) -> void:
	# Leave the meadow first: a friend saves itself when the screen closes.
	GameManager.navigate("home"); await frames()
	ProgressManager.document.erase("pet")
	var view: Variant = await open_meadow("rabbit")
	var tag := " @" + locale
	expect(view.find_child("PetStage", true, false) != null and view.find_child("PetTools", true, false).get_child_count() == 5, "Five picture tools under the friend" + tag)
	for tool: String in ["food", "bath", "ball", "sleep"]:
		var button: Variant = view.tool_buttons[tool]
		expect(button.level > 0.5 and button.level < 1.0, "The ring shows how the friend feels: " + tool + tag)
	expect(view.tool_buttons.dress.level < 0, "Dressing up has no ring" + tag)
	# Touch: tap names the friend, tummy tickles, stroking sends hearts.
	spoken.clear()
	var head: Vector2 = view.pet_point(Vector2(view.anchor[0], view.anchor[2]))
	view.press(head); view.release(head)
	expect(heard("WORD_RABBIT") or heard("ANIMAL_SAY_RABBIT"), "Tapping the friend makes it speak" + tag)
	spoken.clear()
	var tummy: Vector2 = view.pet_point(Vector2(view.anchor[0], 0.78))
	view.press(tummy); view.release(tummy)
	expect(heard("PET_TICKLE"), "The tummy tickles" + tag)
	spoken.clear()
	var hearts: int = view.particles.size()
	drag(view, view.pet_point(Vector2(0.35, 0.55)), view.pet_point(Vector2(0.65, 0.55)), 12)
	drag(view, view.pet_point(Vector2(0.65, 0.6)), view.pet_point(Vector2(0.35, 0.6)), 12)
	expect(view.particles.size() > hearts and heard("PET_LOVE"), "Stroking sends hearts and the friend loves it" + tag)
	# Food: the favourite, a second treat, then a polite "full".
	view.state.food = 1.0
	spoken.clear()
	view.choose_tool("food"); await frames()
	expect(view.tool == "food" and heard("PET_FEED_HINT") and view.menu.size() == 4, "The food tool lays out four treats and says what to do" + tag)
	var favorite: int = view.menu.find(PetState.FAVORITE.rabbit)
	drag(view, view.food_points[favorite], view.mouth())
	expect(view.eaten[favorite] and heard("PET_FAVORITE"), "The carrot is the rabbit's favourite" + tag)
	var other := (favorite + 1) % 4
	drag(view, view.food_points[other], Vector2(600, 30))
	await get_tree().create_timer(0.35).timeout
	expect(not view.eaten[other] and view.food_points[other].distance_to(view.FOOD_SLOTS[other]) < 2, "A treat dropped elsewhere goes back to the tray" + tag)
	spoken.clear()
	drag(view, view.food_points[other], view.mouth())
	expect(view.eaten[other] and heard("PET_YUM"), "Any other treat is yummy too" + tag)
	expect(is_equal_approx(float(view.state.food), 3.5), "The favourite counts more than other treats" + tag)
	view.state.food = PetState.FULL
	spoken.clear()
	var third := (favorite + 2) % 4
	drag(view, view.food_points[third], view.mouth())
	expect(not view.eaten[third] and heard("PET_FULL"), "A full friend says thank you, no more" + tag)
	# Bath: dirty spots, foam with the sponge, rinse with the shower, all clean.
	view.state.clean = 2.0
	spoken.clear()
	view.choose_tool("bath"); await frames()
	expect(view.mud.size() > 0 and heard("PET_WASH_SOAP"), "A friend that needs a bath has muddy spots" + tag)
	var rounds := 0
	while not view.rinsing and rounds < 12:
		view.press(view.SPONGE_HOME)
		for step: int in range(14):
			view.drag(view.pet_point(Vector2(0.2 + 0.045 * step, 0.25 + 0.05 * ((step + rounds) % 12))))
		view.release(view.SPONGE_HOME)
		rounds += 1
	expect(view.rinsing and view.foam.size() >= view.FOAM_NEEDED and view.mud.is_empty() and heard("PET_WASH_RINSE"), "Rubbing makes foam; then it is time to rinse" + tag)
	spoken.clear()
	rounds = 0
	while view.rinsing and rounds < 20:
		view.press(view.SHOWER_HOME)
		for step: int in range(16):
			view.drag(view.pet_point(Vector2(0.2 + 0.04 * step, 0.12 + 0.05 * rounds)) - Vector2(0, 70))
		view.release(view.SHOWER_HOME)
		rounds += 1
	expect(not view.rinsing and view.foam.is_empty() and is_equal_approx(float(view.state.clean), PetState.FULL) and heard("PET_WASH_DONE"), "The shower rinses the foam: clean and fluffy" + tag)
	# Ball: a swipe throws, the friend runs, catches and brings it back.
	view.state.fun = 1.5
	view.choose_tool("ball"); await frames()
	spoken.clear()
	view.press(view.ball)
	view.drag(view.ball + Vector2(40, -30)); view.drag(view.ball + Vector2(80, -60)); view.drag(view.ball + Vector2(140, -110))
	view.release(view.ball)
	expect(view.ball_state == "flying", "A swipe throws the ball" + tag)
	for step: int in range(300):
		view._process(1.0 / 60.0)
		if view.ball_state != "flying":
			break
	expect(view.ball_state == "carried" and heard("PET_CATCH") and float(view.state.fun) > 1.5, "The friend catches the ball" + tag)
	await get_tree().create_timer(0.5).timeout
	expect(view.ball_state == "rest", "The ball is brought back to throw again" + tag)
	# Dress up: drag a crown on, it stays after leaving and coming back.
	spoken.clear()
	view.choose_tool("dress"); await frames()
	drag(view, view.WEAR_SLOTS[1], view.pet_point(Vector2(0.5, 0.3)))
	expect((view.state.outfit as Array).has("wear_crown") and heard("PET_DRESS_NICE"), "A crown dragged onto the friend goes on" + tag)
	view.press(view.WEAR_SLOTS[3]); view.release(view.WEAR_SLOTS[3])
	expect((view.state.outfit as Array).has("wear_glasses"), "Tapping glasses puts them on too" + tag)
	view.press(view.WEAR_SLOTS[3]); view.release(view.WEAR_SLOTS[3])
	expect(not (view.state.outfit as Array).has("wear_glasses"), "Tapping them again takes them off" + tag)
	# Sleep: dusk and rest, then the sun wakes the friend.
	view.state.rest = 1.0
	spoken.clear()
	view.choose_tool("sleep"); await frames()
	expect(view.asleep and AudioManager.resting and view.sun.visible and heard("PET_SLEEP"), "The friend falls asleep under the stars" + tag)
	for step: int in range(60):
		view._process(0.1)
	expect(float(view.state.rest) > 2.5, "Sleeping rests the friend" + tag)
	spoken.clear()
	view.sun.pressed.emit(); await frames()
	expect(not view.asleep and not AudioManager.resting and view.tool == "" and heard("PET_WAKE"), "The sun wakes the friend" + tag)
	# Leaving and coming back keeps everything.
	view = await open_meadow("rabbit")
	expect((view.state.outfit as Array).has("wear_crown") and float(view.state.clean) > 3.5, "The friend keeps its crown and stays clean" + tag)
	# A friend who would like something shows it in a thought bubble; tapping it opens that tool.
	view.state.food = 1.2
	view.thought = ""
	view.idle = 7.0
	view._process(0.02)
	expect(view.thought == "food", "A hungry friend thinks of food" + tag)
	view.press(view._thought_point()); view.release(view._thought_point())
	expect(view.tool == "food", "Tapping the thought bubble opens the food" + tag)
	view.choose_tool("food")
	expect(view.tool == "", "Tapping the open tool again closes it" + tag)
	# Pausing in the middle of a drag puts things back.
	view.choose_tool("food")
	view.press(view.food_points[0]); view.drag(Vector2(500, 200))
	view.set_overlay_paused(true)
	expect(view.held.is_empty(), "A pause drops what was held" + tag)
	view.set_overlay_paused(false)
	expect(not view.get_idle_action().is_empty(), "The guide knows what to show" + tag)

func check_every_friend() -> void:
	for companion: String in CompanionCatalog.IDS:
		var view: Variant = await open_meadow(companion)
		var rect: Rect2 = view.pet_rect()
		expect(Rect2(Vector2.ZERO, view.WORLD).encloses(rect), "The friend stands inside the meadow: " + companion)
		for item: String in PetState.WEAR:
			var on: Rect2 = view._wear_rect(item)
			expect(on.size.x > 30 and Rect2(Vector2.ZERO, Vector2.ONE * view.PET_BOX).grow(40).encloses(on), "%s sits on %s" % [item, companion])
		view.choose_tool("ball")
		view.throw_ball(Vector2(-400, -600))
		for step: int in range(400):
			view._process(1.0 / 60.0)
			if view.ball_state != "flying":
				break
		expect(view.ball_state == "carried", "Every friend catches the ball: " + companion)
