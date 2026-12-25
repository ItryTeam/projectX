extends "res://scripts/levels/level_task.gd"
# Недостроенная шахта: подъём по плитам под прицелом турелей.

func _ready():
	begin(20, 56, 40, false, false, "site3", "Поднимитесь по плитам к двери наверху")
	deck(0, 0, -3, 12, 6, concrete)
	for i in 12:
		deck((i % 2) * 3.0 - 1.5, i * 0.55, -8.0 - i * 3.2, 3.0, 2.2)
		B.cylinder(self, Vector3((i % 2) * 3.0 - 1.5, i * 0.55 + 15.0, -8.0 - i * 3.2), 0.03, 30.0, rust)
	deck(0, 6.05, -50.5, 12, 11, concrete)
	deck(-10, 1.1, -14.4, 3, 3)
	turret(Vector3(-10, 1.1, -14.4), 90.0)
	deck(10, 4.95, -36.8, 3, 3)
	turret(Vector3(10, 4.95, -36.8), -90.0)
	add_shield(Vector3(3, 0, -4))
	D.writing(self, Vector3(-19.9, 7.0, -30), "ЭТАЖ 4 НЕ СУЩЕСТВУЕТ", 90.0)
	exit_at(Vector3(0, 7.55, -55.85), "site4")

func _physics_process(_delta):
	carry_update()
	var p = Game.player.position
	if once("half", p.z < -26.0 and p.y > 3.0 and Game.player.is_on_floor()):
		Game.player.checkpoint = Vector3(-1.5, 3.35, -27.2)
	if once("top", p.z < -45.5 and p.y > 5.8):
		Game.player.checkpoint = Vector3(0, 6.1, -46)
