extends "res://scripts/levels/level_base.gd"
# Уровень 2: полигон. Перенесите три куба на плиты своего цвета.

const Cube = preload("res://scripts/world/interactable.gd")
const COLORS = [Color(0.95, 0.25, 0.2), Color(0.2, 0.55, 1.0), Color(0.95, 0.8, 0.15)]

var cubes = []
var plates = []
var placed = [false, false, false]
var exit_door
var solved = false

func _ready():
	tablet_page = "chamber"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.75, 0.78, 0.82), Color(0.9, 0.93, 1.0), 0.4, 0.0)
	var wall = B.mat(Color(0.9, 0.92, 0.94), 0.3)
	var floor_m = B.mat(Color(0.55, 0.58, 0.62), 0.25, 0.1)
	shell(0, -22, 10, 7, wall, floor_m)
	D.detail_room(self, 0, -22, 10, 7)
	for z in [-5.0, -12.0, -18.0]:
		for x in [-5.0, 5.0]:
			lamp_at(Vector3(x, 6.6, z), Color(0.95, 0.97, 1.0), 1.1, 11.0, false, false)
	B.label(self, Vector3(0, 5.6, -21.9), "ПОЛИГОН 2: СОРТИРОВКА", 90, Color(0.15, 0.2, 0.3))
	D.logo(self, Vector3(-9.6, 4.2, -11), 0.8, 90.0)
	# Низкий барьер и перегородка с лазом.
	B.box(self, Vector3(-6, 0.3, -8), Vector3(8, 0.6, 0.3), B.mat(Color(0.95, 0.6, 0.15), 0.5))
	B.box(self, Vector3(6, 2.4, -8), Vector3(8, 2.2, 0.3), B.mat(Color(0.95, 0.6, 0.15), 0.5))
	var spots = [Vector3(-7, 0.35, -5), Vector3(7, 0.35, -12), Vector3(-7, 0.35, -18)]
	var targets = [Vector3(5, 0.04, -17), Vector3(-4, 0.04, -13), Vector3(3, 0.04, -4)]
	for i in 3:
		var cube = Cube.new()
		cube.position = spots[i]
		cube.prompt = "Взять куб"
		cube.action = _grab.bind(i)
		add_child(cube)
		B.mesh_box(cube, Vector3.ZERO, Vector3(0.7, 0.7, 0.7), B.mat(COLORS[i], 0.35, 0.3))
		B.mesh_box(cube, Vector3.ZERO, Vector3(0.74, 0.12, 0.74), B.mat(Color(0.15, 0.16, 0.18), 0.4, 0.8))
		var cs = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = Vector3(0.7, 0.7, 0.7)
		cs.shape = shape
		cube.add_child(cs)
		cubes.append(cube)
		plates.append(targets[i])
		B.mesh_box(self, targets[i], Vector3(1.3, 0.08, 1.3), B.mat(COLORS[i], 0.4, 0.0, 0.0, 1.0))
		D.stripes(self, targets[i] + Vector3(0, 0, 0.9), 1.5)
	exit_door = door(Vector3(0, 1.5, -21.85), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Следующее испытание", _exit)
	watchers.append(D.watcher(self, Vector3(9.4, 5.5, -2)))
	watchers.append(D.watcher(self, Vector3(-9.4, 5.5, -20)))
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("chamber")
	Game.hud.set_goal("Расставьте кубы по плитам (E - взять и поставить)")

func _grab(i):
	if carried != null:
		return
	carried = cubes[i]
	placed[i] = false
	carried.collision_layer = 0
	Sfx.play("pickup")

func drop():
	if carried == null:
		return
	var i = cubes.find(carried)
	var forward = -Game.player.transform.basis.z
	var pos = Game.player.position + forward * 1.4
	pos.x = clamp(pos.x, -9.4, 9.4)
	pos.z = clamp(pos.z, -21.0, -0.6)
	pos.y = 0.35
	if Vector2(pos.x - plates[i].x, pos.z - plates[i].z).length() < 1.1:
		pos = Vector3(plates[i].x, 0.43, plates[i].z)
		placed[i] = true
		Sfx.play("tone_%d" % i)
	carried.position = pos
	carried.rotation = Vector3.ZERO
	carried.collision_layer = 1
	carried = null
	Sfx.play("land", -8.0)
	if not solved and not placed.has(false):
		solved = true
		Sfx.play("success")
		unlock(exit_door)
		Assistant.story("chamber_done")

func _physics_process(_delta):
	if carried:
		var cam = Game.player.camera
		carried.global_position = cam.global_position - cam.global_transform.basis.z * 1.3 + Vector3(0, -0.25, 0)
		carried.rotation.y = Game.player.rotation.y

func _exit():
	if solved and carried == null:
		Game.main.load_level("lasers")
	else:
		locked()
