extends Control
# Clap the syllables: hear a word, tap the drum once for every syllable, then "Ready!".
# Easy: words of one or two syllables; normal: up to three; advanced: up to four.

const ROUNDS := 5
var data: Dictionary
var words: Array = []
var round_index := 0
var won := 0
var current: Dictionary = {}
var taps := 0
var picture: ChildButton
var drum: ChildButton
var ready_button: ChildButton
var beats := UiKit.row(14)
var stars: HBoxContainer
var finish_actions: ActivityFinish
var paused := false
var busy := false

func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/syllable_claps.json"))
	var column := UiKit.column(12)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("CLAPS_TITLE"))
	toolbar.add_child(UiKit.hint("CLAPS_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", ask, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stars = PictureCard.star_row(ROUNDS)
	column.add_child(stars)
	var stage := UiKit.row(60)
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stage)
	picture = PictureCard.make("res://assets/ui/star.svg", 230, "WordPicture", Color("fff1c9"))
	picture.pressed.connect(repeat_word)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stage.add_child(picture)
	var right := UiKit.column(18)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(right)
	drum = ChildButton.new()
	drum.name = "Drum"
	drum.custom_minimum_size = Vector2(230, 230)
	drum.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		var style := UiKit.panel(Color("fde3c4") if state != "pressed" else Color("f6c995"), 115, 10)
		style.set_border_width_all(10)
		style.border_color = Color("fff1c9")
		style.shadow_color = Color(0.3, 0.2, 0.15, 0.3)
		style.shadow_size = 8
		style.shadow_offset = Vector2(0, 5)
		drum.add_theme_stylebox_override(state, style)
	# The same drum as the game tile, large enough to read as an instrument.
	drum.icon = load("res://assets/ui/syllable_claps.svg") as Texture2D
	drum.expand_icon = true
	drum.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drum.add_theme_constant_override("icon_max_width", 190)
	drum.button_down.connect(clap)
	right.add_child(drum)
	beats.name = "Beats"
	beats.alignment = BoxContainer.ALIGNMENT_CENTER
	beats.custom_minimum_size.y = 40
	right.add_child(beats)
	ready_button = UiKit.button("CLAPS_READY", check, UiKit.MINT, "next")
	ready_button.name = "ReadyButton"
	ready_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(ready_button)
	finish_actions = ActivityFinish.new(start, func() -> void: GameManager.navigate("first_sound"))
	column.add_child(finish_actions)
	start()

func max_syllables() -> int:
	return {"easy": 2, "normal": 3, "advanced": 4, "expert": 4}.get(SkillLevels.difficulty(), 2)

func start() -> void:
	finish_actions.hide()
	won = 0
	round_index = 0
	PictureCard.fill_stars(stars, 0)
	var pool: Array = data.locales.get(SettingsManager.values.locale, data.locales.en).filter(func(e: Dictionary) -> bool: return e.syllables <= max_syllables() and (e.syllables >= 2 or SkillLevels.difficulty() != "expert"))
	pool.shuffle()
	# Mix lengths so the count is never guessable from the last round.
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.syllables < b.syllables)
	var by_count := {}
	for entry: Dictionary in pool:
		by_count.get_or_add(int(entry.syllables), []).append(entry)
	words.clear()
	var counts: Array = by_count.keys()
	var turn := 0
	while words.size() < ROUNDS and not counts.is_empty():
		var key: int = counts[turn % counts.size()]
		var bucket: Array = by_count[key]
		if bucket.is_empty():
			counts.erase(key)
			continue
		words.append(bucket.pop_back())
		turn += 1
	words.shuffle()
	show_round()

func show_round() -> void:
	busy = false
	current = words[round_index]
	(picture.get_node("Picture") as TextureRect).texture = UiKit.trimmed(current.art)
	picture.accessibility_name = current.word
	reset_beats()
	ask()

func reset_beats() -> void:
	taps = 0
	for child: Node in beats.get_children():
		child.queue_free()

func ask() -> void:
	if paused or current.is_empty():
		return
	AudioManager.say_sequence(["CLAPS_ASK", current.key])

func repeat_word() -> void:
	if not paused and not current.is_empty():
		AudioManager.say(current.key)

func clap() -> void:
	if paused or busy or taps >= 6:
		return
	taps += 1
	AudioManager.play_sfx("drum", 1.0 + 0.04 * taps)
	var dot := TextureRect.new()
	dot.texture = UiKit.trimmed("res://assets/ui/star.svg")
	dot.custom_minimum_size = Vector2(36, 36)
	dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	beats.add_child(dot)
	PictureCard.pop(drum)

func check() -> void:
	if paused or busy or taps == 0:
		return
	busy = true
	ProgressManager.record_answer("syllable_claps", str(int(current.syllables)), taps == int(current.syllables))
	if taps == int(current.syllables):
		won += 1
		PictureCard.fill_stars(stars, won)
		AudioManager.play_sfx("correct")
		AudioManager.say_sequence([current.key, Praise.success()])
		await get_tree().create_timer(2.4).timeout
		if not is_inside_tree() or not busy:
			return
		round_index += 1
		if round_index >= words.size():
			finish()
		else:
			show_round()
	else:
		AudioManager.play_sfx("try")
		AudioManager.say_sequence([Praise.retry(), "CLAPS_LISTEN", current.key])
		await demonstrate()
		if not is_inside_tree():
			return
		reset_beats()
		busy = false

# The drum plays the right number of beats so the child can count along.
func demonstrate() -> void:
	reset_beats()
	await get_tree().create_timer(2.2).timeout
	for beat: int in range(int(current.syllables)):
		if not is_inside_tree():
			return
		AudioManager.play_sfx("drum")
		PictureCard.pop(drum)
		await get_tree().create_timer(0.55).timeout

func finish() -> void:
	busy = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("CLAPS_DONE")
	ProgressManager.record_session_completed("syllable_claps")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or busy:
		return {}
	return {"from": (ready_button if taps > 0 else drum).get_global_rect().get_center()}
