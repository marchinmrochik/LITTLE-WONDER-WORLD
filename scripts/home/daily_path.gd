extends Control
# Today's path: three or four stops along a winding path. A stop opens its game; a finished game
# ticks the stop and brings the child back here. When every stop is done, a surprise opens and
# stays on the friends' meadow. Only the next stop can be swapped (once) for another game of the
# same kind, so there is one small extra button on the screen, not one under every stone.

const STOP_SIDE := 132.0

var stage := Control.new()
var stops_box: Array[Control] = []
var cards: Array[ChildButton] = []
var surprise: ChildButton
var reward_view: VBoxContainer
var fox: TextureRect
var age := 0.0
var swapped: Array[int] = []

func _ready() -> void:
	var column := UiKit.column(10)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("DAILY_TITLE"))
	toolbar.add_child(UiKit.hint("DAILY_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", greet, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	stage.name = "PathStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.draw.connect(draw_path)
	stage.resized.connect(layout)
	column.add_child(stage)
	var bottom := UiKit.row(16)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(bottom)
	var all_games := UiKit.button("DAILY_ALL_GAMES", func() -> void: GameManager.navigate("activities"), UiKit.CREAM, "next")
	all_games.name = "AllGames"
	bottom.add_child(all_games)
	build()
	greet()

func plan() -> Dictionary:
	return DailyPlan.current()

func build() -> void:
	for node: Node in stage.get_children():
		node.queue_free()
	stops_box.clear()
	cards.clear()
	var stops: Array = plan().stops
	var next := next_stop()
	for index: int in range(stops.size()):
		var stop: Dictionary = stops[index]
		var box := UiKit.column(6)
		box.name = "Stop_%d" % index
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(box)
		var card := PictureCard.make(DailyPlan.ART.get(stop.route, "res://assets/ui/star.svg"), STOP_SIDE, "StopCard_%d" % index,
			Color("e7f4dc") if stop.done else Color("fff1c9") if index == next else Color("fffdf7"))
		if index != next and not stop.done:
			card.modulate = Color(1, 1, 1, 0.82)
		card.pressed.connect(open_stop.bind(index))
		box.add_child(card)
		if stop.done:
			var tick := UiKit.label("", 54, UiKit.GREEN)
			tick.name = "Done"
			tick.text = "✓"
			tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			card.add_child(tick)
			tick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			tick.position += Vector2(-60, -6)
		elif index == next and not swapped.has(index):
			var swap := UiKit.compact_tool_button("DAILY_SWAP", swap_stop.bind(index), "replay")
			swap.name = "Swap_%d" % index
			swap.custom_minimum_size = Vector2(64, 64)
			card.add_child(swap)
			swap.position = Vector2(STOP_SIDE - 44, -20)
		stops_box.append(box)
		cards.append(card)
	fox = TextureRect.new()
	fox.name = "PathFox"
	# The child's own friend walks the path with them.
	fox.texture = UiKit.trimmed(CompanionCatalog.happy_art(SettingsManager.values.companion))
	fox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fox.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fox.custom_minimum_size = Vector2(88, 88)
	fox.size = Vector2(88, 88)
	stage.add_child(fox)
	surprise = PictureCard.make("res://assets/illustrations/stories/gift.svg", STOP_SIDE, "Surprise", Color("fff1c9"))
	surprise.pressed.connect(open_surprise)
	stage.add_child(surprise)
	surprise.visible = DailyPlan.all_done() and not plan().surprise
	reward_view = UiKit.column(12)
	reward_view.name = "Reward"
	reward_view.visible = false
	stage.add_child(reward_view)
	call_deferred("layout")

# Stops sit on a gentle wave from left to right; the surprise waits at the end.
func layout() -> void:
	var count := stops_box.size()
	if count == 0 or stage.size.x <= 0:
		return
	var margin := 90.0
	var span := stage.size.x - 2 * margin
	for index: int in range(count):
		var x := margin + span * index / float(count)
		var y := stage.size.y * (0.3 if index % 2 == 0 else 0.62)
		stops_box[index].position = Vector2(x - STOP_SIDE * 0.5, y - STOP_SIDE * 0.5)
	if is_instance_valid(surprise):
		surprise.position = Vector2(margin + span - STOP_SIDE * 0.5, stage.size.y * (0.3 if count % 2 == 0 else 0.62) - STOP_SIDE * 0.5)
	var next := next_stop()
	if is_instance_valid(fox):
		# The friend waits on the path just below the next stone (or the surprise).
		var anchor: Vector2 = (stops_box[next].position if next >= 0 else surprise.position) + Vector2(STOP_SIDE * 0.5 - 44, STOP_SIDE + 2)
		fox.position = anchor
	_pulse(next)
	if is_instance_valid(reward_view):
		reward_view.position = Vector2(stage.size.x * 0.5 - 200, 10)
		reward_view.size = Vector2(400, stage.size.y - 20)
	stage.queue_redraw()

var pulse: Tween

# The next stone gently grows and shrinks so the child knows where to tap.
func _pulse(next: int) -> void:
	if pulse != null:
		pulse.kill()
	var target: Control = cards[next] if next >= 0 and next < cards.size() else surprise if is_instance_valid(surprise) and surprise.visible else null
	if target == null or SettingsManager.values.reduced_motion:
		return
	target.pivot_offset = Vector2.ONE * STOP_SIDE * 0.5
	pulse = create_tween().set_loops()
	pulse.tween_property(target, "scale", Vector2.ONE * 1.07, 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(target, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

func centers() -> PackedVector2Array:
	var points := PackedVector2Array()
	for box: Control in stops_box:
		points.append(box.position + Vector2(STOP_SIDE, STOP_SIDE) * 0.5)
	if is_instance_valid(surprise):
		points.append(surprise.position + Vector2(STOP_SIDE, STOP_SIDE) * 0.5)
	return points

func draw_path() -> void:
	var points := centers()
	if points.size() < 2:
		return
	var curve := PackedVector2Array()
	for index: int in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		for step: int in range(13):
			var t := step / 12.0
			curve.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * -26.0))
	stage.draw_polyline(curve, Color("eedcb0"), 46.0, true)
	stage.draw_polyline(curve, Color("f8ecca"), 34.0, true)
	for index: int in range(0, curve.size(), 3):
		stage.draw_circle(curve[index], 4.0, Color("e2c98f"))

func next_stop() -> int:
	var stops: Array = plan().stops
	for index: int in range(stops.size()):
		if not stops[index].done:
			return index
	return -1

func greet() -> void:
	if plan().surprise:
		AudioManager.say("DAILY_ALL_DONE")
	elif DailyPlan.all_done():
		AudioManager.say("DAILY_OPEN_SURPRISE")
	elif plan().stops.any(func(stop: Dictionary) -> bool: return stop.done):
		AudioManager.say("DAILY_NEXT")
	else:
		AudioManager.say("DAILY_HELLO")

func open_stop(index: int) -> void:
	var stop: Dictionary = plan().stops[index]
	AudioManager.play_sfx("whoosh")
	GameManager.daily_stop = stop.route
	GameManager.start_game(stop.route)

func swap_stop(index: int) -> void:
	if DailyPlan.swap(index).is_empty():
		return
	swapped.append(index)
	AudioManager.play_sfx("page")
	AudioManager.say("DAILY_SWAP")
	build()

func open_surprise() -> void:
	var id := DailyPlan.open_surprise()
	if id.is_empty():
		return
	surprise.visible = false
	for box: Control in stops_box:
		box.modulate.a = 0.35
	for node: Node in reward_view.get_children():
		node.queue_free()
	var picture := TextureRect.new()
	picture.name = "RewardPicture"
	picture.texture = UiKit.trimmed(DailyPlan.reward_art(id))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(260, 260)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reward_view.add_child(picture)
	var to_meadow := UiKit.button("DAILY_TO_MEADOW", func() -> void: GameManager.navigate("meadow"), Color("ffe0a1"), "play")
	to_meadow.name = "ToMeadow"
	to_meadow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reward_view.add_child(to_meadow)
	reward_view.visible = true
	AudioManager.play_sfx("confetti")
	AudioManager.say("DAILY_SURPRISE")
	if not SettingsManager.values.reduced_motion:
		picture.pivot_offset = Vector2(130, 130)
		picture.scale = Vector2.ONE * 0.2
		create_tween().tween_property(picture, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	age += delta
	var next := next_stop()
	if SettingsManager.values.reduced_motion:
		return
	for index: int in range(cards.size()):
		cards[index].scale = Vector2.ONE * (1.0 + 0.04 * sin(age * 3.0) if index == next else 1.0)
		cards[index].pivot_offset = cards[index].size * 0.5
	if is_instance_valid(surprise) and surprise.visible:
		surprise.pivot_offset = surprise.size * 0.5
		surprise.rotation = sin(age * 4.0) * 0.06
