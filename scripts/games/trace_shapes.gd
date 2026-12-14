extends Control
# "Trace the shapes": pre-writing shapes from straight lines to spirals, using the letter tracing board.

var tracing := SymbolTracing.new()

func _ready() -> void:
	var column := UiKit.column(4)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UiKit.title("TRACE_SHAPES_TITLE")
	column.add_child(title)
	tracing.name = "SymbolTracing"
	tracing.mode = "shapes"
	tracing.fixed_mode = "shapes"
	tracing.show_mode_switch = false
	tracing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tracing)

func set_overlay_paused(value: bool) -> void:
	tracing.set_overlay_paused(value)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		tracing.set_focus_paused(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		tracing.set_focus_paused(false)

func get_idle_action() -> Dictionary:
	return tracing.get_idle_action()
