class_name PetToolButton
extends Button
# A round picture button for the pet corner. The ring around it fills with what the friend
# has had: a full ring means "all good", a short one means "I'd like that".

var icon_texture: Texture2D
var active := false
var level := -1.0

func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(112, 112)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button_down.connect(func() -> void: scale = Vector2.ONE * 0.94)
	button_up.connect(func() -> void: scale = Vector2.ONE)
	resized.connect(func() -> void: pivot_offset = size * 0.5)

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 4
	draw_circle(center + Vector2(0, 4), radius, Color(0.2, 0.32, 0.27, 0.16))
	draw_circle(center, radius, UiKit.MINT if active else Color("fffdf7"))
	if level >= 0.0:
		draw_arc(center, radius - 5, 0, TAU, 48, Color(0.85, 0.82, 0.74, 0.6), 8, true)
		var tint := Color("7bbf8a") if level >= 0.6 else Color("f2b45a")
		draw_arc(center, radius - 5, -PI * 0.5, -PI * 0.5 + TAU * clampf(level, 0.02, 1.0), 48, tint, 8, true)
	if active:
		draw_arc(center, radius, 0, TAU, 56, UiKit.GREEN, 4, true)
	if icon_texture != null:
		var side := radius * 1.25
		var aspect := icon_texture.get_size()
		var dimensions := aspect * (side / maxf(aspect.x, aspect.y))
		draw_texture_rect(icon_texture, Rect2(center - dimensions * 0.5, dimensions), false)
