extends Node
# Skill levels: six skills with their own level, growing after two strong days and going back
# after two hard days; the parent's level is the start, "fixed" keeps it. The expert level
# (5-6 years) in every game that has one, and the parents' screen that shows the levels.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(900, true, false, true).timeout.connect(func() -> void: print("FAIL: skill level tests timed out"); get_tree().quit(1))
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

func open(route: String) -> Variant:
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate(route); await frames(5)
	return app.current_view

func run() -> void:
	var folder := "user://test-runs/skill-levels-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	check_model()
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	await check_level_up_moment()
	await check_expert_games()
	await check_parent_screen()
	app.queue_free()
	await frames()
	print("SKILL LEVEL TESTS: %d checks, %d failures" % [checks, failures.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_model() -> void:
	expect(ProgressManager.document.get("skills", {}).is_empty() and SkillLevels.difficulty("counting") == "easy", "A new child starts on the parent's level")
	SettingsManager.set_value("difficulty", "normal")
	for skill: String in SkillLevels.SKILLS:
		expect(SkillLevels.level(skill) == 2, "Choosing the parent's level puts every skill there: " + skill)
	for route: String in GameManager.games:
		expect(not SkillLevels.skill_of(route).is_empty(), "Every game belongs to a skill: " + route)
	# Two strong sessions on one day are not enough; on two days they are.
	expect(SkillLevels.record_session("counting", 5, 5, "2026-12-01") == 0, "One strong day keeps the level")
	expect(SkillLevels.record_session("counting", 5, 5, "2026-12-01") == 0, "A second strong session the same day keeps the level")
	expect(SkillLevels.record_session("counting", 4, 5, "2026-12-02") == 1 and SkillLevels.level("numbers") == 3, "Two strong days in a row raise the skill")
	expect(SkillLevels.difficulty("counting") == "advanced" and SkillLevels.difficulty("shapes") == "advanced", "Games of the skill follow its level")
	expect(SkillLevels.difficulty("memory") == "normal", "Other skills keep their own level")
	expect(SkillLevels.record_session("counting", 2, 2, "2026-12-03") == 0, "Too few answers do not count")
	SkillLevels.record_session("counting", 5, 5, "2026-12-03")
	SkillLevels.record_session("counting", 3, 5, "2026-12-04")
	expect(SkillLevels.record_session("counting", 5, 5, "2026-12-05") == 0 and SkillLevels.level("numbers") == 3, "A middling session breaks a strong run")
	expect(SkillLevels.record_session("counting", 5, 5, "2026-12-06") == 1 and SkillLevels.level("numbers") == 4, "The skill reaches expert")
	expect(SkillLevels.difficulty("counting") == "expert", "Expert is the fourth level")
	expect(SkillLevels.record_session("counting", 5, 5, "2026-12-07") == 0 and SkillLevels.record_session("counting", 5, 5, "2026-12-08") == 0 and SkillLevels.level("numbers") == 4, "Expert is the top")
	expect(SkillLevels.record_session("counting", 1, 5, "2026-12-09") == 0, "One hard day keeps the level")
	expect(SkillLevels.record_session("counting", 2, 6, "2026-12-10") == -1 and SkillLevels.level("numbers") == 3, "Two hard days in a row lower the skill")
	expect(SkillLevels.capped("counting") == "advanced" and SkillLevels.capped("counting", "normal") == "normal", "Games without an expert tier use their top level")
	expect(SkillLevels.difficulty("drawing") == "normal" and SkillLevels.difficulty("not_a_game") == "normal", "Unknown routes use the parent's level")
	SettingsManager.set_value("level_mode", "fixed")
	expect(SkillLevels.level("numbers") == 2 and SkillLevels.record_session("counting", 5, 5, "2026-12-11") == 0, "Fixed levels keep the parent's choice")
	SettingsManager.set_value("level_mode", "auto")
	expect(SkillLevels.level("numbers") == 2, "Switching back starts every skill on the parent's level")
	expect(ProgressManager.is_valid_document(ProgressManager.document), "The saved levels are valid")
	var broken := ProgressManager.document.duplicate(true)
	broken.skills = {"numbers": {"level": 7}}
	expect(not ProgressManager.is_valid_document(broken), "A level outside 1-4 is rejected")
	expect(SettingsManager.set_value("difficulty", "expert") and SkillLevels.level("memory") == 4, "Parents can start at expert")
	expect(not SettingsManager.set_value("level_mode", "sometimes"), "Only auto and fixed are level modes")
	SettingsManager.set_value("difficulty", "easy")

func check_level_up_moment() -> void:
	# A real session: yesterday was strong, today's answers are too, so the skill goes up.
	var yesterday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	var skills: Dictionary = ProgressManager.document.skills
	skills.memory.good = [yesterday]
	var raised: Array = []
	ProgressManager.level_changed.connect(func(skill: String, level: int, up: bool) -> void: raised.append([skill, level, up]))
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("hide_game"); await frames(3)
	spoken.clear()
	for index: int in range(4):
		ProgressManager.record_answer("hide_game", "shell", true)
	ProgressManager.record_answer("hide_game", "shell", false)
	ProgressManager.record_session_completed("hide_game")
	await get_tree().create_timer(0.6).timeout
	await frames(3)
	expect(raised.size() == 1 and raised[0] == ["memory", 2, true], "A strong session after a strong day raises the skill and says so")
	expect(app.find_child("LevelUpToast", true, false) != null, "The level-up moment appears")
	expect(spoken.has("LEVEL_UP_MEMORY") or AudioManager.voice_queue.has("LEVEL_UP_MEMORY"), "The friend says the child got stronger")
	for key: String in ["LEVEL_UP_WORDS", "LEVEL_UP_LETTERS", "LEVEL_UP_NUMBERS", "LEVEL_UP_LOGIC", "LEVEL_UP_MEMORY", "LEVEL_UP_CREATIVE", "LEVEL_UP_MORE"]:
		for locale: String in ["en", "uk"]:
			expect(AudioManager.local_voice_available(key, locale), "Level line has a recording %s:%s" % [key, locale])
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("hide_game"); await frames(3)
	expect(ProgressManager.session_tally.is_empty(), "A new visit starts a new tally")
	SettingsManager.set_value("difficulty", "easy")

func check_expert_games() -> void:
	SettingsManager.set_value("difficulty", "expert")
	var game: Variant = await open("animals")
	game.start_quiz(); await frames(3)
	expect(game.model.options.size() == 6, "Animals: six pictures on expert")
	game = await open("colors")
	game.start_quiz(); await frames(3)
	expect(game.model.options.size() == 6, "Colors: six choices on expert")
	game = await open("feeding")
	expect(game.model.options.size() == 6, "Feeding: six foods on expert")
	game = await open("shapes")
	expect(game.model.targets.size() == 6, "Shapes: all six shapes on expert")
	game = await open("memory")
	expect(game.model.pair_count == 6, "Memory: six pairs on expert")
	game = await open("puzzles")
	expect(game.model.layout == Vector2i(3, 3), "Puzzles: nine pieces on expert")
	game = await open("counting")
	expect(game.model.limit == 20 and game.model.targets.all(func(n: int) -> bool: return n >= 6) and game.model.options.size() == 4, "Counting: up to twenty on expert")
	game = await open("patterns")
	expect(game.missing.size() == 3 and game.option_cards.size() == 4, "Patterns: three gaps and four choices on expert")
	game = await open("sequences")
	expect(game.cards.size() == 5 and game.card_frames.has(-1), "Sequences: four pictures and a stranger on expert")
	game.choose(game.card_frames.find(-1)); await frames(2)
	expect(game.placed.is_empty(), "The stranger never fits the story")
	game = await open("first_sound")
	expect(game.options.size() == 5, "Sound meadow: five pictures on expert")
	game = await open("feelings")
	expect(game.faces.size() == 6, "Feelings: six faces on expert")
	game = await open("fox_van")
	expect(game.kinds.size() == 5 and game.hide_places, "Fox van: two pieces that do not fit and no outlines on expert")
	game = await open("clothes_pairs")
	expect(game.combos.size() == 5 and game.sources.size() == 5, "Clothes pairs: five pairs on expert")
	game = await open("color_trails")
	expect(game.points.size() == 10 and game.numbered, "Color trails: ten numbered dots on expert")
	game = await open("hide_game")
	expect(game.model.cover_count("expert") >= 5, "Hide and seek: more covers on expert")
	for level: String in ["easy", "normal", "advanced"]:
		SettingsManager.set_value("difficulty", level)
		game = await open("fox_van")
		expect(game.kinds.size() == {"easy": 3, "normal": 4, "advanced": 5}[level] and not game.hide_places, "Fox van pieces @" + level)
		game = await open("clothes_pairs")
		expect(game.combos.size() == {"easy": 2, "normal": 3, "advanced": 4}[level], "Clothes pairs @" + level)
		game = await open("color_trails")
		expect(game.points.size() == {"easy": 4, "normal": 6, "advanced": 8}[level], "Color trail dots @" + level)
		game = await open("animals")
		game.start_quiz(); await frames(3)
		expect(game.model.options.size() == {"easy": 2, "normal": 3, "advanced": 4}[level], "Animals keep their levels @" + level)
	SettingsManager.set_value("difficulty", "easy")

func check_parent_screen() -> void:
	GameManager.navigate("activities"); await frames(3)
	expect(app.current_view.find_child("DifficultyStrip", true, false) == null, "The level switch is no longer in the children's catalog")
	GameManager.parents_unlocked = true
	GameManager.navigate("settings"); await frames(4)
	var view: Variant = app.current_view
	expect(view.find_child("Difficulty_expert", true, false) != null, "Parents can choose expert")
	expect(view.find_child("LevelMode_auto", true, false) != null and view.find_child("LevelMode_fixed", true, false) != null, "Parents choose growing or fixed levels")
	var grid: Node = view.find_child("SkillLevels", true, false)
	expect(grid != null and grid.get_child_count() == 6, "Parents see the level of every skill")
	(view.find_child("LevelMode_fixed", true, false) as Button).pressed.emit(); await frames(4)
	expect(SettingsManager.values.level_mode == "fixed", "The fixed choice is saved")
	(app.current_view.find_child("LevelMode_auto", true, false) as Button).pressed.emit(); await frames(4)
	expect(SettingsManager.values.level_mode == "auto", "The growing choice is saved")
	GameManager.return_home(); await frames(2)
