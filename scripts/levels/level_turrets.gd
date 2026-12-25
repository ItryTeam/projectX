extends "res://scripts/levels/level_base.gd"
# Заброшенный комплекс: коридор старых турелей. Кабели ведут к Ассистенту.

const Turret = preload("res://scripts/world/turret.gd")

func _ready():
	tablet_page = "turrets"
	Game.main.set_mood("ruin", Color(0.01, 0.008, 0.006), Color(0.45, 0.38, 0.32), 0.2, 0.02)
	var wall = B.surface("concrete", Color(0.24, 0.23, 0.21), 0.95, 0.0, 0.04)
	var floor_m = B.surface("plate", Color(0.2, 0.19, 0.17), 0.6, 0.5, 0.08)
	var rust = B.surface("rust", Color(0.33, 0.17, 0.08), 0.7, 0.5, 0.08)
	shell(0, -80, 6, 5.5, wall, floor_m)
	D.beams(self, 0, -80, 6, 5.5, rust, 8.0)
	D.dust(self, Vector3(0, 2.5, -40), Vector3(5.5, 2.5, 40), 700)
	D.pipe_run(self, -1.0, -79.0, -5.5, 4.6, 0.25, rust)
	D.cables(self, -1.0, -79.0)
	for i in 9:
		var z = -5.0 - i * 9.0
		lamp_at(Vector3(0, 5.0, z), Color(1.0, 0.65, 0.35), 1.1, 9.0, i % 2 == 0, false)
	# Укрытия в шахматном порядке.
	var side = 1.0
	for z in [-9.0, -18.0, -27.0, -36.0, -45.0, -54.0, -63.0, -71.0]:
		B.box(self, Vector3(side * 1.8, 0.95, z), Vector3(3.8, 1.9, 0.7), wall)
		D.stripes(self, Vector3(side * 1.8, 0, z + 0.6), 3.5)
		side = -side
	var list = [[-3.0, -22.0, true], [3.0, -23.0, false], [3.0, -32.0, true], [-3.5, -41.0, false],
		[-3.0, -49.0, true], [4.0, -58.0, false], [3.0, -67.0, true], [-4.0, -68.0, false]]
	for item in list:
		var turret = Turret.new()
		turret.position = Vector3(item[0], 0, item[1])
		add_child(turret)
		turret.setup(item[2])
	for p in [Vector3(-5, 0, -13), Vector3(5, 0, -39), Vector3(-5, 0, -60)]:
		B.prop(self, "barrel_rust", p, Vector3(0.6, 0.9, 0.6), Color(0.4, 0.2, 0.1))
		D.mannequin(self, p + Vector3(0, 0, -2.5)).rotation.z = 1.45
	note("n8", Vector3(-4, 0.05, -3))
	D.writing(self, Vector3(-5.9, 2.2, -7), "ОНИ ВСЁ ЕЩЁ\nСЧИТАЮТ НАС", 90.0)
	D.writing(self, Vector3(5.9, 2.0, -44), "НЕ БЕГИ. ПРЯЧЬСЯ.", -90.0)
	D.writing(self, Vector3(-5.9, 2.0, -74), "ОН ОТКРЫЛ КРАНЫ САМ", 90.0)
	add_horror(22.0)
	ambient_sounds = ["drip", "clank", "knock"]
	Game.add_item("flashlight")
	Game.add_item("wrench")
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	Game.hud.set_goal("Следуйте за кабелями. Прячьтесь от красных лучей")

func _physics_process(_delta):
	var z = Game.player.position.z
	if once("cp1", z < -28.5):
		Game.player.checkpoint = Vector3(-3, 0.05, -29)
	if once("cp2", z < -55.5):
		Game.player.checkpoint = Vector3(-3, 0.05, -56)
	if once("end", z < -77.0):
		Game.main.load_level("lab12")
