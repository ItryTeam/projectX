extends CharacterBody3D

const WALK = 3.6
const RUN = 5.8
const CROUCH = 1.8
const JUMP = 4.6
const STAND_H = 1.8
const CROUCH_H = 1.0

var head
var camera
var ray
var flash
var shape
var collider
var checkpoint = Vector3.ZERO
var crouched = false
var idle_time = 0.0
var jumps = 0
var toggles = 0
var shake = 0.0
var step_distance = 0.0
var was_on_floor = true
var air_time = 0.0          # полёт после катапульты
var air_min = 0.0
var pre_velocity = Vector3.ZERO   # скорость до столкновения (для порталов)
var may_fall = false      # финальное обрушение: без возврата на чекпоинт

func _ready():
	collider = CollisionShape3D.new()
	shape = CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = STAND_H
	collider.shape = shape
	collider.position.y = STAND_H / 2.0
	add_child(collider)
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 80
	head.add_child(camera)
	camera.make_current()
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.6)
	ray.add_exception(self)
	camera.add_child(ray)
	flash = SpotLight3D.new()
	flash.spot_range = 22.0
	flash.spot_angle = 28.0
	flash.light_energy = 3.0
	flash.shadow_enabled = true
	flash.visible = false
	camera.add_child(flash)

func teleport(pos, yaw = 0.0):
	position = pos
	rotation.y = yaw
	head.rotation.x = 0
	velocity = Vector3.ZERO
	checkpoint = pos

func launch(v, time):
	velocity = v
	air_time = time * 0.92
	air_min = 0.15

func respawn():
	air_time = 0.0
	position = checkpoint
	velocity = Vector3.ZERO
	Sfx.play("death")
	Game.hud.flash_screen(Color(0.5, 0.05, 0.0))
	Assistant.react("death", 2.0)

func _unhandled_input(event):
	if Game.ui_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * Game.mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x - event.relative.y * Game.mouse_sensitivity, -1.45, 1.45)
	elif event.is_action_pressed("interact"):
		if get_parent().carried != null:
			get_parent().drop()
			return
		var target = ray.get_collider()
		if target and target.has_method("interact"):
			target.interact()
	elif event.is_action_pressed("flashlight") and Game.has_item("flashlight"):
		flash.visible = not flash.visible
		Sfx.play("click", -4.0)
		toggles += 1
		if toggles % 7 == 0:
			Assistant.react("flashlight")

func _physics_process(delta):
	var input = Vector2.ZERO
	if not Game.ui_open:
		input = Input.get_vector("left", "right", "forward", "back")
	_update_crouch(not Game.ui_open and Input.is_action_pressed("crouch"))
	var speed = CROUCH if crouched else (RUN if Input.is_action_pressed("run") else WALK)
	var dir = transform.basis * Vector3(input.x, 0, input.y)
	air_min -= delta
	if air_min <= 0.0 and is_on_floor():
		air_time = 0.0
	if air_time > 0.0:
		air_time -= delta
	else:
		velocity.x = move_toward(velocity.x, dir.x * speed, 30.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= 12.0 * delta
	elif not Game.ui_open and not crouched and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
		Sfx.play("jump", -6.0, 0.1)
		jumps += 1
		if jumps % 8 == 0:
			Assistant.react("jump")
	pre_velocity = velocity
	move_and_slide()
	_footsteps(delta)

	if position.y < -7.0 and not may_fall:
		respawn()
	if input == Vector2.ZERO and not Game.ui_open:
		idle_time += delta
		if idle_time > 25.0:
			idle_time = 0.0
			Assistant.react("idle", 20.0)
	else:
		idle_time = 0.0
	shake = max(0.0, shake - delta * 0.2)
	camera.h_offset = randf_range(-shake, shake)
	camera.v_offset = randf_range(-shake, shake)
	var t = ray.get_collider()
	Game.hud.set_prompt(t.prompt if t and t.has_method("interact") and not Game.ui_open else "")

func _footsteps(delta):
	var floor_now = is_on_floor()
	if floor_now and not was_on_floor:
		Sfx.play("land", -6.0, 0.1)
	was_on_floor = floor_now
	var speed = Vector2(velocity.x, velocity.z).length()
	if not floor_now or speed < 0.5:
		return
	step_distance += speed * delta
	if step_distance > 1.7:
		step_distance = 0.0
		var kind = get_parent().step_sound
		Sfx.play("step_%s_%d" % [kind, randi_range(1, 3)], -12.0 if crouched else -5.0, 0.08)

func _update_crouch(want):
	if want and not crouched:
		crouched = true
	elif not want and crouched and not test_move(global_transform, Vector3(0, STAND_H - CROUCH_H, 0)):
		crouched = false
	var h = CROUCH_H if crouched else STAND_H
	shape.height = h
	collider.position.y = h / 2.0
	head.position.y = lerp(head.position.y, h - 0.18, 0.2)
