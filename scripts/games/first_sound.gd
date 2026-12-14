extends Control
# Sound meadow: hear a word, find the picture that starts with the same sound.
# Phonics without isolated phoneme recordings: the first sound is always heard inside a word.
# Easy: two pictures; normal: three; advanced: four.

const ROUNDS := 5
var data: Dictionary
var rounds: Array = []
var round_index := 0
var won := 0
var current: Dictionary = {}
var options: Array = []
var cards: Array[ChildButton] = []
var target_card: ChildButton
var choices := UiKit.row(24)
var stars: HBoxContainer
var hint: Label
var finish_actions: ActivityFinish
var paused := false
var waiting := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/game_content/first_sound.json"))
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("FIRST_SOUND_TITLE"))
	hint = UiKit.hint("FIRST_SOUND_HINT")
	toolbar.add_child(hint)
	var speak := UiKit.compact_tool_button("VOICE_TEST", ask, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stars = PictureCard.star_row(ROUNDS)
	column.add_child(stars)
	var target_row := UiKit.row(16)
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(target_row)
	target_card = PictureCard.make("res://assets/ui/star.svg", 190, "TargetWord", Color("fff1c9"))
	target_card.pressed.connect(repeat_target)
	target_row.add_child(target_card)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6
	column.add_child(spacer)
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.name = "Choices"
	choices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(choices)
	finish_actions = ActivityFinish.new(start, func() -> void: GameManager.navigate("syllable_claps"))
	column.add_child(finish_actions)
	start()

func locale_data() -> Dictionary:
	return data.locales.get(SettingsManager.values.locale, data.locales.en)

func option_count() -> int:
	return {"easy": 2, "normal": 3, "advanced": 4, "expert": 5}.get(SkillLevels.difficulty(), 2)

func start() -> void:
	finish_actions.hide()
	won = 0
	round_index = 0
	PictureCard.fill_stars(stars, 0)
	var pool: Array = locale_data().rounds.duplicate()
	pool.shuffle()
	rounds.clear()
	var used := {}
	for entry: Dictionary in pool:
		if used.has(entry.target.art):
			continue
		used[entry.target.art] = true
		rounds.append(entry)
		if rounds.size() == ROUNDS:
			break
	show_round()

func show_round() -> void:
	waiting = false
	current = rounds[round_index]
	(target_card.get_node("Picture") as TextureRect).texture = UiKit.trimmed(current.target.art)
	target_card.accessibility_name = current.target.word
	options = [current.match]
	var others: Array = locale_data().pool.filter(func(e: Dictionary) -> bool:
		return e.sound != current.sound and e.art != current.target.art and e.art != current.match.art)
	others.shuffle()
	var arts := {}
	for e: Dictionary in others:
		if options.size() >= option_count():
			break
		if arts.has(e.art):
			continue
		arts[e.art] = true
		options.append(e)
	options.shuffle()
	for card: ChildButton in cards:
		card.queue_free()
	cards.clear()
	for index: int in range(options.size()):
		var option: Dictionary = options[index]
		var card := PictureCard.make(option.art, 200 if options.size() < 4 else 180 if options.size() == 4 else 150, "Choice_%d" % index)
		card.accessibility_name = option.word
		card.pressed.connect(choose.bind(index))
		choices.add_child(card)
		cards.append(card)
	ask()

func repeat_target() -> void:
	if not paused and not current.is_empty():
		AudioManager.say(current.target.key)

func ask() -> void:
	if paused or current.is_empty():
		return
	AudioManager.say_sequence(["FIRST_SOUND_ASK", current.target.key])

func choose(index: int) -> void:
	if paused or waiting or index >= options.size():
		return
	var option: Dictionary = options[index]
	ProgressManager.record_answer("first_sound", str(current.sound), option.sound == current.sound)
	if option.sound == current.sound:
		waiting = true
		won += 1
		PictureCard.fill_stars(stars, won)
		PictureCard.pop(cards[index])
		AudioManager.play_sfx("correct")
		AudioManager.say_sequence([current.target.key, option.key, Praise.success()])
		await get_tree().create_timer(2.6).timeout
		if not is_inside_tree() or not waiting:
			return
		next_round()
	else:
		cards[index].disabled = true
		cards[index].modulate = Color(1, 1, 1, 0.5)
		PictureCard.shake(cards[index])
		AudioManager.play_sfx("try")
		AudioManager.say_sequence([option.key, Praise.retry()])

func next_round() -> void:
	round_index += 1
	if round_index >= rounds.size():
		finish()
		return
	show_round()

func finish() -> void:
	waiting = true
	for card: ChildButton in cards:
		card.disabled = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("FIRST_SOUND_DONE")
	ProgressManager.record_session_completed("first_sound")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or waiting or cards.is_empty():
		return {}
	return {"from": target_card.get_global_rect().get_center()}
