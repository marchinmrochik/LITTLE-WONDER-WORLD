extends Node
# End-to-end checks for the tester feedback increment: the three combined games driven with real
# touch events, every catalog variant at every difficulty in both languages, spoken keys backed by
# bundled recordings, the meadow star marks and the xylophone key guidance.

var app: Variant
var checks := 0
var failures: PackedStringArray = []
var spoken: Array[String] = []
const TOUCH := 5

func _ready() -> void:
	get_tree().create_timer(1500, true, false, true).timeout.connect(func() -> void: print("FAIL: wonder tests timed out"); get_tree().quit(1))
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

# Waits (in real time) until the condition holds or the limit passes.
func until(condition: Callable, limit_ms := 8000) -> bool:
	var start := Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec() - start < limit_ms:
		await get_tree().process_frame
	return condition.call()

func touch_down(point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = TOUCH; event.position = point; event.pressed = true
	get_viewport().push_input(event, true)

func touch_move(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = TOUCH; event.position = point
	get_viewport().push_input(event, true)

func touch_up(point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = TOUCH; event.position = point; event.pressed = false
	get_viewport().push_input(event, true)

func drag(from: Vector2, to: Vector2) -> void:
	touch_down(from)
	await frames(1)
	for step: int in range(1, 7):
		touch_move(from.lerp(to, step / 6.0))
		await frames(1)
	touch_up(to)
	await frames(2)

func tap(point: Vector2) -> void:
	touch_down(point)
	await frames(1)
	touch_up(point)
	await frames(2)

func run() -> void:
	var folder := "user://test-runs/wonder-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = folder + "/settings.json"; ProgressManager.storage_path = folder + "/progress.json"
	ArtworkManager.directory = folder + "/artwork"; AssessmentHistory.storage_path = folder + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("system_voice_enabled", false); SettingsManager.set_value("reduced_motion", true)
	AudioManager.speech_requested.connect(func(key: String, _locale: String) -> void: spoken.append(key))
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	check_catalog_content()
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale)
		await check_navigation()
		await check_meadow()
		await check_xylophone()
		for level: String in ["easy", "normal", "advanced"]:
			SettingsManager.set_value("difficulty", level)
			await check_place(locale, level)
			await check_hide(level)
			await check_grid(level)
		await check_pickers()
	await check_hide_animated()
	check_spoken()
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	print("WONDER TESTS: %d checks, %d failures" % [checks, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func check_catalog_content() -> void:
	for key: String in ["PLACE_TITLE", "HIDE_TITLE", "GRID_TITLE"]:
		for locale: String in ["en", "uk"]:
			expect(LocalizationManager.messages[locale].has(key), "Title text " + key + ":" + locale)
	var ids := {}
	for variant: Dictionary in WonderCatalog.PLACE:
		expect(not ids.has(variant.id), "Unique place variant " + variant.id); ids[variant.id] = true
		expect(LocalizationManager.messages.en.has(variant.title) and LocalizationManager.messages.uk.has(variant.title), "Variant caption " + variant.id)
		expect(ResourceLoader.exists(WonderCatalog.place_icon(variant)), "Variant icon " + variant.id)
	expect(WonderCatalog.PLACE.size() >= 30, "Put-in-place catalog offers a large choice")
	expect(WonderCatalog.HIDE.size() >= 9 and WonderCatalog.GRIDS.size() >= 20, "Hide and pixel catalogs offer a large choice")
	for id: String in WonderCatalog.ITEMS:
		var item := WonderCatalog.item(id)
		expect(ResourceLoader.exists(item.art), "Item art " + id)
		if not item.word.is_empty():
			for locale: String in ["en", "uk"]:
				expect(AudioManager.local_voice_available(item.word, locale), "Item word has a recording " + id + ":" + locale)
	for variant: Dictionary in WonderCatalog.GRIDS:
		var size: int = variant.rows.size()
		for row: String in variant.rows:
			expect(row.length() == size, "Square pixel picture " + variant.id)
		var model := GridRound.new()
		model.begin(variant, "number")
		expect(model.palette.size() >= 1 and model.palette.size() <= size - 1, "Color count fits the level " + variant.id)

func check_navigation() -> void:
	GameManager.navigate("activities")
	await frames()
	var routes: Array = app.current_view.entries.map(func(e: Dictionary) -> String: return e.route)
	for id: String in ["place_game", "hide_game", "grid_game"]:
		expect(routes.has(id), "Main catalog lists " + id)
		expect(GameManager.games.has(id), "Registered game " + id)
	for old: String in ["hidden_fruit", "cups", "pixel_paint", "pattern_tiles", "animal_homes", "toy_roll", "duck_builder", "truck_loader", "sail_shapes", "ice_cream", "penguin_steps"]:
		expect(not routes.has(old) and not GameManager.games.has(old), "Merged game removed " + old)
	expect(routes.size() == 33, "Main catalog has 33 tiles (the two break exercises share one Little break tile)")
	expect(app.find_child("NewActivitiesButton", true, false) == null, "Duplicate games list button removed")
	for id: String in ["place_game", "hide_game", "grid_game"]:
		GameManager.navigate("activities"); await frames()
		app.current_view.ensure_activity(id); await frames()
		var tile: Button = app.current_view.find_child("Activity_" + id, true, false)
		expect(tile != null, "Tile visible " + id)
		if tile != null:
			await tap(tile.get_global_rect().get_center())
			expect(GameManager.current_route == id, "Real tap opens " + id)
			app._back(); await frames()
			expect(GameManager.current_route == "activities", "Back returns to the catalog from " + id)

func check_meadow() -> void:
	for companion: String in CompanionCatalog.IDS:
		SettingsManager.set_value("companion", companion)
		GameManager.navigate("home"); await frames()
		GameManager.navigate("meadow"); await frames()
		var view: Variant = app.current_view
		expect(view.companion == companion and view.ANCHORS.has(companion), "The meadow knows where things sit on " + companion)
		for tool: String in ["food", "bath", "ball", "dress", "sleep"]:
			expect(view.find_child("Tool_" + tool, true, false) != null, "Meadow tool %s for %s" % [tool, companion])
		spoken.clear()
		var at: Vector2 = view.pet_point(Vector2(view.anchor[0], 0.4))
		view.press(at); view.release(at); await frames()
		expect(spoken.has(CompanionCatalog.word_key(companion)) or spoken.has("ANIMAL_SAY_" + companion.to_upper()), "Tapping the companion makes it speak " + companion)
		AudioManager.set_resting(false)

func check_xylophone() -> void:
	GameManager.navigate("activities"); await frames()
	GameManager.start_game("xylophone"); await frames()
	var view: Variant = app.current_view
	view.focus_paused = false
	view.set_learning(true); await frames()
	for melody: int in range(MelodyPractice.MELODIES.size()):
		view.choose_melody(melody); await frames(1)
		var notes: Array = MelodyPractice.MELODIES[melody]
		for note: int in notes:
			expect(view.keyboard.highlighted == note, "Key %d glows before it is needed" % note)
			var point: Vector2 = view.keyboard.global_position + view.keyboard.key_rect(note).get_center()
			await tap(point)
		expect(view.lesson.done() and view.keyboard.highlighted == -1, "Melody %d completes and the glow stops" % melody)
	view.set_learning(false); await frames()
	expect(view.keyboard.highlighted == -1, "Free play has no guide glow")

func stage_point(view: Variant, world: Vector2) -> Vector2:
	return view.stage.get_global_transform_with_canvas() * (view.world_origin() + world * view.world_scale())

func check_place(locale: String, level: String) -> void:
	GameManager.navigate("activities"); await frames()
	GameManager.start_game("place_game"); await frames()
	var view: Variant = app.current_view
	for variant: Dictionary in WonderCatalog.PLACE:
		view.start_variant(variant.id, 7); await frames(2)
		var model: PlaceRound = view.model
		var tag: String = variant.id + "/" + level + "/" + locale
		expect(not view.title.text.ends_with("."), "Game title reads as a name " + tag)
		expect(not model.items.is_empty(), "Round has items " + tag)
		for entry: Dictionary in model.items:
			for slot: Dictionary in model.slots:
				if slot.accepts == entry.kind and variant.kind in ["build", "color", "size"]:
					expect(slot.art == entry.art, "A place shows the silhouette of the picture it takes " + tag)
		for index: int in range(model.slots.size()):
			if model.slots[index].get("zone", false):
				var caption: Label = view.slot_nodes[index].get_child(1)
				expect(not caption.text.ends_with("."), "Zone caption reads as a name " + tag)
		for slot: Dictionary in model.slots:
			var rect: Rect2 = slot.rect
			expect(rect.position.x >= 0 and rect.end.x <= PlaceRound.WORLD.x and rect.position.y >= 0 and rect.end.y <= PlaceRound.TRAY_TOP, "Slot inside the play field " + tag)
		for a: int in range(model.items.size()):
			var first: Rect2 = view.item_rect(a)
			expect(first.position.x >= 0 and first.end.x <= PlaceRound.WORLD.x and first.end.y <= PlaceRound.WORLD.y, "Tray item visible " + tag)
			for b: int in range(a + 1, model.items.size()):
				expect(not first.intersects(view.item_rect(b).grow(-2)), "Tray items do not overlap " + tag)
		if variant.kind in ["sort", "color", "size"]:
			# A wrong drop is refused and the picture goes back to the tray.
			var item: Dictionary = model.items[0]
			var wrong := -1
			for index: int in range(model.slots.size()):
				if not model.slots[index].accepts.is_empty() and model.slots[index].accepts != item.kind:
					wrong = index
			if wrong >= 0:
				await drag(stage_point(view, item.home), stage_point(view, model.slots[wrong].rect.get_center()))
				expect(model.items[0].placed == -1, "Wrong place refused " + tag)
				expect(view.item_points[0] == item.home, "Refused picture returns home " + tag)
		var steps := 0
		while not model.complete() and steps < 40:
			steps += 1
			var uid := -1
			for entry: Dictionary in model.items:
				if entry.placed < 0 and model.first_open_slot_for(entry.uid) >= 0:
					uid = entry.uid
					break
			if uid < 0:
				break
			var slot := model.first_open_slot_for(uid)
			var target: Vector2 = model.slots[slot].rect.get_center()
			if model.slots[slot].get("zone", false):
				target = model.slots[slot].rect.position + Vector2(model.slots[slot].rect.size.x * 0.5, 300)
			if steps % 3 == 0:
				# Tap the picture, then tap its place.
				await tap(stage_point(view, model.items[uid].home))
				expect(view.selected == uid, "Tap selects a picture " + tag)
				await tap(stage_point(view, target))
			else:
				await drag(stage_point(view, model.items[uid].home), stage_point(view, target))
			expect(model.items[uid].placed == slot or (model.slots[slot].get("zone", false) and model.items[uid].placed >= 0), "Real drag places the picture " + tag)
		expect(model.complete() and view.finished and view.finish_actions.visible, "Round completes with finish actions " + tag)
		if variant.kind == "pattern":
			var leftovers := model.items.filter(func(e: Dictionary) -> bool: return e.placed < 0)
			expect(not leftovers.is_empty(), "Pattern tray keeps pictures that do not fit " + tag)

func check_hide(level: String) -> void:
	Engine.time_scale = 6.0
	GameManager.navigate("activities"); await frames()
	GameManager.start_game("hide_game"); await frames()
	var view: Variant = app.current_view
	for variant: Dictionary in WonderCatalog.HIDE:
		view.start_variant(variant.id, 11); await frames(2)
		var tag: String = variant.id + "/" + level
		expect(view.covers.size() == view.model.cover_count(level), "Cover count follows difficulty " + tag)
		for find: int in range(HideRound.FINDS):
			expect(await until(func() -> bool: return view.phase == view.Phase.FIND), "Reaches the find phase " + tag)
			for cover: int in range(view.covers.size()):
				expect(not view.pictures[cover].visible, "Nothing peeks from under a lowered cover " + tag)
			var right: int = view.model.cover_with_target()
			var wrong: int = (right + 1) % view.covers.size()
			await tap(view.covers[wrong].get_global_rect().get_center())
			expect(view.model.found == find and view.phase == view.Phase.FIND, "Wrong cover does not count " + tag)
			expect(await until(func() -> bool: return not view.lifted[wrong]), "Wrong cover closes again " + tag)
			await tap(view.covers[right].get_global_rect().get_center())
			expect(view.model.found == find + 1, "Right cover counts " + tag)
			expect(view.stars.get_child(find).modulate == Color.WHITE, "Star marks the find " + tag)
			await until(func() -> bool: return view.phase != view.Phase.REVEAL)
		expect(view.phase == view.Phase.DONE and view.finish_actions.visible, "Three finds finish the round " + tag)
	Engine.time_scale = 1.0

func check_hide_animated() -> void:
	SettingsManager.set_value("reduced_motion", false)
	SettingsManager.set_value("difficulty", "advanced")
	GameManager.navigate("activities"); await frames()
	GameManager.start_game("hide_game"); await frames()
	var view: Variant = app.current_view
	view.start_variant("cups_fruit", 3); await frames()
	var target_cover: int = view.model.cover_with_target()
	expect(view.model.swaps.size() == 4, "Advanced shell game swaps four times")
	expect(await until(func() -> bool: return view.phase == view.Phase.FIND, 30000), "Animated hiding reaches the find phase")
	expect(view.model.cover_with_target() == target_cover, "The picture travels with its cover")
	var place: int = view.model.place_of(target_cover)
	expect(view.covers[target_cover].position.distance_to(view.to_stage(view.place_rect(place)).position) < 2, "Cover ends exactly at its new place")
	await tap(view.covers[target_cover].get_global_rect().get_center())
	expect(view.model.found == 1, "Following the swapping cup finds the apple")
	SettingsManager.set_value("reduced_motion", true)

func check_grid(level: String) -> void:
	GameManager.navigate("activities"); await frames()
	GameManager.start_game("grid_game"); await frames()
	var view: Variant = app.current_view
	expect(WonderCatalog.grid_level(WonderCatalog.entry(WonderCatalog.GRIDS, view.variant_id)) == level, "Opening picture matches the level " + level)
	for variant: Dictionary in WonderCatalog.GRIDS:
		for option: String in ["number", "copy"]:
			view.start_variant(variant.id, option); await frames(1)
			var model: GridRound = view.model
			var tag: String = variant.id + "/" + option + "/" + level
			if option == "number":
				for button: Button in view.cells:
					expect(button.text.is_empty() or (int(button.text) >= 1 and int(button.text) <= model.palette.size()), "Squares are numbered 1 to N " + tag)
				var cell := model.goal.find(model.palette[0])
				var other := model.palette[1] if model.palette.size() > 1 else -1
				if other > 0:
					view.choose_color(other)
					await tap(view.cells[cell].get_global_rect().get_center())
					expect(model.cells[cell] == 0, "Wrong number is refused " + tag)
			else:
				view.choose_color(model.palette[0])
				var blank := model.goal.find(0)
				if blank >= 0:
					view.cells[blank].pressed.emit()
					view.choose_color(0)
					view.cells[blank].pressed.emit()
					expect(model.cells[blank] == 0, "Eraser clears a square " + tag)
			for index: int in range(model.goal.size()):
				if model.goal[index] > 0 and model.cells[index] != model.goal[index]:
					view.choose_color(model.goal[index])
					if index % 7 == 0:
						await tap(view.cells[index].get_global_rect().get_center())
					else:
						view.cells[index].pressed.emit()
			await frames(1)
			expect(model.complete() and view.finished and view.finish_actions.visible, "Picture completes " + tag)

func check_pickers() -> void:
	for game: String in ["place_game", "hide_game", "grid_game"]:
		GameManager.navigate("activities"); await frames()
		GameManager.start_game(game); await frames()
		var view: Variant = app.current_view
		var before: String = view.variant_id
		await tap(view.find_child("ChooseVariant", true, false).get_global_rect().get_center())
		await frames()
		var picker: Variant = app.modal
		expect(picker is MaterialPicker, "Catalog opens for " + game)
		if not picker is MaterialPicker:
			continue
		var groups: Array = {"place_game": WonderCatalog.PLACE_GROUPS, "hide_game": WonderCatalog.HIDE_GROUPS, "grid_game": WonderCatalog.GRID_GROUPS}[game]
		expect(picker.filter_buttons.size() == groups.size() + 1, "Catalog filters for " + game)
		var group: String = groups[1][0]
		picker.filter_group(group); await frames()
		expect(picker.filtered.all(func(e: Dictionary) -> bool: return e.group == group), "Filter keeps only its group " + game)
		var choice: String = str(picker.filtered[0].id) if str(picker.filtered[0].id) != before else str(picker.filtered[1].id)
		picker.select(choice); await frames()
		await tap(picker.play_button.get_global_rect().get_center())
		expect(app.modal == null and view.variant_id == choice, "Picked variant starts " + game)

func check_spoken() -> void:
	var keys := {}
	for key: String in ["PLACE_HINT_BUILD", "PLACE_HINT_SORT", "PLACE_HINT_SIZE", "PLACE_HINT_PATTERN", "PLACE_HINT_COLOR", "PLACE_TRY", "PLACE_DONE",
			"HIDE_WATCH", "HIDE_REMEMBER", "HIDE_FIND", "HIDE_FOUND", "HIDE_TRY", "HIDE_DONE", "GRID_HINT_NUMBER", "GRID_HINT_COPY", "GRID_TRY", "GRID_DONE"]:
		keys[key] = true
	for variant: Dictionary in WonderCatalog.PLACE:
		if variant.kind == "sort":
			for zone: Array in variant.zones:
				keys[zone[2]] = true
	for key: String in WonderCatalog.FIND_KEYS.values():
		keys[key] = true
	for key: String in keys:
		for locale: String in ["en", "uk"]:
			expect(AudioManager.local_voice_available(key, locale), "Spoken key has a recording " + key + ":" + locale)
