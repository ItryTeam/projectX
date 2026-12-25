extends "res://scripts/levels/level_base.gd"
# Испытание: лазерный коридор. Низкие лучи - прыжок, высокие - присед, мигающие - тайминг.

var beams = []
var clock = 0.0
var exit_door

func _ready():
	tablet_page = "lasers"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.7, 0.72, 0.78), Color(0.9, 0.92, 1.0), 0.35, 0.0)
	var wall = B.mat(Color(0.86, 0.88, 0.92), 0.3)
	shell(0, -36, 4, 4.5, wall, B.mat(Color(0.35, 0.38, 0.44), 0.2, 0.2))
	D.detail_room(self, 0, -36, 4, 4.5)
	for z in [-4.0, -13.0, -22.0, -31.0]:
		lamp_at(Vector3(0, 4.2, z), Color(0.95, 0.97, 1.0), 1.0, 10.0, false, false)
	B.label(self, Vector3(0, 3.6, -35.9), "ИСПЫТАНИЕ 2: ЛУЧИ", 80, Color(0.15, 0.2, 0.3))
	_beam("low", -6.0)
	_beam("high", -10.0)
	_beam("low", -13.0)
	_beam("blink", -18.0, 0.0)
	_beam("blink", -21.0, 1.2)
	_beam("sweep", -25.0)
	_beam("high", -28.5)
	_beam("blink", -31.5, 0.6)
	exit_door = door(Vector3(0, 1.5, -35.85), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Дальше", Game.main.load_level.bind("tiles"))
	watchers.append(D.watcher(self, Vector3(3.5, 3.8, -34)))
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("lasers")
	Game.hud.set_goal("Пройдите лучи: прыгайте, приседайте, выжидайте")

func _beam(kind, z, offset = 0.0):
	var red = B.mat(Color(1.0, 0.08, 0.05), 0.3, 0.0, 0.0, 4.0)
	var root = Node3D.new()
	root.position.z = z
	add_child(root)
	if kind == "low" or kind == "high":
		var y = 0.35 if kind == "low" else 1.3
		B.mesh_box(root, Vector3(0, y, 0), Vector3(8, 0.04, 0.04), red)
	elif kind == "blink":
		for y in [0.3, 0.8, 1.3, 1.8, 2.3]:
			B.mesh_box(root, Vector3(0, y, 0), Vector3(8, 0.04, 0.04), red)
	else:
		for x in [-0.25, 0.25]:
			B.mesh_box(root, Vector3(x, 2.25, 0), Vector3(0.04, 4.5, 0.04), red)
	D.stripes(self, Vector3(0, 0, z + 0.8), 8.0)
	beams.append([kind, z, offset, root])

func _physics_process(delta):
	clock += delta
	var p = Game.player.position
	var height = 1.0 if Game.player.crouched else 1.8
	for b in beams:
		var kind = b[0]
		var root = b[3]
		if kind == "blink":
			root.visible = fmod(clock + b[2], 2.6) < 1.3
		elif kind == "sweep":
			root.position.x = sin(clock * 1.4) * 3.2
		if abs(p.z - b[1]) > 0.3:
			continue
		var hit = false
		if kind == "low":
			hit = p.y < 0.35
		elif kind == "high":
			hit = p.y + height > 1.3
		elif kind == "blink":
			hit = root.visible
		else:
			hit = abs(p.x - root.position.x) < 0.6
		if hit:
			Game.player.respawn()
	if once("half", p.z < -15.5):
		Game.player.checkpoint = Vector3(0, 0.05, -15.5)
