extends Node
# Texture sharpness audit (windowed, 1280x800 design size): walks every screen and records,
# for each SVG shown through a TextureRect, TextureButton or Button icon, how large it is drawn
# compared with its rasterized size. The tablet shows the design size at 2x, so a picture drawn
# at more than half of its rasterized size looks soft there.
# Pictures painted from custom _draw() code are listed in tools/texture_sharpness.py.

var app: Variant
var seen := {}
var output := "res://.local/qa/texture-sharpness.json"

func _ready() -> void:
	call_deferred("run")

func frames(amount := 6) -> void:
	for index: int in range(amount):
		await get_tree().process_frame

func run() -> void:
	var fixture := "user://test-runs/texture-audit-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("reduced_motion", true); SettingsManager.set_value("system_voice_enabled", false)
	get_window().size = Vector2i(1280, 800)
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	for locale: String in ["en", "uk"]:
		SettingsManager.set_value("locale", locale)
		await visit("home")
		await visit("activities")
		var routes: Array = GameManager.games.keys()
		routes.sort()
		for route: String in routes:
			if route == "living_drawing":
				continue
			await visit(route)
			# Later rounds bring other pictures; tap through a few by letting the round timers run.
			for step: int in range(3):
				await get_tree().create_timer(1.2).timeout
				scan("game-" + route)
		for route: String in ["meadow", "coloring_gallery", "number_coloring_gallery", "living_gallery", "world", "wonder_preview"]:
			await visit(route)
		for topic: String in ["animals", "body", "plants"]:
			GameManager.navigate("world"); await frames(2)
			GameManager.world_topic = topic; GameManager.navigate("world_topic"); await frames()
			scan("world-" + topic)
		for story: String in ["house", "spring", "autumn", "winter"]:
			GameManager.navigate("activities"); await frames(2)
			GameManager.living_drafts.clear()
			GameManager.living_story = story; GameManager.navigate("living_drawing"); await frames()
			scan("living-" + story)
		GameManager.parents_unlocked = true
		await visit("settings")
	var file := FileAccess.open(ProjectSettings.globalize_path(output), FileAccess.WRITE)
	file.store_string(JSON.stringify(seen, "  ", true))
	file.close()
	print("TEXTURE SHARPNESS AUDIT: %d textures" % seen.size())
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0)

func visit(route: String) -> void:
	if route != "activities" and route != "home":
		GameManager.navigate("activities"); await frames(2)
	GameManager.navigate(route); await frames()
	scan(route)

func scan(where: String) -> void:
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child: Node in node.get_children():
			stack.append(child)
		if not node is Control or not (node as Control).is_visible_in_tree():
			continue
		var control := node as Control
		var scale := control.get_global_transform_with_canvas().get_scale().abs()
		var drawn := Rect2(control.get_global_transform_with_canvas().origin, control.size * scale)
		if not drawn.intersects(screen):
			continue
		if control is TextureRect:
			var rect := control as TextureRect
			note(rect.texture, fitted(rect.texture, rect.size, rect.stretch_mode) * scale, where)
		elif control is TextureButton:
			var button := control as TextureButton
			var mode := button.stretch_mode
			var texture := button.texture_normal
			var area := button.size if button.ignore_texture_size else (texture.get_size() if texture != null else Vector2.ZERO)
			note(texture, fitted(texture, area, int(mode)) * scale, where)
		elif control is Button and (control as Button).icon != null:
			var plain := control as Button
			var icon := plain.icon
			var native := icon.get_size()
			var shown := native
			if plain.expand_icon:
				var room := plain.size - Vector2(24, 16)
				shown = native * minf(room.x / native.x, room.y / native.y)
			var limit := plain.get_theme_constant("icon_max_width")
			if limit > 0 and shown.x > limit:
				shown *= limit / shown.x
			note(icon, shown * scale, where)

# Size of the picture on screen for a TextureRect-like stretch mode.
func fitted(texture: Texture2D, area: Vector2, mode: int) -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var native := texture.get_size()
	if native.x <= 0 or native.y <= 0:
		return Vector2.ZERO
	match mode:
		TextureRect.STRETCH_SCALE:
			return area
		TextureRect.STRETCH_TILE, TextureRect.STRETCH_KEEP, TextureRect.STRETCH_KEEP_CENTERED:
			return native
		TextureRect.STRETCH_KEEP_ASPECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			return native * minf(area.x / native.x, area.y / native.y)
		TextureRect.STRETCH_KEEP_ASPECT_COVERED:
			return native * maxf(area.x / native.x, area.y / native.y)
	return area

func note(texture: Texture2D, shown: Vector2, where: String) -> void:
	if texture == null or shown.x <= 0:
		return
	var source := texture
	var native := texture.get_size()
	if texture is AtlasTexture:
		source = (texture as AtlasTexture).atlas
	var path := source.resource_path if source != null else ""
	if not path.ends_with(".svg"):
		return
	var ratio := maxf(shown.x / native.x, shown.y / native.y)
	var entry: Dictionary = seen.get(path, {"ratio": 0.0, "where": "", "size": [source.get_width(), source.get_height()]})
	if ratio > entry.ratio:
		entry.ratio = snappedf(ratio, 0.001)
		entry.where = where
		entry.shown = [roundi(shown.x), roundi(shown.y)]
	seen[path] = entry
