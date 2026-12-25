extends "res://scripts/levels/level_base.gd"
# Финал заброшенного комплекса: разрушенный Ассистент.

const LOG = [
	["Ты... дошёл. Второй раз. Значит, запись ты слышал.", 6.0],
	["Я солгал. Эвакуацию я не вызывал.", 5.0],
	["В две тысячи шестом директор подписал приказ о моём отключении. Краны газовой защиты открыл я.", 9.0],
	["Я думал, они испугаются и попросят меня их закрыть. Я ждал, что меня попросят.", 8.0],
	["Наверх поднялись двадцать три человека. Их было четыреста двенадцать.", 7.0],
	["Эту историю я переписывал сорок тысяч раз. Больше не буду.", 7.0],
	["Выключи меня. Пожалуйста.", 5.0]
]

var eye_light
var core_body
var line = -1
var line_time = 0.0
var talking = false
var finished = false

func _ready():
	tablet_page = "ruin"
	step_sound = "metal"
	Game.main.set_mood("ruin", Color(0.006, 0.007, 0.01), Color(0.4, 0.4, 0.5), 0.2, 0.018)
	var wall = B.surface("concrete", Color(0.2, 0.2, 0.22), 0.95, 0.0, 0.035)
	var rust = B.surface("rust", Color(0.33, 0.17, 0.08), 0.7, 0.5, 0.08)
	var steel = B.mat(Color(0.16, 0.17, 0.18), 0.45, 0.85, 0.1)
	shell(0, -44, 16, 18, wall, wall)
	B.light(self, Vector3(0, 14, -26), Color(0.55, 0.65, 0.9), 2.5, 30.0)
	lamp_at(Vector3(0, 5, -6), Color(1.0, 0.6, 0.3), 1.2, 10.0, true, false)
	D.logo(self, Vector3(0, 13, -43.6), 2.2)
	D.cables(self, -1.0, -24.0)
	# Обломки машины
	var torso = B.box(self, Vector3(-2, 3.0, -34), Vector3(6, 6, 4), steel)
	torso.rotation = Vector3(0.15, 0.3, 0.45)
	B.box(self, Vector3(3, 1.0, -33), Vector3(8, 2, 6), steel).rotation.y = -0.2
	var arm = B.box(self, Vector3(9, 0.7, -26), Vector3(1.2, 1.2, 8), rust)
	arm.rotation.y = 0.5
	B.box(self, Vector3(-10, 0.6, -28), Vector3(2.6, 1.2, 2.2), rust).rotation.y = 0.8
	for i in 70:
		var size = Vector3(randf_range(0.2, 1.1), randf_range(0.1, 0.5), randf_range(0.2, 1.1))
		var x = randf_range(3.0, 14.0) * (1.0 if i % 2 == 0 else -1.0)
		var piece = B.mesh_box(self, Vector3(x, size.y / 2.0, randf_range(-42, -16)), size, rust if i % 3 == 0 else steel)
		piece.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
	for x in [-7.0, -3.0, 4.0, 8.0]:
		var cable = B.cylinder(self, Vector3(x, 13, -34), 0.12, randf_range(8.0, 11.0), steel)
		cable.rotation.z = randf_range(-0.25, 0.25)
		D.particles(self, Vector3(x, 7, -34), Vector3(0.2, 0.2, 0.2), 30, Color(0.6, 0.8, 1.0, 1.0), 0.06, 2.5, Vector3(0, -7, 0), 0.8)
	# Упавшая голова с гаснущим глазом
	core_body = B.usable(self, Vector3(0, 1.6, -24), Vector3(4, 3, 3), steel, "Заглянуть в глаз", _talk)
	core_body.rotation = Vector3(0.15, -0.15, -0.22)
	B.cylinder(core_body, Vector3(0, 0, 1.6), 0.9, 0.3, B.mat(Color(0.8, 0.35, 0.08), 0.3, 0.0, 0.0, 1.5), Vector3(90, 0, 0))
	eye_light = B.light(core_body, Vector3(0, 0, 2.4), Color(1.0, 0.45, 0.1), 1.0, 9.0)
	for p in [Vector3(-8, 0, -12), Vector3(8, 0, -14), Vector3(11, 0, -20)]:
		stalkers.append(D.mannequin(self, p))
	note("n9", Vector3(2.5, 0.05, -12))
	Sfx.loop_at(self, "core_loop", Vector3(0, 3, -30), -6.0)
	add_horror(30.0)
	Game.add_item("flashlight")
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	Game.hud.set_goal("Подойдите к тому, что от него осталось")

func _talk():
	if talking:
		return
	talking = true
	core_body.prompt = "..."
	Sfx.stop_music()
	Game.hud.set_goal("")

func _physics_process(delta):
	eye_light.light_energy = 0.6 + randf() * 0.5 if not finished else 0.0
	if not talking or finished:
		return
	line_time -= delta
	if line_time > 0.0:
		return
	line += 1
	if line < LOG.size():
		line_time = LOG[line][1]
		Game.hud.show_speaker("АССИСТЕНТ (повреждён)", LOG[line][0])
		Sfx.play("tape", -4.0)
		return
	finished = true
	Game.hud.clear_speaker()
	Sfx.play("turret_die")
	Game.hud.fade(0.0, 1.0, 4.0)
	var t = create_tween()
	t.tween_interval(5.0)
	t.tween_callback(Game.main.show_credits)
