extends Node
# Sharpness review (windowed): captures a few picture-heavy screens at the tablet size
# (2560x1600, twice the design size) so soft or blurry artwork is easy to compare.
# Set SHARPNESS_TAG (for example "before") to label the captures.

var app: Variant
var output := "res://.local/qa/sharpness"
var tag := "current"

func _ready() -> void:
	if not OS.get_environment("SHARPNESS_TAG").is_empty():
		tag = OS.get_environment("SHARPNESS_TAG")
	call_deferred("run")

func frames(amount := 8) -> void:
	for index: int in range(amount):
		await get_tree().process_frame

func capture(label: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s-%s.png" % [output, label, tag]))

func run() -> void:
	var fixture := "user://test-runs/sharpness-" + str(Time.get_ticks_usec())
	SettingsManager.storage_path = fixture + "/settings.json"; ProgressManager.storage_path = fixture + "/progress.json"
	ArtworkManager.directory = fixture + "/artwork"; AssessmentHistory.storage_path = fixture + "/history.json"
	SettingsManager.reload(); ProgressManager.reload(); ArtworkManager.reload(); AssessmentHistory.reload()
	SettingsManager.set_value("music_enabled", false); SettingsManager.set_value("voice_volume", 0.0)
	SettingsManager.set_value("reduced_motion", true); SettingsManager.set_value("system_voice_enabled", false)
	SettingsManager.set_value("locale", "en")
	get_window().size = Vector2i(2560, 1600)
	await frames()
	print("SHARPNESS: oversampling ", get_viewport().get_oversampling(), " window ", get_window().size)
	var trimmed := UiKit.trimmed("res://assets/ui/reference_games/duck_body.svg")
	var source: Texture2D = (trimmed as AtlasTexture).atlas if trimmed is AtlasTexture else trimmed
	print("SHARPNESS: trimmed ", trimmed.get_class(), " source ", source.get_class(), " size ", trimmed.get_size(), " image ", source.get_image() != null)
	await probe()
	app = preload("res://scenes/core/app_root.tscn").instantiate()
	add_child(app)
	await frames()
	await capture("home")
	for route: String in ["puzzles", "place_game", "fox_van", "animals", "memory", "letters"]:
		GameManager.navigate("activities"); await frames(2)
		GameManager.navigate(route); await capture(route)
	GameManager.navigate("activities"); await frames(2)
	GameManager.navigate("meadow"); await capture("meadow")
	print("SHARPNESS REVIEW: done")
	app.queue_free()
	await frames()
	await AudioManager.shutdown()
	get_tree().quit(0)

# The same pictures at the size the game shows them: left rasterized once at the SVG size
# (how ordinary textures look on the tablet), right the imported texture as the game uses it.
func probe() -> void:
	var board := ColorRect.new()
	board.color = Color("fbf6ea")
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	var cases := [["res://assets/objects/animals/cat.svg", 300.0], ["res://assets/characters/foxie.svg", 300.0], ["res://assets/ui/speaker.svg", 42.0], ["res://assets/ui/star.svg", 40.0]]
	var x := 20.0
	for item: Array in cases:
		var path: String = item[0]
		var side: float = item[1]
		var flat := Image.new()
		flat.load_svg_from_string(FileAccess.get_file_as_string(path), 1.0)
		var row := 0
		for texture: Texture2D in [ImageTexture.create_from_image(flat), load(path) as Texture2D]:
			var rect := TextureRect.new()
			rect.texture = texture
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect.position = Vector2(x, 20 + row * (side + 20))
			rect.size = Vector2.ONE * side
			board.add_child(rect)
			row += 1
		x += side + 20
	await capture("probe")
	board.queue_free()
	await frames(2)
