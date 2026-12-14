extends Node
# Renders the README screenshots (docs/screenshots) in English at 1280x800.
# Run: Godot --path . --resolution 1280x800 --scene res://tests/readme_screens.tscn
const OUT := "res://docs/screenshots/"
var app: Variant

func _ready() -> void:
	call_deferred("run")

func frames(count := 6) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func capture(name: String) -> void:
	await frames(10)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))

func garden(view: Node, won: int) -> void:
	var row := view.find_child("RoundStars", true, false) as HBoxContainer
	if row != null:
		PictureCard.fill_stars(row, won)

func run() -> void:
	get_window().size = Vector2i(1280, 800)
	var fixture := "user://test-runs/readme-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	BalloonRecords.storage_path = fixture + "/balloons.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	Profiles.forget()
	for pair: Array in [["music_enabled", false], ["voice_volume", 0.0], ["sfx_volume", 0.0], ["locale", "en"], ["reduced_motion", true], ["companion", "fox"]]:
		SettingsManager.set_value(pair[0], pair[1])
	ProgressManager.document.games["counting"] = {"attempts": 14, "correct": 13, "topics": {}}
	ProgressManager.document.games["letters"] = {"attempts": 10, "correct": 4, "topics": {}}
	ProgressManager.document["rewards"] = ["flowers", "kite", "snowman", "butterfly"]
	var plan := DailyPlan.current()
	plan.stops[0].done = true
	plan.stops[1].done = true
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	app.idle_guide.set_process(false)
	await frames()
	await capture("home")
	GameManager.navigate("daily"); await capture("daily-path")
	GameManager.navigate("activities"); await capture("catalog")
	GameManager.navigate("meadow"); await frames()
	var meadow: Variant = app.current_view
	for index: int in [1, 5]:
		meadow.put_on(index)
	meadow.choose_tool("food")
	meadow._process(2.0)
	await capture("pet-corner")
	meadow.choose_tool("bath")
	meadow.press(meadow.SPONGE_HOME)
	for step: int in range(16):
		meadow.drag(meadow.pet_point(Vector2(0.25 + 0.03 * step, 0.4 + 0.04 * (step % 6))))
	await capture("pet-bath")
	meadow.release(meadow.SPONGE_HOME)
	GameManager.start_game("patterns"); await frames()
	if app.current_view.get("focus_paused") != null:
		app.current_view.focus_paused = false
	garden(app.current_view, 2)
	await capture("game-patterns")
	GameManager.start_game("fox_books"); await frames()
	app.current_view.open_book(3); await capture("books")
	GameManager.start_game("xylophone"); await frames()
	app.current_view.focus_paused = false
	app.current_view.set_learning(true)
	await capture("xylophone")
	GameManager.parents_unlocked = true
	GameManager.navigate("settings"); await frames()
	var node := app.current_view.find_child("WeeklyTip", true, false) as Control
	var holder: Node = node
	while holder != null and not holder is ScrollContainer:
		holder = holder.get_parent()
	if holder != null:
		(holder as ScrollContainer).ensure_control_visible(node)
	await capture("parents")
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0)
