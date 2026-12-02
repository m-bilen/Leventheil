extends CharacterBody3D
signal dash_started
signal dash_ended
signal stance_toggled
signal jump_pressed(aim_dir: Vector3)
signal parried
signal finisher_landed
signal attack_landed(target: Node3D)
const ANIM_IDLE = "mixamo_com"
const ANIM_RUN = "Running/mixamo_com"
const ANIM_JUMP = "Jumping Up/mixamo_com"
const ANIM_ATTACK = "Stable Sword Outward Slash/mixamo_com"
const ANIM_DASH = "Standing Dodge Forward/mixamo_com"
const ANIM_FALL = "falling/mixamo_com"
const ATTACK_DAMAGE_LIGHT = 1
const ATTACK_DAMAGE_HEAVY = 2
const ATTACK_IMPACT_TIME = 0.7
const PARRY_RANGE = 3.0
const ATTACK_SPEED_HEAVY = 0.8
const ATTACK_SPEED_LIGHT = 1.6
const ATTACK_START_LIGHT = 0.7
const ATTACK_START_HEAVY = 0.3
const ATTACK_TIME_LIGHT = 0.5
const ATTACK_TIME_HEAVY = 0.9
const MAX_WEIGHT = 8.0
const SWAP_LOCK_TIME = 0.5
const SWAP_COOLDOWN = 1.0
const ATTACK_MOVE_HEAVY = 0.2 
const DASH_RECOVER =  70.0
const DASH_CHAIN_MARGIN = 0.05
const KNOCKBACK_DECEL = 30.0
const KNOCKBACK_TIME = 0.4

var is_won = false
var knockback_timer = 0.0
var swap_lock_timer = 0.0
var swap_cooldown_timer = 0.0
var hit_stop_count = 0
var in_finisher = false
var action_timer = 0.0
var attack_timer = 0.0
const ACCEL = 12.0        
const FRICTION = 14.0    
const ROT_SPEED = 10.0   
const MAX_HEALTH = 5
var health = MAX_HEALTH
var weight = 0.0
@onready var model = $Model
@onready var attack_area = $Model/AttackArea
@onready var anim = $Model/AnimationPlayer
@onready var dash_sound: AudioStreamPlayer3D = $DashSound
@onready var hurt_sound: AudioStreamPlayer3D = $HurtSound
@onready var ragdoll: PhysicalBoneSimulator3D = $Model/Skeleton3D/PhysicalBoneSimulator3D
@onready var vine_dash_sound: AudioStreamPlayer3D = $VineDashSound
@onready var spike_skill = $SpikeSkill
var bob_time = 0.0
var was_on_floor = true 
const SPEED_LIGHT = 6.0
const SPEED_HEAVY = 4.0
const RUN_SPEED_LIGHT = 10.5
const RUN_SPEED_HEAVY = 7.0
const DASH_SPEED = 20.0
const DASH_TIME = 0.2
const DEATH_SLOWMO = 0.3
const DEATH_TIME = 2.5
const BODY_HEIGHT = 1.7
const AIM_HEIGHT = 1.0
var is_dashing = false 
var dash_timer = 0.0
var dash_direction = Vector3.ZERO
const DASH_COOLDOWN = 0.8
var cooldown_timer = 0
var is_dead = false



func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if GameState.in_menu or is_won:
		play_anim(ANIM_IDLE)
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		if not is_jump_replaced():
			velocity.y = 5.0
			model.scale = Vector3(0.7, 1.3, 0.7)
		jump_pressed.emit(get_aim_direction())
	var target_scale = Vector3.ONE
	swap_lock_timer = max(swap_lock_timer - delta, 0.0)
	swap_cooldown_timer = max(swap_cooldown_timer - delta, 0.0)
	if Input.is_action_just_pressed("toggle_spikes") and swap_cooldown_timer <= 0.0 and not is_dashing:
		stance_toggled.emit()
		swap_lock_timer = SWAP_LOCK_TIME 
		swap_cooldown_timer = SWAP_COOLDOWN
		model.scale = Vector3(1.15, 0.85, 1.15)
	if is_dashing:
		target_scale = Vector3(1.3,0.5,1.3)
	model.scale = model.scale.lerp(target_scale, 10.0 * delta)
	cooldown_timer = max(cooldown_timer - delta, 0.0)
	attack_timer = max(attack_timer - delta, 0.0)
	if Input.is_action_just_pressed("attack") and attack_timer <= 0.0 and swap_lock_timer <= 0.0:
		attack()

	action_timer = max(action_timer - delta, 0.0)
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = Vector3(input_dir.x, 0, input_dir.y).normalized()
	var t = get_weight_ratio()
	var walk_speed = lerp(SPEED_LIGHT, SPEED_HEAVY, t)
	var current_speed = walk_speed
	if Input.is_action_just_pressed("dash") and not is_dashing and cooldown_timer <= 0 and swap_lock_timer <= 0:
		is_dashing = true
		anim.play(ANIM_DASH, -1.0, 3.0)
		action_timer = DASH_TIME
		cooldown_timer = DASH_COOLDOWN
		dash_started.emit()
		Audio.play_node(dash_sound if spike_skill.is_active else vine_dash_sound)
		if can_parry() and  try_parry():
			parried.emit()
			cooldown_timer = 0.0
			hit_stop(0.15)
			Events.camera_shake_requested.emit(0.5)
		dash_timer = action_timer
		dash_direction = direction if direction else get_aim_direction()
		
	if Input.is_action_pressed("run"):
		current_speed = lerp(RUN_SPEED_LIGHT, RUN_SPEED_HEAVY, t)
	if action_timer > 0.0 and not is_dashing:
		current_speed *= lerp(1.0, ATTACK_MOVE_HEAVY, t)
	if is_dashing:
		var dash_speed = get_dash_speed()
		velocity.x = dash_direction.x * dash_speed
		velocity.z = dash_direction.z * dash_speed
		dash_timer -= delta
		if dash_timer <=0:
			is_dashing = false
			dash_ended.emit()
	elif knockback_timer > 0.0:
		knockback_timer -= delta
		velocity.x = move_toward(velocity.x, 0, KNOCKBACK_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0, KNOCKBACK_DECEL * delta)
	else:
		var overspeed = Vector2(velocity.x, velocity.z).length() > current_speed + 0.5
		var accel = DASH_RECOVER if overspeed else ACCEL
		var friction = DASH_RECOVER if overspeed else FRICTION
		if direction:
			velocity.x = move_toward(velocity.x, direction.x * current_speed, accel * delta)
			velocity.z = move_toward(velocity.z, direction.z * current_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0, friction * delta)
			velocity.z = move_toward(velocity.z, 0, friction * delta)
	move_and_slide()
	update_animation()


	if direction and action_timer <= 0.0:
		var target_angle = atan2(direction.x, direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, ROT_SPEED * delta)

	var speed_ratio = Vector2(velocity.x, velocity.z).length() / walk_speed
	if speed_ratio > 0.1:
		bob_time += delta * 12.0
		model.position.y = abs(sin(bob_time)) * 0.08 * speed_ratio
		model.rotation.x = -speed_ratio * 0.15
	else:
		bob_time = 0.0
		model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)
		model.rotation.x = lerp_angle(model.rotation.x, 0.0, 10.0 * delta)
	if is_on_floor() and not was_on_floor:
		model.scale = Vector3(1.3,0.7,1.3)
	was_on_floor = is_on_floor() 
func take_damage(amount: int, source: Node3D = null) -> void:
	if is_dead:
		return
	for child in get_children():
		if child.has_method("absorb_damage") and child.absorb_damage(amount):
			Events.camera_shake_requested.emit(0.3)
			Events.player_shielded.emit()
			return
	health -= amount
	Audio.play_node(hurt_sound)
	Events.player_health_changed.emit(health, MAX_HEALTH)
	Events.camera_shake_requested.emit(0.6)
	if health <= 0:
		die(source)
func attack() -> void:
	var aim = get_aim_direction()
	if aim != Vector3.ZERO:
		model.rotation.y = atan2(aim.x, aim.z)

	var t = get_weight_ratio()
	var anim_speed = lerp(ATTACK_SPEED_LIGHT, ATTACK_SPEED_HEAVY, t)
	var anim_start = lerp(ATTACK_START_LIGHT, ATTACK_START_HEAVY, t)
	var anim_dur = lerp(ATTACK_TIME_LIGHT, ATTACK_TIME_HEAVY, t)
	var damage = roundi(lerp(float(ATTACK_DAMAGE_LIGHT), float(ATTACK_DAMAGE_HEAVY), t))

	anim.play(ANIM_ATTACK, -1.0, anim_speed)
	anim.seek(anim_start, true)
	action_timer = anim_dur / anim_speed
	attack_timer = action_timer

	var impact_delay = max(ATTACK_IMPACT_TIME - anim_start, 0.0) / anim_speed
	await get_tree().create_timer(impact_delay).timeout
	await get_tree().physics_frame
	if is_dashing:
		return

	for body in attack_area.get_overlapping_bodies():
		if body == self:
			continue
		if body.has_method("take_damage"):
			var away = body.global_position - global_position
			away.y = 0
			var radius = body.body_radius if "body_radius" in body else 0.0
			var point = body.global_position - away.normalized() * radius
			point.y = global_position.y + 1.0
			Events.hit_landed.emit(point, away.normalized(), body)
			body.take_damage(damage)
			attack_landed.emit(body)
			hit_stop(0.15)
			Events.camera_shake_requested.emit(0.15)

func update_animation() -> void:
	if action_timer > 0:
		return
	
	if not is_on_floor():
		if velocity.y > 0.0:
			play_anim(ANIM_JUMP)
		else:
			play_anim(ANIM_FALL)
		return
	
	var speed = Vector2(velocity.x, velocity.z).length()
	if speed > 0.5:
		play_anim(ANIM_RUN)
	else:
		play_anim(ANIM_IDLE)
func play_anim(anim_name: String) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name)

func get_aim_direction() -> Vector3:
	var mouse_pos = get_viewport().get_mouse_position()
	var cam = get_viewport().get_camera_3d()
	var ray_from = cam.project_ray_origin(mouse_pos)
	var ray_dir = cam.project_ray_normal(mouse_pos)
	var target = aim_at_enemy(ray_from, ray_dir)
	if target == null:
		var plane = Plane(Vector3.UP, global_position.y + AIM_HEIGHT)
		target = plane.intersects_ray(ray_from, ray_dir)
	if target == null:
		return Vector3.ZERO
	var aim = target - global_position
	aim.y = 0
	return aim.normalized()
func hit_stop(duration: float) -> void:
	if in_finisher:
		return
	hit_stop_count += 1
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration,true, false, true).timeout
	hit_stop_count -= 1
	if hit_stop_count <= 0:
		Engine.time_scale = 1.0


func try_parry() -> bool:
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node.has_method("can_be_parried"):
			continue
		if not node.can_be_parried():
			continue
		if global_position.distance_to(node.global_position) > PARRY_RANGE:
			continue
		var is_final = node.on_parried()
		var point = (global_position + node.global_position) / 2.0
		point.y = global_position.y + 1.2
		Events.parry_landed.emit(point)
		if is_final:
			finisher(node)
		return true
	return false

func finisher(target) -> void:
	in_finisher = true
	if is_instance_valid(target):
		target.set_physics_process(false)
	Engine.time_scale = 0.1
	Events.camera_focus_requested.emit(target.global_position, 0.9)
	Events.camera_shake_requested.emit(1.0)
	await get_tree().create_timer(0.6,true,false,true).timeout
	Engine.time_scale = 1.0
	in_finisher = false
	if is_instance_valid(target):
		target.die()
		finisher_landed.emit()
func get_weight_ratio() -> float:
	return clamp(weight / MAX_WEIGHT, 0.0, 1.0)

func _ready() -> void:
	add_to_group("player")
	Events.player_health_changed.emit.call_deferred(health, MAX_HEALTH)
	Events.wave_started.connect(_on_wave_started)
	Events.game_won.connect(_on_game_won)


func _on_wave_started(_number: int) -> void:
	health = MAX_HEALTH 
	Events.player_health_changed.emit(health, MAX_HEALTH)

func can_parry() -> bool:
	for child in get_children():
		if child.has_method("enables_parry") and child.enables_parry():
			return true
	return false


func is_jump_replaced() -> bool:
	for child in get_children():
		if child.has_method("replaces_jump") and child.replaces_jump():
			return true
	return false

func get_dash_speed() -> float:
	return DASH_SPEED - weight

func redirect_dash(target: Vector3) -> void:
	var to_target = target - global_position
	to_target.y = 0
	dash_direction = to_target.normalized()
	dash_timer = to_target.length() / get_dash_speed() + DASH_CHAIN_MARGIN
	action_timer = dash_timer

func end_dash() -> void:
	dash_timer = 0.0



func knockback(impulse: Vector3) -> void:
	velocity.x = impulse.x
	velocity.z = impulse.z
	velocity.y = 3.0
	knockback_timer = KNOCKBACK_TIME

func start_ragdoll(push: Vector3, lift: float) -> void:
	is_dead = true
	anim.stop()
	model.scale = Vector3.ONE
	ragdoll.process_mode = Node.PROCESS_MODE_INHERIT
	ragdoll.physical_bones_start_simulation()
	await get_tree().physics_frame
	for bone in ragdoll.get_children():
		if bone is PhysicalBone3D:
			var height = clamp((bone.global_position.y - global_position.y) / BODY_HEIGHT, 0.0, 1.0)
			bone.apply_central_impulse(push * height + Vector3.UP * lift * (1.2 - height))

func die(source: Node3D) -> void:
	GameState.deaths += 1
	var push = Vector3.ZERO
	var lift = 2.0
	if source:
		var away = global_position - source.global_position
		away.y = 0
		push = away.normalized() * (source.kill_push if "kill_push" in source else 3.0)
		lift = source.kill_lift if "kill_lift" in source else 1.0
	start_ragdoll(push, lift)
	var brutal = source != null and source.get("is_boss") == true
	Events.player_died.emit(brutal)
	Events.camera_focus_requested.emit(global_position, DEATH_TIME)
	Events.camera_shake_requested.emit(1.0 if brutal else 0.3)
	Engine.time_scale = DEATH_SLOWMO

func _on_game_won() -> void:
	is_won = true

func aim_at_enemy(from: Vector3, dir: Vector3):
	var query = PhysicsRayQueryParameters3D.create(from, from + dir * 100.0, 2)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit.collider.global_position
