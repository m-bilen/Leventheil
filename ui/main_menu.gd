extends CanvasLayer

@onready var play_button: Button = $Menu/Play
@onready var quit_button: Button = $Menu/Quit
@onready var menu: VBoxContainer = $Menu
@onready var settings_button: Button = $Menu/Settings
@onready var settings: VBoxContainer = $SettingsPanel

func _ready() -> void:
	visible = GameState.in_menu
	play_button.pressed.connect(_on_play)
	quit_button.pressed.connect(get_tree().quit)
	settings_button.pressed.connect(_on_settings)
	settings.closed.connect(_on_settings_closed)
	if visible:
		play_button.grab_focus()
		Audio.fade_music(Audio.MENU_DB, 3.0)

func _on_play() -> void:
	GameState.in_menu = false
	GameState.reset_run()
	hide()
	Events.game_started.emit()

func _on_settings() -> void:
	menu.hide()
	settings.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()
