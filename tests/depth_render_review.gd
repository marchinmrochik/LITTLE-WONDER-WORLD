extends Node
# Screenshots of the screens added by the depth work, for a visual review (not a pass/fail test).
const OUT := "res://.local/qa/depth-screens/"
var app: Variant

func _ready() -> void:
	call_deferred("run")

func frames(count := 4) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func capture(name: String) -> void:
	await frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))

func run() -> void:
	get_window().size = Vector2i(1280, 800)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var fixture := "user://test-runs/depth-render-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	BalloonRecords.storage_path = fixture + "/balloons.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	Profiles.forget()
	for pair: Array in [["music_enabled", false], ["voice_volume", 0.0], ["sfx_volume", 0.0], ["locale", "uk"], ["reduced_motion", true]]:
		SettingsManager.set_value(pair[0], pair[1])
	ProgressManager.document.games["counting"] = {"attempts": 12, "correct": 11, "topics": {}}
	ProgressManager.document.games["letters"] = {"attempts": 10, "correct": 4, "topics": {}}
	ProgressManager.document["rewards"] = ["flowers", "kite", "snowman"]
	Profiles.set_count(2)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	app.idle_guide.set_process(false)
	await frames()
	await capture("home_two_children")
	GameManager.navigate("daily"); await capture("daily_path")
	GameManager.navigate("activities"); await capture("catalog")
	app.current_view.set_filter("numbers"); await capture("catalog_numbers")
	GameManager.navigate("break_time"); await capture("break_time")
	GameManager.start_game("fox_books"); await capture("books_shelf")
	app.current_view.open_book(5); await capture("book_nest")
	GameManager.start_game("xylophone"); app.current_view.focus_paused = false; app.current_view.set_echo(); await capture("xylophone_echo")
	GameManager.start_game("puzzles"); await capture("puzzles")
	GameManager.navigate("meadow"); await capture("meadow_garden")
	GameManager.parents_unlocked = true
	GameManager.navigate("settings"); await capture("parents")
	for target: String in ["SkillsEasy", "Children"]:
		var node := app.current_view.find_child(target, true, false) as Control
		var holder: Node = node
		while holder != null and not holder is ScrollContainer:
			holder = holder.get_parent()
		if holder != null:
			(holder as ScrollContainer).ensure_control_visible(node)
			await capture("parents_" + target.to_lower())
	Profiles.set_count(3)
	GameManager.navigate("home"); await capture("home_three_children")
	SettingsManager.set_value("difficulty", "expert")
	for route: String in ["animals", "memory", "sequences", "patterns", "counting", "feelings", "color_trails", "clothes_pairs", "fox_van"]:
		GameManager.start_game(route)
		await frames()
		if app.current_view.get("focus_paused") != null:
			app.current_view.focus_paused = false
		if app.current_view.has_method("start_quiz"):
			app.current_view.start_quiz()
		await capture("expert_" + route)
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0)
