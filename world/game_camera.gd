@tool
extends Camera3D
@export var target: Node3D
@export var menu_camera: Camera3D
const FOLLOW_SPEED = 5.0
const FOCUS_FOV_DROP = 25.0
const ZOOM_IN_TIME = 0.12
const ZOOM_OUT_TIME = 0.35
const INTRO_TIME = 2.5
const OUTRO_TIME = 6.0
const OUTRO_OFFSET = Vector3(0, 9, 11)

@export_range(20.0, 85.0) var pitch_deg := 55.0:
	set(value):
		pitch_deg = value
		update_framing()
@export var distance := 11.0:
	set(value):
		distance = value
		update_framing()
@export var look_height := 1.0:
	set(value):
		look_height = value
		update_framing()

var outro_from: Transform3D
var outro_to: Transform3D
var outro_t = -1.0
var base_basis: Basis
var intro_from: Transform3D
var intro_t = 1.0
var fov_tween: Tween
var base_fov = 75.0
var shake_amount = 0.0
var offset = Vector3.ZERO
var follow_position = Vector3.ZERO
var focus_point = Vector3.ZERO
var is_focusing = false




func _ready() -> void:
	update_framing()
	global_basis = base_basis
	if Engine.is_editor_hint():
		return
	base_fov = fov
	follow_position = global_position
	Events.camera_shake_requested.connect(shake)
	Events.camera_focus_requested.connect(focus_zoom)
	Events.game_started.connect(start_intro)
	Events.game_won.connect(start_outro)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if target:
			global_transform = Transform3D(base_basis, target.global_position + offset)
		return
	if outro_t >= 0.0:
		outro_t = min(outro_t + delta / OUTRO_TIME, 1.0)
		global_transform = outro_from.interpolate_with(outro_to, smoothstep(0.0, 1.0, outro_t))
		return
	if GameState.in_menu:
		var t = Time.get_ticks_msec() / 1000.0
		var sway = Vector3(sin(t * 0.3) * 0.08, sin(t * 0.47) * 0.05, 0.0)
		global_transform = menu_camera.global_transform.translated_local(sway)
		return
	var anchor = focus_point if is_focusing else target.get_global_transform_interpolated().origin
	var step = delta
	if is_focusing:
		step = delta / Engine.time_scale
	follow_position = follow_position.lerp(anchor + offset, FOLLOW_SPEED * step)

	var shake_offset = Vector3.ZERO
	if shake_amount > 0.0:
		shake_amount -= delta * 5.0
		shake_offset = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake_amount
	global_position = follow_position + shake_offset
	global_basis = base_basis
	if intro_t < 1.0:
		intro_t = min(intro_t + delta / INTRO_TIME, 1.0)
		var to = Transform3D(base_basis, global_position)
		global_transform = intro_from.interpolate_with(to, smoothstep(0.0, 1.0, intro_t))

func shake(amount: float) -> void:
	shake_amount = max(shake_amount,amount)

func focus_zoom(point: Vector3, duration: float) -> void:
	focus_point = point
	is_focusing = true
	tween_fov(base_fov - FOCUS_FOV_DROP, ZOOM_IN_TIME)
	await get_tree().create_timer(duration, true, false, true).timeout
	is_focusing = false
	tween_fov(base_fov, ZOOM_OUT_TIME)

func tween_fov(target_fov: float, time: float) -> void:
	if fov_tween:
		fov_tween.kill()
	fov_tween = create_tween()
	fov_tween.set_ignore_time_scale(true)
	fov_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fov_tween.tween_property(self, "fov", target_fov, time)

func start_intro() -> void:
	intro_from = global_transform
	intro_t = 0.0
	follow_position = target.global_position + offset

func start_outro() -> void:
	var center = target.global_position
	outro_from = global_transform
	outro_to = Transform3D(Basis(), center + OUTRO_OFFSET).looking_at(center)
	outro_t = 0.0

func update_framing() -> void:
	var p = deg_to_rad(pitch_deg)
	offset = Vector3(0.0, sin(p), cos(p)) * distance + Vector3.UP * look_height
	base_basis = Basis(Vector3.RIGHT, -p)
