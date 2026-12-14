extends Node
# Screenshots of the friends' meadow for every companion and every mode (visual review only).
const OUT := "res://.local/qa/meadow-screens/"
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
	var fixture := "user://test-runs/meadow-render-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	for pair: Array in [["music_enabled", false], ["voice_volume", 0.0], ["sfx_volume", 0.0], ["locale", "uk"], ["reduced_motion", true]]:
		SettingsManager.set_value(pair[0], pair[1])
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	app.idle_guide.set_process(false)
	await frames()
	for companion: String in CompanionCatalog.IDS:
		SettingsManager.set_value("companion", companion)
		GameManager.navigate("home"); await frames()
		GameManager.navigate("meadow"); await frames()
		var view: Variant = app.current_view
		view.state.food = 1.4
		view._check_thought(true)
		await capture(companion + "_0_hello")
		view.choose_tool("food")
		view.press(view.food_points[0]); view.drag(view.mouth() + Vector2(-90, 10))
		await capture(companion + "_1_food")
		view.release(Vector2(600, 20))
		view.state.clean = 2.0
		view.choose_tool("bath")
		view.press(view.SPONGE_HOME)
		for step: int in range(10):
			view.drag(view.pet_point(Vector2(0.25 + 0.05 * step, 0.35 + 0.04 * (step % 5))))
		await capture(companion + "_2_bath")
		view.release(view.SPONGE_HOME)
		view.choose_tool("ball")
		view.throw_ball(Vector2(700, -900))
		for step: int in range(14):
			view._process(1.0 / 60.0)
		await capture(companion + "_3_ball")
		view.choose_tool("dress")
		for index: int in [1, 3, 5]:
			view.put_on(index)
		await capture(companion + "_4_dress")
		view.choose_tool("sleep")
		for step: int in range(20):
			view._process(0.1)
		await capture(companion + "_5_sleep")
		view.wake_up()
		for index: int in [1, 3, 5]:
			view.put_on(index)
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0)
