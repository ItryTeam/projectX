extends "res://scripts/levels/level_base.gd"
# Испытание: нажать четыре кнопки до конца отсчёта.

const LIMIT = 18.0

var pressed = [false, false, false, false]
var lamps = []
var time_left = 0.0
var solved = false
var exit_door
var board

func _ready():
	tablet_page = "timer"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.75, 0.76, 0.8), Color(0.92, 0.93, 1.0), 0.4, 0.0)
	var wall = B.mat(Color(0.9, 0.91, 0.94), 0.3)
	shell(0, -26, 11, 6, wall, B.mat(Color(0.5, 0.53, 0.6), 0.25, 0.1))
	D.detail_room(self, 0, -26, 11, 6)
	for z in [-5.0, -13.0, -21.0]:
		for x in [-6.0, 6.0]:
			lamp_at(Vector3(x, 5.6, z), Color(0.95, 0.97, 1.0), 1.1, 11.0, false, false)
	var orange = B.mat(Color(0.95, 0.6, 0.15), 0.5)
	B.box(self, Vector3(-3, 0.3, -8), Vector3(14, 0.6, 0.3), orange)
	B.box(self, Vector3(3, 0.3, -14), Vector3(14, 0.6, 0.3), orange)
	B.box(self, Vector3(-3, 3.6, -20), Vector3(16, 4.8, 0.3), orange)
	var spots = [Vector3(-9, 0.6, -4), Vector3(9, 0.6, -11), Vector3(-9, 0.6, -17), Vector3(9, 0.6, -23)]
	for i in 4:
		B.usable(self, spots[i], Vector3(0.6, 1.2, 0.6), B.mat(Color(0.2, 0.22, 0.28), 0.3, 0.7), "Кнопка %d" % (i + 1), _press.bind(i))
		lamps.append(B.mesh_box(self, spots[i] + Vector3(0, 0.75, 0), Vector3(0.3, 0.3, 0.3), _lamp_mat(false)))
	board = B.label(self, Vector3(0, 4.4, -25.9), "ИСПЫТАНИЕ 4: 18 СЕКУНД", 80, Color(0.15, 0.2, 0.3))
	exit_door = door(Vector3(0, 1.5, -25.85), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Следующая камера", _exit)
	watchers.append(D.watcher(self, Vector3(10.4, 4.8, -2)))
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("timer")
	Game.hud.set_goal("Нажмите все четыре кнопки на время (Shift - бег)")

func _lamp_mat(on):
	return B.mat(Color(0.2, 1.0, 0.4) if on else Color(1.0, 0.2, 0.15), 0.4, 0.0, 0.0, 2.0)

func _press(i):
	if solved or pressed[i]:
		return
	if time_left <= 0.0:
		time_left = LIMIT
	pressed[i] = true
	lamps[i].material_override = _lamp_mat(true)
	Sfx.play("tone_%d" % i)
	if not pressed.has(false):
		solved = true
		board.text = "ПРИНЯТО"
		Sfx.play("success")
		unlock(exit_door)

func _physics_process(delta):
	if solved or time_left <= 0.0:
		return
	var before = int(ceil(time_left))
	time_left -= delta
	if int(ceil(time_left)) != before:
		Sfx.play("click")
		board.text = "ОСТАЛОСЬ: %d" % max(0, int(ceil(time_left)))
	if time_left <= 0.0:
		pressed = [false, false, false, false]
		for l in lamps:
			l.material_override = _lamp_mat(false)
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)

func _exit():
	if solved:
		Game.main.load_level("lab1")
	else:
		locked()
