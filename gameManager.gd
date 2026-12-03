extends Node

signal game_paused(paused: bool)
signal player_died
signal level_loaded(level_path: String)

const hud := preload("res://Scenes/HUD.tscn")

@export var starting_level_path: String = "res://Scenes/Levels/tutorial.tscn"
@export var main_menu_path: String = "res://Scenes/title_screen.tscn"
const menu_music: AudioStream = preload("res://Assets/Sound/gothic gospel type beat_snippet.mp3")
const gameplay_music: AudioStream = preload("res://Assets/Sound/gothic gospel type beat_snippet.mp3")
@export var music_bus: StringName = &"Master"

var hud_instance: Node = null
var music_player: AudioStreamPlayer = null
var is_game_over: bool = false
var current_level_path: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_music_player()
	current_level_path = get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	if not current_level_path.is_empty():
		play_music_for_scene(current_level_path)


func _setup_music_player() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player.bus = music_bus
	add_child(music_player)


func play_music(stream: AudioStream, restart_if_same: bool = false) -> void:
	if music_player == null:
		return
	if stream == null:
		music_player.stop()
		music_player.stream = null
		return
	if music_player.stream == stream and music_player.playing and not restart_if_same:
		return
	music_player.stream = stream
	music_player.play()


func stop_music() -> void:
	if music_player != null:
		music_player.stop()


func play_music_for_scene(scene_path: String) -> void:
	if scene_path == main_menu_path:
		play_music(menu_music)
	else:
		play_music(gameplay_music)


func _ensure_hud() -> void:
	if hud_instance == null or not is_instance_valid(hud_instance):
		hud_instance = hud.instantiate()
		get_tree().root.add_child(hud_instance)


func _remove_hud() -> void:
	if hud_instance != null and is_instance_valid(hud_instance):
		hud_instance.queue_free()
	hud_instance = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if not is_game_over:
			toggle_pause()


func start_new_game(level_path: String = "res://Scenes/title_screen.tscn") -> void:
	get_tree().paused = false
	is_game_over = false
	reset_player_data()
	change_level(level_path)


func load_level(level_path: String) -> void:
	is_game_over = false
	get_tree().paused = false
	current_level_path = level_path
	get_tree().change_scene_to_file(level_path)
	play_music_for_scene(level_path)
	call_deferred("_ensure_hud")


func change_level(level_path: String) -> void:
	if level_path.is_empty():
		return
	_remove_hud()
	get_tree().paused = false
	current_level_path = level_path
	var err := get_tree().change_scene_to_file(level_path)
	if err == OK:
		play_music_for_scene(level_path)
		level_loaded.emit(level_path)


# If we want to add a retry level instead of full restart
func restart_level() -> void:
	get_tree().paused = false
	is_game_over = false
	reset_player_data()
	var target := current_level_path if not current_level_path.is_empty() else starting_level_path
	if not target.is_empty():
		get_tree().reload_current_scene()
		play_music_for_scene(target)
		level_loaded.emit(target)


func set_paused(paused: bool) -> void:
	if is_game_over:
		return
	get_tree().paused = paused
	game_paused.emit(get_tree().paused)


func toggle_pause() -> void:
	set_paused(not get_tree().paused)


func trigger_game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	get_tree().paused = true
	player_died.emit()


func quit_game() -> void:
	get_tree().quit()


func reset_player_data() -> void:
	PlayerData.health = PlayerData.max_health
