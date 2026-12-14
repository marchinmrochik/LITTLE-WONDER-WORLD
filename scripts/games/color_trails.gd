extends Control

const WORLD := Vector2(1000, 520)
const HIT_RADIUS := 64.0
const COLORS := [Color("e77f76"), Color("efb752"), Color("80bc89"), Color("9d83ca")]
const TRAILS := {
	"bee": {
		"art": preload("res://assets/illustrations/stories/bee.svg"),
		"goal": preload("res://assets/objects/world/flower.svg"),
		"sky": Color("dbedc2"), "ground": Color("b6dcae"),
		"points": [Vector2(140, 326), Vector2(375, 200), Vector2(610, 316), Vector2(835, 178)]
	},
	"frog": {
		"art": preload("res://assets/illustrations/stories/frog.svg"),
		"goal": preload("res://assets/illustrations/stories/pond.svg"),
		"sky": Color("d9efc4"), "ground": Color("96d9dd"),
		"points": [Vector2(145, 220), Vector2(377, 342), Vector2(607, 214), Vector2(840, 326)]
	},
	"butterfly": {
		"art": preload("res://assets/illustrations/stories/butterfly.svg"),
		"goal": preload("res://assets/illustrations/stories/flowers.svg"),
		"sky": Color("efe1f5"), "ground": Color("d5e8b4"),
		"points": [Vector2(145, 343), Vector2(349, 144), Vector2(613, 144), Vector2(842, 306)]
	}
}

# Dots per trail by level: the authored four on easy, then a longer snake (6 and 8, numbered on
# advanced) and on expert ten numbered dots in a mixed order, like a dot-to-dot picture.
const DOTS := {"normal": 6, "advanced": 8, "expert": 10}

var route_id := "bee"
var numbered := false
var stage := Control.new()
var drag := PointerDrag.new()
var tabs: Dictionary = {}
var hint: Label
var points: PackedVector2Array
var reached := 0
var last := Vector2.ZERO
var party := 0.0
var animation: Tween
var paused := false

var finish_actions: ActivityFinish

func _ready() -> void:
	var layout := UiKit.column(6)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(8)
	layout.add_child(toolbar)
	toolbar.add_child(UiKit.title("TRAIL_TITLE"))
	hint = UiKit.hint("TRAIL_HINT")
	toolbar.add_child(hint)
	for id: String in TRAILS:
		var tab := UiKit.button("TRAIL_" + id.to_upper(), select_trail.bind(id))
		tab.name = "Trail_" + id
		tab.toggle_mode = true
		var current := UiKit.panel(UiKit.MINT, 20, 12)
		tab.add_theme_stylebox_override("pressed", current)
		tab.add_theme_stylebox_override("hover_pressed", current)
		tab.add_theme_color_override("font_pressed_color", UiKit.INK)
		tab.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
		tab.icon = TRAILS[id].art
		tab.expand_icon = false
		tab.add_theme_constant_override("icon_max_width", 40)
		toolbar.add_child(tab)
		tabs[id] = tab
	var replay := UiKit.compact_tool_button("PET_MODE_REPLAY", reset_trail, "replay")
	replay.name = "ReplayTrail"
	toolbar.add_child(replay)
	stage.name = "TrailStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(480, 310)
	stage.draw.connect(draw_path)
	stage.gui_input.connect(on_stage_input)
	stage.resized.connect(stage.queue_redraw)
	layout.add_child(stage)
	finish_actions = ActivityFinish.new(reset_trail, func() -> void: advance_choice())
	layout.add_child(finish_actions)
	add_child(drag)
	drag.moved.connect(follow)
	drag.released.connect(end_trace)
	drag.canceled.connect(stage.queue_redraw)
	select_trail(route_id)

func select_trail(id: String) -> void:
	if paused:
		return
	route_id = id
	for key: String in tabs:
		(tabs[key] as Button).set_pressed_no_signal(key == route_id)
	points = level_points(id, SkillLevels.difficulty())
	numbered = SkillLevels.difficulty() in ["advanced", "expert"]
	reset_trail()
	AudioManager.say_sequence(["TRAIL_" + id.to_upper(), "TRAIL_HINT"])

static func level_points(id: String, level: String) -> PackedVector2Array:
	if not DOTS.has(level):
		return PackedVector2Array(TRAILS[id].points)
	var count: int = DOTS[level]
	var per_row := count / 2
	var places: Array[Vector2] = []
	for row: int in range(2):
		for column: int in range(per_row):
			var x := 140.0 + 700.0 * column / float(per_row - 1)
			places.append(Vector2(x if row == 0 else 980.0 - x, 175.0 if row == 0 else 350.0))
	if level == "expert":
		# Mixed order, but never two neighbours in a row: the numbers lead the way.
		var order: Array[Vector2] = places.duplicate()
		for attempt: int in range(40):
			order.shuffle()
			var spread := true
			for i: int in range(1, order.size()):
				if order[i].distance_to(order[i - 1]) < 150.0:
					spread = false
					break
			if spread:
				break
		places = order
	return PackedVector2Array(places)

func reset_trail() -> void:
	if paused:
		return
	drag.cancel()
	if animation != null:
		animation.kill()
	party = 0.0
	reached = 0
	finish_actions.hide()
	last = points[0]
	hint.text = LocalizationManager.text("TRAIL_HINT")
	stage.queue_redraw()

func scale_factor() -> float:
	return minf(stage.size.x / WORLD.x, stage.size.y / WORLD.y)

func art_offset() -> Vector2:
	return (stage.size - WORLD * scale_factor()) * 0.5

func world_point(point: Vector2) -> Vector2:
	var local := stage.get_global_transform_with_canvas().affine_inverse() * point
	return (local - art_offset()) / scale_factor()

func on_stage_input(event: InputEvent) -> void:
	if paused or reached == points.size() - 1 or drag.pointer_owner != PointerDrag.NONE:
		return
	var pointer := PointerDrag.NONE
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		pointer = event.index
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer = -1
	if pointer == PointerDrag.NONE or scale_factor() <= 0:
		return
	var global: Vector2 = stage.get_global_transform_with_canvas() * event.position
	var start := world_point(global)
	if start.distance_to(points[reached]) <= HIT_RADIUS and drag.begin(pointer, global):
		last = start
		stage.accept_event()
		stage.queue_redraw()

func follow(point: Vector2) -> void:
	var destination := world_point(point).clamp(Vector2.ZERO, WORLD)
	var segment_start := last
	while reached + 1 < points.size():
		var next := points[reached + 1]
		var crossing := Geometry2D.get_closest_point_to_segment(next, segment_start, destination)
		if crossing.distance_to(next) > HIT_RADIUS:
			break
		reached += 1
		segment_start = crossing
		AudioManager.play_sfx("snap")
		if reached == points.size() - 1:
			finish_trail()
	last = destination
	stage.queue_redraw()

func end_trace(point: Vector2, traveled: bool) -> void:
	if traveled and reached < points.size() - 1:
		follow(point)
	if reached < points.size() - 1 and reached > 0:
		hint.text = LocalizationManager.text("TRAIL_RESUME")
		AudioManager.say("TRAIL_RESUME")
	stage.queue_redraw()

func finish_trail() -> void:
	hint.text = LocalizationManager.text("TRAIL_DONE")
	AudioManager.say("TRAIL_DONE")
	finish_actions.show()
	ProgressManager.record_creation("color_trails")
	AudioManager.play_sfx("correct")
	if not SettingsManager.values.reduced_motion:
		animation = create_tween()
		animation.tween_method(set_party, 0.0, 1.0, 0.7)

func set_party(value: float) -> void:
	party = value
	stage.queue_redraw()

func get_idle_action() -> Dictionary:
	if paused or drag.pointer_owner != PointerDrag.NONE or reached + 1 >= points.size():
		return {}
	var transform := stage.get_global_transform_with_canvas()
	var factor := scale_factor()
	var offset := art_offset()
	return {"from": transform * (offset + points[reached] * factor), "to": transform * (offset + points[reached + 1] * factor)}

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		drag.cancel()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(drag):
		drag.cancel()

func draw_path() -> void:
	var factor := scale_factor()
	if factor <= 0 or points.is_empty():
		return
	var trail: Dictionary = TRAILS[route_id]
	stage.draw_style_box(UiKit.panel(trail.sky, 32, 0), Rect2(Vector2.ZERO, stage.size))
	stage.draw_set_transform(art_offset(), 0.0, Vector2.ONE * factor)
	stage.draw_ellipse(Vector2(500, 365), 450, 135, trail.ground)
	for i: int in range(1, points.size()):
		var width := 13.0 if i <= reached else 8.0
		var color: Color = COLORS[i % COLORS.size()] if i <= reached else Color("fff9df")
		stage.draw_line(points[i - 1], points[i], color, width, true)
	for i: int in range(points.size()):
		var target := i == reached + 1
		if target:
			stage.draw_circle(points[i], 56, Color("fff3b0"), true, -1, true)
		stage.draw_circle(points[i], 43, Color("fff8e8"), true, -1, true)
		stage.draw_circle(points[i], 35, COLORS[i % COLORS.size()], true, -1, true)
		if numbered and i >= reached:
			var font := stage.get_theme_default_font()
			stage.draw_string(font, points[i] + Vector2(-35, 12), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 70, 34, Color("fffdf7"))
		if i < reached:
			var point := points[i]
			stage.draw_polyline(PackedVector2Array([point + Vector2(-12, 0), point + Vector2(-3, 9), point + Vector2(13, -10)]), Color("fff8e8"), 5, true)
	var finished := reached == points.size() - 1
	var friend := points[reached]
	if drag.pointer_owner != PointerDrag.NONE and not finished:
		var toward := (last - friend).limit_length(friend.distance_to(points[reached + 1]))
		friend += toward
		stage.draw_line(points[reached], friend, COLORS[(reached + 1) % COLORS.size()], 10, true)
	var goal := points[-1] + Vector2(57, 40)
	stage.draw_texture_rect(trail.goal, Rect2(goal - Vector2(44, 12), Vector2(88, 88)), false)
	var hop := sin(party * PI) * 22.0 if finished else 0.0
	stage.draw_texture_rect(trail.art, Rect2(friend - Vector2(51, 107 + hop), Vector2(102, 102)), false)
	if finished:
		for i: int in range(7):
			var burst := Vector2.from_angle(i * TAU / 7) * (55 + party * 35)
			stage.draw_circle(friend + burst, 7, COLORS[i % COLORS.size()], true, -1, true)

func advance_choice() -> void:
	if route_id == "bee":
		select_trail("frog")
	elif route_id == "frog":
		select_trail("butterfly")
	else:
		GameManager.next_new_activity("color_trails")
