extends Node2D

@onready var camera_left: Camera2D = $Camera2DLeft
@onready var camera_right: Camera2D = $Camera2DRight
@onready var left_trigger: Area2D = $LeftTrigger
@onready var right_trigger: Area2D = $RightTrigger

const PLAYER_GROUP := "Player"
const TRANSITION_TIME := 0.3  # seconds, raise for slower, lower for faster
var focus_active := false

var player: Node2D = null
var remote_transform: RemoteTransform2D = null
var active_camera: Camera2D = null
var tween: Tween = null


func _find_player_body() -> Node2D:
	var found := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	if found == null:
		found = get_tree().current_scene.find_child("Player", true, false) as Node2D
	return found

func _ready() -> void:
	player = _find_player_body()
	_find_remote_transform()
	_set_camera(camera_left, false)

	left_trigger.body_entered.connect(_on_body_left)
	right_trigger.body_entered.connect(_on_body_right)
	left_trigger.area_entered.connect(_on_area_left)
	right_trigger.area_entered.connect(_on_area_right)
	
	add_to_group("CameraController")


func _find_remote_transform() -> void:
	remote_transform = null
	if not is_instance_valid(player):
		return
	for child in player.get_children():
		if child is RemoteTransform2D:
			remote_transform = child
			return

#basically shifts the camera slowly instead of shifting it harshly for switching between right and left
func _set_camera(cam: Camera2D, animate: bool = true) -> void:
	var old_cam := active_camera
	active_camera = cam

	if tween and tween.is_valid():
		tween.kill()

	# Stop the remote transform from pushing the player's position during the glide
	if is_instance_valid(remote_transform):
		remote_transform.remote_path = NodePath("")

	if animate and is_instance_valid(old_cam) and is_instance_valid(player):
		# Start the new camera exactly where the old one was looking
		cam.global_position = old_cam.global_position
		cam.make_current()

		var start := cam.global_position
		tween = create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_method(_glide_step.bind(cam, start), 0.0, 1.0, TRANSITION_TIME)
		tween.finished.connect(_attach_remote.bind(cam))
	else:
		cam.make_current()
		if is_instance_valid(player):
			cam.global_position = player.global_position
		_attach_remote(cam)


func _glide_step(t: float, cam: Camera2D, start: Vector2) -> void:
	if not is_instance_valid(cam) or not is_instance_valid(player):
		return
	# Aims at the player's current position, so a moving player is still tracked
	cam.global_position = start.lerp(player.global_position, t)


func _attach_remote(cam: Camera2D) -> void:
	if is_instance_valid(remote_transform) and is_instance_valid(cam):
		remote_transform.remote_path = remote_transform.get_path_to(cam)


# Left trigger
func _on_body_left(body: Node) -> void:
	_try_switch(body, camera_left)

func _on_area_left(area: Area2D) -> void:
	_try_switch(area.get_parent(), camera_left)


# Right trigger
func _on_body_right(body: Node) -> void:
	_try_switch(body, camera_right)

func _on_area_right(area: Area2D) -> void:
	_try_switch(area.get_parent(), camera_right)


# ---- Shared logic ----
func _try_switch(node: Node, cam: Camera2D) -> void:
	if not is_instance_valid(node) or not is_instance_valid(cam):
		return
	if node.is_in_group(PLAYER_GROUP) or node.name == "Player":
		if player != node:
			player = node as Node2D
			_find_remote_transform()
		if cam != active_camera:
			_set_camera(cam)
			
#for enemy wave lock on
func focus_on(point: Vector2) -> void:
	if focus_active:
		return
	if not is_instance_valid(active_camera):
		return
	focus_active = true
	if tween and tween.is_valid():
		tween.kill()
	# Detach so the player's position stops being pushed to the camera
	if is_instance_valid(remote_transform):
		remote_transform.remote_path = NodePath("")
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(active_camera, "global_position", point, TRANSITION_TIME)

#basically shifts the camera slowly instead of shifting it harshly for switching between enemy wave lock on
func release_focus() -> void:
	
	if not is_instance_valid(active_camera):
		return
	focus_active = false
	if tween and tween.is_valid():
		tween.kill()
	var cam := active_camera
	var start := cam.global_position
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_glide_step.bind(cam, start), 0.0, 1.0, TRANSITION_TIME)
	tween.finished.connect(_attach_remote.bind(cam))
