extends Control

const DUCK := preload("res://assets/objects/animals/duck.svg")
const HAND := preload("res://assets/objects/body_parts/hand.svg")
const NO_POINTER := -2
const POND_CENTER := Vector2(0.50, 0.62)
const POND_RADII := Vector2(0.45, 0.32)

var duck := Vector2(0.65, 0.64)
var target := duck
var pointer := NO_POINTER
var idle := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var call_duck := UiKit.button("WONDER_CALL", func() -> void: aim(Vector2(0.76, 0.71)), UiKit.CREAM)
	call_duck.name = "CallDuck"
	add_child(call_duck)
	call_duck.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	call_duck.position -= Vector2(14, 14)

func _process(delta: float) -> void:
	idle += delta
	duck = target if SettingsManager.values.reduced_motion else duck.lerp(target, 1.0 - exp(-delta * 16.0))
	queue_redraw()

func aim(point: Vector2) -> void:
	var water := (point - POND_CENTER) / POND_RADII
	target = POND_CENTER + water.limit_length(0.86) * POND_RADII
	idle = 0.0
	queue_redraw()

func begin(id: int, point: Vector2) -> void:
	if pointer != NO_POINTER or size.x <= 0 or size.y <= 0:
		return
	var normalized := point / size
	if ((normalized - POND_CENTER) / POND_RADII).length() > 1.08:
		return
	pointer = id
	aim(normalized)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		begin(event.index, event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		begin(-1, event.position)
	else:
		return
	if pointer != NO_POINTER:
		accept_event()

func _input(event: InputEvent) -> void:
	if pointer == NO_POINTER:
		return
	if event is InputEventScreenDrag and event.index == pointer or event is InputEventMouseMotion and pointer == -1:
		aim(make_input_local(event).position / size)
	elif event is InputEventScreenTouch and event.index == pointer and not event.pressed or event is InputEventMouseButton and pointer == -1 and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		pointer = NO_POINTER

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		pointer = NO_POINTER

func _draw() -> void:
	draw_style_box(UiKit.panel(Color("c7e7ac"), 36, 0), Rect2(Vector2.ZERO, size))
	draw_circle(size * Vector2(0.87, 0.15), size.y * 0.12, Color("ffe69a"), true, -1, true)
	var center := size * POND_CENTER
	var radii := size * POND_RADII
	draw_ellipse(center, radii.x + 9, radii.y + 8, Color("a2dcb8"))
	draw_ellipse(center, radii.x, radii.y, Color("7ed2e0"))
	for i: int in range(3):
		var ripple := 20.0 + 12 * i
		draw_ellipse(target * size, ripple, ripple * 0.40, Color(1, 1, 1, 0.74 - i * 0.17), false, 3, true)
	var side := minf(size.x * 0.23, size.y * 0.46)
	var point := duck * size
	draw_ellipse(point, side * 0.32, side * 0.06, Color("54a9bd"))
	draw_texture_rect(DUCK, Rect2(point - Vector2(side * 0.5, side * 0.85), Vector2.ONE * side), false)
	if idle >= 10.0 and pointer == NO_POINTER:
		var progress := 0.0 if SettingsManager.values.reduced_motion else sin((idle - 10.0) * 3.4)
		var hand := size * Vector2(0.40 + progress * 0.065, 0.66)
		draw_circle(hand, 23, Color("fff3d7"), true, -1, true)
		draw_texture_rect(HAND, Rect2(hand - Vector2(19, 19), Vector2(38, 38)), false)
		var font := ThemeDB.fallback_font
		var words := LocalizationManager.text("WONDER_SWIM")
		draw_string(font, Vector2(0, size.y * 0.19), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, UiKit.INK)
