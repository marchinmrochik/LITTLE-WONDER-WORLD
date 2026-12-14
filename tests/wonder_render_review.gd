extends Node
# Windowed visual review for the tester feedback increment. Saves screenshots under .local/qa/wonder
# and reports controls that leave the screen. Run with a window (not headless).

var app: Variant
var count := 0
var issues: PackedStringArray = []
var output := "res://.local/qa/wonder"

func _ready() -> void:
	call_deferred("run")

func frames(amount := 5) -> void:
	for index: int in range(amount):
		await get_tree().process_frame

func capture(label: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(output + "/" + label + ".png")) != OK:
		issues.append("Capture failed: " + label)
	check_bounds(app, label)
	count += 1

func check_bounds(node: Node, label: String) -> void:
	if node is ScrollContainer:
		return
	if node is Control and node.is_visible_in_tree() and (node is BaseButton or node is Label):
		if not get_viewport().get_visible_rect().grow(1).encloses(node.get_global_rect()):
			issues.append(label + ": outside the screen: " + str(node.name))
	for child: Node in node.get_children():
		check_bounds(child, label)

func run() -> void:
	get_window().title = "Little Wonder World - visual review"
	var fixture := "user://test-runs/wonder-render-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	SettingsManager.reload(); ProgressManager.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("reduced_motion", true); SettingsManager.set_value("system_voice_enabled", false)
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1024, 640)]:
		get_window().size = size
		app = preload("res://scenes/core/app_root.tscn").instantiate()
		add_child(app)
		await frames()
		var tag := str(size.x)
		for locale: String in ["en", "uk"]:
			SettingsManager.set_value("locale", locale)
			var suffix := "-" + locale + tag
			GameManager.navigate("activities"); await frames()
			app.current_view.ensure_activity("place_game"); await capture("catalog" + suffix)
			for level: String in ["easy", "advanced"]:
				SettingsManager.set_value("difficulty", level)
				GameManager.start_game("place_game"); await frames()
				for id: String in ["build_duck", "build_house", "build_snowman", "build_boat", "build_face", "sort_farm_forest", "sort_colors", "size_penguin", "pattern_fruit", "color_balls", "color_ice_cream"]:
					app.current_view.start_variant(id, 5)
					await capture("place-" + id + "-" + level + suffix)
				var view: Variant = app.current_view
				view.start_variant("build_house", 5)
				for entry: Dictionary in view.model.items:
					var slot: int = view.model.first_open_slot_for(entry.uid)
					view.try_place(entry.uid, slot)
				await capture("place-build_house-done-" + level + suffix)
				view.start_variant("sort_farm_forest", 5)
				for entry: Dictionary in view.model.items.slice(0, 3):
					view.try_place(entry.uid, view.model.first_open_slot_for(entry.uid))
				await capture("place-sort-partly-" + level + suffix)
				GameManager.navigate("activities"); await frames()
				GameManager.start_game("hide_game"); await frames()
				for id: String in ["cups_fruit", "bushes_zoo"]:
					app.current_view.start_variant(id, 5)
					await capture("hide-" + id + "-show-" + level + suffix)
					Engine.time_scale = 8.0
					var start := Time.get_ticks_msec()
					while app.current_view.phase != app.current_view.Phase.FIND and Time.get_ticks_msec() - start < 8000:
						await get_tree().process_frame
					Engine.time_scale = 1.0
					await capture("hide-" + id + "-find-" + level + suffix)
				GameManager.navigate("activities"); await frames()
				GameManager.start_game("grid_game"); await frames()
				await capture("grid-number-" + level + suffix)
				app.current_view.choose_mode("copy")
				await capture("grid-copy-" + level + suffix)
				GameManager.navigate("activities"); await frames()
			GameManager.start_game("place_game"); await frames()
			app.current_view.open_catalog(); await capture("place-picker" + suffix)
			app.close_modal()
			GameManager.navigate("activities"); await frames()
			GameManager.start_game("grid_game"); await frames()
			app.current_view.open_catalog(); await capture("grid-picker" + suffix)
			app.close_modal()
			GameManager.navigate("home"); await frames()
			for companion: String in ["fox", "bear"]:
				SettingsManager.set_value("companion", companion)
				GameManager.navigate("home"); await frames()
				GameManager.navigate("meadow"); await frames()
				app.current_view.interact("FOX_HELLO")
				app.current_view.interact("FOX_HAPPY")
				await capture("meadow-two-stars-" + companion + suffix)
				AudioManager.set_resting(false)
			GameManager.navigate("activities"); await frames()
			GameManager.start_game("xylophone"); await frames()
			app.current_view.focus_paused = false
			app.current_view.set_learning(true)
			await capture("xylophone-learn" + suffix)
			GameManager.navigate("activities"); await frames()
			GameManager.start_game("clothes_pairs"); await frames()
			await capture("clothes" + suffix)
		app.queue_free()
		await frames()
	for issue: String in issues:
		print("FAIL: " + issue)
	print("WONDER RENDER REVIEW: %d captures, %d issues" % [count, issues.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if issues.is_empty() else 1)
