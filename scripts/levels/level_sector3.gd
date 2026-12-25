extends "res://scripts/levels/level_sector.gd"
# Сектор 3: подвижные платформы.

var movers = []
var clock = 0.0

func _ready():
	build(32, 7, "СЕКТОР 3: ПЛАТФОРМЫ", "sector3", "Переберитесь по платформам (Пробел - прыжок)", false)
	step_sound = "metal"
	pit(32, 7)
	ledge(0.0, -5.0, 7)
	ledge(-27.0, -32.0, 7)
	# [центр, ось, размах, фаза]
	_mover(Vector3(0, -0.2, -8.0), Vector3(1, 0, 0), 3.0, 0.0)
	_mover(Vector3(0, -0.2, -12.5), Vector3(1, 0, 0), 3.0, PI)
	_mover(Vector3(0, -0.2, -17.0), Vector3(0, 1, 0), 0.6, 0.0)
	_mover(Vector3(0, -0.2, -22.0), Vector3(0, 0, 1), 1.5, 1.0)
	exit_to(32, "lab3")

func _mover(center, axis, amplitude, phase):
	var body = AnimatableBody3D.new()
	body.position = center
	add_child(body)
	B.mesh_box(body, Vector3.ZERO, Vector3(3, 0.4, 3), B.mat(Color(0.45, 0.5, 0.58), 0.3, 0.7))
	B.mesh_box(body, Vector3(0, 0.205, 0), Vector3(2.6, 0.02, 0.15), B.mat(Color(1.0, 0.6, 0.1), 0.4, 0.0, 0.0, 1.5))
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(3, 0.4, 3)
	cs.shape = shape
	body.add_child(cs)
	movers.append([body, center, axis, amplitude, phase])

func _physics_process(delta):
	clock += delta
	for m in movers:
		m[0].position = m[1] + m[2] * sin(clock * 0.9 + m[4]) * m[3]
