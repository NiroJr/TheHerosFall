extends Camera2D
var camera_shake := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if(camera_shake > 0.0):
		camera_shake = move_toward(camera_shake, 0.0, 25*_delta)
		self.offset = Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
	else:
		self.offset = Vector2.ZERO

func _shake(strength: float) ->void:
	camera_shake = strength
