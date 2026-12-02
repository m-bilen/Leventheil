extends Node

const MENU_DB = -4.0
const MUSIC_DB = -10.0
const SILENT_DB = -40.0
const DUCK_DB = -24.0
const DUCK_TIME = 1.5
const BOSS_HUSH_TIME = 6.0

var music_player: AudioStreamPlayer
var music_tween: Tween

@export_group("Player")
@export var parry_sound: AudioStream
@export var vine_lash_sound: AudioStream
@export_group("Boss")
@export var boss_roar_sound: AudioStream
@export_group("Music")
@export var music: AudioStream


func _ready() -> void:
	Events.parry_landed.connect(_on_parry_landed)
	Events.hit_landed.connect(_on_hit_landed)
	Events.enemy_died.connect(_on_enemy_died)
	Events.vine_lashed.connect(_on_vine_lashed)
	Events.boss_spawned.connect(_on_boss_spawned)
	Events.dash_hit_landed.connect(_on_dash_hit_landed)
	music_player = AudioStreamPlayer.new()
	music_player.stream = music
	music_player.bus = "Music"
	music_player.volume_db = SILENT_DB
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)
	music_player.play()
	Events.player_died.connect(_on_player_died)
	Events.wave_started.connect(_on_wave_started)
	Events.game_started.connect(_on_game_started)


func play_at(stream: AudioStream, point: Vector3, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	var player = AudioStreamPlayer3D.new()
	player.stream = pick(stream)
	player.pitch_scale = pick_pitch(stream)
	player.bus = "SFX"
	player.volume_db = volume_db
	add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()


func play_flat(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	var player = AudioStreamPlayer.new()
	player.stream = pick(stream)
	player.pitch_scale = pick_pitch(stream)
	player.bus = "SFX"
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _on_parry_landed(point: Vector3) -> void:
	play_at(parry_sound, point)


func _on_hit_landed(point: Vector3, _direction: Vector3, target: Node3D) -> void:
	play_at(target.get("hit_sound"), point)


func _on_enemy_died(enemy: Node3D) -> void:
	play_at(enemy.death_sound, enemy.global_position)


func _on_vine_lashed(_source: Node3D, origin: Vector3, _target: Vector3, _hit: bool) -> void:
	play_at(vine_lash_sound, origin)


func _on_boss_spawned(_boss_name: String) -> void:
	play_flat(boss_roar_sound)
	fade_music(SILENT_DB, 0.4)
	await get_tree().create_timer(BOSS_HUSH_TIME, true, false, true).timeout
	if music_player.volume_db <= SILENT_DB + 1.0:
		fade_music(MUSIC_DB, 2.0)

func _on_dash_hit_landed(target: Node3D) -> void:
	var stream = target.dash_hit_sound if target.dash_hit_sound else target.hit_sound
	play_at(stream, target.global_position)

func pick(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamRandomizer and stream.streams_count > 0:
		return stream.get_stream(randi() % stream.streams_count)
	return stream


func pick_pitch(stream: AudioStream) -> float:
	var semitones = stream.get("random_pitch_semitones") if stream else null
	if semitones == null:
		return 1.0
	return pow(2.0, randf_range(-semitones, semitones) / 12.0)

func play_node(player: AudioStreamPlayer3D) -> void:
	if not player.has_meta("source"):
		player.set_meta("source", player.stream)
	var source = player.get_meta("source")
	player.stream = pick(source)
	player.pitch_scale = pick_pitch(source)
	player.play()

func fade_music(db: float, time: float) -> void:
	if music_tween:
		music_tween.kill()
	music_tween = create_tween().set_ignore_time_scale(true)
	music_tween.tween_property(music_player, "volume_db", db, time)


func _on_player_died(_brutal: bool) -> void:
	fade_music(DUCK_DB, DUCK_TIME)


func _on_wave_started(_number: int) -> void:
	if music_player.volume_db < MUSIC_DB - 1.0:
		fade_music(MUSIC_DB, 1.0)


func _on_game_started() -> void:
	fade_music(MUSIC_DB, 2.5)
