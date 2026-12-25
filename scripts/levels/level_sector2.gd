extends "res://scripts/levels/level_sector.gd"
# Сектор 2: конвейеры над пропастью сносят вбок.

# [центр по z, скорость сноса по x]
const BELTS = [[-7.0, 2.2], [-11.0, -2.4], [-15.0, 2.8], [-19.0, -3.0]]

var markers = []

func _ready():
	build(28, 7, "СЕКТОР 2: КОНВЕЙЕР", "sector2", "Перейдите по конвейерам. Идите против сноса", false)
	pit(28, 7)
	ledge(0.0, -5.0, 7)
	ledge(-21.0, -28.0, 7)
	var rubber = B.mat(Color(0.13, 0.14, 0.17), 0.7, 0.2)
	var arrow = B.mat(Color(1.0, 0.6, 0.1), 0.4, 0.0, 0.0, 1.2)
	for belt in BELTS:
		B.box(self, Vector3(0, -0.2, belt[0]), Vector3(8, 0.4, 3.96), rubber)
		for i in 5:
			var mark = B.mesh_box(self, Vector3(-4.0 + i * 1.6, 0.012, belt[0]), Vector3(0.2, 0.02, 2.6), arrow)
			markers.append([mark, belt[1]])
	exit_to(28, "sector3")

func _physics_process(delta):
	for m in markers:
		m[0].position.x = wrapf(m[0].position.x + m[1] * delta, -3.9, 3.9)
	var p = Game.player.position
	if not Game.player.is_on_floor() or abs(p.x) > 4.3:
		return
	for belt in BELTS:
		if abs(p.z - belt[0]) < 2.0:
			Game.player.move_and_collide(Vector3(belt[1] * delta, 0, 0))
