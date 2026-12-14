extends Control
# My stickers: every activity's sticker, collected ones in colour. Tapping one says its name.

var grid := GridContainer.new()

func _ready() -> void:
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading := UiKit.row(16)
	column.add_child(heading)
	heading.add_child(UiKit.title("STICKERS_TITLE"))
	var tally := StickerBook.count_in("all")
	var count := UiKit.label("", 24, UiKit.MUTED)
	count.name = "StickerCount"
	count.text = "%d / %d" % [tally.x, tally.y]
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(UiKit.hint("STICKERS_HINT"))
	heading.add_child(count)
	var friend: Dictionary = ProgressManager.document.get("friend", {})
	if str(friend.get("animal", "")) in ["cat", "dog", "rabbit", "bear", "lion", "elephant", "duck", "pig", "sheep", "horse", "cow", "chicken"]:
		var buddy := TextureRect.new()
		buddy.name = "MyFriend"
		buddy.texture = UiKit.trimmed("res://assets/objects/animals/" + str(friend.animal) + ".svg")
		buddy.custom_minimum_size = Vector2(76, 76)
		buddy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		buddy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tints := [Color(1, 1, 1), Color(1, 0.82, 0.86), Color(0.82, 0.9, 1), Color(0.86, 1, 0.84), Color(1, 0.94, 0.72), Color(0.9, 0.84, 1)]
		buddy.modulate = tints[clampi(int(friend.get("tint", 0)), 0, tints.size() - 1)]
		heading.add_child(buddy)
	var scroll := TouchScroll.new()
	scroll.name = "StickerScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for entry: Dictionary in StickerBook.ITEMS:
		var have := ProgressManager.has_sticker(entry.id)
		var button := Button.new()
		button.name = "Sticker_" + str(entry.id)
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(170, 196)
		button.accessibility_name = LocalizationManager.text(entry.title)
		var stack := UiKit.column(4)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(stack)
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var disc := StickerBook.sticker(entry.id, 150, have)
		disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(disc)
		var name_label := UiKit.label(entry.title if have else "", 17, UiKit.GREEN)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(name_label)
		button.pressed.connect(_tap.bind(str(entry.id), have, disc))
		grid.add_child(button)

func _tap(id: String, have: bool, disc: Control) -> void:
	if have:
		AudioManager.play_sfx("sticker")
		AudioManager.say(StickerBook.item(id).title)
		if not SettingsManager.values.reduced_motion:
			disc.pivot_offset = disc.size * 0.5
			var bounce := create_tween()
			bounce.tween_property(disc, "scale", Vector2.ONE * 1.12, 0.12)
			bounce.tween_property(disc, "scale", Vector2.ONE, 0.2)
	else:
		AudioManager.play_sfx("bubble")
		AudioManager.say("STICKERS_LOCKED")
