extends CanvasLayer

const TEXT_DELAY = 3.0
const FADE_TIME = 2.5
const INPUT_GRACE = 1.5

@onready var overlay: ColorRect = $Overlay
@onready var content: VBoxContainer = $Content
@onready var stats: Label = $Content/Stats

var can_continue = false

func _ready() -> void:
	visible = false
	content.modulate.a = 0.0
	overlay.material.set_shader_parameter("gray", 0.0)
	overlay.material.set_shader_parameter("dark", 0.0)
	Events.game_won.connect(_on_game_won)

func _on_game_won() -> void:
	visible = true
	stats.text = "Time %s     Parries %d     Deaths %d" % [format_time(GameState.run_time), GameState.parries, GameState.deaths]
	var tween = create_tween()
	tween.tween_interval(TEXT_DELAY)
	tween.tween_property(overlay.material, "shader_parameter/dark", 0.6, FADE_TIME)
	tween.parallel().tween_property(content, "modulate:a", 1.0, FADE_TIME)
	tween.tween_interval(INPUT_GRACE)
	tween.tween_callback(enable_continue)

func enable_continue() -> void:
	can_continue = true

func format_time(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]

func _unhandled_input(event: InputEvent) -> void:
	if can_continue and event.is_pressed() and not event.is_echo():
		GameState.in_menu = true
		GameState.current_wave = 0
		get_tree().reload_current_scene()
