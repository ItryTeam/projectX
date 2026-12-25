extends "res://scripts/levels/level_base.gd"
# Архив: лабиринт стеллажей, три перфокарты, терминал.

var inserted = 0
var exit_door
var screen

func _ready():
	tablet_page = "archive"
	Game.main.set_mood("archive", Color(0.012, 0.012, 0.018), Color(0.35, 0.38, 0.5), 0.3, 0.02)
	var wall = B.surface("concrete", Color(0.27, 0.28, 0.3), 0.9, 0.0, 0.04)
	var floor_m = B.surface("plate", Color(0.18, 0.17, 0.16), 0.5, 0.3, 0.06)
	shell(0, -46, 12, 7, wall, floor_m)
	D.beams(self, 0, -46, 12, 7, B.mat(Color(0.14, 0.13, 0.12), 0.6, 0.7), 8.0)
	D.dust(self, Vector3(0, 3, -23), Vector3(11, 3, 22), 500)
	var gaps = [8.0, -8.0, 6.0, -5.0]
	for i in 4:
		_row(-8.0 - i * 8.0, gaps[i])
	for i in 6:
		var z = -4.0 - i * 8.0
		lamp_at(Vector3(-6 if i % 2 == 0 else 6, 5.2, z), Color(1.0, 0.75, 0.45), 1.6, 11.0, i % 2 == 1)
		watchers.append(D.watcher(self, Vector3(11.4 if i % 2 == 0 else -11.4, 5.0, z)))
	for p in [Vector3(-10, 0, -5), Vector3(10.5, 0, -19), Vector3(-10.5, 0, -28)]:
		B.prop(self, "cabinet", p, Vector3(0.9, 1.3, 0.5), Color(0.25, 0.2, 0.14))
		B.prop(self, "drawer", p + Vector3(1.4, 0, 0), Vector3(0.8, 0.7, 0.5), Color(0.3, 0.2, 0.1))
	B.prop(self, "television", Vector3(3, 0, -44.5), Vector3(0.7, 0.6, 0.5), Color(0.1, 0.1, 0.1), 180.0)
	B.prop(self, "chair", Vector3(1.8, 0, -43), Vector3(0.5, 0.9, 0.5), Color(0.6, 0.6, 0.55), 30.0)
	_card("card1", Vector3(-10, 1.0, -13))
	_card("card2", Vector3(10, 1.0, -21))
	_card("card3", Vector3(-9, 1.0, -37))
	note("n5", Vector3(2, 0.03, -3))
	B.usable(self, Vector3(0, 0.8, -44), Vector3(2.2, 1.6, 0.8), B.mat(Color(0.14, 0.18, 0.22), 0.3, 0.7), "Терминал: вставить карту", _insert)
	screen = B.label(self, Vector3(0, 2.3, -43.8), "КАРТЫ: 0 / 3", 72, Color(0.3, 1.0, 0.5))
	exit_door = door(Vector3(8, 1.5, -45.85), Vector3(3, 3, 0.3), Color(0.3, 0.22, 0.15), "Дверь в оранжерею", _exit)
	B.label(self, Vector3(0, 4.6, -0.05), "АРХИВ ЛИЧНЫХ ДЕЛ", 110, Color(0.9, 0.8, 0.5), 180.0)
	ambient_sounds = ["clank", "drip"]
	add_horror(17.0)
	D.writing(self, Vector3(-11.9, 2.8, -20), "ОН ВСЁ ПЕРЕПИСАЛ", 90.0)
	for p in [Vector3(11, 0, -12), Vector3(-11, 0, -36), Vector3(2, 0, -42)]:
		stalkers.append(D.mannequin(self, p))
	equip()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	Assistant.set_story_mode("threatening")
	Assistant.story("archive_enter")
	Game.hud.set_goal("Найдите три перфокарты и вставьте их в терминал")

# Ряд стеллажей поперёк зала с одним проходом.
func _row(z, gap):
	var frame = B.mat(Color(0.16, 0.14, 0.11), 0.5, 0.6)
	for part in [[-12.0, gap - 1.3], [gap + 1.3, 12.0]]:
		var w = part[1] - part[0]
		var cx = (part[0] + part[1]) / 2.0
		B.box(self, Vector3(cx, 1.8, z), Vector3(w, 3.6, 0.5), frame)
		for level_y in [0.5, 1.4, 2.3, 3.2]:
			for side in [-0.4, 0.4]:
				B.mesh_box(self, Vector3(cx, level_y - 0.3, z + side), Vector3(w, 0.06, 0.35), frame)
				var x = part[0] + 0.4
				while x < part[1] - 0.4:
					var h = randf_range(0.3, 0.55)
					var tint = Color.from_hsv(snappedf(randf_range(0.05, 0.15), 0.05), snappedf(randf_range(0.2, 0.6), 0.2), snappedf(randf_range(0.2, 0.55), 0.1))
					B.mesh_box(self, Vector3(x, level_y - 0.27 + h / 2.0, z + side), Vector3(randf_range(0.18, 0.45), h, 0.28), B.mat(tint, 0.9))
					x += randf_range(0.4, 0.8)

func _card(id, pos):
	B.box(self, Vector3(pos.x, pos.y / 2.0 - 0.05, pos.z), Vector3(0.4, pos.y - 0.1, 0.4), B.mat(Color(0.2, 0.2, 0.22), 0.4, 0.8))
	pickup(id, "перфокарта", pos, Vector3(0.4, 0.06, 0.25), Color(0.2, 0.9, 0.6))

func _insert():
	for id in ["card1", "card2", "card3"]:
		if Game.has_item(id):
			Game.remove_item(id)
			inserted += 1
			Sfx.play("click")
			screen.text = "КАРТЫ: %d / 3" % inserted
			Assistant.story("file_%d" % inserted)
			if inserted == 3:
				Sfx.play("success")
				unlock(exit_door)
				Game.hud.set_goal("Пройдите в дверь справа от терминала")
			return
	Game.hud.toast("Нет перфокарты")
	Sfx.play("locked")

func _exit():
	if inserted < 3:
		locked()
	else:
		Game.main.load_level("greenhouse")
