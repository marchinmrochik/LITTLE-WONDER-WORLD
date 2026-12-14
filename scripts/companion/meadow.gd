extends Control
# The friends' meadow: the child's own friend, large and alive, to stroke, feed, bathe, play
# ball with, dress up and put to sleep. Five picture tools, no reading needed: each tool says
# what to do, and the ring around it shows what the friend would like. See PetState.

signal tool_changed(tool: String)

const WORLD := Vector2(1180, 540)
const GROUND_Y := 505.0
const HOME_X := 640.0
const PET_BOX := 400.0
const TOOLS := [["food", "tool_food"], ["bath", "tool_bath"], ["ball", "tool_ball"], ["dress", "tool_dress"], ["sleep", "tool_sleep"]]
const NEED_OF := {"food": "food", "bath": "clean", "ball": "fun", "sleep": "rest"}
const HINT_OF := {"": "MEADOW_HINT", "food": "PET_FEED_HINT", "bath": "PET_WASH_SOAP", "ball": "PET_BALL_HINT", "dress": "PET_DRESS_HINT", "sleep": "PET_SLEEP"}
# Where things sit on each friend, as fractions of its picture box:
# [middle x, top of head, eyes, gap between eyes, neck, mouth, head width].
const ANCHORS := {
	"fox": [0.48, 0.22, 0.42, 0.26, 0.66, 0.52, 0.52], "cat": [0.5, 0.27, 0.42, 0.18, 0.66, 0.55, 0.46],
	"dog": [0.5, 0.19, 0.42, 0.18, 0.64, 0.53, 0.44], "rabbit": [0.5, 0.3, 0.475, 0.18, 0.66, 0.56, 0.44],
	"bear": [0.5, 0.22, 0.44, 0.18, 0.68, 0.56, 0.48], "lion": [0.5, 0.16, 0.405, 0.18, 0.75, 0.55, 0.44],
	"elephant": [0.5, 0.19, 0.41, 0.24, 0.68, 0.55, 0.42], "duck": [0.485, 0.2, 0.37, 0.17, 0.6, 0.48, 0.42],
	"pig": [0.5, 0.2, 0.41, 0.18, 0.7, 0.52, 0.48], "sheep": [0.5, 0.15, 0.44, 0.16, 0.65, 0.53, 0.4],
	"horse": [0.47, 0.15, 0.42, 0.18, 0.73, 0.6, 0.4],
}
const FOOD_SLOTS := [Vector2(150, 290), Vector2(275, 290), Vector2(150, 420), Vector2(275, 420)]
const WEAR_SLOTS := [Vector2(150, 140), Vector2(275, 140), Vector2(150, 280), Vector2(275, 280), Vector2(150, 420), Vector2(275, 420)]
const SPONGE_HOME := Vector2(1020, 260)
const SHOWER_HOME := Vector2(1020, 420)
const BALL_HOME := Vector2(330, GROUND_Y - 38)
const BALL_RADIUS := 38.0
const SUN_POINT := Vector2(1080, 90)
const FOAM_NEEDED := 22
# Surprises from finished daily paths grow along the back and the sides of the meadow.
const GARDEN_SLOTS := [
	Vector2(40, 40), Vector2(1080, 40), Vector2(150, 24), Vector2(970, 24), Vector2(260, 40), Vector2(860, 40),
	Vector2(20, 160), Vector2(1100, 160), Vector2(370, 22), Vector2(750, 22), Vector2(30, 440), Vector2(1100, 440),
	Vector2(470, 40), Vector2(650, 40), Vector2(90, 100), Vector2(1030, 100), Vector2(200, 92), Vector2(920, 92),
	Vector2(310, 100), Vector2(810, 100), Vector2(560, 18), Vector2(410, 96), Vector2(710, 96), Vector2(10, 300),
	Vector2(1110, 300),
]

var companion := "fox"
var state := {}
var tool := ""
var paused := false
var rng := RandomNumberGenerator.new()
var anchor: Array = []

var stage: Control
var world: Control
var garden: Control
var pet_root: Control
var fox: FoxieView
var body_layer: Control
var effects: Control
var dusk_alpha := 0.0
var sun: TextureButton
var hint: Label
var tool_buttons := {}

# The friend's motion: feet position, hop height, lean and squash, breathing.
var pet_x := HOME_X
var hop := 0.0
var lean := 0.0
var squash := Vector2.ONE
var breath := 0.0
var facing := 1.0
var motion: Tween

# Pointer
var held := ""
var held_index := -1
var held_point := Vector2.ZERO
var press_point := Vector2.ZERO
var moved := 0.0
var trail: Array[Vector2] = []

# Tools
var menu: Array[String] = []
var eaten: Array[bool] = []
var food_points: Array[Vector2] = []
var foam: Array[Vector2] = []
var mud: Array[Vector2] = []
var rinsing := false
var sponge_point := SPONGE_HOME
var shower_point := SHOWER_HOME
var ball := BALL_HOME
var ball_speed := Vector2.ZERO
var ball_state := "rest"
var wear_points: Array[Vector2] = []
var asleep := false
var sleep_time := 0.0
var zzz_wait := 0.0

# Feedback
var particles: Array[Dictionary] = []
var stroke := 0.0
var last_voice := {}
var idle := 0.0
var thought := ""

func _ready() -> void:
	rng.randomize()
	companion = SettingsManager.values.companion if CompanionCatalog.valid(SettingsManager.values.companion) else "fox"
	anchor = ANCHORS.get(companion, ANCHORS.fox)
	state = PetState.visit(companion)
	var column := UiKit.column(6)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header := UiKit.row(14)
	column.add_child(header)
	header.add_child(UiKit.title("MEADOW_TITLE"))
	hint = UiKit.hint(HINT_OF[""])
	hint.name = "PetHint"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(hint)
	var repeat := UiKit.compact_tool_button("VOICE_TEST", say_hint, "speaker")
	repeat.name = "RepeatPrompt"
	header.add_child(repeat)
	stage = Control.new()
	stage.name = "PetStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	column.add_child(stage)
	_build_world()
	stage.resized.connect(_fit)
	_fit.call_deferred()
	var bar := UiKit.row(26)
	bar.name = "PetTools"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(bar)
	for item: Array in TOOLS:
		var button := PetToolButton.new()
		button.name = "Tool_" + item[0]
		button.icon_texture = UiKit.trimmed(PetState.art(item[1]))
		button.pressed.connect(choose_tool.bind(item[0]))
		bar.add_child(button)
		tool_buttons[item[0]] = button
	_refresh_tools()
	_reset_bath()
	_layout_food()
	_layout_wear()
	_greet()

func _build_world() -> void:
	world = Control.new()
	world.name = "PetWorld"
	world.size = WORLD
	world.mouse_filter = Control.MOUSE_FILTER_STOP
	world.draw.connect(_draw_world)
	world.gui_input.connect(_world_input)
	stage.add_child(world)
	garden = Control.new()
	garden.name = "MeadowGarden"
	garden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(garden)
	var rewards: Array = ProgressManager.document.get("rewards", [])
	for index: int in range(mini(rewards.size(), GARDEN_SLOTS.size())):
		var picture := TextureRect.new()
		picture.name = "Reward_%d" % index
		picture.texture = UiKit.trimmed(DailyPlan.reward_art(str(rewards[index])))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.position = GARDEN_SLOTS[index]
		picture.size = Vector2(70, 70)
		garden.add_child(picture)
	pet_root = Control.new()
	pet_root.name = "MeadowPet"
	pet_root.size = Vector2.ONE * PET_BOX
	pet_root.pivot_offset = Vector2(PET_BOX * 0.5, PET_BOX)
	pet_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(pet_root)
	fox = FoxieView.new()
	pet_root.add_child(fox)
	fox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_layer = Control.new()
	body_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_layer.size = Vector2.ONE * PET_BOX
	body_layer.draw.connect(_draw_body)
	pet_root.add_child(body_layer)
	effects = Control.new()
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects.size = WORLD
	effects.draw.connect(_draw_effects)
	world.add_child(effects)
	sun = TextureButton.new()
	sun.name = "Sun"
	sun.texture_normal = UiKit.trimmed("res://assets/illustrations/stories/sun.svg")
	sun.ignore_texture_size = true
	sun.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	sun.size = Vector2(130, 130)
	sun.position = SUN_POINT - sun.size * 0.5
	sun.focus_mode = Control.FOCUS_NONE
	sun.pressed.connect(wake_up)
	sun.hide()
	world.add_child(sun)
	_place_pet()

func _fit() -> void:
	if stage.size.x <= 0 or stage.size.y <= 0:
		return
	var factor := minf(stage.size.x / WORLD.x, stage.size.y / WORLD.y)
	world.scale = Vector2.ONE * factor
	world.position = (stage.size - WORLD * factor) * 0.5

# ---------------------------------------------------------------- the friend

func _place_pet() -> void:
	var breathe := 1.0 + sin(breath) * (0.006 if asleep else 0.012)
	pet_root.position = Vector2(pet_x - PET_BOX * 0.5, GROUND_Y - PET_BOX - hop)
	pet_root.scale = Vector2(squash.x * facing / breathe, squash.y * breathe)
	pet_root.rotation = lean

# A point on the friend (fractions of its picture box) in world coordinates.
func pet_point(fraction: Vector2) -> Vector2:
	var local := Vector2((fraction.x - 0.5) * facing + 0.5, fraction.y) * PET_BOX
	return pet_root.position + local

func mouth() -> Vector2:
	return pet_point(Vector2(anchor[0], anchor[5]))

func pet_rect() -> Rect2:
	return Rect2(pet_root.position + Vector2(PET_BOX * 0.17, PET_BOX * 0.12), Vector2(PET_BOX * 0.66, PET_BOX * 0.86))

func _animate(steps: Array) -> void:
	# steps: [[property, value, seconds], ...] played in order on the friend.
	if motion != null:
		motion.kill()
	motion = create_tween()
	var quick: bool = SettingsManager.values.reduced_motion
	for item: Array in steps:
		motion.tween_property(self, item[0], item[1], item[2] * (0.35 if quick else 1.0)).set_trans(Tween.TRANS_SINE)

func bounce() -> void:
	if SettingsManager.values.reduced_motion:
		_animate([["squash", Vector2(1.04, 0.97), 0.08], ["squash", Vector2.ONE, 0.12]])
		return
	_animate([["squash", Vector2(1.1, 0.88), 0.09], ["squash", Vector2(0.94, 1.08), 0.1], ["hop", 46.0, 0.16], ["hop", 0.0, 0.18], ["squash", Vector2(1.06, 0.95), 0.07], ["squash", Vector2.ONE, 0.12]])

func wiggle() -> void:
	_animate([["lean", 0.12, 0.08], ["lean", -0.12, 0.12], ["lean", 0.08, 0.1], ["lean", -0.05, 0.08], ["lean", 0.0, 0.08]])

func shake_head() -> void:
	_animate([["lean", 0.07, 0.07], ["lean", -0.07, 0.1], ["lean", 0.07, 0.1], ["lean", -0.07, 0.1], ["lean", 0.0, 0.07]])

func chew() -> void:
	_animate([["squash", Vector2(1.06, 0.93), 0.1], ["squash", Vector2.ONE, 0.1], ["squash", Vector2(1.06, 0.93), 0.1], ["squash", Vector2.ONE, 0.1], ["squash", Vector2(1.05, 0.95), 0.1], ["squash", Vector2.ONE, 0.12]])

func _process(delta: float) -> void:
	if paused:
		return
	breath += delta * (1.3 if asleep else 2.6)
	idle += delta
	_update_ball(delta)
	_update_sleep(delta)
	_update_particles(delta)
	_update_thought()
	_place_pet()
	effects.queue_redraw()
	world.queue_redraw()

func _greet() -> void:
	bounce()
	if state.get("missed", false):
		_say("PET_MISSED")
		_burst(mouth() + Vector2(0, -90), "heart", 6)
	else:
		_say_sequence([CompanionCatalog.word_key(companion), HINT_OF[""]])
	_check_thought(true)

# ---------------------------------------------------------------- tools

func choose_tool(id: String) -> void:
	if paused:
		return
	if asleep and id != "sleep":
		wake_up()
	if tool == id:
		id = ""
	if tool == "sleep" and asleep:
		wake_up()
	if tool == "bath" and id != "bath":
		foam.clear()
		rinsing = false
		body_layer.queue_redraw()
	tool = id
	held = ""
	thought = ""
	if tool != "ball" and (pet_x != HOME_X or facing < 0):
		facing = 1.0
		create_tween().tween_property(self, "pet_x", HOME_X, 0.3)
	idle = 0
	if tool == "food":
		_layout_food()
	elif tool == "bath":
		_reset_bath()
	elif tool == "ball":
		_reset_ball()
	elif tool == "dress":
		_layout_wear()
	elif tool == "sleep":
		fall_asleep()
	_refresh_tools()
	hint.text = LocalizationManager.text(HINT_OF[tool])
	AudioManager.play_sfx("pick")
	if tool != "sleep":
		_say(HINT_OF[tool])
	tool_changed.emit(tool)

func say_hint() -> void:
	var key: String = HINT_OF[tool]
	if tool == "bath" and rinsing:
		key = "PET_WASH_RINSE"
	_say(key)

func _refresh_tools() -> void:
	for id: String in tool_buttons:
		var button: PetToolButton = tool_buttons[id]
		button.active = id == tool
		button.level = float(state.get(NEED_OF[id], -1.0)) / PetState.FULL if NEED_OF.has(id) else -1.0
		button.queue_redraw()

func _store() -> void:
	PetState.store(companion, state)
	_refresh_tools()

func _say(key: String, gap := 0.0) -> void:
	if gap > 0 and Time.get_ticks_msec() - int(last_voice.get(key, -100000)) < gap * 1000:
		return
	last_voice[key] = Time.get_ticks_msec()
	AudioManager.say(key)

func _say_sequence(keys: Array) -> void:
	AudioManager.say_sequence(keys)

# ---------------------------------------------------------------- input (world coordinates)

func _world_input(event: InputEvent) -> void:
	if paused:
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed:
			press(event.position)
		else:
			release(event.position)
	elif event is InputEventScreenDrag:
		if event.index == 0:
			drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			press(event.position)
		else:
			release(event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and not held.is_empty():
		drag(event.position)
	world.accept_event()

func press(at: Vector2) -> void:
	idle = 0
	press_point = at
	held_point = at
	moved = 0.0
	trail = [at]
	held = ""
	held_index = -1
	if not thought.is_empty() and at.distance_to(_thought_point()) < 70:
		choose_tool(thought)
		return
	match tool:
		"food":
			for index: int in range(menu.size()):
				if not eaten[index] and at.distance_to(food_points[index]) < 62:
					held = "food"
					held_index = index
					AudioManager.play_sfx("pick")
					return
		"bath":
			if at.distance_to(sponge_point) < 80:
				held = "sponge"
				return
			if at.distance_to(shower_point) < 80:
				held = "shower"
				return
		"ball":
			if at.distance_to(ball) < BALL_RADIUS + 34 and ball_state in ["rest", "flying"]:
				held = "ball"
				ball_state = "held"
				ball_speed = Vector2.ZERO
				return
		"dress":
			for index: int in range(PetState.WEAR.size()):
				if at.distance_to(WEAR_SLOTS[index]) < 58:
					held = "wear"
					held_index = index
					wear_points[index] = at
					AudioManager.play_sfx("pick")
					return
		"sleep":
			if asleep and at.distance_to(SUN_POINT) < 70:
				wake_up()
				return
	if pet_rect().has_point(at):
		held = "pet"

func drag(at: Vector2) -> void:
	if held.is_empty():
		return
	var step := at - held_point
	moved += step.length()
	held_point = at
	trail.append(at)
	if trail.size() > 6:
		trail.pop_front()
	idle = 0
	match held:
		"pet":
			_stroke(at, step)
		"food":
			food_points[held_index] = at
			lean = clampf((at.x - pet_x) / 900.0, -0.12, 0.12) * facing
		"sponge":
			sponge_point = at
			_scrub(at, step)
		"shower":
			shower_point = at
			_rinse(at + Vector2(0, 70))
		"ball":
			ball = at.clamp(Vector2(BALL_RADIUS, BALL_RADIUS), Vector2(WORLD.x - BALL_RADIUS, GROUND_Y - BALL_RADIUS))
		"wear":
			wear_points[held_index] = at

func release(at: Vector2) -> void:
	var what := held
	held = ""
	var tap := moved < 18
	match what:
		"pet":
			if tap:
				_tap_pet(at)
		"food":
			if mouth().distance_to(at) < 120 or pet_rect().has_point(at):
				feed(held_index)
			else:
				_return_food(held_index)
		"sponge":
			if tap:
				_scrub(pet_point(Vector2(anchor[0], 0.6)), Vector2(30, 0), true)
			sponge_point = SPONGE_HOME
		"shower":
			if tap and rinsing:
				_rinse(pet_point(Vector2(anchor[0], 0.55)), true)
			shower_point = SHOWER_HOME
		"ball":
			if tap:
				throw_ball(Vector2(sign(pet_x - ball.x) * 420.0, -760.0))
			else:
				var velocity := Vector2.ZERO
				if trail.size() >= 2:
					velocity = (trail[-1] - trail[0]) / maxf(0.016 * (trail.size() - 1), 0.016)
				throw_ball(velocity)
		"wear":
			if tap or pet_rect().grow(30).has_point(at):
				put_on(held_index)
			_layout_wear()
	held_index = -1
	lean = 0.0 if what == "food" else lean

# ---------------------------------------------------------------- touch: tap, stroke, tickle

func _tap_pet(at: Vector2) -> void:
	if asleep:
		facing = -facing
		AudioManager.play_sfx("rest")
		_burst(pet_point(Vector2(anchor[0] + 0.15, anchor[1])), "zzz", 1)
		return
	var tummy := pet_point(Vector2(anchor[0], 0.78))
	if at.distance_to(tummy) < PET_BOX * 0.18:
		wiggle()
		AudioManager.play_sfx("boing")
		_burst(at, "note", 3)
		_say("PET_TICKLE", 2.5)
		PetState.give(state, "fun", 0.25)
		_store()
		return
	bounce()
	AudioManager.play_sfx("sparkle")
	_burst(at, "star", 4)
	var voice := "ANIMAL_SAY_" + companion.to_upper()
	if LocalizationManager.text(voice) != voice and rng.randf() < 0.5:
		_say(voice)
	else:
		_say(CompanionCatalog.word_key(companion))

func _stroke(at: Vector2, step: Vector2) -> void:
	if not pet_rect().has_point(at):
		return
	stroke += minf(step.length(), 50.0)
	lean = clampf(lean + step.x * 0.0006, -0.07, 0.07)
	if stroke >= 70:
		stroke = 0
		_burst(at + Vector2(0, -20), "heart", 1)
		AudioManager.play_sfx("bubble", 1.4)
		PetState.give(state, "fun", 0.08)
		if asleep:
			return
		_say("PET_LOVE", 7.0)
		_refresh_tools()

# ---------------------------------------------------------------- food

func _layout_food() -> void:
	menu = PetState.menu(companion, rng)
	eaten.assign([false, false, false, false])
	food_points.assign(FOOD_SLOTS.duplicate())

func _return_food(index: int) -> void:
	if index < 0:
		return
	var tween := create_tween()
	tween.tween_method(func(point: Vector2) -> void: food_points[index] = point, food_points[index], FOOD_SLOTS[index], 0.25)

func feed(index: int) -> void:
	if index < 0 or eaten[index]:
		return
	if float(state.food) >= PetState.FULL - 0.01:
		shake_head()
		_say("PET_FULL")
		_return_food(index)
		return
	eaten[index] = true
	var favorite: bool = menu[index] == str(PetState.FAVORITE.get(companion, ""))
	chew()
	AudioManager.play_sfx("bubble")
	_burst(mouth(), "crumb", 8)
	if favorite:
		_burst(mouth() + Vector2(0, -80), "heart", 5)
		_say("PET_FAVORITE")
	else:
		_say("PET_YUM")
	PetState.give(state, "food", 1.5 if favorite else 1.0)
	_store()
	if not eaten.has(false):
		var later := create_tween()
		later.tween_interval(1.4)
		later.tween_callback(func() -> void:
			if tool == "food":
				_layout_food())

# ---------------------------------------------------------------- bath

func _reset_bath() -> void:
	foam.clear()
	rinsing = false
	sponge_point = SPONGE_HOME
	shower_point = SHOWER_HOME
	mud.clear()
	if float(state.get("clean", PetState.FULL)) < 2.5:
		for fraction: Vector2 in [Vector2(0.36, 0.7), Vector2(0.62, 0.82), Vector2(0.44, 0.9), Vector2(0.6, 0.6)]:
			mud.append(fraction)

func _scrub(at: Vector2, step: Vector2, tap := false) -> void:
	if rinsing or not pet_rect().has_point(at):
		return
	if not tap and step.length() < 4:
		return
	var local := (at - pet_root.position) / PET_BOX
	if not foam.is_empty() and foam[-1].distance_to(local) < 0.05 and not tap:
		return
	var count := 6 if tap else 1
	for i: int in range(count):
		foam.append(local + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05)) * (1.0 if tap else 0.4))
	for spot: Vector2 in mud.duplicate():
		if spot.distance_to(local) < 0.12:
			mud.erase(spot)
	if foam.size() % 3 == 0:
		AudioManager.play_sfx("bubble", rng.randf_range(0.9, 1.3))
	if foam.size() >= FOAM_NEEDED:
		rinsing = true
		mud.clear()
		hint.text = LocalizationManager.text("PET_WASH_RINSE")
		_say("PET_WASH_RINSE")
		wiggle()
	body_layer.queue_redraw()

func _rinse(at: Vector2, tap := false) -> void:
	_burst(at + Vector2(0, 30), "drop", 2)
	if not rinsing:
		return
	var local := (at - pet_root.position) / PET_BOX
	var before := foam.size()
	for bubble: Vector2 in foam.duplicate():
		if tap or bubble.distance_to(local) < 0.2:
			foam.erase(bubble)
	if foam.size() < before:
		AudioManager.play_sfx("balloon_pop", rng.randf_range(1.2, 1.6))
		body_layer.queue_redraw()
	if foam.is_empty():
		finish_bath()

func finish_bath() -> void:
	rinsing = false
	shower_point = SHOWER_HOME
	held = ""
	state.clean = PetState.FULL
	_store()
	shake_head()
	_burst(pet_point(Vector2(anchor[0], 0.5)), "drop", 10)
	_burst(pet_point(Vector2(anchor[0], 0.3)), "star", 6)
	AudioManager.play_sfx("sparkle")
	_say("PET_WASH_DONE")
	hint.text = LocalizationManager.text("PET_WASH_SOAP")

# ---------------------------------------------------------------- ball

func _reset_ball() -> void:
	ball = BALL_HOME
	ball_speed = Vector2.ZERO
	ball_state = "rest"
	pet_x = HOME_X

func throw_ball(velocity: Vector2) -> void:
	ball_speed = velocity.limit_length(1500.0)
	if ball_speed.length() < 120:
		ball_speed = Vector2(sign(pet_x - ball.x) * 380.0, -620.0)
	ball_state = "flying"
	AudioManager.play_sfx("whoosh")

func _update_ball(delta: float) -> void:
	if tool != "ball":
		return
	if ball_state == "flying":
		ball_speed.y += 1700.0 * delta
		ball += ball_speed * delta
		if ball.y > GROUND_Y - BALL_RADIUS:
			ball.y = GROUND_Y - BALL_RADIUS
			if absf(ball_speed.y) > 160:
				AudioManager.play_sfx("tap", 1.2)
			ball_speed.y *= -0.55
			ball_speed.x *= 0.8
		if ball.x < BALL_RADIUS or ball.x > WORLD.x - BALL_RADIUS:
			ball.x = clampf(ball.x, BALL_RADIUS, WORLD.x - BALL_RADIUS)
			ball_speed.x *= -0.7
		# The friend runs after the ball and jumps for it when it flies by.
		var gap := ball.x - pet_x
		if absf(gap) > 40:
			facing = signf(gap)
			pet_x += clampf(gap, -560.0 * delta, 560.0 * delta)
		var reach := absf(gap) < 110 and ball.y > GROUND_Y - PET_BOX * 0.95
		if reach and hop <= 0.5 and ball.y < GROUND_Y - 150 and not SettingsManager.values.reduced_motion:
			_animate([["hop", 70.0, 0.14], ["hop", 0.0, 0.2]])
		var settled := absf(ball_speed.y) < 90 and absf(ball_speed.x) < 40 and ball.y >= GROUND_Y - BALL_RADIUS - 1
		if reach or settled and absf(gap) < 110:
			catch_ball()
	elif ball_state == "carried":
		ball = mouth() + Vector2(0, 18)

func catch_ball() -> void:
	ball_state = "carried"
	ball_speed = Vector2.ZERO
	bounce()
	AudioManager.play_sfx("snap")
	_burst(mouth(), "star", 5)
	_say("PET_CATCH")
	PetState.give(state, "fun", 0.6)
	_store()
	# Bring the ball back towards the child, then drop it.
	if motion != null:
		motion.kill()
	var back := create_tween()
	var target := clampf(pet_x + (-260.0 if pet_x > HOME_X else 260.0), 260.0, 920.0)
	facing = signf(target - pet_x)
	back.tween_property(self, "pet_x", target, 0.7 * (0.3 if SettingsManager.values.reduced_motion else 1.0))
	back.tween_callback(func() -> void:
		ball_state = "rest"
		ball = Vector2(clampf(pet_x - facing * 150.0, BALL_RADIUS + 10, WORLD.x - BALL_RADIUS - 10), GROUND_Y - BALL_RADIUS)
		facing = signf(ball.x - pet_x)
		AudioManager.play_sfx("drop"))

# ---------------------------------------------------------------- dress up

func _layout_wear() -> void:
	wear_points.assign(WEAR_SLOTS.duplicate())

func put_on(index: int) -> void:
	var item: String = PetState.WEAR.keys()[index]
	var worn := PetState.toggle_wear(state, item)
	_store()
	body_layer.queue_redraw()
	if worn:
		bounce()
		AudioManager.play_sfx("sparkle")
		_burst(_wear_rect(item).get_center() + pet_root.position, "star", 6)
		_say("PET_DRESS_NICE", 3.0)
	else:
		AudioManager.play_sfx("whoosh")

# Where a thing sits on the friend, in the friend's own box.
func _wear_rect(item: String) -> Rect2:
	var x := float(anchor[0]) * PET_BOX
	var head := float(anchor[6]) * PET_BOX
	match item:
		"wear_party_hat":
			return Rect2(x - head * 0.28, anchor[1] * PET_BOX - head * 0.5, head * 0.56, head * 0.58)
		"wear_crown":
			return Rect2(x - head * 0.36, anchor[1] * PET_BOX - head * 0.38, head * 0.72, head * 0.46)
		"wear_wreath":
			return Rect2(x - head * 0.6, anchor[1] * PET_BOX - head * 0.3, head * 1.2, head * 0.56)
		"wear_glasses":
			var width: float = anchor[3] * PET_BOX / 0.42
			return Rect2(x - width * 0.5, anchor[2] * PET_BOX - width * 0.52, width, width)
		"wear_bow":
			return Rect2(x - head * 0.3, anchor[4] * PET_BOX - head * 0.3, head * 0.6, head * 0.6)
		"wear_scarf":
			return Rect2(x - head * 0.45, anchor[4] * PET_BOX - head * 0.38, head * 0.9, head * 0.9)
	return Rect2()

# ---------------------------------------------------------------- sleep

func fall_asleep() -> void:
	asleep = true
	sleep_time = 0.0
	fox.set_state("resting")
	sun.show()
	AudioManager.play_theme("lullaby")
	AudioManager.set_resting(true)
	_say("PET_SLEEP")
	var tween := create_tween()
	tween.tween_property(self, "dusk_alpha", 0.5, 0.8)
	_animate([["squash", Vector2(1.04, 0.9), 0.8], ["lean", -0.06, 0.4]])

func wake_up() -> void:
	if not asleep:
		return
	asleep = false
	fox.set_state("happy")
	sun.hide()
	AudioManager.set_resting(false)
	AudioManager.play_theme("meadow")
	var tween := create_tween()
	tween.tween_property(self, "dusk_alpha", 0.0, 0.6)
	_animate([["lean", 0.0, 0.2], ["squash", Vector2(0.92, 1.12), 0.25], ["squash", Vector2.ONE, 0.25]])
	_say("PET_WAKE")
	_burst(pet_point(Vector2(anchor[0], anchor[1])), "star", 6)
	if tool == "sleep":
		tool = ""
		hint.text = LocalizationManager.text(HINT_OF[""])
		_refresh_tools()
	_store()

func _update_sleep(delta: float) -> void:
	if not asleep:
		return
	sleep_time += delta
	PetState.give(state, "rest", delta / 3.0)
	zzz_wait -= delta
	if zzz_wait <= 0.0:
		zzz_wait = 1.4
		_burst(pet_point(Vector2(anchor[0] + 0.18, anchor[1])), "zzz", 1)
		_refresh_tools()

# ---------------------------------------------------------------- what the friend would like

func _lowest_need() -> String:
	var lowest := ""
	var level := 2.5
	for id: String in NEED_OF:
		if float(state[NEED_OF[id]]) < level:
			level = float(state[NEED_OF[id]])
			lowest = id
	return lowest

func _check_thought(now := false) -> void:
	if not tool.is_empty() or asleep:
		thought = ""
		return
	if now or idle > 6.0:
		thought = _lowest_need()

func _update_thought() -> void:
	if not thought.is_empty() and float(state[NEED_OF[thought]]) >= 2.5:
		thought = ""
	if thought.is_empty() and idle > 6.0:
		_check_thought()
	elif not tool.is_empty():
		thought = ""

func _thought_point() -> Vector2:
	return pet_point(Vector2(anchor[0] + 0.42, anchor[1] - 0.02))

# ---------------------------------------------------------------- particles

func _burst(at: Vector2, kind: String, count: int) -> void:
	for i: int in range(count):
		var speed := Vector2(rng.randf_range(-90, 90), rng.randf_range(-170, -60))
		if kind == "crumb":
			speed = Vector2(rng.randf_range(-140, 140), rng.randf_range(-120, 20))
		elif kind == "drop":
			speed = Vector2(rng.randf_range(-160, 160), rng.randf_range(-60, 120))
		elif kind == "zzz":
			speed = Vector2(26, -46)
		particles.append({"kind": kind, "at": at + Vector2(rng.randf_range(-16, 16), rng.randf_range(-10, 10)), "speed": speed, "life": 1.3 if kind != "zzz" else 2.4, "spin": rng.randf_range(-1, 1)})

func _update_particles(delta: float) -> void:
	for item: Dictionary in particles:
		item.life -= delta
		item.at += item.speed * delta
		if item.kind in ["crumb", "drop"]:
			item.speed.y += 520 * delta
	particles = particles.filter(func(item: Dictionary) -> bool: return item.life > 0)

# ---------------------------------------------------------------- drawing

func _draw_world() -> void:
	world.draw_style_box(UiKit.panel(Color(1, 0.99, 0.94, 0.55), 40, 0), Rect2(Vector2.ZERO, WORLD))
	world.draw_set_transform(Vector2(WORLD.x * 0.5, GROUND_Y - 6), 0, Vector2(1, 0.16))
	world.draw_circle(Vector2.ZERO, 520, Color("bcd9a4"))
	world.draw_set_transform(Vector2(pet_x, GROUND_Y - 4), 0, Vector2(1, 0.22))
	world.draw_circle(Vector2.ZERO, 150 - hop * 0.6, Color(0.27, 0.36, 0.25, 0.18))
	world.draw_set_transform_matrix(Transform2D.IDENTITY)
	match tool:
		"food":
			world.draw_style_box(UiKit.panel(Color("fbe3c6"), 34, 0), Rect2(72, 216, 282, 280))
			for index: int in range(menu.size()):
				if not eaten[index] and not (held == "food" and held_index == index):
					_draw_art(world, PetState.food_art(menu[index]), food_points[index], 96)
		"dress":
			world.draw_style_box(UiKit.panel(Color("f9dbe6"), 34, 0), Rect2(72, 70, 282, 426))
			var items: Array = PetState.WEAR.keys()
			for index: int in range(items.size()):
				if (state.outfit as Array).has(items[index]):
					world.draw_circle(WEAR_SLOTS[index], 52, Color(1, 1, 1, 0.75))
				if not (held == "wear" and held_index == index):
					_draw_art(world, PetState.art(items[index]), wear_points[index], 92)

func _draw_body() -> void:
	for spot: Vector2 in mud:
		body_layer.draw_circle(spot * PET_BOX, 15, Color(0.48, 0.34, 0.22, 0.8))
		body_layer.draw_circle(spot * PET_BOX + Vector2(12, 6), 9, Color(0.48, 0.34, 0.22, 0.8))
	for item: Variant in state.get("outfit", []):
		var rect := _wear_rect(item)
		body_layer.draw_texture_rect(UiKit.trimmed(PetState.art(item)), rect, false)
	for index: int in range(foam.size()):
		var center: Vector2 = foam[index] * PET_BOX
		var radius := 12.0 + float(index % 4) * 4.0
		body_layer.draw_circle(center, radius + 2, Color(0.62, 0.78, 0.86, 0.9))
		body_layer.draw_circle(center, radius, Color(1, 1, 1, 0.95))
		body_layer.draw_circle(center + Vector2(-radius * 0.35, -radius * 0.35), radius * 0.25, Color("dff4fb"))

func _draw_effects() -> void:
	if dusk_alpha > 0.01:
		effects.draw_style_box(UiKit.panel(Color(0.12, 0.15, 0.32, dusk_alpha), 40, 0), Rect2(Vector2.ZERO, WORLD))
	if asleep or dusk_alpha > 0.05:
		for index: int in range(14):
			var point := Vector2(fmod(index * 173.0, WORLD.x - 80) + 40, fmod(index * 97.0, 220.0) + 20)
			var glow := (sin(breath * 1.6 + index) + 1) * 0.5
			effects.draw_circle(point, 3 + glow * 3, Color(1, 0.95, 0.7, dusk_alpha * 1.8 * (0.5 + glow * 0.5)))
	match tool:
		"bath":
			_draw_art(effects, PetState.art("sponge"), sponge_point, 120, rinsing)
			_draw_art(effects, PetState.art("shower"), shower_point, 120, not rinsing)
			if held == "shower":
				for i: int in range(6):
					var x := shower_point.x - 30 + i * 12
					effects.draw_line(Vector2(x, shower_point.y + 40), Vector2(x - 6, shower_point.y + 120), Color(0.41, 0.74, 0.85, 0.6), 4)
		"ball":
			_draw_art(effects, PetState.art("ball"), ball, BALL_RADIUS * 2)
	if held == "food" and held_index >= 0:
		_draw_art(effects, PetState.food_art(menu[held_index]), food_points[held_index], 110)
	if held == "wear" and held_index >= 0:
		_draw_art(effects, PetState.art(PetState.WEAR.keys()[held_index]), wear_points[held_index], 110)
	if not thought.is_empty():
		var point := _thought_point()
		var pulse := 1.0 + sin(breath * 2.0) * 0.05
		effects.draw_circle(point + Vector2(-58, 70), 9, Color(1, 1, 1, 0.92))
		effects.draw_circle(point + Vector2(-36, 46), 14, Color(1, 1, 1, 0.92))
		effects.draw_circle(point, 54 * pulse, Color(1, 1, 1, 0.95))
		effects.draw_arc(point, 54 * pulse, 0, TAU, 40, Color("c9b9a2"), 3, true)
		_draw_art(effects, PetState.art(_tool_art(thought)), point, 70)
	for item: Dictionary in particles:
		var fade := clampf(item.life / 0.6, 0, 1)
		match item.kind:
			"heart":
				_draw_art(effects, "res://assets/objects/shapes/heart.svg", item.at, 34, false, fade)
			"star":
				_draw_art(effects, "res://assets/ui/star.svg", item.at, 26, false, fade)
			"note":
				_draw_art(effects, "res://assets/ui/star.svg", item.at, 20, false, fade)
			"crumb":
				effects.draw_circle(item.at, 5, Color(0.86, 0.62, 0.36, fade))
			"drop":
				effects.draw_circle(item.at, 6, Color(0.41, 0.74, 0.85, fade))
			"zzz":
				var font := ThemeDB.fallback_font
				effects.draw_string(font, item.at, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 + (2.4 - item.life) * 10), Color(1, 1, 1, fade))

func _tool_art(id: String) -> String:
	for item: Array in TOOLS:
		if item[0] == id:
			return item[1]
	return "tool_food"

func _draw_art(layer: CanvasItem, path: String, center: Vector2, side: float, dim := false, alpha := 1.0) -> void:
	var texture := UiKit.trimmed(path)
	if texture == null:
		return
	var aspect := texture.get_size()
	var fit := side / maxf(aspect.x, aspect.y)
	var dimensions := aspect * fit
	layer.draw_texture_rect(texture, Rect2(center - dimensions * 0.5, dimensions), false, Color(1, 1, 1, (0.45 if dim else 1.0) * alpha))

# ---------------------------------------------------------------- guide and pause

func _idle_target() -> Vector2:
	match tool:
		"food":
			for index: int in range(menu.size()):
				if not eaten[index]:
					return food_points[index]
		"bath":
			return shower_point if rinsing else sponge_point
		"ball":
			return ball if ball_state == "rest" else Vector2.ZERO
		"dress":
			return WEAR_SLOTS[0]
		"sleep":
			return SUN_POINT
	return Vector2.ZERO

func get_idle_action() -> Dictionary:
	if paused:
		return {}
	var target := _idle_target() if not tool.is_empty() else pet_point(Vector2(anchor[0], 0.55))
	if not thought.is_empty():
		target = _thought_point()
	if target == Vector2.ZERO:
		return {}
	return {"from": world.get_global_transform_with_canvas() * target}

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		_cancel_hold()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_hold()
	elif what == NOTIFICATION_EXIT_TREE:
		if asleep:
			AudioManager.set_resting(false)
		if not state.is_empty():
			PetState.store(companion, state)

func _cancel_hold() -> void:
	match held:
		"food":
			_return_food(held_index)
		"sponge":
			sponge_point = SPONGE_HOME
		"shower":
			shower_point = SHOWER_HOME
		"ball":
			ball_state = "rest"
		"wear":
			_layout_wear()
	held = ""
	held_index = -1
