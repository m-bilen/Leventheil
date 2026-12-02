extends VBoxContainer

signal closed

@onready var music_slider: HSlider = $Music/Slider
@onready var sfx_slider: HSlider = $Effects/Slider
@onready var fullscreen_toggle: CheckButton = $Fullscreen
@onready var back_button: Button = $Back


func _ready() -> void:
	hide()
	music_slider.value = Settings.music_volume
	sfx_slider.value = Settings.sfx_volume
	fullscreen_toggle.button_pressed = Settings.fullscreen
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	back_button.pressed.connect(close)


func open() -> void:
	show()
	music_slider.grab_focus()


func close() -> void:
	Settings.save()
	hide()
	closed.emit()


func _on_music_changed(value: float) -> void:
	Settings.music_volume = value
	Settings.apply_audio()


func _on_sfx_changed(value: float) -> void:
	Settings.sfx_volume = value
	Settings.apply_audio()


func _on_fullscreen_toggled(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply_display()
