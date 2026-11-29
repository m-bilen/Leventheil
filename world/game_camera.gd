extends Camera3D
@export var target: Node3D
const FOLLOW_SPEED = 5.0
const FOCUS_FOV_DROP = 25.0
const ZOOM_IN_TIME = 0.12
const ZOOM_OUT_TIME = 0.35
const ORBIT_RADIUS = 9.0
const ORBIT_HEIGHT = 3.0
const ORBIT_SPEED = 0.08
const ORBIT_LOOK = Vector3(0, 1, 0)
const INTRO_TIME = 2.5

var base_basis: Basis
var orbit_angle = 0.0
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
	base_fov = fov
	offset = global_position - target.global_position
	follow_position = global_position
	Events.camera_shake_requested.connect(shake)
	Events.camera_focus_requested.connect(focus_zoom)
	Events.game_started.connect(start_intro)

func _process(delta: float) -> void:
	if GameState.in_menu:
		orbit_angle += ORBIT_SPEED * delta
		global_position = Vector3(cos(orbit_angle) * ORBIT_RADIUS, ORBIT_HEIGHT, sin(orbit_angle) * ORBIT_RADIUS)
		look_at(ORBIT_LOOK)
		return
	var anchor = focus_point if is_focusing else target.global_position
	var step = delta
	if is_focusing:
		step = delta / Engine.time_scale
	follow_position = follow_position.lerp(anchor + offset, FOLLOW_SPEED * step)

	var shake_offset = Vector3.ZERO
	if shake_amount > 0.0:
		shake_amount -= delta * 5.0
		shake_offset = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake_amount
	global_position = follow_position + shake_offset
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
