extends EnemyBase

const GroundBurstScene = preload("res://enemies/ground_burst.tscn")
const SPEED = 4
const KEEP_MIN = 6.0
const KEEP_MAX = 10.0
const ARENA_RADIUS = 20.0
const WINDUP_TIME = 0.8
const ATTACK_COOLDOWN = 2.5
const LEAD_TIME = 0.6
const MAX_LEAD = 3.0
const HEAVY_AVOID = 5.0

var windup_timer = 0.0
var attack_timer = 1.5
const TURN_SPEED = 6.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	var to_player = player.global_position - global_position
	to_player.y = 0
	var dist = to_player.length()
	var move = Vector3.ZERO
	if windup_timer <= 0.0:
		if dist < KEEP_MIN:
			move = -to_player.normalized()
		elif dist > KEEP_MAX:
			move = to_player.normalized()
	var next = global_position + move
	if windup_timer <= 0.0:
		move = (move + get_heavy_avoidance()).limit_length(1.0)
	if Vector2(next.x, next.z).length() > ARENA_RADIUS:
		move = Vector3.ZERO
	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	apply_status_effects()
	if model:
		face_model_to_player(delta, TURN_SPEED)
		model.set_moving(Vector2(velocity.x, velocity.z).length() > 0.3)
	move_and_slide()
	attack_timer = max(attack_timer - delta, 0.0)
	if windup_timer > 0.0:
		windup_timer -= delta
		if windup_timer <= 0.0:
			cast()
	elif attack_timer <= 0.0 and dist <= KEEP_MAX + 2.0:
		start_windup()

func start_windup() -> void:
	windup_timer = WINDUP_TIME
	set_color(base_color.lerp(Palette.PARRY_HOT, Palette.WINDUP_HEAT))
	if model:
		model.set_pose(EnemyModel.Pose.WINDUP)

func cast() -> void:
	set_color(base_color)
	attack_timer = ATTACK_COOLDOWN
	var burst = GroundBurstScene.instantiate()
	burst.color = spirit_color
	get_tree().current_scene.add_child(burst)
	var lead = player.velocity * LEAD_TIME
	lead.y = 0
	lead = lead.limit_length(MAX_LEAD)
	var target = player.global_position + lead
	burst.global_position = Vector3(target.x, 0.25, target.z)
	if model:
		model.set_pose(EnemyModel.Pose.STRIKE)

func interrupt() -> void:
	if windup_timer <= 0.0:
		return
	windup_timer = 0.0
	attack_timer = ATTACK_COOLDOWN 
	set_color(base_color)
	if model:
		model.set_pose(EnemyModel.Pose.STUNNED)

func _on_damaged() -> void:
	interrupt()

func get_heavy_avoidance() -> Vector3:
	var push = Vector3.ZERO
	for heavy in get_tree().get_nodes_in_group("heavies"):
		var offset = global_position - heavy.global_position
		offset.y = 0
		var d = offset.length()
		if d > 0.001 and d < HEAVY_AVOID:
			push += offset / d * (1.0 - d / HEAVY_AVOID)
	return push
