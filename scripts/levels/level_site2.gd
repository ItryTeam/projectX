extends "res://scripts/levels/level_task.gd"
# Недостроенная камера турелей: два генератора под огнём. Есть щиты.

var generators = 0

func _ready():
	begin(12, 50, 14, true, true, "site2", "Запустите два генератора. Щит закрывает от турелей")
	for c in [[-4.0, -10.0, 5.0], [4.0, -16.0, 5.0], [-6.0, -26.0, 6.0], [2.0, -34.0, 6.0], [-4.0, -37.0, 4.0]]:
		cover(c[0], c[1], c[2])
	turret(Vector3(-4, 0, -20))
	turret(Vector3(5, 0, -28))
	turret(Vector3(10, 0, -18), -90.0)
	turret(Vector3(-6, 0, -40))
	turret(Vector3(4, 0, -42))
	turret(Vector3(-9, 0, -14), 60.0, false)
	add_shield(Vector3(2, 0, -5))
	add_shield(Vector3(-2, 0, -5))
	for i in 2:
		var pos = Vector3(-10.5, 0.7, -30) if i == 0 else Vector3(10.5, 0.7, -45)
		B.usable(self, pos, Vector3(1.2, 1.4, 1.2), rust, "Запустить генератор", _start.bind(i))
		B.label(self, pos + Vector3(0, 1.4, 0), "ГЕНЕРАТОР %d" % (i + 1), 48, Color(1.0, 0.7, 0.3))
	D.writing(self, Vector3(11.9, 3.0, -8), "КАМЕРА НЕ СДАНА\nИСПЫТАНИЯ НАЧАТЬ", -90.0)
	exit_at(Vector3(0, 1.5, -49.85), "lab5", func(): return generators == 2)

func _start(i):
	if once("generator%d" % i, true):
		generators += 1
		Sfx.play("breaker")
		Game.hud.toast("Генераторы: %d / 2" % generators)
		if generators == 1:
			Game.player.checkpoint = Game.player.position
