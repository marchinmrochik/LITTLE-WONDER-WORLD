extends Control

const WORLD := Vector2(1000, 530)
const HOME := Vector2(500, 427)
const GOALS := [Vector2(500, 204), Vector2(366, 204), Vector2(630, 204)]
const MOUTH := 136.0
const AIM_TRAVEL := 232.0
const MIN_SWIPE := 28.0
const BALL_RADIUS := 42.0
const BASKET_FRONT := preload("res://assets/ui/toss_basket_front.svg")
const FOX := preload("res://assets/characters/foxie_happy.svg")

var stage := Control.new()
var drag := PointerDrag.new()
var hint: Label
var score_label: Label
var hits := 0
var ball := HOME
var origin := HOME
var aim := HOME
var in_flight := false
var finished := false
var paused := false
var motion: Tween

var finish_actions: ActivityFinish

func _ready() -> void:
	var column := UiKit.column(6)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("TOSS_TITLE"))
	hint = UiKit.hint("TOSS_HINT")
	toolbar.add_child(hint)
	score_label = UiKit.label("", 23, UiKit.GREEN)
	toolbar.add_child(score_label)
	var replay := UiKit.compact_tool_button("PET_MODE_REPLAY", reset_round, "replay")
	replay.name = "ReplayToss"
	toolbar.add_child(replay)
	stage.name = "TossStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(480, 320)
	stage.draw.connect(draw_stage)
	stage.gui_input.connect(on_stage_input)
	stage.resized.connect(stage.queue_redraw)
	column.add_child(stage)
	finish_actions = ActivityFinish.new(reset_round, func() -> void: GameManager.next_new_activity("soft_toss"))
	column.add_child(finish_actions)
	add_child(drag)
	drag.moved.connect(update_aim)
	drag.released.connect(throw_ball)
	drag.canceled.connect(stage.queue_redraw)
	reset_round()

func scale_factor() -> float:
	return minf(stage.size.x / WORLD.x, stage.size.y / WORLD.y)

func art_offset() -> Vector2:
	return (stage.size - WORLD * scale_factor()) * 0.5

func world_point(point: Vector2) -> Vector2:
	var local := stage.get_global_transform_with_canvas().affine_inverse() * point
	return (local - art_offset()) / scale_factor()

func basket() -> Vector2:
	return GOALS[mini(hits, GOALS.size() - 1)]

func on_stage_input(event: InputEvent) -> void:
	if paused or finished or in_flight or drag.pointer_owner != PointerDrag.NONE or scale_factor() <= 0:
		return
	var pointer := PointerDrag.NONE
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		pointer = event.index
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer = -1
	if pointer == PointerDrag.NONE:
		return
	var at: Vector2 = stage.get_global_transform_with_canvas() * event.position
	var contact := world_point(at)
	if contact.distance_to(HOME) <= BALL_RADIUS + 24 and drag.begin(pointer, at):
		origin = contact
		aim = contact
		AudioManager.play_sfx("pick")
		stage.accept_event()
		stage.queue_redraw()

func update_aim(point: Vector2) -> void:
	aim = world_point(point)
	stage.queue_redraw()

func landing_x(direction: Vector2) -> float:
	return clampf(HOME.x + direction.x / maxf(-direction.y, MIN_SWIPE) * AIM_TRAVEL, 107.0, 893.0)

func throw_ball(point: Vector2, _traveled: bool) -> void:
	var direction := world_point(point) - origin
	if direction.y > -MIN_SWIPE:
		hint.text = LocalizationManager.text("TOSS_HINT")
		stage.queue_redraw()
		return
	var x := landing_x(direction)
	var target := basket()
	var hit := absf(x - target.x) <= MOUTH
	var end := Vector2(clampf(x, target.x - 74, target.x + 74), target.y + 43) if hit else Vector2(x, HOME.y - 15)
	in_flight = true
	AudioManager.play_sfx("whoosh")
	if SettingsManager.values.reduced_motion:
		finish_throw(hit)
		return
	motion = create_tween()
	motion.tween_method(animate_ball.bind(end), 0.0, 1.0, 0.65)
	motion.tween_callback(finish_throw.bind(hit))

func animate_ball(fraction: float, end: Vector2) -> void:
	ball = HOME.lerp(end, fraction) - Vector2(0, sin(fraction * PI) * 226.0)
	stage.queue_redraw()

func finish_throw(hit: bool) -> void:
	in_flight = false
	ball = HOME
	if hit:
		hits += 1
		finished = hits == GOALS.size()
		finish_actions.visible = finished
		if finished:
			ProgressManager.record_creation("soft_toss")
		AudioManager.play_sfx("correct")
		hint.text = LocalizationManager.text("TOSS_DONE" if finished else "TOSS_HIT")
	else:
		AudioManager.play_sfx("try")
		hint.text = LocalizationManager.text("TOSS_RETRY")
	update_score()

func update_score() -> void:
	score_label.text = "%d / %d" % [hits, GOALS.size()]
	stage.queue_redraw()

func cancel_throw() -> void:
	drag.cancel()
	if motion != null and motion.is_running():
		motion.kill()
	in_flight = false
	ball = HOME
	stage.queue_redraw()

func reset_round() -> void:
	if paused:
		return
	cancel_throw()
	hits = 0
	finished = false
	finish_actions.hide()
	hint.text = LocalizationManager.text("TOSS_HINT")
	update_score()

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		cancel_throw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_instance_valid(stage) and stage.is_inside_tree():
		cancel_throw()

func get_idle_action() -> Dictionary:
	if paused or in_flight or finished or drag.pointer_owner != PointerDrag.NONE or scale_factor() <= 0:
		return {}
	var transform := stage.get_global_transform_with_canvas()
	var factor := scale_factor()
	var offset := art_offset()
	var direction := Vector2(basket().x - HOME.x, -AIM_TRAVEL)
	var end := HOME + direction * 0.54
	return {"from": transform * (offset + HOME * factor), "to": transform * (offset + end * factor)}

func draw_stage() -> void:
	var factor := scale_factor()
	if factor <= 0:
		return
	stage.draw_style_box(UiKit.panel(Color("ccebed"), 32, 0), Rect2(Vector2.ZERO, stage.size))
	stage.draw_set_transform(art_offset(), 0.0, Vector2.ONE * factor)
	stage.draw_circle(Vector2(824, 90), 47, Color("ffe39b"), true, -1, true)
	stage.draw_ellipse(Vector2(500, 402), 438, 110, Color("baddaa"))
	var target := basket()
	stage.draw_ellipse(target + Vector2(0, 127), 151, 15, Color("94bd91"))
	var rim := Color("844e57")
	stage.draw_ellipse(target, MOUTH + 7, 28, Color("ffd98f"))
	stage.draw_ellipse(target, MOUTH - 3, 20, rim)
	if drag.pointer_owner != PointerDrag.NONE:
		var swipe := aim - origin
		if swipe.y < -10:
			var destination := Vector2(landing_x(swipe), target.y)
			for i: int in range(1, 8):
				var step := i / 8.0
				var tick := HOME.lerp(destination, step) - Vector2(0, sin(step * PI) * 226.0)
				stage.draw_circle(tick, 6, Color("fff8df"), true, -1, true)
	if not finished and in_flight and ball.y <= target.y + 65:
		draw_ball(ball)
	stage.draw_texture_rect(BASKET_FRONT, Rect2(target + Vector2(-147, -12), Vector2(294, 140)), false)
	if finished:
		stage.draw_texture_rect(FOX, Rect2(Vector2(223, 245), Vector2(178, 178)), false)
	elif not in_flight or ball.y > target.y + 65:
		draw_ball(ball)

func draw_ball(at: Vector2) -> void:
	if not in_flight:
		stage.draw_ellipse(at + Vector2(0, 48), 45, 11, Color("8db38c"))
	stage.draw_circle(at, BALL_RADIUS + 3, Color("8d5866"), true, -1, true)
	stage.draw_circle(at, BALL_RADIUS, Color("f58483"), true, -1, true)
	stage.draw_arc(at + Vector2(-8, 17), 31, -2.7, -0.3, 36, Color("ffddab"), 6, true)
	stage.draw_circle(at + Vector2(-14, -17), 7, Color("ffe0c0"), true, -1, true)
