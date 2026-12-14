extends Control
# What happens first? Put the pictures of a little story in order: tap them one after another.
# Easy: three pictures, the first already in place; normal: three; advanced: four; expert: four
# and one picture from another story that does not belong.

const ROUNDS := 4
const STORIES := ["plant", "snowman", "day", "icecream", "egg", "balloon", "cake"]
var round_index := 0
var won := 0
var story := ""
var frames_used: Array[int] = []
var placed: Array[int] = []
var slots: Array[ChildButton] = []
var cards: Array[ChildButton] = []
var card_frames: Array[int] = []
var slot_row := UiKit.row(18)
var card_row := UiKit.row(22)
var stars: HBoxContainer
var finish_actions: ActivityFinish
var paused := false
var busy := false
var order: Array = []

func _ready() -> void:
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("SEQ_TITLE"))
	toolbar.add_child(UiKit.hint("SEQ_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", ask, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stars = PictureCard.star_row(ROUNDS)
	column.add_child(stars)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	slot_row.name = "StorySlots"
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(slot_row)
	var gap2 := Control.new()
	gap2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap2)
	card_row.name = "StoryCards"
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(card_row)
	var gap3 := Control.new()
	gap3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap3)
	finish_actions = ActivityFinish.new(start, func() -> void: GameManager.navigate("patterns"))
	column.add_child(finish_actions)
	start()

func level() -> String:
	return SkillLevels.difficulty() if SkillLevels.difficulty() in ["easy", "normal", "advanced", "expert"] else "easy"

func start() -> void:
	finish_actions.hide()
	won = 0
	round_index = 0
	PictureCard.fill_stars(stars, 0)
	order = STORIES.duplicate()
	order.shuffle()
	show_round()

func art(frame: int) -> String:
	return "res://assets/ui/sequences/" + "%s_%d.svg" % [story, frame]

func show_round() -> void:
	busy = false
	story = order[round_index % order.size()]
	frames_used.assign([0, 1, 2, 3] if level() in ["advanced", "expert"] else [0, 2, 3] if story in ["plant", "egg"] else [0, 1, 3])
	placed.clear()
	for node: Node in slot_row.get_children() + card_row.get_children():
		node.queue_free()
	slots.clear()
	cards.clear()
	card_frames.clear()
	var side := 190.0 if frames_used.size() == 3 else 165.0 if level() != "expert" else 150.0
	for index: int in range(frames_used.size()):
		var slot := PictureCard.make("res://assets/ui/star.svg", side, "Slot_%d" % index, Color("eef3e6"))
		var picture := slot.get_node("Picture") as TextureRect
		picture.modulate = Color(1, 1, 1, 0.0)
		var number := UiKit.label("", 48, UiKit.GREEN)
		number.name = "Number"
		number.text = str(index + 1)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(number)
		number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_row.add_child(slot)
		slots.append(slot)
	var shuffled := frames_used.duplicate()
	while shuffled == frames_used:
		shuffled.shuffle()
	for frame: int in shuffled:
		var card := PictureCard.make(art(frame), side, "Card_%d" % frame)
		card.pressed.connect(choose.bind(cards.size()))
		card_row.add_child(card)
		cards.append(card)
		card_frames.append(frame)
	if level() == "expert":
		# A picture from another story hides among the cards (frame -1 never fits a slot).
		var other: String = STORIES.filter(func(id: String) -> bool: return id != story).pick_random()
		var stranger := PictureCard.make("res://assets/ui/sequences/" + "%s_%d.svg" % [other, randi() % 4], side, "Card_odd")
		stranger.pressed.connect(choose.bind(cards.size()))
		var at := randi() % (cards.size() + 1)
		card_row.add_child(stranger)
		card_row.move_child(stranger, at)
		cards.append(stranger)
		card_frames.append(-1)
	if level() == "easy":
		_place(card_frames.find(frames_used[0]))
	ask()

func ask() -> void:
	if not paused:
		AudioManager.say("SEQ_ASK")

func choose(index: int) -> void:
	if paused or busy or cards[index].disabled:
		return
	var wanted: int = frames_used[placed.size()]
	ProgressManager.record_answer("sequences", story, card_frames[index] == wanted)
	if card_frames[index] == wanted:
		_place(index)
		AudioManager.play_sfx("snap")
		if placed.size() == frames_used.size():
			busy = true
			won += 1
			PictureCard.fill_stars(stars, won)
			AudioManager.play_sfx("correct")
			AudioManager.say_sequence(["SEQ_STORY_" + story.to_upper(), Praise.success()])
			await get_tree().create_timer(3.2).timeout
			if not is_inside_tree() or not busy:
				return
			round_index += 1
			if round_index >= ROUNDS:
				finish()
			else:
				show_round()
	else:
		PictureCard.shake(cards[index])
		AudioManager.play_sfx("try")
		AudioManager.say(Praise.retry())

func _place(index: int) -> void:
	var slot := slots[placed.size()]
	placed.append(card_frames[index])
	var picture := slot.get_node("Picture") as TextureRect
	picture.texture = UiKit.trimmed(art(card_frames[index]))
	picture.modulate = Color.WHITE
	(slot.get_node("Number") as Label).hide()
	slot.add_theme_stylebox_override("normal", UiKit.panel(Color("fffdf7"), 30, 14))
	PictureCard.pop(slot)
	cards[index].disabled = true
	cards[index].modulate = Color(1, 1, 1, 0.0)

func finish() -> void:
	busy = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("SEQ_DONE")
	ProgressManager.record_session_completed("sequences")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or busy or placed.size() >= frames_used.size():
		return {}
	return {"from": slots[placed.size()].get_global_rect().get_center()}
