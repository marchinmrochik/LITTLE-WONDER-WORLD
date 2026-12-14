extends Control
# Move with the fox: a short movement break. A friend shows a move, the voice says it, the drum
# keeps the beat; the child moves away from the screen. No taps are needed.

const MOVES := [
	{"id": "JUMP", "art": "res://assets/objects/animals/rabbit.svg", "motion": "bounce"},
	{"id": "STRETCH", "art": "res://assets/objects/world/tree.svg", "motion": "stretch"},
	{"id": "STOMP", "art": "res://assets/objects/animals/elephant.svg", "motion": "stomp"},
	{"id": "FLAP", "art": "res://assets/objects/animals/duck.svg", "motion": "wiggle"},
	{"id": "SPIN", "art": "res://assets/objects/world/leaf.svg", "motion": "spin"},
	{"id": "REST", "art": "res://assets/objects/animals/cat.svg", "motion": "breathe"},
]
var seconds_per_move := 9.0
var index := -1
var friend: TextureRect
var stage := Control.new()
var caption: Label
var dots: HBoxContainer
var start_button: ChildButton
var next_button: ChildButton
var finish_actions: ActivityFinish
var motion: Tween
var beat := 0.0
var left := 0.0
var running := false
var paused := false

func _ready() -> void:
	var column := UiKit.column(12)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("MOVE_TITLE"))
	caption = UiKit.hint("MOVE_HINT")
	caption.add_theme_font_size_override("font_size", 26)
	toolbar.add_child(caption)
	next_button = UiKit.compact_tool_button("ACTIVITY_NEXT", next_move, "next")
	next_button.name = "NextMove"
	toolbar.add_child(next_button)
	dots = PictureCard.star_row(MOVES.size())
	column.add_child(dots)
	stage.name = "MoveStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.resized.connect(_layout)
	column.add_child(stage)
	friend = TextureRect.new()
	friend.name = "MoveFriend"
	friend.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	friend.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	friend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(friend)
	start_button = UiKit.button("MOVE_START", begin, Color("ffe0a1"), "play")
	start_button.name = "StartMoving"
	start_button.custom_minimum_size = Vector2(300, 96)
	start_button.add_theme_font_size_override("font_size", 30)
	stage.add_child(start_button)
	finish_actions = ActivityFinish.new(begin, func() -> void: GameManager.navigate("breathing"))
	column.add_child(finish_actions)
	friend.texture = UiKit.trimmed("res://assets/characters/foxie_waving.svg")
	AudioManager.say("MOVE_INTRO")

func _layout() -> void:
	var side := minf(stage.size.y, 360.0)
	friend.size = Vector2.ONE * side
	friend.position = Vector2((stage.size.x - side) * 0.5, (stage.size.y - side) * 0.5)
	friend.pivot_offset = friend.size * Vector2(0.5, 1.0)
	start_button.position = Vector2((stage.size.x - start_button.size.x) * 0.5, stage.size.y - start_button.size.y - 4)

func begin() -> void:
	finish_actions.hide()
	start_button.hide()
	index = -1
	running = true
	PictureCard.fill_stars(dots, 0)
	next_move()

func next_move() -> void:
	if paused or not running:
		return
	index += 1
	if index >= MOVES.size():
		finish()
		return
	var move: Dictionary = MOVES[index]
	PictureCard.fill_stars(dots, index + 1)
	friend.texture = UiKit.trimmed(move.art)
	caption.text = LocalizationManager.text("MOVE_" + move.id)
	AudioManager.say("MOVE_" + move.id)
	left = seconds_per_move
	beat = 1.0
	_animate(move.motion)

func _animate(kind: String) -> void:
	if motion != null:
		motion.kill()
	friend.rotation = 0
	friend.scale = Vector2.ONE
	friend.position.y = (stage.size.y - friend.size.y) * 0.5
	if SettingsManager.values.reduced_motion:
		return
	var base_y := friend.position.y
	motion = create_tween().set_loops()
	match kind:
		"bounce":
			motion.tween_property(friend, "position:y", base_y - 60, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			motion.tween_property(friend, "position:y", base_y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"stretch":
			motion.tween_property(friend, "scale", Vector2(0.9, 1.15), 1.2).set_trans(Tween.TRANS_SINE)
			motion.tween_property(friend, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE)
		"stomp":
			motion.tween_property(friend, "rotation", 0.08, 0.5)
			motion.tween_property(friend, "rotation", -0.08, 0.5)
		"wiggle":
			motion.tween_property(friend, "scale", Vector2(1.12, 0.92), 0.25)
			motion.tween_property(friend, "scale", Vector2.ONE, 0.25)
		"spin":
			motion.tween_property(friend, "rotation", TAU, 3.0).from(0.0)
		"breathe":
			motion.tween_property(friend, "scale", Vector2(1.06, 1.06), 2.0).set_trans(Tween.TRANS_SINE)
			motion.tween_property(friend, "scale", Vector2.ONE, 2.0).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if not running or paused:
		return
	left -= delta
	beat -= delta
	if beat <= 0.0 and index >= 0 and index < MOVES.size() and MOVES[index].id != "REST":
		beat = 1.0
		AudioManager.play_sfx("boing" if MOVES[index].id == "JUMP" else "drum")
	if left <= 0.0:
		next_move()

func finish() -> void:
	running = false
	if motion != null:
		motion.kill()
	friend.texture = UiKit.trimmed("res://assets/characters/foxie_celebrating.svg")
	friend.rotation = 0
	friend.scale = Vector2.ONE
	caption.text = LocalizationManager.text("MOVE_DONE")
	AudioManager.play_sfx("confetti")
	AudioManager.say("MOVE_DONE")
	ProgressManager.record_creation("move_with_fox")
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
