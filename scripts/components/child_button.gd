class_name ChildButton
extends Button

var press_tween: Tween

func _ready() -> void:
	button_down.connect(_animate.bind(0.93))
	button_up.connect(_animate.bind(1.0))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5
	pressed.connect(func() -> void: AudioManager.play_sfx("tap"))

func _animate(amount: float) -> void:
	if press_tween != null:
		press_tween.kill()
	if SettingsManager.values.reduced_motion:
		scale = Vector2.ONE
		return
	press_tween = create_tween()
	# Press in quickly; spring back with a small bounce so every tap feels answered.
	if amount < 1.0:
		press_tween.tween_property(self, "scale", Vector2.ONE * amount, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		press_tween.tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
