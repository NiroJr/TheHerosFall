extends ElevationBody

signal died

var detectionDistance = 300
var speed = 75.0
var player: Node2D
var direction := Vector2.ZERO
var knockback := Vector2.ZERO
const MAX_HEALTH := 100
var health := MAX_HEALTH
var not_alerted := true
var _alerted := false
var is_stunned := false
@onready var health_bar = $HealthBar

var attacks_received: Array[Area2D] = []

func _ready():
	player = get_tree().get_first_node_in_group("player")
	add_to_group("Enemy")
	$Sprite2D.play("default")
	$Alert.visible = false
	health_bar.max_value = MAX_HEALTH
	health_bar.value = MAX_HEALTH
	feet = Vector2(0, 10)
	setup_elevation([$Sprite2D, $HealthBar])

func _physics_process(delta):
	if not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	var to_player: Vector2 = world_offset_to(player)
	direction = to_player.normalized()
	var distance = to_player.length()
 
	var reachable: bool = player.elevation - elevation <= 1
 
	if(_alerted):
		velocity = Vector2.ZERO
	elif distance < detectionDistance and reachable:
		velocity = direction * speed
		alerted()
		not_alerted = false
	else:
		velocity = Vector2.ZERO
		not_alerted = true
		health_bar.texture_progress=preload("res://Assets/Menus+UI/healthBar8.png")
 
	if(velocity == Vector2.ZERO):
		$Sprite2D.animation = "default"
	else:
		$Sprite2D.animation = "moving"
 
	velocity += knockback
	knockback = knockback.move_toward(Vector2.ZERO, 640 * delta)
	if(knockback == Vector2.ZERO && is_stunned):
		$Alert.visible = true
		$Alert.play("stun")
		await get_tree().create_timer(0.2).timeout
		$Alert.visible = false
		is_stunned = false
	move_with_elevation(delta)
	
func take_damage(amount: int):
	health = clampi(health - amount, 0, MAX_HEALTH)
	health_bar.value = health
	if health <= 0:
		died.emit()
		queue_free()
		return
	#knockback on attacks
	if(player.combo_step == 2):
		knockback = -direction*player.crossSlashKnockback
	else:
		knockback = -direction*player.slashKnockback
	is_stunned = true
	hit_flash(0.2)
	
func hit_flash(duration: float) ->void:
	var mat := $Sprite2D.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("flash", 1.0)
		var tween := create_tween()
		tween.tween_property(mat, "shader_parameter/flash", 0.0, duration)
		await tween.finished

func alerted() -> void:
	if(not_alerted):
		$Alert.visible = true
		$Alert.play("alert")
		_alerted = true
		await $Alert.animation_finished
		await get_tree().create_timer(1.0).timeout
		_alerted = false
		$Alert.visible = false
		health_bar.texture_progress=preload("res://Assets/Menus+UI/healthBar7.png")

func _on_hit_box_area_entered(area: Area2D) -> void:
	if player.elevation != elevation:
		return
 
	if area.is_in_group("PlayerHitBox"):
		player.take_damage(10)
	
	 # Record this enemy as hit
	player.enemies_hit.append(self)
	
	if area.is_in_group("Combo1"):
		take_damage(player.slashDamage)
	elif area.is_in_group("Combo2"):
		take_damage(player.slashDamage)
	elif area.is_in_group("Combo3"):
		take_damage(player.crossSlashDamage)
	elif area.is_in_group("Parry"):
		take_damage(0)
