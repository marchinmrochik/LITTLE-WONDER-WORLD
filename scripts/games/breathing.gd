extends Control
# Breathe with the balloon: it grows while the child breathes in and shrinks while they breathe
# out. Five slow breaths with a lullaby; a calm way to end playing.

const BREATHS := 5
var in_seconds := 4.0
var out_seconds := 4.0
var balloon := TextureRect.new()
var stage := Control.new()
var caption: Label
var dots: HBoxContainer
var start_button: ChildButton
var finish_actions: ActivityFinish
var breath := 0
var running := false
var paused := false
var motion: Tween

func _ready() -> void:
	var column := UiKit.column(12)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("BREATHE_TITLE"))
	caption = UiKit.hint("BREATHE_HINT")
	toolbar.add_child(caption)
	var speak := UiKit.compact_tool_button("VOICE_TEST", func() -> void: AudioManager.say("BREATHE_INTRO"), "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	dots = PictureCard.star_row(BREATHS)
	column.add_child(dots)
	stage.name = "BreathStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.resized.connect(_layout)
	column.add_child(stage)
	balloon.name = "Balloon"
	balloon.texture = UiKit.trimmed("res://assets/ui/sequences/balloon_3.svg")
	balloon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	balloon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	balloon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balloon.scale = Vector2.ONE * 0.55
	stage.add_child(balloon)
	start_button = UiKit.button("BREATHE_START", begin, Color("ffe0a1"), "play")
	start_button.name = "StartBreathing"
	start_button.custom_minimum_size = Vector2(300, 96)
	start_button.add_theme_font_size_override("font_size", 30)
	stage.add_child(start_button)
	finish_actions = ActivityFinish.new(begin, func() -> void: GameManager.navigate("move_with_fox"))
	column.add_child(finish_actions)
	AudioManager.say("BREATHE_INTRO")

func _layout() -> void:
	var side := minf(stage.size.y - 110, 380.0)
	balloon.size = Vector2.ONE * side
	balloon.position = Vector2((stage.size.x - side) * 0.5, 0)
	balloon.pivot_offset = balloon.size * Vector2(0.5, 0.9)
	start_button.position = Vector2((stage.size.x - start_button.size.x) * 0.5, stage.size.y - start_button.size.y - 4)

func begin() -> void:
	if running:
		return
	finish_actions.hide()
	start_button.hide()
	breath = 0
	running = true
	PictureCard.fill_stars(dots, 0)
	_breathe()

func _breathe() -> void:
	if not running or not is_inside_tree():
		return
	if breath >= BREATHS:
		finish()
		return
	if motion != null:
		motion.kill()
	caption.text = LocalizationManager.text("BREATHE_IN")
	AudioManager.say("BREATHE_IN")
	AudioManager.play_sfx("breathe_in")
	motion = create_tween()
	motion.tween_property(balloon, "scale", Vector2.ONE * 1.0, in_seconds).set_trans(Tween.TRANS_SINE)
	motion.tween_callback(func() -> void:
		caption.text = LocalizationManager.text("BREATHE_OUT")
		AudioManager.say("BREATHE_OUT")
		AudioManager.play_sfx("breathe_out"))
	motion.tween_property(balloon, "scale", Vector2.ONE * 0.55, out_seconds).set_trans(Tween.TRANS_SINE)
	motion.tween_callback(func() -> void:
		breath += 1
		PictureCard.fill_stars(dots, breath)
		_breathe())

func finish() -> void:
	running = false
	caption.text = LocalizationManager.text("BREATHE_DONE")
	AudioManager.say("BREATHE_DONE")
	ProgressManager.record_creation("breathing")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value
	if motion != null:
		if value:
			motion.pause()
		else:
			motion.play()

func get_idle_action() -> Dictionary:
	if paused or running or not start_button.visible:
		return {}
	return {"from": start_button.get_global_rect().get_center()}
