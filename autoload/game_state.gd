extends Node
const TRAINING_WAVES = 4
var in_menu = true
var current_wave = 0
var run_time = 0.0
var deaths = 0
var parries = 0
var seen_hints = []

func _ready() -> void:
	Events.parry_landed.connect(_on_parry_landed)

func reset_run() -> void:
	run_time = 0.0
	deaths = 0
	parries = 0
	seen_hints.clear()

func _on_parry_landed(_point: Vector3) -> void:
	parries += 1
