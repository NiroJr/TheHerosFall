extends CharacterBody2D

signal power_changed

@export var waves: Array[Wave] = []
@onready var sprite = $AnimatedSprite2D

@export var trigger_radius: float = 50
@export var camera_focus: Node2D

@export var arena_size: Vector2 = Vector2(384, 216)

# edge margin for combat room
@export var player_margin: float = 2

var current_wave: int = 0
var enemies_defeated: int = 0
var spawn_duration := 3.0


var triggered := false 
var fight_active := false
var player: Node2D = null

var is_on := true
var kind := 2

func _ready() -> void:
	for wave in waves:
		for path in wave.enemies:
			var enemy = get_node(path)
			enemy.hide()
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		print("Spawner: player is null")
		player = get_tree().get_first_node_in_group("Player") as Node2D
		if player == null:
			player = get_tree().current_scene.find_child("Player", true, false) as Node2D
		return

	if fight_active:
		_clamp_player()
		return

	if triggered:
		return

	if global_position.distance_to(player.global_position) <= trigger_radius:
		triggered = true
		fight_active = true
		_lock_camera()
		start_wave()

func start_wave():
	enemies_defeated = 0
	print("start_wave: ", current_wave, " of ", waves.size())
		
	if current_wave >= waves.size():
		is_on = false
		fight_active = false
		_release_camera()
		power_changed.emit()
		sprite.frame = 1
		return

	for path in waves[current_wave].enemies:
		var enemy = get_node(path)
		enemy.show()
		enemy.process_mode = Node.PROCESS_MODE_INHERIT
		enemy.died.connect(_refresh, CONNECT_ONE_SHOT)
		_play_line_spawn(enemy, spawn_duration)


func _play_line_spawn(enemy: Node, duration: float = 0.35) -> void:
	var anim_sprite := enemy.get_node_or_null("Sprite2D") as CanvasItem
	var secondary_anim = null
	if(enemy.has_node("TurretSprite")):
		secondary_anim = enemy.get_node_or_null("TurretSprite")
	if anim_sprite == null:
		return
	var hitbox := enemy.get_node_or_null("HitBox")
	hitbox.process_mode = PROCESS_MODE_DISABLED
	var mat := anim_sprite.material as ShaderMaterial
	var mat2 := secondary_anim.material as ShaderMaterial if (!(secondary_anim == null)) else null
	if mat == null:
		return
	
	if(mat2 != null):
		mat2 = mat2.duplicate() as ShaderMaterial
		secondary_anim.material = mat2
		mat2.set_shader_parameter("flash", 0.0)
		mat2.set_shader_parameter("spawn_progress", 0.0)
		enemy._alerted = true
		var tween2 := enemy.create_tween()
		tween2.tween_property(mat2, "shader_parameter/spawn_progress", 1.0, duration)
		tween2.finished.connect(func() -> void:
			enemy._alerted = false
			hitbox.process_mode = Node.PROCESS_MODE_INHERIT)
	
	mat = mat.duplicate() as ShaderMaterial
	anim_sprite.material = mat
	mat.set_shader_parameter("flash", 0.0)
	mat.set_shader_parameter("spawn_progress", 0.0)
	enemy._alerted = true
	var tween := enemy.create_tween()
	tween.tween_property(mat, "shader_parameter/spawn_progress", 1.0, duration)
	tween.finished.connect(func() -> void:
		enemy._alerted = false
		hitbox.process_mode = Node.PROCESS_MODE_INHERIT)
	
func _refresh():
	enemies_defeated += 1
	
	if enemies_defeated >= waves[current_wave].enemies.size():
		current_wave += 1
		start_wave()

#locking camera during enemy wave fights 
func _lock_camera() -> void:
	var controller := get_tree().get_first_node_in_group("CameraController")
	if is_instance_valid(controller) and is_instance_valid(camera_focus):
		controller.focus_on(camera_focus.global_position)
		
func _release_camera() -> void:
	var controller := get_tree().get_first_node_in_group("CameraController")
	if is_instance_valid(controller):
		controller.release_focus()
		
#locks player on group fights
func _clamp_player() -> void:
	if not is_instance_valid(camera_focus):
		return
	var half := arena_size / 2.0 - Vector2(player_margin, player_margin)
	var center := camera_focus.global_position
	var pos := player.global_position
	pos.x = clampf(pos.x, center.x - half.x, center.x + half.x)
	pos.y = clampf(pos.y, center.y - half.y, center.y + half.y)
	player.global_position = pos
	
