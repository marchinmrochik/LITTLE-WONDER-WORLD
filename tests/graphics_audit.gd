extends Node
# Graphics audit (windowed): screenshots of every screen at the design size and at a tablet-like
# size, plus measurements of how much inaccuracy the tracing activities accept.

var app: Variant
var output := "res://.local/qa/graphics-audit"
var metrics := {}

func _ready() -> void:
	call_deferred("run")

func frames(amount := 6) -> void:
	for index: int in range(amount):
		await get_tree().process_frame

func capture(label: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(output + "/" + label + ".png"))

func run() -> void:
	var fixture := "user://test-runs/graphics-audit-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("reduced_motion", true); SettingsManager.set_value("system_voice_enabled", false)
	SettingsManager.set_value("locale", "en")
	measure_tracing()
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1200)]:
		get_window().size = size
		app = preload("res://scenes/core/app_root.tscn").instantiate()
		add_child(app)
		await frames()
		var tag := "-" + str(size.x)
		await capture("home" + tag)
		GameManager.navigate("activities"); await capture("activities" + tag)
		var routes: Array = GameManager.games.keys()
		routes.sort()
		for route: String in routes:
			if route == "living_drawing":
				continue
			GameManager.navigate("activities"); await frames(2)
			GameManager.navigate(route); await frames(4)
			await capture("game-" + route + tag)
		for route: String in ["meadow", "coloring_gallery", "number_coloring_gallery", "living_gallery", "world"]:
			GameManager.navigate("activities"); await frames(2)
			GameManager.navigate(route); await capture("screen-" + route + tag)
		for topic: String in ["animals", "body", "plants"]:
			GameManager.navigate("world"); await frames(2)
			GameManager.world_topic = topic; GameManager.navigate("world_topic"); await capture("world-" + topic + tag)
		# Tracing screens: alphabet, digits and every living drawing in tracing state.
		GameManager.navigate("activities"); await frames(2)
		GameManager.navigate("letters"); await frames()
		app.current_view.set_tracing_mode(); await frames()
		await capture("trace-letter" + tag)
		await sloppy_trace(app.current_view.tracing, 0.85)
		await capture("trace-letter-sloppy-accepted" + tag)
		GameManager.navigate("activities"); await frames(2)
		GameManager.navigate("counting"); await frames()
		app.current_view.show_tracing(); await frames()
		await capture("trace-digit" + tag)
		for story: String in ["house", "spring", "autumn", "winter"]:
			GameManager.navigate("activities"); await frames(2)
			GameManager.living_drafts.clear()
			GameManager.living_story = story; GameManager.navigate("living_drawing"); await frames()
			await capture("living-" + story + "-scene" + tag)
			app.current_view.zoom_part(); await frames(20)
			await capture("living-" + story + "-trace" + tag)
		GameManager.parents_unlocked = true; GameManager.navigate("settings"); await capture("settings" + tag)
		app.queue_free()
		await frames()
	var file := FileAccess.open(ProjectSettings.globalize_path(output + "/metrics.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(metrics, "  "))
	file.close()
	print("GRAPHICS AUDIT: done")
	await AudioManager.shutdown()
	get_tree().quit(0)

# Feed a stroke that wanders off the guide by a share of the tolerance and show what is accepted.
func sloppy_trace(lesson: Variant, share: float) -> void:
	var board: Variant = lesson.board
	var tolerance: float = board.tolerance()
	var points: PackedVector2Array = lesson.trace.points.duplicate()
	var start: Vector2 = points[0]
	board.begin(board.from_world(start), -1)
	var walk := offset_path(points, tolerance * share)
	for point: Vector2 in walk:
		lesson.trace.move(point, tolerance)
	lesson.trace.end()
	await frames()

func offset_path(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for index: int in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var normal := (b - a).orthogonal().normalized()
		var steps := maxi(2, ceili(a.distance_to(b) / 6.0))
		for step: int in range(steps):
			var t := step / float(steps)
			var wobble := sin((index * steps + step) * 0.35)
			result.append(a.lerp(b, t) + normal * amount * wobble)
	result.append(points[-1])
	return result

func measure_tracing() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/symbol_tracing.json"))
	var sets := {"letters_en": data.letters.en, "letters_uk": data.letters.uk, "digits": data.digits}
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# Board 1280x800 layout: the symbol board fills ~1220x560, camera scale = min(w/600, h/660).
	var camera := minf(1220.0 / 600.0, 560.0 / 660.0)
	for level: String in ["easy", "normal", "advanced"]:
		var px: float = {"easy": 52.0, "normal": 44.0, "advanced": 36.0}[level]
		var tolerance := px / camera
		for name: String in sets:
			var accepted_offsets: Array = []
			var scribble := 0.0
			var shortcut := 0
			var strokes := 0
			for entry: Dictionary in sets[name]:
				for stroke: Array in entry.strokes:
					var trace := GuidedTrace.new()
					trace.configure(stroke)
					if trace.points.size() < 2:
						continue
					strokes += 1
					accepted_offsets.append(max_offset(stroke, tolerance))
					# A straight drag from the first to the last point, ignoring the shape.
					var line := GuidedTrace.new(); line.configure(stroke)
					if line.begin(line.points[0], tolerance):
						line.move(line.points[-1], tolerance)
						if line.complete: shortcut += 1
					# Random scribbles inside the glyph box.
					var box := Rect2(trace.points[0], Vector2.ZERO)
					for point: Vector2 in trace.points: box = box.expand(point)
					box = box.grow(20)
					var scrawl := GuidedTrace.new(); scrawl.configure(stroke)
					var at := scrawl.points[0]
					scrawl.begin(at, tolerance)
					for step: int in range(220):
						at = (at + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))).clamp(box.position, box.end)
						scrawl.move(at, tolerance)
					scribble += scrawl.progress() / maxf(1.0, scrawl.lengths[-1])
			var offsets := accepted_offsets.duplicate(); offsets.sort()
			metrics["%s/%s" % [name, level]] = {"tolerance_world": snappedf(tolerance, 0.1), "tolerance_share_of_glyph_height": snappedf(tolerance / 640.0, 0.001),
				"median_accepted_offset_world": offsets[offsets.size() / 2], "straight_line_completes_strokes": "%d/%d" % [shortcut, strokes],
				"random_scribble_progress": snappedf(scribble / strokes, 0.01)}

# Largest steady sideways wobble (in world units) that still completes the stroke.
func max_offset(stroke: Array, tolerance: float) -> float:
	var best := 0.0
	for share: float in [0.25, 0.5, 0.75, 0.9, 1.0, 1.2, 1.5]:
		var trace := GuidedTrace.new(); trace.configure(stroke)
		var walk := offset_path(trace.points, tolerance * share)
		if not trace.begin(walk[0], tolerance):
			break
		for point: Vector2 in walk:
			trace.move(point, tolerance)
		if trace.complete:
			best = tolerance * share
		else:
			break
	return snappedf(best, 0.1)
