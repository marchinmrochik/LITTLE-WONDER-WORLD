extends Node
# Tracing works the same on every level (only the lane width changes): neat tracing finishes every
# letter, digit, shape and living-drawing stroke, wandering off the lane never takes progress back,
# and the living-drawing outlines follow the silhouette of their own artwork.

const TOLERANCE := {"easy": 52.0, "normal": 44.0, "advanced": 36.0}

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(900, true, false, true).timeout.connect(func() -> void: print("FAIL: trace tests timed out"); get_tree().quit(1))
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		if failures.size() < 150:
			print("FAIL: " + message)

func frames(count := 3) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new(); event.position = at; event.pressed = pressed; event.index = 6
	get_viewport().push_input(event, true)

func drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new(); event.position = at; event.index = 6
	get_viewport().push_input(event, true)

# A point the given distance along a polyline.
func along(points: PackedVector2Array, distance: float) -> Vector2:
	for i: int in range(points.size() - 1):
		var span := points[i].distance_to(points[i + 1])
		if distance <= span or i == points.size() - 2:
			return points[i].lerp(points[i + 1], clampf(distance / maxf(span, 0.001), 0, 1))
		distance -= span
	return points[-1]

func length_of(points: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total

func neat_walk(trace: GuidedTrace, tolerance: float) -> void:
	var points := trace.points.duplicate()
	var total := length_of(points)
	trace.begin(points[0], tolerance)
	var steps := maxi(8, ceili(total / (tolerance * 0.3)))
	for step: int in range(1, steps + 1):
		trace.move(along(points, total * step / steps), tolerance)
		if trace.complete:
			return

func all_paths() -> Dictionary:
	var paths := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/symbol_tracing.json"))
	for locale: String in ["en", "uk"]:
		for entry: Dictionary in data.letters[locale]:
			for index: int in range(entry.strokes.size()):
				paths["%s %s/%d" % [locale, entry.glyph, index]] = [entry.strokes[index], 0.85]
	for entry: Dictionary in data.digits:
		for index: int in range(entry.strokes.size()):
			paths["digit %s/%d" % [entry.glyph, index]] = [entry.strokes[index], 0.85]
	var shapes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/trace_shapes.json")).shapes
	for entry: Dictionary in shapes:
		for index: int in range(entry.strokes.size()):
			paths["shape %s/%d" % [entry.id, index]] = [entry.strokes[index], 0.85]
	for story: String in ["house", "spring", "autumn", "winter"]:
		var parts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/living_" + story + ".json")).parts
		for part: Dictionary in parts:
			var camera := minf(1220.0 / part.zoom[2], 590.0 / part.zoom[3])
			for index: int in range(part.strokes.size()):
				paths["%s %s/%d" % [story, part.id, index]] = [part.strokes[index], camera]
	return paths

func run() -> void:
	var folder := "user://test-runs/trace-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	check_model()
	check_outlines()
	await check_game()
	print("TRACE TESTS: %d checks, %d failures" % [checks, failures.size()])
	await AudioManager.shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_model() -> void:
	var paths := all_paths()
	for level: String in TOLERANCE:
		var unfinished: Array[String] = []
		for name: String in paths:
			var trace := GuidedTrace.new()
			trace.configure(paths[name][0])
			neat_walk(trace, TOLERANCE[level] / float(paths[name][1]))
			if not trace.complete:
				unfinished.append(name)
		expect(unfinished.is_empty(), "Neat tracing finishes every stroke @%s %s" % [level, unfinished.slice(0, 6)])
	# Wandering off the lane only pauses; the child continues from the leading dot.
	var line := GuidedTrace.new()
	line.configure([[0, 0], [400, 0]])
	line.begin(Vector2(0, 0), 30.0)
	for x: int in range(10, 210, 10):
		line.move(Vector2(x, 0), 30.0)
	var reached := line.progress()
	line.move(Vector2(220, 160), 30.0)
	line.move(Vector2(260, 200), 30.0)
	expect(line.progress() >= reached - 0.01, "Leaving the lane keeps the progress made")
	line.move(Vector2(reached, 4), 30.0)
	for x: int in range(int(reached) + 10, 410, 10):
		line.move(Vector2(x, 0), 30.0)
	expect(line.complete, "Coming back to the lane finishes the stroke")

# Outlines of the seasonal parts follow their artwork: closed, shaped (not a bare circle or box),
# close to the drawn picture and inside the zoomed view.
func check_outlines() -> void:
	for level: String in TOLERANCE:
		SettingsManager.set_value("difficulty", level)
		for story: String in ["house", "spring", "autumn", "winter"]:
			var parts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/living_" + story + ".json")).parts
			var leveled: Array = TraceProfile.living_parts(parts, TraceProfile.current())
			for i: int in range(parts.size()):
				expect(leveled[i].strokes == parts[i].strokes, "Every level traces the same strokes %s/%s @%s" % [story, parts[i].id, level])
	for story: String in ["spring", "autumn", "winter"]:
		var parts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/living_" + story + ".json")).parts
		for part: Dictionary in parts:
			var tag := "%s/%s" % [story, part.id]
			expect(not part.has("details"), "No extra detail strokes " + tag)
			var art := Rect2(part.marker[0] - part.box[2] * 0.5, part.marker[1] - part.box[3] * 0.5, part.box[2], part.box[3]).grow(14)
			var zoom := Rect2(part.zoom[0], part.zoom[1], part.zoom[2], part.zoom[3])
			for stroke: Array in part.strokes:
				expect(stroke.size() >= 10 and stroke[0] == stroke[-1], "Outline is a closed shaped line %s (%d points)" % [tag, stroke.size()])
				var inside := true
				var seen := zoom.has_point(Vector2(stroke[0][0], stroke[0][1]))
				for pair: Array in stroke:
					var point := Vector2(pair[0], pair[1])
					inside = inside and art.has_point(point)
					seen = seen and zoom.has_point(point)
				expect(inside, "Outline hugs the picture " + tag)
				expect(seen, "Outline fits the zoomed view " + tag)

func trace_by_touch(board: Variant, trace: GuidedTrace) -> void:
	var points := trace.points.duplicate()
	var total := length_of(points)
	touch(board.global_position + board.from_world(points[0]), true)
	var steps := maxi(6, ceili(total * board.camera_scale() / 14.0))
	for step: int in range(1, steps + 1):
		drag(board.global_position + board.from_world(along(points, total * step / steps)))
	touch(board.global_position + board.from_world(points[-1]), false)
	await frames(1)

func check_game() -> void:
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	for level: String in TOLERANCE:
		SettingsManager.set_value("difficulty", level)
		# Letters and digits are played by symbol_tracing_tests; shapes use the same lesson.
		for round: int in range(3):
			var route := "trace_shapes"
			GameManager.navigate("activities"); await frames()
			GameManager.start_game(route); await frames()
			var lesson: Variant = app.current_view.tracing
			lesson.focus_paused = false
			spoken.clear()
			var strokes := 0
			while not lesson.celebrating and strokes < 8:
				strokes += 1
				await trace_by_touch(lesson.board, lesson.trace)
			expect(lesson.celebrating and strokes == lesson.entry().strokes.size(), "One neat pass finishes %s %s @%s" % [route, lesson.entry().get("id", lesson.entry().get("glyph", "")), level])
			expect(not spoken.has("TRACE_MEMORY"), "No second pass from memory %s @%s" % [route, level])
		GameManager.navigate("activities"); await frames(2)
		GameManager.living_drafts.clear()
		GameManager.living_story = "winter"; GameManager.navigate("living_drawing"); await frames()
		var game: Variant = app.current_view
		game.focus_paused = false
		game.part_index = 1
		var box: Array = game.part().zoom
		game.board.view = Rect2(box[0], box[1], box[2], box[3])
		game.begin_trace(); await frames()
		for stroke: int in range(game.part().strokes.size()):
			await trace_by_touch(game.board, game.trace)
		expect(game.part().id == "moon" and game.completed[1], "Real touches trace the crescent moon @" + level)
	app.queue_free()
	await frames()
