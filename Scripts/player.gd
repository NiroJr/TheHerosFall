extends ElevationBody

#crosshair and directional variables
@onready var main = get_tree().current_scene
@onready var projectile = load("res://Scenes/projectile.tscn")
@onready var timer: Timer = get_node("ShootCooldown")
@onready var canvasLayer: CanvasLayer = get_node("CanvasLayer")
@onready var crosshair: AimCursor = canvasLayer.get_child(0)
@onready var trajectory: Line2D = get_node("Trajectory")
var charge_frames: Array[Texture2D] = [preload("res://Assets/MCSprites/aimReticle/aimChargeUpAnimation/aimReticle6.png"), preload("res://Assets/MCSprites/aimReticle/aimChargeUpAnimation/aimReticle7.png"), preload("res://Assets/MCSprites/aimReticle/aimChargeUpAnimation/aimReticle8.png"), preload("res://Assets/MCSprites/aimReticle/aimChargeUpAnimation/aimReticle9.png"), preload("res://Assets/MCSprites/aimReticle/aimChargeUpAnimation/aimReticle10.png")]
var is_fully_charged := false
var facing_angle := 0.0
const SPEED = 225.0
var sprite_dir  := 0.0;
var slice  := TAU/8;
var sprite_index := 0;
var direction = Vector2.ZERO

#Dashes, Attacks, and parrys
var combo_step := 0;
var is_swinging := false;
var buffered_swing := false;
var buffered_dir := Vector2.ZERO

var hitStopSlash = 0.075
var hitStopCrossSlash = 0.15

var is_dashing := false;
var islungingAttack := false
var can_dash = true;
var is_parrying := false
var swing_anim := false
var attack_dash_dist := 20
var attack_dash_dur := 0.2
var dash_dir = Vector2(0,0)
var dashDistance = 125
var dashTime = 0.35

var hitStopParry = 0.3
var parryCooldown = 0.5
var parryStartUpFrame = 0
var canParry := true

var slashKnockback = 280
var crossSlashKnockback = 425

var slashDamage = 25 
var crossSlashDamage = 50

#various other variables
var aim_dir := Vector2.ZERO
var knockback := Vector2.ZERO
var knocked := false
var camera_shake := 0.0
var iframes := 0.0
#var spawn_dur := 2.0
#var is_spawning := false
var pause_block_timer := 0.0
var was_paused := false

#temporary 
var enemyHitKnockback = 300

#health
var max_health : 
	get: return PlayerData.max_health
var health:
	get:
		return PlayerData.health
	set(value):
		PlayerData.health = value

@onready var health_bar : TextureProgressBar = $HUD/HealthBar

var enemies_hit: Array[Node] = []



func _ready() -> void:
	$SwordSwing.visible = false
	add_to_group("player")
	health_bar.max_value = max_health
	health_bar.value = health
	$SwordSwing/Combo1/CollisionShape2D.set_deferred("disabled", true)
	$SwordSwing/Combo2/CollisionShape2D.set_deferred("disabled", true)
	$SwordSwing/Combo3/CollisionShape2D.set_deferred("disabled", true)
	$SwordSwing/Parry/CollisionShape2D.set_deferred("disabled", true)
	$SwordSwing/Combo1.area_entered.connect(_swordHit)
	$SwordSwing/Combo2.area_entered.connect(_swordHit)
	$SwordSwing/Combo3.area_entered.connect(_swordHit)
	feet = Vector2(0, 14)
	setup_elevation([$PlayerSprite, $SwordSwing])
	_update_sort()
	timer.timeout.connect(_on_charge_timeout)
	$PlayerSprite.process_mode = Node.PROCESS_MODE_ALWAYS
	crosshair.texture = charge_frames[0]
	#_spawn()

#func _spawn()->void:
#	var mat := $PlayerSprite.material as ShaderMaterial
#	mat.set_shader_parameter("flash", 0.0)
#	mat.set_shader_parameter("spawn_progress", 0.0)
#	is_spawning = true
#	var tween := create_tween()
#	tween.tween_property(mat, "shader_parameter/spawn_progress", 1.0, spawn_dur)
#	tween.finished.connect(func() -> void:
#		is_spawning = false
#		mat.set_shader_parameter("flash", 0.0))

func _on_charge_timeout() -> void:
	is_fully_charged = true
	crosshair.texture = charge_frames[charge_frames.size() - 1]
	trajectory.texture = load("res://Assets/MCSprites/aimReticle/aimReticle5.png")

const Animations := [
	"right_walk",
	"downRight_walk",
	"down_walk", 
	"downRight_walk", #downLeft
	"right_walk",  #left
	"upRight_walk", #upLeft
	"up_walk",	
	"upRight_walk",
	"right_idle",
	"downRight_idle",
	"down_idle", 
	"downRight_idle", #downLeft
	"right_idle",  #left
	"upRight_idle", #upLeft
	"up_idle",	
	"upRight_idle"
]
const dash_Animations := [
	"dash_side",
	"dash_downRight",
	"dash_down", 
	"dash_downRight", #downLeft
	"dash_side",  #left
	"dash_upRight", #upLeft
	"dash_up",	
	"dash_upRight",
]

const dashEndLag_Animations := [
	"dashEndLag_side",
	"dashEndLag_downRight",
	"dashEndLag_down", 
	"dashEndLag_downRight", #downLeft
	"dashEndLag_side",  #left
	"dashEndLag_upRight", #upLeft
	"dashEndLag_Up",	
	"dashEndLag_upRight",
]

const combo1_Animations := [
	"combo1_right",
	"combo1_downRight",
	"combo1_down", 
	"combo1_downLeft", #downLeft
	"combo1_left",  #left
	"combo1_upLeft", #upLeft
	"combo1_up",	
	"combo1_upRight",
]

const combo2_Animations := [
	"combo2_right",
	"combo2_downRight",
	"combo2_down", 
	"combo2_downLeft", #downLeft
	"combo2_left",  #left
	"combo2_upLeft", #upLeft
	"combo2_up",	
	"combo2_upRight",
]

const crossSlash_Animations := [
	"crossSlashRight",
	"crossSlashDownRight",
	"crossSlashDown", 
	"crossSlashDownRight", #downLeft
	"crossSlashRight",  #left
	"crossSlashUpRight", #upLeft
	"crossSlashUp",	
	"crossSlashUpRight",
]



func _physics_process(_delta: float) -> void:
	# Get the input direction and handle the movement/deceleration.
	var is_paused_now := get_tree().paused
	if is_paused_now:
		was_paused = true
		return
	if was_paused:
		was_paused = false
		pause_block_timer = 0.15
	if pause_block_timer > 0.0:
		pause_block_timer = move_toward(pause_block_timer, 0.0, _delta)
		return
	# As good practice, you should replace UI actions with custom gameplay actions.
	if(iframes > 0.0):
		iframes = move_toward(iframes, 0.0, _delta)
	if(camera_shake > 0.0):
		camera_shake = move_toward(camera_shake, 0.0, 25*_delta)
		$Camera2D.offset = Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
	else:
		$Camera2D.offset = Vector2.ZERO
	if(knocked):
		velocity= knockback
		knockback = knockback.move_toward(Vector2.ZERO, 640*_delta)
		move_with_elevation(_delta)
		return
	direction = Vector2.ZERO
	#normal movement
	if(!is_swinging):
		direction = Input.get_vector("Left","Right","Up","Down")
		if(direction != Vector2.ZERO):
			var dir_angle = snappedf(direction.angle(), slice)
			direction = Vector2.from_angle(dir_angle)
	# Remembers direction during swing for buffered attack
	if is_swinging:
		var swing_input := Input.get_vector("Left", "Right", "Up", "Down")
		if swing_input != Vector2.ZERO:
			buffered_dir = Vector2.from_angle(snappedf(swing_input.angle(), slice))
	if Input.is_action_just_pressed("Dash") && (!is_swinging):
		if(!is_dashing && can_dash):
			_dash(dashDistance, dashTime);
			
	var holding := Input.is_action_pressed("Shoot")
	if(is_dashing):
		velocity = dash_dir.normalized()*(attack_dash_dist/attack_dash_dur)
	elif(holding):
		velocity = direction*(SPEED*0.33)
	elif(is_parrying):# || is_spawning):
		velocity = Vector2.ZERO
	else:
		velocity = direction*SPEED
	#flips sprites when left input is recieved and the direction is given
	if !swing_anim:
		$PlayerSprite.flip_h = (sprite_index in [3, 4, 5])
		
	#Rotates the player body and facing direction for projectile during movement
	if(velocity != Vector2.ZERO):
		facing_angle = velocity.angle()
		sprite_dir = fposmod(facing_angle, TAU)
		sprite_index = roundi(sprite_dir/slice)%8
		
		
		
		if(!is_dashing):
			$PlayerSprite.play(Animations[sprite_index]);
	elif(!is_dashing && !swing_anim): 
		$PlayerSprite.stop()
		$PlayerSprite.play(Animations[sprite_index+8])
		$PlayerSprite.frame = 0;
	
	#only goes off edges for manual dashes, not lunges during attacks
	skip_floor_check = is_dashing and not islungingAttack
	move_with_elevation(_delta)
	
	if crosshair.using_controller:
		aim_dir = crosshair.get_aim_dir(self)
	else:
		aim_dir = (get_global_mouse_position() - global_position).normalized()
	if holding:
		if timer.is_stopped() and not is_fully_charged:
			timer.start()
		if not is_fully_charged:
			var progress := 1.0 - (timer.time_left / timer.wait_time)
			crosshair.texture = charge_frames[min(int(progress * charge_frames.size()), charge_frames.size() - 1)]
		
		trajectory.update_trajectory(aim_dir, 500.0, get_physics_process_delta_time(), global_position, elevation, floor_layers)	
	else:
		if is_fully_charged:
			shoot()
			trajectory.texture = load("res://Assets/MCSprites/aimReticle/aimReticle4.png")
		crosshair.texture = charge_frames[0]
		timer.stop()
		is_fully_charged = false
		trajectory.clear_points()
	
	if Input.is_action_just_pressed("sword_swing"):
		if(is_swinging):
			buffered_swing = true;
		elif !is_dashing:
			sword_swing()
	
	if Input.is_action_just_pressed("Parry"):
		_parry()

			
func _dash(dist: int, speed: float)-> void:
	var swinging := is_swinging
	can_dash = false
	is_dashing = true
	dash_dir = Vector2.RIGHT.rotated(facing_angle)
	attack_dash_dist = dist
	attack_dash_dur = speed

	if !swinging:
		iframes = speed
		$SwordSwing.visible = false
		$SwordSwing.process_mode = Node.PROCESS_MODE_DISABLED
		$PlayerSprite.speed_scale = (12.0/13.0) / attack_dash_dur
		$PlayerSprite.play(dash_Animations[sprite_index])

	await get_tree().create_timer(speed).timeout

	$SwordSwing.process_mode = Node.PROCESS_MODE_INHERIT
	is_dashing = false

	if !swinging:
		$PlayerSprite.speed_scale = 1
		$PlayerSprite.play(dashEndLag_Animations[sprite_index])
		self.process_mode = Node.PROCESS_MODE_DISABLED
		await $PlayerSprite.animation_finished
		self.process_mode = Node.PROCESS_MODE_INHERIT

	can_dash = true
	
func _parry()-> void:
	#condtion for parry
	if(is_dashing or is_parrying or not canParry):
		return
	is_parrying = true
	canParry = true
	#parry object
	var parry : Node2D = $SwordSwing/Parry
	$SwordSwing.visible = true
	$SwordSwing/Combo1.visible = false
	$SwordSwing/Combo2.visible = false
	$SwordSwing/Combo3.visible = false
	parry.visible = true
	var shape = parry.get_node("CollisionShape2D")
	
	#Animation, parry starts at frame 1
	var anim = parry.get_node(("parry_anim"))
	anim.play("parry")
	while (anim.is_playing() && anim.frame <= parryStartUpFrame):
		await anim.frame_changed
	if(anim.is_playing()):
		shape.set_deferred("disabled", false)
	
	#end of parry animation
	await anim.animation_finished
	$SwordSwing.visible = false
	parry.visible = false
	shape.set_deferred("disabled", true)
	is_parrying = false
	
	#cooldown 
	await get_tree().create_timer(parryCooldown).timeout
	canParry = true

func _on_parry_area_entered(_area: Area2D) -> void:
	is_parrying = true
	var collide := _area.get_parent()
	var shooter : Variant = collide.get("shooter")
	if(shooter == null || !shooter == self):
		hit_stop(hitStopParry)
	$SwordSwing/Parry/parry_anim.play("parried")
	await $SwordSwing/Parry/parry_anim.animation_finished
	is_parrying = false

func sword_swing() -> void:
	if(is_dashing):
		return
	is_swinging = true
	buffered_dir = Vector2.ZERO
	while true:
		buffered_swing = false
		$Combo.stop()
		$SwordSwing.visible = true
		$Combo.start()

		# Steps 0 and 1 both use Combo1 (step 1 is mirrored), step 2 uses Combo3
		var use_combo1 := (combo_step == 0 or combo_step == 1)
		var combo_node: Node2D = $SwordSwing/Combo1 if use_combo1 else $SwordSwing/Combo3
		var anim_name := "Combo1" if use_combo1 else "Combo3"

		$SwordSwing/Combo1.visible = use_combo1
		$SwordSwing/Combo3.visible = not use_combo1
		$SwordSwing/Parry.visible = false

		combo_node.rotation = facing_angle - PI/2
		# Mirror on the second hit, reset on the others
		combo_node.scale.x = -1 if combo_step == 1 else 1

		var shape: CollisionShape2D = combo_node.get_node("CollisionShape2D")
		var anim: AnimatedSprite2D = combo_node.get_node("SwordAnimation")

		shape.set_deferred("disabled", false)
		swing_anim = true
		
		#changes animation based on curret combo
		var player_anim = $PlayerSprite
		var is_diagonal := sprite_index%2 == 1
		match combo_step:
			0:
				#normal sprites
				player_anim.flip_h = false
				player_anim.play(combo1_Animations[sprite_index])
			1:
				#flipped sprites for eveything, the left and right attack anim are swapped
				player_anim.flip_h =true
				player_anim.play(combo2_Animations[sprite_index])
			2:
				#cross slash sprites, it also removes the flip from the previous attack
				player_anim.flip_h = false
				if(sprite_index == 3
				|| sprite_index == 4
				|| sprite_index == 5):
					player_anim.flip_h = true
				player_anim.play(crossSlash_Animations[sprite_index])
		#does diagonal sprite for first two attacks
		if(combo_step < 2 && is_diagonal):
			anim.rotate(PI/4)
			anim.play("Combo1_downRight")
		else:
			anim.play(anim_name)
		
		#dashes forward on third frame of animation
		while(anim.frame < 3):
			await anim.frame_changed
		if(use_combo1):
			islungingAttack = true
			_dash(16, 0.12)
		else:
			islungingAttack = true
			_dash(25, 0.12)
		can_dash = true
		velocity = Vector2.ZERO;
		
		#resets attack
		await anim.animation_finished
		if is_diagonal && combo_step != 2:
			anim.rotate(-PI/4)
		player_anim.flip_h = false
		swing_anim = false
		shape.set_deferred("disabled", true)
		combo_step = (combo_step + 1) % 3
		$SwordSwing.visible = false
		enemies_hit.clear()
		islungingAttack = false
		if buffered_swing:
			#changes buffer so the direction changes based on input
			if buffered_dir != Vector2.ZERO:
				facing_angle = buffered_dir.angle()
				sprite_dir = fposmod(facing_angle, TAU)
				sprite_index = roundi(sprite_dir / slice) % 8
				buffered_dir = Vector2.ZERO
			continue
		else:
			break
	is_swinging = false

func _on_combo_timeout() -> void:
	if(!is_swinging):
		combo_step = 0;
		
func _swordHit(area: Area2D)->void:
	if area.is_in_group("Enemy"):
		#has a longer hit stop for crossSlash
		if(combo_step == 2):
			hit_stop(hitStopCrossSlash)
		else:
			hit_stop(hitStopSlash)

func hit_stop(time : float)->void:
	Engine.time_scale = 0.01
	await get_tree().create_timer(time, true, false, true).timeout
	Engine.time_scale = 1

func shoot():
	var instance = projectile.instantiate()
	var angle = aim_dir.angle()
	instance.elevation = elevation
	instance.shooter = self
	instance.ground_offset = 0
	instance.dir = angle             
	instance.spawnPos = global_position
	instance.spawnRot = angle        
	main.add_child.call_deferred(instance)
	
func _shake(strength: float) ->void:
	camera_shake = strength

func take_damage(amount: int):
	if(iframes > 0):
		return
	iframes = 0.15
	health = clampi(health - amount, 0, max_health)
	health_bar.value = health
	if(health <= 0):
		GameManager.trigger_game_over()

	hit_flash(0.2)
func hit_flash(duration: float) ->void:
	var mat := $PlayerSprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("flash", 1.0)
		var tween := create_tween()
		tween.tween_property(mat, "shader_parameter/flash", 0.0, duration)
		await tween.finished
	
 
func _level_changed(shift: float) -> void:
	$Camera2D.position.y += shift
	_update_sort()
 
 
func _fell_into_void() -> void:
	super()
	$Camera2D.position.y = 0
	_update_sort()
 
 
func _update_visuals() -> void:
	super()
	$Camera2D.position.y = move_toward($Camera2D.position.y, 0, 120 * get_physics_process_delta_time())
	$Shadow.scale = Vector2.ONE * clampf(1.0 - z_height / 64.0, 0.5, 1.0)
	$Shadow.visible = floor_layers.is_empty() or _ground_level(_feet_world()) >= 0
 
 
func _update_sort() -> void:
	for h in range(1, floor_layers.size()):
		var layer := floor_layers[h]
		if h <= elevation:
			layer.y_sort_origin = (h - elevation - 1) * 100000
		else:
			layer.y_sort_origin = int(TILE * (h - elevation) - TILE / 2 - feet.y)
		layer.notify_runtime_tile_data_update()


func _on_hit_box_area_entered(area: Area2D) -> void:
	if(area.is_in_group("Enemy")):
		if(iframes > 0.0):
			return
		#ignores knockback for turrets
		if area.get_parent().is_in_group("stationary"):
			return
		var hit_dir := ((global_position - area.global_position)+Vector2(1,1)).normalized()
		#knockback
		knockback = hit_dir*enemyHitKnockback
		knocked = true
		await get_tree().create_timer(0.35).timeout
		knocked = false
