extends Control

var safe := MarginContainer.new()
var column := UiKit.column(8)
var header := UiKit.row()
var slot := Control.new()
# In games the Back button, the friend and the grown-ups button float over the game's own title
# row, so a game gets one header line instead of two.
var float_layer := Control.new()
var header_floating := false
var current_view: Control
var modal: Control
var transition: Tween
var hold_button: ParentHoldButton
var suspended := false
var idle_guide := IdleGuide.new()
var companion_view: FoxieView
var guide_tween: Tween
var sticker_toast: Control
# Time played since the app opened (or since a parent allowed more play).
var session_seconds := 0.0
var resting_shown := false

func _ready() -> void:
	add_to_group("app_root")
	theme = UiKit.make_theme()
	var background := TextureRect.new()
	background.texture = preload("res://assets/backgrounds/meadow.svg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var season := SeasonLayer.new()
	add_child(season)
	season.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.add_child(column)
	column.add_child(header)
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(slot)
	float_layer.name = "HeaderLayer"
	float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(float_layer)
	get_viewport().size_changed.connect(_safe_layout)
	GameManager.route_changed.connect(_show_route)
	LocalizationManager.locale_changed.connect(func() -> void: call_deferred("_refresh_locale"))
	_safe_layout()
	Profiles.restore()
	if "--wonder-preview" in OS.get_cmdline_user_args() and GameManager.current_route != "wonder_preview":
		GameManager.navigate("wonder_preview")
	else:
		_show_route(GameManager.current_route)
	idle_guide.app = self
	add_child(idle_guide)
	ProgressManager.sticker_earned.connect(show_sticker)
	ProgressManager.level_changed.connect(show_level_up)
	ProgressManager.game_finished.connect(_on_game_finished)
	AudioManager.sfx_played.connect(_guide_reacts)

func _refresh_locale() -> void:
	# Read the route when rebuilding, so rapid navigation cannot restore an old screen.
	_show_route(GameManager.current_route)

func _safe_layout() -> void:
	var insets := Vector4(22, 16, 22, 16) if _compact_route(GameManager.current_route) else Vector4(36, 28, 36, 28)
	if OS.has_feature("android"):
		var area := DisplayServer.get_display_safe_area()
		var pixels := Vector2(get_window().size)
		if pixels.x > 0 and pixels.y > 0 and area.has_area():
			var ratio := get_viewport_rect().size / pixels
			insets = Vector4(maxf(28, area.position.x * ratio.x + 20), maxf(20, area.position.y * ratio.y + 16), maxf(28, (pixels.x - area.end.x) * ratio.x + 20), maxf(20, (pixels.y - area.end.y) * ratio.y + 16))
	for index: int in range(4):
		safe.add_theme_constant_override(["margin_left", "margin_top", "margin_right", "margin_bottom"][index], int(insets[index]))

func _compact_route(route: String) -> bool:
	# Everything entered from the activities screen shares the compact game header.
	return GameManager.games.has(route) or route in ["stickers", "daily"] or route in ["meadow", "world", "world_topic", "coloring_gallery", "number_coloring_gallery", "living_gallery"]

func _show_route(route: String) -> void:
	_safe_layout()
	var compact := _compact_route(route)
	idle_guide.reset()
	idle_guide.new_screen()
	_dock_header()
	close_modal()
	if transition != null:
		transition.kill()
	if is_instance_valid(current_view):
		slot.remove_child(current_view)
		current_view.queue_free()
	for child: Node in header.get_children():
		header.remove_child(child)
		child.queue_free()
	header.visible = route != "wonder_preview"
	if header.visible:
		if route == "home":
			var mark := TextureRect.new()
			mark.texture = preload("res://assets/ui/app_icon.svg")
			mark.custom_minimum_size = Vector2(64, 64)
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			header.add_child(mark)
			header.add_child(UiKit.label("WORDMARK", 25, UiKit.GREEN))
		else:
			var back := UiKit.compact_tool_button("BACK", _back, "back") if compact else UiKit.button("BACK", _back, UiKit.CREAM, "back")
			back.text = LocalizationManager.text("BACK")
			back.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			back.name = "BackButton"
			if compact:
				back.custom_minimum_size = Vector2(0, 64)
			header.add_child(back)
		var companion := FoxieView.new()
		companion.name = "TravelCompanion"
		companion.custom_minimum_size = Vector2(64, 64)
		header.add_child(companion)
		companion_view = companion
		header.add_child(WordTranslationCaption.new())
		if route not in ["settings", "gallery", "assessment_history"]:
			hold_button = ParentHoldButton.new()
			header.add_child(hold_button)
			if compact:
				hold_button.text = ""
				hold_button.accessibility_name = LocalizationManager.text("PARENT_SETTINGS_BUTTON")
				hold_button.custom_minimum_size = Vector2(48, 48)
				# A quiet grown-ups button: visible, but not something that calls a child to tap it.
				hold_button.modulate = Color(1, 1, 1, 0.6)
				for style: String in ["normal", "hover", "pressed"]:
					hold_button.add_theme_stylebox_override(style, UiKit.panel(UiKit.CREAM, 17, 7))
			hold_button.hold_completed.connect(open_parent_gate)
		else:
			header.add_child(UiKit.label("SETTINGS_TITLE", 28, UiKit.GREEN))
	current_view = (load(GameManager.scene_for_route(route)) as PackedScene).instantiate() as Control
	slot.add_child(current_view)
	current_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if current_view.has_signal("reset_requested"):
		current_view.connect("reset_requested", confirm_reset)
	if compact and header.visible:
		_float_header.call_deferred(current_view)
	if not SettingsManager.values.reduced_motion:
		current_view.modulate.a = 0
		transition = create_tween()
		transition.tween_property(current_view, "modulate:a", 1.0, 0.18)

# Puts the app header back above the screen (before a new screen is built).
func _dock_header() -> void:
	if header_floating:
		float_layer.remove_child(header)
		column.add_child(header)
		column.move_child(header, 0)
	header_floating = false
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	header.offset_top = 0

# Lays the header over the game's title row when that row starts the screen; the row gets room
# on both sides for Back, the friend and the grown-ups button.
func _float_header(view: Control) -> void:
	await get_tree().process_frame
	if view != current_view or not is_instance_valid(view) or header_floating:
		return
	var title := view.find_child("ScreenTitle", true, false) as Control
	var row := title.get_parent() as HBoxContainer if title != null else null
	if row == null or row.get_global_rect().position.y - view.get_global_rect().position.y > 30:
		return
	var back := header.find_child("BackButton", false, false) as Control
	if back == null:
		return
	# The translation caption already fills the middle of the header and lets touches through,
	# so Back and the friend stay on the left and the grown-ups button on the right.
	column.remove_child(header)
	float_layer.add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_floating = true
	var separation := row.get_theme_constant("separation")
	var left := Control.new()
	left.name = "HeaderRoomLeft"
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	row.move_child(left, 0)
	var right := Control.new()
	right.name = "HeaderRoomRight"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right)
	await get_tree().process_frame
	if not is_instance_valid(row) or not is_instance_valid(back):
		return
	left.custom_minimum_size.x = back.size.x + 64 + header.get_theme_constant("separation") * 2 - separation + 4
	var corner := hold_button.size.x if is_instance_valid(hold_button) else 0.0
	right.custom_minimum_size.x = corner + header.get_theme_constant("separation") - separation + 4
	await get_tree().process_frame
	if is_instance_valid(row):
		header.offset_top = maxf(0.0, (row.size.y - header.size.y) * 0.5)

# The travelling companion cheers for right answers and encourages after a miss.
func _guide_reacts(id: String) -> void:
	if not is_instance_valid(companion_view):
		return
	var cheer := id in ["correct", "confetti", "sticker", "star2", "star3"]
	var comfort := id == "try"
	if not cheer and not comfort:
		return
	companion_view.set_state("celebrating" if cheer else "encouraging")
	if guide_tween != null:
		guide_tween.kill()
	guide_tween = create_tween()
	if not SettingsManager.values.reduced_motion:
		var portrait := companion_view.portrait
		portrait.pivot_offset = companion_view.size * 0.5
		guide_tween.tween_property(portrait, "position:y", -10.0 if cheer else 0.0, 0.14).set_trans(Tween.TRANS_SINE)
		guide_tween.tween_property(portrait, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE)
	guide_tween.tween_interval(1.4)
	guide_tween.tween_callback(func() -> void:
		if is_instance_valid(companion_view):
			companion_view.set_state("idle"))

# A new sticker slides in at the top, then the album keeps it.
func show_sticker(game_id: String) -> void:
	if StickerBook.item(game_id).is_empty():
		return
	if is_instance_valid(sticker_toast):
		sticker_toast.queue_free()
	var toast := UiKit.card(Color("fffdf0"))
	toast.name = "StickerToast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 50
	var row := UiKit.row(16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(row)
	row.add_child(StickerBook.sticker(game_id, 96, true))
	var words := UiKit.label("STICKER_NEW", 30, UiKit.GREEN)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	add_child(toast)
	sticker_toast = toast
	toast.reset_size()
	var width := get_viewport_rect().size.x
	toast.position = Vector2((width - toast.size.x) * 0.5, -toast.size.y - 10)
	AudioManager.play_sfx("sticker")
	AudioManager.say_after("STICKER_NEW")
	var motion := create_tween()
	motion.tween_property(toast, "position:y", 18.0, 0.01 if SettingsManager.values.reduced_motion else 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_interval(2.6)
	motion.tween_property(toast, "modulate:a", 0.0, 0.3)
	motion.tween_callback(toast.queue_free)

# A finished game ticks its stop on today's path; opened from the path, it leads back there.
func _on_game_finished(game_id: String) -> void:
	var closed := DailyPlan.finish(game_id)
	if not closed or GameManager.daily_stop != game_id:
		return
	await get_tree().create_timer(3.0).timeout
	if GameManager.current_route == game_id and GameManager.daily_stop == game_id and not is_instance_valid(modal):
		GameManager.navigate("daily")

# A skill went up: a bigger moment than a sticker, so the child notices they grew.
func show_level_up(skill: String, level: int, up: bool) -> void:
	if not up:
		return
	# Let the game say its own closing line first; the level news follows it.
	await get_tree().create_timer(0.3).timeout
	var toast := UiKit.card(Color("fff6d8"))
	toast.name = "LevelUpToast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 51
	var row := UiKit.row(16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(row)
	var stars := UiKit.label("", 40, Color("e0a43c"))
	stars.text = "★".repeat(level)
	row.add_child(stars)
	var words := UiKit.label("LEVEL_UP_" + skill.to_upper(), 30, UiKit.GREEN)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	add_child(toast)
	toast.reset_size()
	var width := get_viewport_rect().size.x
	toast.position = Vector2((width - toast.size.x) * 0.5, -toast.size.y - 10)
	AudioManager.play_sfx("confetti")
	AudioManager.say_after("LEVEL_UP_" + skill.to_upper())
	AudioManager.say_after("LEVEL_UP_MORE")
	var motion := create_tween()
	motion.tween_property(toast, "position:y", 120.0, 0.01 if SettingsManager.values.reduced_motion else 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_interval(3.4)
	motion.tween_property(toast, "modulate:a", 0.0, 0.3)
	motion.tween_callback(toast.queue_free)

func _process(delta: float) -> void:
	if suspended or GameManager.current_route in ["settings", "gallery", "assessment_history"]:
		return
	ProgressManager.add_play_time(delta)
	session_seconds += delta
	var limit := int(SettingsManager.values.get("session_minutes", 0))
	if limit > 0 and not resting_shown and session_seconds >= limit * 60.0:
		show_rest()

# A soft end of playing: the friend falls asleep with a lullaby; only a grown-up can continue.
func show_rest() -> void:
	resting_shown = true
	close_modal()
	ProgressManager.flush_play_time()
	if is_instance_valid(current_view) and current_view.has_method("set_overlay_paused"):
		current_view.set_overlay_paused(true)
	AudioManager.stop_voice()
	AudioManager.play_theme("lullaby")
	modal = Control.new()
	modal.name = "RestScreen"
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.16, 0.22, 0.32, 0.78)
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := UiKit.column(22)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(content)
	var sleeper := TextureRect.new()
	sleeper.name = "RestFriend"
	sleeper.texture = UiKit.trimmed(CompanionCatalog.resting_art(SettingsManager.values.companion))
	sleeper.custom_minimum_size = Vector2(320, 280)
	sleeper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sleeper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(sleeper)
	var words := UiKit.label("REST_TIME", 40, Color("fff8ec"))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(words)
	var more := ParentHoldButton.new()
	more.name = "RestContinue"
	more.text = LocalizationManager.text("REST_PARENT")
	more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	more.hold_completed.connect(end_rest)
	content.add_child(more)
	AudioManager.say("REST_TIME")

func end_rest() -> void:
	session_seconds = 0.0
	resting_shown = false
	close_modal()
	AudioManager.play_theme(GameManager.theme_for_route(GameManager.current_route))

func open_parent_gate() -> void:
	if is_instance_valid(modal):
		return
	AudioManager.stop_voice()
	if is_instance_valid(current_view) and current_view.has_method("set_overlay_paused"):
		current_view.set_overlay_paused(true)
	var gate := ParentGate.new()
	modal = gate
	add_child(gate)
	gate.dismissed.connect(close_modal)
	gate.unlocked.connect(func() -> void:
		GameManager.parents_unlocked = true
		GameManager.navigate("settings")
	)

func close_modal() -> void:
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
		if is_instance_valid(current_view) and current_view.has_method("set_overlay_paused"):
			current_view.set_overlay_paused(false)
	modal = null

func confirm_reset() -> void:
	_show_confirmation("RESET_TITLE", "RESET_HINT", "RESET_CONFIRM", func() -> void:
		ProgressManager.reset_progress()
		_show_route("settings")
	)

func _show_confirmation(title: String, hint: String, confirm: String, action: Callable) -> void:
	close_modal()
	modal = Control.new()
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.19, 0.16, 0.4)
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(620, 0)
	center.add_child(card)
	var content := UiKit.column(22)
	card.add_child(content)
	content.add_child(UiKit.label(title, 34))
	var description := UiKit.paragraph(hint)
	description.custom_minimum_size.x = 550
	content.add_child(description)
	content.add_child(UiKit.button(confirm, func() -> void: close_modal(); action.call(), UiKit.CORAL))
	content.add_child(UiKit.button("KEEP_PLAYING" if confirm == "EXIT" else "CANCEL", close_modal, UiKit.MINT))

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()

func _back() -> void:
	if is_instance_valid(modal):
		close_modal()
	elif is_instance_valid(current_view) and current_view.has_method("handle_back") and current_view.handle_back():
		return
	elif GameManager.current_route != "home":
		GameManager.go_back()
	else:
		_show_confirmation("EXIT_TITLE", "EXIT_HINT", "EXIT", _quit)

func _quit() -> void:
	if is_instance_valid(current_view) and current_view.has_method("_commit_volumes"):
		current_view._commit_volumes()
	SettingsManager.save()
	ProgressManager.save()
	await AudioManager.shutdown()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(hold_button):
			hold_button.cancel_hold()
		if not suspended:
			suspended = true
			if is_instance_valid(current_view) and current_view.has_method("_commit_volumes"):
				current_view._commit_volumes()
			AudioManager.suspend()
			SettingsManager.save()
			ProgressManager.save()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if suspended:
			suspended = false
			AudioManager.resume()
