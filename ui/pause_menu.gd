extends CanvasLayer

@onready var overlay: ColorRect = $Overlay
@onready var resume_button: Button = $Menu/Resume
@onready var restart_button: Button = $Menu/Restart
@onready var quit_button: Button = $Menu/Quit

var player_dead = false

func _ready() -> void:
	visible = false
	overlay.material.set_shader_parameter("gray", 0.7)
	overlay.material.set_shader_parameter("dark", 0.5)
	resume_button.pressed.connect(toggle)
	restart_button.pressed.connect(_on_restart)
	quit_button.pressed.connect(_on_quit)
	Events.player_died.connect(_on_player_died)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not player_dead and not GameState.in_menu:
		toggle()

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
