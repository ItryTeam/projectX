extends "res://scripts/levels/level_base.gd"
# Уровень 1: приёмное отделение. Регистрация, пропуск, турникет.

var registered = false
var gate

func _ready():
	tablet_page = "intro"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.7, 0.74, 0.8), Color(0.9, 0.93, 1.0), 0.4, 0.0)
	var wall = B.mat(Color(0.88, 0.9, 0.93), 0.4)
	var floor_m = B.mat(Color(0.3, 0.33, 0.38), 0.12, 0.2)
	shell(0, -24, 9, 6, wall, floor_m)
	D.detail_room(self, 0, -24, 9, 6)
	D.logo(self, Vector3(0, 4.3, -23.6), 1.1)
	for z in [-5.0, -12.0, -19.0]:
		for x in [-4.0, 4.0]:
			lamp_at(Vector3(x, 5.6, z), Color(0.95, 0.97, 1.0), 1.1, 10.0, false, false)
	# Стойка регистрации
	var wood = B.mat(Color(0.35, 0.22, 0.12), 0.35, 0.1, 0.08)
	B.box(self, Vector3(-5, 0.55, -10), Vector3(1.0, 1.1, 5.0), wood)
	B.mesh_box(self, Vector3(-4.95, 1.13, -10), Vector3(1.15, 0.06, 5.15), B.mat(Color(0.85, 0.86, 0.9), 0.15, 0.4))
	B.usable(self, Vector3(-4.8, 1.4, -9), Vector3(0.2, 0.45, 0.7), B.mat(Color(0.1, 0.5, 0.7), 0.2, 0.3, 0.0, 1.2), "Терминал: зарегистрироваться", _register)
	B.model(self, "monitor", Vector3(-5.0, 1.16, -11.2), 90.0, false)
	B.model(self, "chair", Vector3(-6.4, 0, -10), 90.0)
	# Зона ожидания
	var seat = B.mat(Color(0.15, 0.28, 0.45), 0.8)
	for z in [-5.0, -8.0, -15.0, -18.0]:
		B.box(self, Vector3(7.8, 0.25, z), Vector3(0.9, 0.5, 2.2), seat)
		B.box(self, Vector3(8.4, 0.85, z), Vector3(0.2, 0.7, 2.2), seat)
	for p in [Vector3(8, 0, -2), Vector3(-8, 0, -2), Vector3(8, 0, -11.5), Vector3(-8, 0, -18), Vector3(3, 0, -22.5), Vector3(-3, 0, -22.5)]:
		D.plant(self, p, 1.3)
	B.prop(self, "extinguisher", Vector3(-8.5, 0, -6), Vector3(0.22, 0.6, 0.22), Color(0.75, 0.05, 0.03))
	D.poster(self, Vector3(-8.9, 2.6, -15), "ГЛУБИНА\nРАБОТАЕМ С 1960 ГОДА", 90.0)
	D.poster(self, Vector3(8.9, 2.6, -15), "ВАША БЕЗОПАСНОСТЬ -\nНАША СТАТИСТИКА", -90.0)
	# Турникет
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * 5.25, 0.8, -20), Vector3(7.5, 1.6, 0.4), B.mat(Color(0.6, 0.65, 0.72), 0.3, 0.7))
	gate = door(Vector3(0, 0.8, -20), Vector3(3.0, 1.6, 0.15), Color(0.9, 0.5, 0.1), "Турникет", _turnstile)
	watchers.append(D.watcher(self, Vector3(8.4, 5.0, -23)))
	Sfx.loop_at(self, "hum_loop", Vector3(0, 5, -12), -12.0)
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("intro")
	Game.hud.set_goal("Зарегистрируйтесь на стойке")

func _register():
	if registered:
		return
	registered = true
	Sfx.play("success")
	Assistant.story("registered")
	Game.hud.set_goal("Возьмите пропуск и пройдите турникет")
	pickup("badge", "пропуск", Vector3(-4.8, 1.25, -8.2), Vector3(0.25, 0.04, 0.35), Color(1.0, 0.6, 0.1))

func _turnstile():
	if not Game.has_item("badge"):
		locked()
		return
	open_door(gate)

func _physics_process(_delta):
	if once("out", Game.player.position.z < -21.5):
		Game.main.load_level("chamber")
