extends CanvasLayer

const GRAY_TIME = 1.2
const FADE_TIME = 1.0
const BRUTAL_PAUSE = 0.8

@onready var overlay: ColorRect = $Overlay
@onready var label: Label = $Label

var can_restart = false

func _ready() -> void:
	visible = false
	overlay.material.set_shader_parameter("gray", 0.0)
	overlay.material.set_shader_parameter("dark", 0.0)
	label.visible = false
	Events.player_died.connect(_on_player_died)

func _on_player_died(brutal: bool) -> void:
	visible = true
	var mat: ShaderMaterial = overlay.material
	var tween = create_tween().set_ignore_time_scale(true)
	if brutal:
		mat.set_shader_parameter("dark", 1.0)
		tween.tween_interval(BRUTAL_PAUSE)
	else:
		tween.tween_property(mat, "shader_parameter/gray", 1.0, GRAY_TIME)
		tween.tween_property(mat, "shader_parameter/dark", 1.0, FADE_TIME)
	tween.tween_callback(show_prompt)

func show_prompt() -> void:
	label.visible = true
	can_restart = true

func _unhandled_input(event: InputEvent) -> void:
	if can_restart and event.is_pressed() and not event.is_echo():
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
