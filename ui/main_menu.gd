extends CanvasLayer

@onready var play_button: Button = $Menu/Play
@onready var quit_button: Button = $Menu/Quit

func _ready() -> void:
	visible = GameState.in_menu
	play_button.pressed.connect(_on_play)
	quit_button.pressed.connect(get_tree().quit)
	if visible:
		play_button.grab_focus()
		Audio.fade_music(Audio.MENU_DB, 3.0)

func _on_play() -> void:
	GameState.in_menu = false
	GameState.reset_run()
	hide()
	Events.game_started.emit()
