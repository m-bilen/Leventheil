extends CanvasLayer

@onready var overlay: ColorRect = $Overlay
@onready var resume_button: Button = $Menu/Resume
@onready var restart_button: Button = $Menu/Restart
@onready var quit_button: Button = $Menu/Quit
@onready var menu: VBoxContainer = $Menu
@onready var settings_button: Button = $Menu/Settings
@onready var settings: VBoxContainer = $SettingsPanel

var player_dead = false

func _ready() -> void:
	visible = false
	overlay.material.set_shader_parameter("gray", 0.7)
	overlay.material.set_shader_parameter("dark", 0.5)
	resume_button.pressed.connect(toggle)
	restart_button.pressed.connect(_on_restart)
	quit_button.pressed.connect(_on_quit)
	Events.player_died.connect(_on_player_died)
	settings_button.pressed.connect(_on_settings)
	settings.closed.connect(_on_settings_closed)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or player_dead or GameState.in_menu:
		return
	if settings.visible:
		settings.close()
	else:
		toggle()
	get_viewport().set_input_as_handled()

func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		resume_button.grab_focus()

func _on_restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

func _on_player_died(_brutal: bool) -> void:
	player_dead = true

func _on_quit() -> void:
	GameState.in_menu = true
	GameState.current_wave = 0
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

func _on_settings() -> void:
	menu.hide()
	settings.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()
