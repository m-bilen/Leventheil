extends Node


const PATH = "user://settings.cfg"

var music_volume = 0.8
var sfx_volume = 0.8
var fullscreen = false
var base_db = {}


func _ready() -> void:
	for bus in ["Music", "SFX"]:
		base_db[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
	var cfg = ConfigFile.new()
	if cfg.load(PATH) == OK:
		music_volume = cfg.get_value("audio", "music", music_volume)
		sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
		fullscreen = cfg.get_value("display", "fullscreen", fullscreen)
	apply_audio()
	if not OS.has_feature("web"):
		apply_display()


func apply_audio() -> void:
	set_bus("Music", music_volume)
	set_bus("SFX", sfx_volume)


func apply_display() -> void:
	var mode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func set_bus(bus: String, value: float) -> void:
	var index = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, base_db[bus] + linear_to_db(value))


func save() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(PATH)
