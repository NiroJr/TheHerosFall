class_name AimCursor
extends Sprite2D

@export var min_fraction := 0.25
@export var edge_margin := 8.0    
@export_range(0.1, 1.0) var maxReachScale := 0.6
@export var stickCurve := 2.0
@export var followSpeed := 16.5

var using_controller := false
var last_stick_dir := Vector2.RIGHT
var last_stick_strength := 1.0

var last_mouse_position: Vector2
var idle_time := 0.0
var idle_threshold := 2.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	top_level = true
	z_index = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	last_mouse_position = get_viewport().get_mouse_position()

func _process(delta: float) -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var mouse_screen := get_viewport().get_mouse_position()
	var mouse_moving := mouse_screen != last_mouse_position
	var mouse_clicked = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	last_mouse_position = mouse_screen

	if stick.length() > 0.0:
		using_controller = true
		last_stick_dir = stick.normalized()
		last_stick_strength = pow(minf(stick.length(), 1.0), stickCurve)
		visible = true
	elif mouse_moving or mouse_clicked:
		using_controller = false
		idle_time = 0.0
		visible = true

	var target: Vector2
	if using_controller:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null:
			return
		var view_size := get_viewport().get_visible_rect().size
		var margin := Vector2(edge_margin, edge_margin)
		var reach := (view_size * 0.5 - margin) * maxReachScale * lerpf(min_fraction, 1.0, last_stick_strength)
		var origin := player.get_global_transform_with_canvas().origin
		target = origin + last_stick_dir * reach  
		target = target.clamp(margin, view_size - margin)
	else:
		target = get_global_mouse_position()
		if not (mouse_moving or mouse_clicked):
			idle_time += delta
		if idle_time >= idle_threshold:
			visible = false

	global_position = lerp(global_position, target, followSpeed * delta)
	
func get_aim_dir(player: Node2D) -> Vector2:
	var offset := global_position - player.get_global_transform_with_canvas().origin
	if offset.length() < 1.0:
		return last_stick_dir
	return offset.normalized()
