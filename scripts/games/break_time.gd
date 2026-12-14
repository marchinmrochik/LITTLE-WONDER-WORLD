extends Control
# A little break: move with the fox or breathe with the balloon. One tile in the catalog for two
# calm activities; each big picture says what it is and opens it.

const CHOICES := [
	{"id": "move_with_fox", "art": "res://assets/characters/foxie_happy.svg", "title": "MOVE_TITLE"},
	{"id": "breathing", "art": "res://assets/ui/sequences/balloon_3.svg", "title": "BREATHE_TITLE"},
]

func _ready() -> void:
	var column := UiKit.column(16)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("BREAK_TITLE"))
	toolbar.add_child(UiKit.hint("BREAK_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", func() -> void: AudioManager.say("BREAK_HELLO"), "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(center)
	var row := UiKit.row(60)
	center.add_child(row)
	for choice: Dictionary in CHOICES:
		var box := UiKit.column(10)
		row.add_child(box)
		var card := PictureCard.make(choice.art, 300, "Break_" + str(choice.id))
		card.pressed.connect(open.bind(str(choice.id)))
		box.add_child(card)
		var name_label := UiKit.label(choice.title, 28, UiKit.GREEN)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
	AudioManager.say("BREAK_HELLO")

func open(id: String) -> void:
	AudioManager.play_sfx("whoosh")
	GameManager.start_game(id)
