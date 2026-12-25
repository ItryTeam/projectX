extends "res://scripts/levels/level_base.gd"
# Странный переход: коридор повторяется, и с каждым кругом что-то не так.

const PERIOD = 16.0

var loop = 0
var lights = []
var exit_door = null
var figure = null
var plug
var cover
var rust_door

func _ready():
	tablet_page = "glitch"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.05, 0.055, 0.065), Color(0.9, 0.93, 1.0), 0.25, 0.03)
	var wall = B.mat(Color(0.9, 0.92, 0.94), 0.35)
	# Стены вручную: в левой есть заглушка z -18..-16, за ней проход.
	B.box(self, Vector3(0, -0.4, -20), Vector3(4, 0.8, 100), B.mat(Color(0.6, 0.64, 0.68), 0.2, 0.1))
	B.box(self, Vector3(0, 3.8, -20), Vector3(4, 0.6, 100), wall)
	B.box(self, Vector3(2.3, 1.75, -20), Vector3(0.6, 3.5, 100), wall)
	B.box(self, Vector3(-2.3, 1.75, 7), Vector3(0.6, 3.5, 46), wall)
	B.box(self, Vector3(-2.3, 1.75, -44), Vector3(0.6, 3.5, 52), wall)
	B.box(self, Vector3(-2.3, 3.0, -17), Vector3(0.6, 1.0, 2), wall)
	plug = B.box(self, Vector3(-2.3, 1.25, -17), Vector3(0.6, 2.5, 2), wall)
	for z in [30.3, -70.3]:
		B.box(self, Vector3(0, 1.75, z), Vector3(4, 3.5, 0.6), wall)
	var seam = B.mat(Color(0.35, 0.4, 0.45), 0.4, 0.5)
	var glow = B.mat(Color(1, 1, 1), 0.5, 0.0, 0.0, 1.5)
	# Всё повторяется с шагом 4 м, поэтому перенос на 16 м незаметен.
	for i in 25:
		var z = 28.0 - i * 4.0
		for x in [-1.99, 1.99]:
			B.mesh_box(self, Vector3(x, 1.75, z), Vector3(0.02, 3.5, 0.05), seam)
		B.mesh_box(self, Vector3(0, 3.45, z), Vector3(1.4, 0.05, 0.4), glow)
		if z < 8.0 and z > -36.0:
			lights.append(B.light(self, Vector3(0, 3.1, z), Color(0.95, 0.97, 1.0), 0.8, 6.0))
	Game.player.teleport(Vector3(0, 0.05, -2))
	equip()
	Assistant.set_story_mode("instructor")
	Assistant.story("glitch_0")
	Game.hud.set_goal("Пройдите переход в сектор 5")

func _physics_process(_delta):
	var p = Game.player.position
	if loop >= 4:
		if once("off", p.x < -3.0):
			Assistant.clear()
			Assistant.set_story_mode("nervous")
			Assistant.story("off_script")
			Game.hud.set_goal("Идите дальше... или вернитесь")
		if once("descend", p.x < -7.5):
			Game.main.load_level("old")
	if exit_door == null and p.z < -20.0:
		Game.player.position.z += PERIOD
		Game.player.checkpoint.z = -4.0
		loop += 1
		_change()
	if figure and Game.player.position.distance_to(figure.position) < 7.0:
		figure.queue_free()
		figure = null
		Sfx.play("sting")

func _change():
	Assistant.clear()
	Assistant.story("glitch_%d" % min(loop, 4))
	if loop == 1:
		Sfx.play("breaker", -8.0)
		for i in range(0, lights.size(), 3):
			lights[i].visible = false
	elif loop == 2:
		Sfx.stop_music()
		Assistant.set_story_mode("nervous")
		D.writing(self, Vector3(-1.95, 1.8, -12), "ТЫ УЖЕ ХОДИЛ\nЗДЕСЬ", 90.0)
		D.writing(self, Vector3(-1.95, 1.8, -28), "ТЫ УЖЕ ХОДИЛ\nЗДЕСЬ", 90.0)
		Sfx.play("whisper")
	elif loop == 3:
		for l in lights:
			l.light_color = Color(1.0, 0.25, 0.15)
		Sfx.play("heartbeat")
		figure = D.mannequin(self, Vector3(0, 0, -19))
		figure.rotation.y = PI
	elif loop == 4:
		for l in lights:
			l.visible = true
			l.light_color = Color(0.95, 0.97, 1.0)
		if figure:
			figure.queue_free()
			figure = null
		# Капсула с "вами" посреди коридора и наконец дверь.
		B.box(self, Vector3(1.25, 0.3, -12), Vector3(1.0, 0.6, 2.4), B.mat(Color(0.7, 0.75, 0.8), 0.2, 0.5))
		var sleeper = D.mannequin(self, Vector3(1.25, 0.75, -11.0))
		sleeper.rotation.x = -PI / 2.0
		B.label(self, Vector3(1.25, 1.4, -12), "ИСПЫТУЕМЫЙ №4012\nНЕ БУДИТЬ", 36, Color(0.5, 0.05, 0.05), -90.0)
		exit_door = door(Vector3(0, 1.5, -25), Vector3(4, 3.5, 0.2), Color(0.45, 0.6, 0.72), "Сектор 5", Game.main.load_level.bind("sector5"))
		Sfx.play("knock")
		_strange_wall()

# Та самая стена: криво висящая панель, за ней ржавая дверь и бетонный ход.
func _strange_wall():
	Sfx.music("clean")
	plug.queue_free()
	var concrete = B.mat(Color(0.3, 0.28, 0.25), 0.95, 0.0, 0.04)
	B.box(self, Vector3(-5.8, -0.25, -17), Vector3(6.4, 0.5, 2.4), concrete)
	B.box(self, Vector3(-5.8, 2.75, -17), Vector3(6.4, 0.5, 2.4), concrete)
	for z in [-18.2, -15.8]:
		B.box(self, Vector3(-5.8, 1.25, z), Vector3(6.4, 2.5, 0.4), concrete)
	B.box(self, Vector3(-9.2, 1.25, -17), Vector3(0.4, 2.5, 2.8), concrete)
	B.light(self, Vector3(-7.5, 2.2, -17), Color(1.0, 0.5, 0.18), 1.0, 5.0)
	rust_door = door(Vector3(-2.35, 1.25, -17), Vector3(0.15, 2.5, 2.0), Color(0.36, 0.17, 0.07), "Открыть ржавую дверь", _open_rust)
	cover = B.usable(self, Vector3(-1.94, 1.25, -17), Vector3(0.08, 2.4, 2.0), B.mat(Color(0.84, 0.86, 0.88), 0.3), "Панель держится на одном болте", _remove_cover)
	cover.rotation_degrees.x = 4.0
	Sfx.loop_at(self, "steam_loop", Vector3(-6, 1, -17), -22.0)

func _remove_cover():
	cover.queue_free()
	Sfx.play("clank")
	Assistant.clear()
	Assistant.set_story_mode("nervous")
	Assistant.story("panel_removed")

func _open_rust():
	open_door(rust_door)
	Sfx.stop_music()
	Game.player.shake = 0.03
