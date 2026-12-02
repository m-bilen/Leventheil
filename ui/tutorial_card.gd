extends CanvasLayer

const INPUT_GRACE = 0.6

@onready var text: Label = $Panel/Text

var can_close = false


func _ready() -> void:
	hide()


func show_card(lines: Array) -> void:
	text.text = "\n\n".join(lines)
	show()
	get_tree().paused = true
	can_close = false
	await get_tree().create_timer(INPUT_GRACE, true, false, true).timeout
	can_close = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not can_close:
		return
	if event.is_pressed() and not event.is_echo():
		hide()
		get_tree().paused = false
		get_viewport().set_input_as_handled()
