extends Control

const VAN := preload("res://assets/ui/fox_van.svg")
const FOX := preload("res://assets/characters/foxie_happy.svg")
const ART_SIZE := Vector2(1000, 550)
# Pieces: 0 and 1 wheels, 2 the window; 3 a square wheel and 4 a round window never fit.
# Easy and the classic layout use the three real pieces; harder levels add pieces that do not fit,
# and on expert the empty places on the van are not drawn.
const DISTRACTORS := {"easy": [], "normal": [3], "advanced": [3, 4], "expert": [3, 4]}
const TARGETS := [Vector2(328, 323), Vector2(667, 323), Vector2(554, 172)]
const SNAP_DISTANCE := 64.0
const TIRES := Color("54516d")
const WINDOW := Color("98dee0")

var stage := Control.new()
var drag := PointerDrag.new()
var hint: Label
var active := -1
var placed: Array[bool] = [false, false, false]
var used: Array[bool] = [false, false, false]
var sources: Array[Vector2] = []
var kinds: Array[int] = []
var hide_places := false
var contact := Vector2.ZERO
var candidate := -1
var finished := false
var paused := false
var celebration: Tween
var van_shift := 0.0
var returning := -1
var return_position := Vector2.ZERO
var return_motion: Tween

var finish_actions: ActivityFinish

func _ready() -> void:
	var column := UiKit.column(4)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("VAN_TITLE"))
	hint = UiKit.paragraph("VAN_HINT", 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(hint)
	var replay := UiKit.compact_tool_button("PET_MODE_REPLAY", reset_round, "replay")
	replay.name = "ReplayVan"
	toolbar.add_child(replay)
	stage.name = "VanStage"
	stage.custom_minimum_size = Vector2(520, 320)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.draw.connect(draw_stage)
	stage.gui_input.connect(on_stage_input)
	stage.resized.connect(stage.queue_redraw)
	column.add_child(stage)
	finish_actions = ActivityFinish.new(reset_round, func() -> void: GameManager.next_new_activity("fox_van"))
	column.add_child(finish_actions)
	add_child(drag)
	drag.moved.connect(move_piece)
	drag.released.connect(drop_piece)
	drag.canceled.connect(clear_drag)
	setup_pieces(SkillLevels.difficulty())

func art_scale() -> float:
	return minf(stage.size.x / ART_SIZE.x, stage.size.y / ART_SIZE.y)

func art_origin() -> Vector2:
	return (stage.size - ART_SIZE * art_scale()) * 0.5

func on_stage_input(event: InputEvent) -> void:
	if paused or finished or active != -1 or art_scale() <= 0:
		return
	var pointer := PointerDrag.NONE
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		pointer = event.index
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer = -1
	if pointer == PointerDrag.NONE:
		return
	var point: Vector2 = (event.position - art_origin()) / art_scale()
	for i: int in range(sources.size()):
		if used[i] or point.distance_to(sources[i]) > 69:
			continue
		if drag.begin(pointer, stage.get_global_transform_with_canvas() * event.position):
			stop_return()
			active = i
			contact = point
			candidate = -1
			AudioManager.play_sfx("pick")
			stage.queue_redraw()
			stage.accept_event()
		return

func move_piece(point: Vector2) -> void:
	var local := stage.get_global_transform_with_canvas().affine_inverse() * point
	contact = (local - art_origin()) / art_scale()
	candidate = -1
	var distance := SNAP_DISTANCE
	for i: int in range(TARGETS.size()):
		if placed[i] or kinds[active] > 2 or (i == 2) != (kinds[active] == 2):
			continue
		var gap := contact.distance_to(TARGETS[i])
		if gap <= distance:
			distance = gap
			candidate = i
	stage.queue_redraw()

func drop_piece(point: Vector2, traveled: bool) -> void:
	move_piece(point)
	if traveled and candidate == -1 and kinds[active] > 2 and contact.distance_to(Vector2(500, 260)) < 330:
		ProgressManager.record_answer("fox_van", "piece", false)
	if traveled and candidate != -1:
		ProgressManager.record_answer("fox_van", "piece", true)
		placed[candidate] = true
		used[active] = true
		AudioManager.play_sfx("correct")
		clear_drag()
		if not placed.has(false):
			complete_round()
	else:
		if traveled:
			AudioManager.play_sfx("try")
		if traveled and not SettingsManager.values.reduced_motion:
			returning = active
			return_position = contact
			return_motion = create_tween()
			return_motion.tween_method(update_return, contact, sources[active], 0.18)
			return_motion.finished.connect(stop_return)
		clear_drag()

func update_return(point: Vector2) -> void:
	return_position = point
	stage.queue_redraw()

func stop_return() -> void:
	if return_motion != null and return_motion.is_running():
		return_motion.kill()
	returning = -1
	stage.queue_redraw()

func clear_drag() -> void:
	active = -1
	candidate = -1
	stage.queue_redraw()

func complete_round() -> void:
	finished = true
	finish_actions.show()
	ProgressManager.record_creation("fox_van")
	hint.text = LocalizationManager.text("VAN_DONE")
	if SettingsManager.values.reduced_motion:
		return
	celebration = create_tween()
	celebration.tween_method(set_van_shift, 0.0, 55.0, 0.37).set_trans(Tween.TRANS_SINE)
	celebration.tween_method(set_van_shift, 55.0, 0.0, 0.24).set_trans(Tween.TRANS_SINE)

func set_van_shift(value: float) -> void:
	van_shift = value
	stage.queue_redraw()

func reset_round() -> void:
	drag.cancel()
	stop_return()
	if celebration != null:
		celebration.kill()
	van_shift = 0
	placed.fill(false)
	setup_pieces(SkillLevels.difficulty())
	finished = false
	finish_actions.hide()
	hint.text = LocalizationManager.text("VAN_HINT")
	stage.queue_redraw()

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		drag.cancel()
		stop_return()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(stage) and stage.is_inside_tree():
		drag.cancel()
		stop_return()

func get_idle_action() -> Dictionary:
	if finished or paused or active != -1 or returning != -1 or art_scale() <= 0:
		return {}
	for i: int in range(sources.size()):
		if not used[i]:
			if kinds[i] > 2:
				continue
			var target := 2 if kinds[i] == 2 else 1 if placed[0] else 0
			var transform := stage.get_global_transform_with_canvas()
			return {"from": transform * (art_origin() + sources[i] * art_scale()), "to": transform * (art_origin() + TARGETS[target] * art_scale())}
	return {}

func draw_stage() -> void:
	var factor := art_scale()
	if factor <= 0:
		return
	stage.draw_style_box(UiKit.panel(Color("d0edc4"), 32, 0), Rect2(Vector2.ZERO, stage.size))
	stage.draw_set_transform(art_origin(), 0.0, Vector2.ONE * factor)
	stage.draw_circle(Vector2(841, 105), 52, Color("ffe794"), true, -1, true)
	stage.draw_style_box(UiKit.panel(Color("f6deb0"), 60, 0), Rect2(100, 289, 800, 110))
	var offset := Vector2(van_shift, 0)
	stage.draw_texture_rect(VAN, Rect2(Vector2(130, 52) + offset, Vector2(740, 350)), false)
	for i: int in range(TARGETS.size()):
		if placed[i] or not hide_places or candidate == i:
			draw_piece(TARGETS[i] + offset, i == 2, placed[i], candidate == i)
	if finished:
		stage.draw_texture_rect(FOX, Rect2(Vector2(715, 57), Vector2(145, 145)), false)
	else:
		for i: int in range(sources.size()):
			if not used[i] and active != i and returning != i:
				stage.draw_circle(sources[i], 65, Color("fff1d4"), true, -1, true)
				draw_kind(sources[i], kinds[i])
	if returning != -1:
		draw_kind(return_position, kinds[returning])
	if active != -1:
		draw_kind(contact, kinds[active])

func setup_pieces(level: String) -> void:
	kinds.assign([0, 1, 2] + DISTRACTORS.get(level, []))
	if kinds.size() > 3:
		kinds.shuffle()
	hide_places = level == "expert"
	sources.clear()
	for i: int in range(kinds.size()):
		var x := 500.0 if kinds.size() == 1 else 282.0 + 436.0 * i / float(kinds.size() - 1) if kinds.size() <= 3 else 190.0 + 620.0 * i / float(kinds.size() - 1)
		sources.append(Vector2(x, 462))
	used.resize(kinds.size())
	used.fill(false)

func draw_kind(at: Vector2, kind: int) -> void:
	if kind == 3:
		var square := UiKit.panel(TIRES, 14, 0)
		square.set_border_width_all(5)
		square.border_color = Color("71546a")
		stage.draw_style_box(square, Rect2(at - Vector2(42, 42), Vector2(84, 84)))
		stage.draw_circle(at, 12, Color("f5d7a1"), true, -1, true)
	elif kind == 4:
		stage.draw_circle(at, 45, Color("71546a"), true, -1, true)
		stage.draw_circle(at, 40, WINDOW, true, -1, true)
	else:
		draw_piece(at, kind == 2, true)

func draw_piece(at: Vector2, window: bool, filled: bool, hover := false) -> void:
	var outline := Color("fef6b5") if hover else Color("71546a")
	if window:
		var plate := UiKit.panel(WINDOW if filled else Color("f9e6c8"), 16, 0)
		plate.set_border_width_all(7 if hover else 4)
		plate.border_color = outline
		stage.draw_style_box(plate, Rect2(at - Vector2(62, 36), Vector2(124, 72)))
		if filled:
			stage.draw_line(at + Vector2(-28, 9), at + Vector2(-6, -14), Color("e9ffff"), 6, true)
	else:
		stage.draw_circle(at, 47, outline, true, -1, true)
		stage.draw_circle(at, 42, TIRES if filled else Color("f9e6c8"), true, -1, true)
		if filled:
			stage.draw_circle(at, 23, Color("c4b2d8"), true, -1, true)
			stage.draw_circle(at, 9, Color("f5d7a1"), true, -1, true)
