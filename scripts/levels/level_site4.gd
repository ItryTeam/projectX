extends "res://scripts/levels/level_task.gd"
# Недостроенная камера кубов: две плиты выдвигают мост через провал.

var bridge
var open = false

func _ready():
	begin(10, 40, 12, false, true, "site4", "Поставьте кубы на плиты своего цвета")
	deck(0, 0, -11, 20, 22, concrete)
	deck(0, 0, -34, 20, 12, concrete)
	for z in [-22.3, -27.7]:
		B.box(self, Vector3(0, -6, z), Vector3(20, 11, 0.6), concrete)
		D.stripes(self, Vector3(0, 0, -21.7 if z > -25.0 else -28.3), 18.0)
	bridge = deck(-22, 0, -25, 4, 6.2)
	cover(-4, -11.5, 4.0)
	cover(4, -8, 4.0)
	cover(0, -31, 3.0)
	turret(Vector3(-3, 0, -16))
	turret(Vector3(8, 0, -14), -90.0)
	turret(Vector3(4, 0, -35))
	add_cube(Vector3(7.5, 0, -4), 0)
	add_cube(Vector3(-7, 0, -20), 1)
	add_plate(Vector3(4, 0, -11), 0)
	add_plate(Vector3(-4, 0, -6), 1)
	add_shield(Vector3(0, 0, -4))
	exit_at(Vector3(0, 1.5, -39.85), "lab7")

func _physics_process(_delta):
	carry_update()
	if not open and plates_ready():
		open = true
		Sfx.play("success")
		Sfx.play_at(self, "door", Vector3(0, 0, -25), 4.0)
		create_tween().tween_property(bridge, "position:x", 0.0, 2.5)
		Game.hud.set_goal("Перейдите по мосту")
	if once("far", Game.player.position.z < -28.5 and Game.player.is_on_floor()):
		Game.player.checkpoint = Vector3(0, 0.05, -29)
