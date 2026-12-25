extends "res://scripts/levels/level_base.gd"
# Уровень 3: медосмотр. Весы, реакция, зрение, капсула сна -> модуль 7-B.

var weighed = false
var reaction_hits = 0
var vision_done = false
var targets = []
var active = -1
var stand_time = 0.0
var sleeping = false

func _ready():
	tablet_page = "medical"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.7, 0.8, 0.8), Color(0.85, 0.97, 0.95), 0.4, 0.0)
	var wall = B.mat(Color(0.85, 0.93, 0.91), 0.3)
	var floor_m = B.mat(Color(0.5, 0.62, 0.62), 0.15, 0.15)
	shell(0, -20, 8, 4.5, wall, floor_m)
	D.detail_room(self, 0, -20, 8, 4.5)
	for z in [-4.0, -10.0, -16.0]:
		lamp_at(Vector3(0, 4.1, z), Color(0.92, 1.0, 0.98), 1.3, 11.0, false, false)
	# Весы
	B.mesh_box(self, Vector3(-5, 0.05, -5), Vector3(1.4, 0.1, 1.4), B.mat(Color(0.2, 0.25, 0.3), 0.3, 0.8))
	B.cylinder(self, Vector3(-5.9, 0.8, -5), 0.05, 1.6, B.mat(Color(0.7, 0.72, 0.75), 0.3, 0.8))
	B.label(self, Vector3(-5, 2.3, -5), "ВЕСЫ: ВСТАНЬТЕ", 40, Color(0.1, 0.35, 0.4))
	# Тест реакции
	for i in 4:
		var x = 3.0 + (i % 2) * 1.2
		var y = 1.1 + int(i / 2) * 0.9
		var b = B.usable(self, Vector3(x, y, -9), Vector3(0.6, 0.6, 0.25), B.mat(Color(0.2, 0.22, 0.25), 0.4, 0.5), "Нажать", _hit.bind(i))
		targets.append(B.mesh_box(b, Vector3(0, 0, 0.14), Vector3(0.4, 0.4, 0.03), B.mat(Color(0.1, 0.1, 0.1))))
	B.label(self, Vector3(3.6, 2.9, -9), "РЕАКЦИЯ", 40, Color(0.1, 0.35, 0.4))
	# Таблица зрения
	B.usable(self, Vector3(-7.85, 1.9, -12), Vector3(0.1, 1.8, 1.4), B.mat(Color(0.97, 0.97, 0.94), 0.8), "Прочитать таблицу", _vision)
	B.label(self, Vector3(-7.75, 1.9, -12), "Г\nЛ У\nБ И Н\nА Ж Д Ё Т\nв с е х", 44, Color.BLACK, 90.0)
	# Капсулы
	var glass = B.mat(Color(0.4, 0.8, 0.9), 0.05, 0.3, 0.0, 0.4)
	for x in [-4.0, 0.0, 4.0]:
		B.box(self, Vector3(x, 0.3, -18), Vector3(1.4, 0.6, 2.8), B.mat(Color(0.8, 0.83, 0.86), 0.25, 0.4))
		B.mesh_box(self, Vector3(x, 0.66, -18), Vector3(1.1, 0.08, 2.4), glass)
	B.usable(self, Vector3(0, 1.1, -16.4), Vector3(0.6, 0.5, 0.2), B.mat(Color(0.2, 0.9, 0.5), 0.3, 0.0, 0.0, 1.5), "Лечь в капсулу", _sleep)
	B.cylinder(self, Vector3(0, 0.45, -16.4), 0.06, 0.9, B.mat(Color(0.3, 0.3, 0.32), 0.4, 0.8))
	for p in [Vector3(7, 0, -2), Vector3(-7, 0, -18), Vector3(7, 0, -18)]:
		D.plant(self, p, 1.0)
	B.prop(self, "cabinet", Vector3(7.4, 0, -14), Vector3(0.6, 1.4, 1.0), Color(0.9, 0.92, 0.93), -90.0)
	B.prop(self, "chair", Vector3(-3, 0, -9), Vector3(0.45, 0.8, 0.45), Color(0.9, 0.92, 0.93), 40.0)
	D.poster(self, Vector3(7.9, 2.4, -6), "СОН - ЛУЧШЕЕ ВРЕМЯ\nДЛЯ ИСПЫТАНИЙ", -90.0)
	watchers.append(D.watcher(self, Vector3(-7.4, 3.8, -19)))
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("medical")
	Game.hud.set_goal("Пройдите весы, тест реакции и проверку зрения")
	_next_target()

func _next_target():
	for t in targets:
		t.material_override = B.mat(Color(0.1, 0.1, 0.1))
	if reaction_hits >= 5:
		active = -1
		return
	active = (active + 1 + randi() % 3) % 4
	targets[active].material_override = B.mat(Color(0.2, 1.0, 0.4), 0.4, 0.0, 0.0, 2.5)

func _hit(i):
	if reaction_hits >= 5:
		return
	if i != active:
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)
		return
	reaction_hits += 1
	Sfx.play("tone_%d" % (reaction_hits % 4))
	Game.hud.toast("Реакция: %d / 5" % reaction_hits)
	_next_target()

func _vision():
	if vision_done:
		return
	vision_done = true
	Sfx.play("success")
	Assistant.story("vision")

func _sleep():
	if not (weighed and reaction_hits >= 5 and vision_done):
		locked()
		return
	if sleeping:
		return
	sleeping = true
	Sfx.play("elevator")
	Assistant.clear()
	Assistant.story("sleep")
	Game.hud.fade(0.0, 1.0, 5.0)
	var t = create_tween()
	t.tween_interval(6.0)
	t.tween_callback(Game.main.load_level.bind("module"))

func _physics_process(delta):
	if not weighed and inside(-5.7, -4.3, -5.7, -4.3):
		stand_time += delta
		if stand_time > 1.5:
			weighed = true
			Sfx.play("success")
			Assistant.story("weight")
