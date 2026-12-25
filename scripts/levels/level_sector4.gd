extends "res://scripts/levels/level_sector.gd"
# Сектор 4: найти три цифры и ввести код.

var code = ""
var typed = ""
var display
var exit_door
var solved = false

func _ready():
	build(24, 9, "СЕКТОР 4: КОД", "sector4", "Найдите три цифры и введите код у двери")
	for i in 3:
		code += str(randi_range(1, 9))
	var grey = B.mat(Color(0.55, 0.6, 0.68), 0.4, 0.3)
	var ink = Color(0.9, 0.35, 0.05)
	B.box(self, Vector3(-4, 1.25, -8), Vector3(4, 2.5, 0.3), grey)
	B.label(self, Vector3(-4, 1.4, -8.17), "I: " + code[0], 140, ink, 180.0)
	B.box(self, Vector3(7.5, 1.35, -13), Vector3(3, 0.3, 2.4), grey)
	B.label(self, Vector3(8.95, 0.6, -13), "II: " + code[1], 110, ink, -90.0)
	B.box(self, Vector3(-6, 2.0, -18), Vector3(1.2, 4.0, 1.2), grey)
	B.label(self, Vector3(-6, 2.2, -18.62), "III: " + code[2], 110, ink, 180.0)
	for p in [Vector3(4, 0, -6), Vector3(-7.5, 0, -12)]:
		D.plant(self, p, 1.1)
	B.usable(self, Vector3(3, 1.2, -23.5), Vector3(0.7, 0.9, 0.3), B.mat(Color(0.15, 0.2, 0.3), 0.3, 0.6), "Ввести код", _keypad)
	B.label(self, Vector3(3, 2.0, -23.6), "КОД", 48, Color(0.15, 0.2, 0.3))
	exit_door = exit_to(24, "glitch")
	exit_door.prompt = "Заперто кодом"
	exit_door.action = _exit

func _keypad():
	if solved:
		return
	typed = ""
	var box = Game.hud.open_window("Введите код")
	display = Game.hud.text_in(box, "_ _ _", 40)
	var grid = GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for n in range(1, 10):
		Game.hud.button_in(grid, str(n), _digit.bind(str(n))).custom_minimum_size = Vector2(180, 50)
	Game.hud.button_in(box, "Отойти", Game.hud.close_window)

func _digit(n):
	typed += n
	display.text = typed
	if typed.length() < 3:
		return
	Game.hud.close_window()
	if typed == code:
		solved = true
		Sfx.play("success")
		unlock(exit_door)
	else:
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)

func _exit():
	if solved:
		Game.main.load_level("glitch")
	else:
		locked()
