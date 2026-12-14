class_name ActivityFinish
extends HBoxContainer

func _init(replay: Callable, next_activity: Callable) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	var again := UiKit.button("ANIMALS_REPLAY", replay, UiKit.CREAM, "replay")
	again.name = "FinishReplay"
	add_child(again)
	var onward := UiKit.button("ACTIVITY_NEXT", next_activity, UiKit.MINT, "next")
	onward.name = "FinishNext"
	add_child(onward)
	var gallery := UiKit.button("GAME_COLLECTION", GameManager.open_new_activities, UiKit.CREAM, "gallery")
	gallery.name = "FinishGallery"
	add_child(gallery)
	hide()
