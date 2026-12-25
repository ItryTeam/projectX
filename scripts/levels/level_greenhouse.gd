extends "res://scripts/levels/level_base.gd"
# Оранжерея: затопленный зал, три насоса поднимают дорожку в нужном порядке.

var groups = [[], [], []]
var progress = 0
var exit_door

func _ready():
	tablet_page = "green"
	Game.main.set_mood("green", Color(0.04, 0.08, 0.06), Color(0.55, 0.75, 0.6), 0.45, 0.012)
	var wall = B.surface("concrete", Color(0.3, 0.36, 0.3), 0.95, 0.0, 0.05)
	var soil = B.mat(Color(0.14, 0.2, 0.08), 1.0, 0.0, 0.12)
	shell(0, -40, 14, 14, wall, soil, false)
	for zc in [-6.0, -34.0]:
		B.box(self, Vector3(0, -1.9, zc), Vector3(28, 3.8, 12), soil)
	B.box(self, Vector3(0, -3.4, -20), Vector3(28, 0.8, 16), wall)
	D.water(self, Vector3(0, -0.7, -20), Vector2(28, 16))
	Sfx.loop_at(self, "water_loop", Vector3(0, 0, -20), 4.0)
	# Световые фонари в потолке и солнечные пятна.
	var glass = B.mat(Color(0.75, 0.95, 0.85), 0.1, 0.0, 0.0, 1.6)
	for z in [-7.0, -20.0, -33.0]:
		for x in [-7.0, 7.0]:
			B.mesh_box(self, Vector3(x, 13.9, z), Vector3(5, 0.1, 6), glass)
			B.light(self, Vector3(x, 10, z), Color(0.8, 1.0, 0.85), 1.6, 16.0)
	D.beams(self, 0, -40, 14, 14, B.mat(Color(0.2, 0.28, 0.24), 0.5, 0.6), 6.5)
	for i in 90:
		var x = randf_range(3.0, 13.0) * (1.0 if i % 2 == 0 else -1.0)
		var z = randf_range(-11.0, -1.0) if i % 3 != 0 else randf_range(-39.0, -29.0)
		D.plant(self, Vector3(x, 0, z), randf_range(0.8, 1.8))
	D.tree(self, Vector3(-8, 0, -34), 7.0)
	D.tree(self, Vector3(9, 0, -36), 6.0)
	for p in [Vector3(6, 0, -7), Vector3(-6, 0, -31)]:
		B.model(self, "stump", p, randf() * 360.0)
	# Лианы
	for i in 40:
		var x = 13.8 * (1.0 if i % 2 == 0 else -1.0)
		var length = randf_range(3.0, 9.0)
		B.cylinder(self, Vector3(x, 14.0 - length / 2.0, randf_range(-39, -1)), 0.06, length, B.mat(Color(0.1, 0.28, 0.1), 0.9))
	D.particles(self, Vector3(0, 2.5, -20), Vector3(13, 2.5, 19), 120, Color(0.8, 1.0, 0.4, 0.9), 0.05, 0.3)
	for i in 6:
		var z = -13.8 - i * 2.6
		var body = B.box(self, Vector3(0.7 if i % 2 == 0 else -0.7, -2.2, z), Vector3(2.2, 0.4, 2.3), B.surface("plate", Color(0.35, 0.4, 0.38), 0.4, 0.7, 0.1))
		groups[int(i / 2)].append(body)
	var pumps = [[-6.0, "ЛИСТ", 2], [0.0, "КОРНИ", 0], [6.0, "СТЕБЕЛЬ", 1]]
	for p in pumps:
		B.usable(self, Vector3(p[0], 0.7, -10.5), Vector3(0.9, 1.4, 0.7), B.surface("rust", Color(0.35, 0.25, 0.12), 0.6, 0.6, 0.08), "Насос: " + p[1], _pump.bind(p[2]))
		B.label(self, Vector3(p[0], 1.8, -10.5), p[1], 56, Color(0.85, 1.0, 0.7))
	D.stripes(self, Vector3(0, 0, -11.7), 8.0)
	note("n6", Vector3(-2.5, 0.03, -5))
	watchers.append(D.watcher(self, Vector3(13.3, 6, -12)))
	watchers.append(D.watcher(self, Vector3(-13.3, 6, -28)))
	exit_door = door(Vector3(0, 1.5, -39.85), Vector3(3, 3, 0.3), Color(0.2, 0.3, 0.25), "Дверь в шахту", _exit)
	ambient_sounds = ["drip"]
	add_horror(30.0)
	equip()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = false
	Assistant.set_story_mode("nervous")
	Assistant.story("green_enter")
	Game.hud.set_goal("Поднимите переправу насосами в правильном порядке")

func _pump(index):
	if progress >= 3:
		return
	Sfx.play("valve")
	if index != progress:
		progress = 0
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)
		for g in groups:
			for body in g:
				create_tween().tween_property(body, "position:y", -2.2, 1.0)
		return
	for body in groups[index]:
		create_tween().tween_property(body, "position:y", -0.2, 1.8)
	progress += 1
	if progress == 3:
		Sfx.play("success")
		Assistant.story("green_done")

func _physics_process(_delta):
	var p = Game.player.position
	if p.y < -0.9:
		Game.player.respawn()
	if once("far", p.z < -29.0):
		Game.player.checkpoint = Vector3(0, 0.05, -30)
		unlock(exit_door)

func _exit():
	if progress < 3:
		locked()
	else:
		Game.main.load_level("site3")
