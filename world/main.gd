extends Node3D
const EnemyScene = preload("res://enemies/enemy.tscn")
const BossScene = preload("res://enemies/boss.tscn")
const HeavyEnemyScene = preload("res://enemies/heavy_enemy.tscn")
const CasterScene = preload("res://enemies/caster.tscn")
const SPAWN_RADIUS = 12.0
const FIRST_SPAWN_DELAY = 1.5
const WAVE_BREAK = 4.0
const MIN_SPAWN_DISTANCE = 7.0
const SPAWN_ATTEMPTS = 10
const LightPoolShader = preload("res://world/light_pool.gdshader")
const POOL_SIZE = 6
const VICTORY_DELAY = 1.5
const HINT_DELAY = 2.5
const HINT_BASE = 1.5
const HINT_PER_CHAR = 0.05
const WAVES = [
	{"basic": 5, "heavy": 0, "interval": 1.2, "hint": ["Left click to strike.", "Right click to dash toward your cursor."]},
	{"basic": 0, "heavy": 0, "caster": 2, "interval": 1.5, "hint": ["Q switches between two forms: Thorns and Vines.", "In Vine form you move faster, and Space lashes a vine that pulls enemies to you."]},
	{"basic": 8, "heavy": 0, "caster": 1, "interval": 0.8, "hint": ["In Thorn form, Space jumps and throws a thorn where you aim.", "Press Q afterwards: thrown thorns sprout into vine traps."]},
	{"basic": 0, "heavy": 1, "interval": 1.0, "hint": ["When its maw opens, dash into it to parry.", "Strike its sides or back to harvest thorns."]},
	{"basic": 0, "heavy": 2, "caster": 3, "interval": 1.2},
	{"basic": 14, "heavy": 2, "caster": 2, "interval": 0.5},
	{"basic": 12, "heavy": 0, "caster": 4, "interval": 0.6},
	{"basic": 4, "heavy": 0, "boss": 1, "caster": 2, "interval": 1.5},
]
var wave_index = 0
var spawn_queue: Array = []
var spawn_timer = 0.0
var enemies_alive = 0
var won = false

func _ready() -> void:
	Engine.time_scale = 1.0
	Events.enemy_died.connect(_on_enemy_died)
	wave_index = GameState.current_wave
	if GameState.in_menu:
		Events.game_started.connect(start_wave, CONNECT_ONE_SHOT)
		Events.game_started.connect($MenuProps.queue_free, CONNECT_ONE_SHOT)
		var red = Palette.SPIRIT_COLORS[Palette.Spirit.DRAGONBLOOD]
		$MenuProps/Zimbrok.set_spirit(red)
		$MenuProps/Zimbrok.set_color(red)
	else:
		$MenuProps.queue_free()
		start_wave()
	if OS.has_feature("web"):
		use_fake_lights()

func start_wave() -> void:
	GameState.current_wave = wave_index
	Events.wave_started.emit(wave_index + 1)
	var wave = WAVES[wave_index]
	if wave.has("hint"):
		show_hints(wave["hint"])
	spawn_queue.clear()
	for i in wave["basic"]:
		spawn_queue.append(EnemyScene)
	for i in wave["heavy"]:
		spawn_queue.append(HeavyEnemyScene)
	for i in wave.get("caster", 0):
		spawn_queue.append(CasterScene)
	spawn_queue.shuffle()
	for i in wave.get("boss", 0):
		spawn_queue.append(BossScene)
	spawn_timer = FIRST_SPAWN_DELAY
func _process(delta: float) -> void:
	if not GameState.in_menu and not won:
		GameState.run_time += delta
	if spawn_queue.is_empty():
		return
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_enemy(spawn_queue.pop_front())
		spawn_timer = WAVES[wave_index]["interval"]
func spawn_enemy(scene: PackedScene) -> void:
	var enemy = scene.instantiate()
	enemy.position = pick_spawn_position()
	add_child(enemy)
	enemies_alive += 1
func _on_enemy_died(_enemy: Node3D) -> void:
	enemies_alive -= 1
	if enemies_alive <= 0 and spawn_queue.is_empty():
		wave_cleared()
func wave_cleared() -> void: 
	wave_index += 1
	if wave_index >= WAVES.size():
		won = true
		await get_tree().create_timer(VICTORY_DELAY).timeout
		Events.game_won.emit()
		return
	await get_tree().create_timer(WAVE_BREAK).timeout
	start_wave()

func pick_spawn_position() -> Vector3:
	var player = get_tree().get_first_node_in_group("player")
	var pos = Vector3.ZERO
	for attempt in SPAWN_ATTEMPTS:
		var angle = randf() * TAU
		pos = Vector3(cos(angle) * SPAWN_RADIUS, 2.5, sin(angle) * SPAWN_RADIUS)
		var offset = pos - player.global_position
		offset.y = 0
		if offset.length() >= MIN_SPAWN_DISTANCE:
			return pos
	return pos

func show_hints(lines: Array) -> void:
	await get_tree().create_timer(HINT_DELAY).timeout
	if not is_inside_tree():
		return
	if not GameState.seen_hints.has(wave_index):
		GameState.seen_hints.append(wave_index)
		$TutorialCard.show_card(lines)
		return
	for line in lines:
		if not is_inside_tree():
			return
		var hold = HINT_BASE + line.length() * HINT_PER_CHAR
		Events.hint_shown.emit(line, hold)
		await get_tree().create_timer(hold + 1.0).timeout


func use_fake_lights() -> void:
	var mat = ShaderMaterial.new()
	mat.shader = LightPoolShader
	var space = get_world_3d().direct_space_state
	for shaft in $LightShafts.get_children():
		var light = shaft.get_node_or_null("ShaftLight")
		if not light:
			continue
		var from = light.global_position
		var to = from - light.global_basis.z * 20.0
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
		light.queue_free()
		if hit.is_empty():
			continue
		var pool = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(POOL_SIZE, POOL_SIZE)
		pool.mesh = plane
		pool.material_override = mat
		add_child(pool)
		pool.global_position = hit.position + Vector3.UP * 0.05
