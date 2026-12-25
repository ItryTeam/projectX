extends "res://scripts/levels/level_task.gd"
# Недостроенный пролёт: топливо -> генератор -> крановая платформа -> балки над пустотой.

var powered = false
var crane
var clock = 0.0

func _ready():
	begin(30, 90, 36, false, false, "site1", "Найдите топливо и запустите генератор крана")
	deck(0, 0, -5, 12, 10, concrete)
	deck(-8.75, 0, -6, 5.5, 1.2)
	deck(-14, 0, -6, 5, 5)
	pickup("fuel", "канистра топлива", Vector3(-15, 0.25, -6), Vector3(0.45, 0.5, 0.3), Color(0.8, 0.12, 0.05))
	B.usable(self, Vector3(4, 0.6, -8.5), Vector3(1.4, 1.2, 0.8), rust, "Генератор крана", _generator)
	crane = AnimatableBody3D.new()
	crane.position = Vector3(0, -0.2, -12.5)
	add_child(crane)
	B.mesh_box(crane, Vector3.ZERO, Vector3(5, 0.4, 5), B.mat(Color(0.8, 0.55, 0.05), 0.6, 0.5))
	for x in [-2.4, 2.4]:
		for z in [-2.4, 2.4]:
			B.cylinder(crane, Vector3(x, 12, z), 0.03, 24.0, rust)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(5, 0.4, 5)
	cs.shape = shape
	crane.add_child(cs)
	# Средняя площадка с турелью.
	deck(0, 0, -47, 18, 10, concrete)
	cover(2.5, -47, 0.6, 6.0)
	turret(Vector3(7, 0, -47), -90.0)
	# Балки.
	deck(0, 0, -57, 1.2, 10)
	deck(0, 0, -63.5, 3, 3)
	deck(4, 0, -63.5, 5, 1.2)
	deck(8, 0, -63.5, 3, 3)
	deck(8, 0, -71.5, 1.2, 13)
	deck(0, 0, -84, 20, 12, concrete)
	for i in 8:
		B.mesh_box(self, Vector3(-20 + (i % 2) * 40, -20, -10 - i * 11), Vector3(2.5, 60, 2.5), concrete)
	D.writing(self, Vector3(-29.9, 4.0, -45), "СТРОЙКА ОСТАНОВЛЕНА 1991", 90.0)
	exit_at(Vector3(0, 1.5, -89.85), "site2")

func _generator():
	if powered:
		return
	if not Game.has_item("fuel"):
		Game.hud.toast("Бак пуст")
		Sfx.play("locked")
		return
	Game.remove_item("fuel")
	powered = true
	Sfx.play("breaker")
	Sfx.loop_at(crane, "hum_loop", Vector3.ZERO, 0.0)
	Game.hud.set_goal("Переправьтесь на крановой платформе и идите по балкам")

func _physics_process(delta):
	carry_update()
	if powered:
		# Цикл: 3 с стоит, 7 с едет, 3 с стоит, 7 с обратно.
		clock += delta
		var c = fmod(clock, 20.0)
		var k = clamp((c - 3.0) / 7.0, 0.0, 1.0) if c < 13.0 else 1.0 - clamp((c - 13.0) / 7.0, 0.0, 1.0)
		crane.position = Vector3(0, -0.2, lerp(-12.5, -39.5, k))
	var p = Game.player.position
	if once("mid", p.z < -42.5 and p.y > -0.5 and Game.player.is_on_floor()):
		Game.player.checkpoint = Vector3(0, 0.05, -43)
	if once("end", p.z < -79.0 and p.y > -0.5):
		Game.player.checkpoint = Vector3(0, 0.05, -80)
