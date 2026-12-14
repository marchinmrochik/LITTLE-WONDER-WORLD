extends Control
# How do friends feel? Find a feeling on a face, then guess how a friend feels in a little story.
# Hard feelings (sad, scared, angry) end with something kind to do about them.
# Easy: find among two faces; normal: three faces, some stories; advanced: stories, four faces.

const ROUNDS := 5
const MOODS := ["happy", "sad", "angry", "scared", "surprised", "sleepy"]
const GENTLE := ["happy", "sad", "surprised", "sleepy"]
const STORIES := [
	{"id": "ICECREAM", "mood": "sad", "friend": "res://assets/objects/animals/rabbit.svg", "thing": "res://assets/ui/sequences/icecream_3.svg"},
	{"id": "GIFT", "mood": "happy", "friend": "res://assets/objects/animals/cat.svg", "thing": "res://assets/illustrations/stories/gift.svg"},
	{"id": "THUNDER", "mood": "scared", "friend": "res://assets/objects/animals/dog.svg", "thing": "res://assets/illustrations/stories/cloud.svg"},
	{"id": "TOY", "mood": "angry", "friend": "res://assets/objects/animals/bear.svg", "thing": "res://assets/ui/reference_games/toy_1.svg"},
	{"id": "POP", "mood": "surprised", "friend": "res://assets/objects/animals/duck.svg", "thing": "res://assets/ui/sequences/balloon_0.svg"},
	{"id": "NIGHT", "mood": "sleepy", "friend": "res://assets/objects/animals/pig.svg", "thing": "res://assets/illustrations/stories/moon.svg"},
]
var round_index := 0
var won := 0
var kind := "find"
var target := ""
var story: Dictionary = {}
var faces: Array[String] = []
var cards: Array[ChildButton] = []
var scene := UiKit.row(24)
var choices := UiKit.row(24)
var stars: HBoxContainer
var finish_actions: ActivityFinish
var paused := false
var busy := false
var plan: Array = []

func _ready() -> void:
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("FEEL_TITLE"))
	toolbar.add_child(UiKit.hint("FEEL_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", ask, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stars = PictureCard.star_row(ROUNDS)
	column.add_child(stars)
	scene.name = "FeelingScene"
	scene.alignment = BoxContainer.ALIGNMENT_CENTER
	scene.custom_minimum_size.y = 180
	column.add_child(scene)
	choices.name = "Faces"
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(choices)
	finish_actions = ActivityFinish.new(start, func() -> void: GameManager.navigate("fox_books"))
	column.add_child(finish_actions)
	start()

func level() -> String:
	return SkillLevels.difficulty() if SkillLevels.difficulty() in ["easy", "normal", "advanced", "expert"] else "easy"

func start() -> void:
	finish_actions.hide()
	won = 0
	round_index = 0
	PictureCard.fill_stars(stars, 0)
	plan.clear()
	var stories := STORIES.duplicate()
	stories.shuffle()
	var moods := (GENTLE if level() == "easy" else MOODS).duplicate()
	moods.shuffle()
	for index: int in range(ROUNDS):
		var use_story := level() in ["advanced", "expert"] or (level() == "normal" and index % 2 == 1)
		plan.append({"kind": "story", "story": stories[index % stories.size()]} if use_story else {"kind": "find", "mood": moods[index % moods.size()]})
	show_round()

func show_round() -> void:
	busy = false
	var step: Dictionary = plan[round_index]
	kind = step.kind
	story = step.get("story", {})
	target = story.mood if kind == "story" else step.mood
	for node: Node in scene.get_children() + choices.get_children():
		node.queue_free()
	cards.clear()
	if kind == "story":
		for art: String in [story.friend, story.thing]:
			var picture := TextureRect.new()
			picture.texture = UiKit.trimmed(art)
			picture.custom_minimum_size = Vector2(190, 170)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			scene.add_child(picture)
	var count: int = {"easy": 2, "normal": 3, "advanced": 4, "expert": 6}[level()]
	var pool := (GENTLE if level() == "easy" else MOODS).filter(func(m: String) -> bool: return m != target)
	pool.shuffle()
	faces.assign([target] + pool.slice(0, count - 1))
	faces.shuffle()
	for index: int in range(faces.size()):
		var card := PictureCard.make("res://assets/ui/feelings/" + faces[index] + ".svg", 190 if count < 4 else 170 if count == 4 else 150, "Face_" + faces[index])
		card.pressed.connect(choose.bind(index))
		choices.add_child(card)
		cards.append(card)
	ask()

func ask() -> void:
	if paused or target.is_empty():
		return
	AudioManager.say("FEEL_STORY_" + story.id if kind == "story" else "FEEL_FIND_" + target.to_upper())

func choose(index: int) -> void:
	if paused or busy:
		return
	ProgressManager.record_answer("feelings", target, faces[index] == target)
	if faces[index] == target:
		busy = true
		won += 1
		PictureCard.fill_stars(stars, won)
		PictureCard.pop(cards[index])
		AudioManager.play_sfx("correct")
		var lines := ["FEEL_NAME_" + target.to_upper()]
		if target in ["sad", "scared", "angry"]:
			lines.append("FEEL_HELP_" + target.to_upper())
		else:
			lines.append(Praise.success())
		AudioManager.say_sequence(lines)
		await get_tree().create_timer(3.4 if target in ["sad", "scared", "angry"] else 2.4).timeout
		if not is_inside_tree() or not busy:
			return
		round_index += 1
		if round_index >= ROUNDS:
			finish()
		else:
			show_round()
	else:
		cards[index].disabled = true
		cards[index].modulate = Color(1, 1, 1, 0.5)
		PictureCard.shake(cards[index])
		AudioManager.play_sfx("try")
		AudioManager.say_sequence(["FEEL_NAME_" + faces[index].to_upper(), Praise.retry()])

func finish() -> void:
	busy = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("FEEL_DONE")
	ProgressManager.record_session_completed("feelings")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or busy or cards.is_empty():
		return {}
	return {"from": cards[0].get_global_rect().get_center()}
