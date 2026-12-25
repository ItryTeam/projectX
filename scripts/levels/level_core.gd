extends "res://scripts/levels/level_base.gd"
# Зал Ассистента.

var concrete
var rust
var eye
var breakers = 0
var lift_ready = false

func _ready():
	tablet_page = "core"
	concrete = B.surface("concrete", Color(0.3, 0.3, 0.32), 0.95, 0.0, 0.035)
	rust = B.surface("rust", Color(0.38, 0.19, 0.08), 0.7, 0.5, 0.08)
	Game.main.set_mood("core", Color(0.008, 0.012, 0.022), Color(0.4, 0.45, 0.65), 0.3, 0.015)
	_core()
	_decorate()
	equip()
	Game.player.teleport(Vector3(0, 0.05, -78))
	Assistant.set_story_mode("fading")
	Game.hud.set_goal("Идите вперёд")

func _lamp(pos, color, energy, rng):
	B.light(self, pos, color, energy, rng)
	B.mesh_box(self, pos + Vector3(0, 0.25, 0), Vector3(0.6, 0.15, 0.6), B.mat(color, 0.5, 0.0, 0.0, 3.0))

func _decorate():
	var cable = B.mat(Color(0.04, 0.04, 0.05), 0.5, 0.3)
	var line = B.mat(Color(0.2, 0.7, 1.0), 0.4, 0.0, 0.0, 2.0)
	for x in [-19.5, 19.5]:
		for i in 6:
			var z = -80.0 - i * 6.5
			B.box(self, Vector3(x, 11, z), Vector3(1.0, 22, 1.6), concrete)
			B.mesh_box(self, Vector3(x - sign(x) * 0.55, 5, z), Vector3(0.08, 8, 0.2), line)
	# Кабели по полу сходятся к машине, по ним подсветка.
	for x in [-10.0, -6.0, 6.0, 10.0]:
		var start = Vector3(x * 1.8, 0.1, -82)
		var finish = Vector3(x * 0.4, 0.1, -102)
		var mid = (start + finish) / 2.0
		var c = B.cylinder(self, mid, 0.14, start.distance_to(finish), cable)
		c.transform.basis = Basis(Quaternion(Vector3.UP, (finish - start).normalized()))
	for z in [-84.0, -90.0, -96.0]:
		for x in [-2.2, 2.2]:
			B.mesh_box(self, Vector3(x, 0.01, z), Vector3(0.15, 0.02, 3.0), line)
	D.dust(self, Vector3(0, 8, -96), Vector3(18, 8, 18), 900)
	Sfx.loop_at(self, "core_loop", Vector3(0, 6, -104), 8.0)
	watchers.append(D.watcher(self, Vector3(-19, 9, -90)))
	watchers.append(D.watcher(self, Vector3(19, 9, -90)))

func _core():
	# Боковые стены примыкают к общей передней стене z = -76.
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * 11.0, 11, -76), Vector3(18, 22, 0.6), concrete)
		B.box(self, Vector3(s * 20.3, 11, -96), Vector3(0.6, 22, 40), concrete)
	B.box(self, Vector3(0, 13, -76), Vector3(4, 18, 0.6), concrete)
	B.box(self, Vector3(0, 11, -116.3), Vector3(40, 22, 0.6), concrete)
	B.box(self, Vector3(0, 22.3, -96), Vector3(40, 0.6, 40), concrete)
	B.box(self, Vector3(0, 2, -76), Vector3(4, 4, 0.6), concrete)
	B.box(self, Vector3(0, -0.4, -96), Vector3(40, 0.8, 40), concrete)
	_lamp(Vector3(0, 16, -92), Color(0.55, 0.7, 1.0), 4.0, 34.0)
	_lamp(Vector3(-12, 8, -106), Color(1.0, 0.6, 0.3), 2.0, 18.0)
	_lamp(Vector3(12, 8, -106), Color(1.0, 0.6, 0.3), 2.0, 18.0)
	_robot(Vector3(0, 0, -105))
	var spots = [Vector3(-9, 0.7, -100), Vector3(9, 0.7, -100), Vector3(0, 0.7, -96)]
	for i in 3:
		B.usable(self, spots[i], Vector3(0.7, 1.4, 0.7), rust, "Рубильник памяти", _breaker.bind(i))
	B.usable(self, Vector3(0, 1.2, -114), Vector3(3, 2.4, 0.5), B.mat(Color(0.2, 0.5, 0.7), 0.3, 0.6, 0.0, 0.4), "Лифт на поверхность", _lift)
	note("n4", Vector3(-16, 0.05, -82))

# Ассистент во плоти: собран из примитивов, глаз следит за игроком.
func _robot(base):
	var steel = B.mat(Color(0.22, 0.23, 0.25), 0.35, 0.85, 0.06)
	B.box(self, base + Vector3(0, 1.5, 0), Vector3(8, 3, 6), steel)
	B.box(self, base + Vector3(0, 6, 0), Vector3(6, 6, 4), steel)
	B.cylinder(self, base + Vector3(0, 10, 0), 0.9, 2.5, rust)
	for s in [-1.0, 1.0]:
		B.box(self, base + Vector3(s * 4.2, 7.5, 0), Vector3(2.4, 1.6, 1.6), rust)
		B.box(self, base + Vector3(s * 5.6, 5.0, 1.0), Vector3(1.0, 6.0, 1.0), steel)
		B.box(self, base + Vector3(s * 5.6, 1.6, 2.0), Vector3(1.6, 1.0, 2.6), rust)
		B.cylinder(self, base + Vector3(s * 2.5, 15, -1), 0.3, 14.0, B.mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, s * 18.0))
	eye = Node3D.new()
	eye.position = base + Vector3(0, 12.5, 0.5)
	add_child(eye)
	B.mesh_box(eye, Vector3.ZERO, Vector3(4, 3, 3), steel)
	B.cylinder(eye, Vector3(0, 0, 1.6), 0.9, 0.4, B.mat(Color(1.0, 0.5, 0.1), 0.3, 0.0, 0.0, 3.0), Vector3(90, 0, 0))

func _breaker(i):
	if once("breaker%d" % i, true):
		Sfx.play("breaker")
		breakers += 1
		Assistant.story("memory_%d" % breakers)
		if breakers == 3:
			lift_ready = true
			Assistant.story("release")
			Game.hud.set_goal("Лифт за машиной")

func _lift():
	if lift_ready:
		Sfx.play("elevator")
		Game.main.load_level("surface")
	else:
		locked()

func _physics_process(_delta):
	if once("core", Game.player.position.z < -81):
		Game.player.checkpoint = Vector3(0, 0.05, -81)
		Assistant.clear()
		Assistant.story("core")
		Assistant.story("core_2")
		Game.hud.set_goal("Включите три рубильника памяти")
	if eye.global_position.distance_to(Game.player.camera.global_position) > 1.0:
		eye.look_at(Game.player.camera.global_position, Vector3.UP, true)
