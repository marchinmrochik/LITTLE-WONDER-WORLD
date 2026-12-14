extends Control
# What comes next? A row of pictures follows a pattern; the child fills the empty places.
# Easy: AB with two choices; normal: AAB, ABB or ABC with three; advanced: AABB or ABC with
# two empty places and four choices; expert: four-picture rules (ABCD, AABC, ABCC, ABAC) with
# three empty places, one of them inside the row.

const ROUNDS := 5
const SETS := [
	["res://assets/objects/colors/red.svg", "res://assets/objects/colors/blue.svg", "res://assets/objects/colors/yellow.svg", "res://assets/objects/colors/green.svg"],
	["res://assets/objects/food/apple.svg", "res://assets/objects/food/banana.svg", "res://assets/objects/food/strawberry.svg", "res://assets/objects/food/pear.svg"],
	["res://assets/objects/shapes/circle.svg", "res://assets/objects/shapes/square.svg", "res://assets/objects/shapes/star.svg", "res://assets/objects/shapes/heart.svg"],
	["res://assets/objects/animals/cat.svg", "res://assets/objects/animals/dog.svg", "res://assets/objects/animals/duck.svg", "res://assets/objects/animals/pig.svg"],
]
const RULES := {
	"easy": [[0, 1]],
	"normal": [[0, 0, 1], [0, 1, 1], [0, 1, 2]],
	"advanced": [[0, 0, 1, 1], [0, 1, 2], [0, 1, 1, 2]],
	"expert": [[0, 1, 2, 3], [0, 0, 1, 2], [0, 1, 2, 2], [0, 1, 0, 2]],
}
var round_index := 0
var won := 0
var row := UiKit.row(12)
var choices := UiKit.row(22)
var stars: HBoxContainer
var finish_actions: ActivityFinish
var sequence: Array[int] = []
var missing: Array[int] = []
var set_art: Array = []
var slots: Array[ChildButton] = []
var option_cards: Array[ChildButton] = []
var option_ids: Array[int] = []
var paused := false
var busy := false

func _ready() -> void:
	var column := UiKit.column(16)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("PATTERN_TITLE"))
	toolbar.add_child(UiKit.hint("PATTERN_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", ask, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stars = PictureCard.star_row(ROUNDS)
	column.add_child(stars)
	var top_space := Control.new()
	top_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(top_space)
	row.name = "PatternRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	var middle := Control.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(middle)
	choices.name = "Choices"
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(choices)
	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom)
	finish_actions = ActivityFinish.new(start, func() -> void: GameManager.navigate("sequences"))
	column.add_child(finish_actions)
	start()

func level() -> String:
	return SkillLevels.difficulty() if RULES.has(SkillLevels.difficulty()) else "easy"

func start() -> void:
	finish_actions.hide()
	won = 0
	round_index = 0
	PictureCard.fill_stars(stars, 0)
	show_round()

func show_round() -> void:
	busy = false
	var rule: Array = RULES[level()][randi() % RULES[level()].size()]
	set_art = SETS[randi() % SETS.size()].duplicate()
	set_art.shuffle()
	var length := 8 if rule.size() == 4 else 6 if rule.size() == 2 else 7 if rule.size() == 3 else 6
	length = maxi(length, rule.size() * 2 + 1)
	sequence.clear()
	for index: int in range(length):
		sequence.append(rule[index % rule.size()])
	missing.clear()
	missing.append(length - 1)
	if level() in ["advanced", "expert"]:
		missing.push_front(length - 2)
	if level() == "expert":
		missing.push_front(rule.size() + 1)
	var kinds := {}
	for value: int in rule:
		kinds[value] = true
	option_ids.clear()
	for value: int in kinds:
		option_ids.append(value)
	var wanted: int = {"easy": 2, "normal": 3, "advanced": 4, "expert": 4}[level()]
	var extra := 0
	while option_ids.size() < wanted and extra < 4:
		if not option_ids.has(extra):
			option_ids.append(extra)
		extra += 1
	option_ids.shuffle()
	for node: Node in row.get_children() + choices.get_children():
		node.queue_free()
	slots.clear()
	option_cards.clear()
	var side := 120.0 if length <= 7 else 108.0
	for index: int in range(length):
		var empty := missing.has(index)
		var slot := PictureCard.make("res://assets/ui/star.svg" if empty else set_art[sequence[index]], side, "Bead_%d" % index, Color("eef3e6") if empty else Color("fffdf7"))
		if empty:
			(slot.get_node("Picture") as TextureRect).modulate = Color(1, 1, 1, 0.18)
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot)
		slots.append(slot)
	for index: int in range(option_ids.size()):
		var card := PictureCard.make(set_art[option_ids[index]], 150, "Option_%d" % index)
		card.pressed.connect(choose.bind(index))
		choices.add_child(card)
		option_cards.append(card)
	ask()

func ask() -> void:
	if not paused:
		AudioManager.say("PATTERN_ASK")

func choose(index: int) -> void:
	if paused or busy or missing.is_empty():
		return
	var place: int = missing[0]
	ProgressManager.record_answer("patterns", level(), option_ids[index] == sequence[place])
	if option_ids[index] == sequence[place]:
		missing.pop_front()
		var slot := slots[place]
		var picture := slot.get_node("Picture") as TextureRect
		picture.texture = UiKit.trimmed(set_art[sequence[place]])
		picture.modulate = Color.WHITE
		slot.add_theme_stylebox_override("normal", UiKit.panel(Color("fffdf7"), 30, 14))
		PictureCard.pop(slot)
		AudioManager.play_sfx("snap")
		if missing.is_empty():
			busy = true
			won += 1
			PictureCard.fill_stars(stars, won)
			AudioManager.play_sfx("correct")
			AudioManager.say(Praise.success())
			await get_tree().create_timer(2.2).timeout
			if not is_inside_tree() or not busy:
				return
			round_index += 1
			if round_index >= ROUNDS:
				finish()
			else:
				show_round()
	else:
		PictureCard.shake(option_cards[index])
		AudioManager.play_sfx("try")
		AudioManager.say(Praise.retry())

func finish() -> void:
	busy = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("PATTERN_DONE")
	ProgressManager.record_session_completed("patterns")
	finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or busy or missing.is_empty():
		return {}
	return {"from": slots[missing[0]].get_global_rect().get_center()}
