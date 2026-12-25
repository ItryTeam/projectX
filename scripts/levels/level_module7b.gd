extends "res://scripts/levels/level_base.gd"
# Акты 1-2: стерильный модуль 7-B и скрытый проход. Ось "вперёд" = -Z.

const Wiring = preload("res://scripts/puzzles/wiring_panel.gd")

var wall
var floor_m
var door_start
var door_exit
var rust_door
var wiring
var step = 0          # 0 инструменты, 1 панель, 2 коридор, 3 системы, 4 выход
var system_index = 0
var lamps = []
var left_start = false
var hum
var break_wall
var wall_hits = 0

func _ready():
	var dirty = Game.abandoned
	step_sound = "concrete" if dirty else "clean"
	wall = B.mat(Color(0.42, 0.40, 0.35) if dirty else Color(0.92, 0.94, 0.95), 0.35, 0.0, 0.03 if dirty else 0.0)
	floor_m = B.mat(Color(0.25, 0.24, 0.22) if dirty else Color(0.62, 0.66, 0.70), 0.25, 0.1, 0.03 if dirty else 0.0)
	if dirty:
		Game.main.set_mood("old", Color(0.02, 0.025, 0.02), Color(0.3, 0.33, 0.3), 0.25, 0.04)
	else:
		Game.main.set_mood("clean", Color(0.8, 0.82, 0.85), Color(0.9, 0.93, 1.0), 0.35, 0.0)
	_start_room()
	_corridor()
	_systems_room()
	_passage()
	_decorate()
	Game.player.teleport(Vector3(0, 0.05, 3.2))
	wiring = Wiring.new()
	if dirty:
		_setup_abandoned()
	elif is_final():
		_resume()
	else:
		# Выход из сектора 1 в конце коридора.
		door(Vector3(0, 1.75, -30.8), Vector3(4, 3.5, 0.2), Color(0.45, 0.6, 0.72), "Сектор 2", Game.main.load_level.bind("sector2"))
		B.label(self, Vector3(0, 2.9, -30.65), "СЕКТОР 2", 60)
		Game.hud.set_goal("Возьмите ключ, планшет и фонарь со стола")
		Assistant.story("wake")
		_wake_up()

# false - сектор 1 (пробуждение), true - сектор 6 (зал систем).
func is_final():
	return false

func _wake_up():
	# Игрок лежит и медленно поднимает голову.
	var p = Game.player
	p.head.rotation = Vector3(1.2, 0, 0.5)
	var t = create_tween()
	t.tween_interval(1.0)
	t.tween_property(p.head, "rotation", Vector3.ZERO, 2.0).set_trans(Tween.TRANS_SINE)

func _resume():
	equip()
	step = 3
	open_door(door_start)
	Game.player.teleport(Vector3(0, 0.05, -29.0))
	Game.hud.set_goal("Активируйте системы по порядку (Tab)")
	Assistant.story("systems_start")

func _slab(x, z, w, d, h):
	B.box(self, Vector3(x, -0.25, z), Vector3(w, 0.5, d), floor_m)
	B.box(self, Vector3(x, h + 0.25, z), Vector3(w, 0.5, d), wall)

func _lamp(pos, energy = 1.2):
	if Game.abandoned and randf() < 0.6:
		return
	B.mesh_box(self, pos, Vector3(1.6, 0.05, 0.4), B.mat(Color(1, 1, 1), 0.5, 0.0, 0.0, 1.5))
	B.light(self, pos - Vector3(0, 0.3, 0), Color(0.95, 0.97, 1.0), energy, 9.0)

func _decorate():
	var seam = B.mat(Color(0.35, 0.4, 0.45), 0.4, 0.5)
	var accent = B.mat(Color(1.0, 0.5, 0.1), 0.4, 0.0, 0.0, 0.0 if Game.abandoned else 1.2)
	# Швы стеновых панелей и светящиеся полосы.
	for z in [-4.0, -2.0, 2.0, 4.0]:
		for x in [-4.995, 4.995]:
			B.mesh_box(self, Vector3(x, 2, z), Vector3(0.015, 4, 0.04), seam)
	for x in [-1.995, 1.995]:
		for z in [-9.0, -15.0, -21.0, -29.0]:
			B.mesh_box(self, Vector3(x, 1.75, z), Vector3(0.015, 3.5, 0.04), seam)
		B.mesh_box(self, Vector3(x, 0.08, -13.5), Vector3(0.02, 0.06, 17), accent)
	for x in [-2.5, 2.5]:
		B.mesh_box(self, Vector3(x, 0.006, -0.5), Vector3(0.08, 0.012, 9), accent)
	for p in [Vector3(4.3, 0, -4.3), Vector3(-4.3, 0, -4.3), Vector3(-5.4, 0, -32), Vector3(5.4, 0, -32), Vector3(5.4, 0, -42)]:
		D.plant(self, p, 1.1)
	B.prop(self, "chair", Vector3(-2.1, 0, 0.9), Vector3(0.45, 0.8, 0.45), Color(0.85, 0.87, 0.9), -90.0)
	B.prop(self, "extinguisher", Vector3(1.7, 0, -6.0), Vector3(0.22, 0.6, 0.22), Color(0.75, 0.05, 0.03))
	# Мониторы с надписями
	var screen = B.mat(Color(0.03, 0.12, 0.18), 0.15, 0.3, 0.0, 0.6)
	for x in [-3.5, 3.5]:
		B.mesh_box(self, Vector3(x, 2.4, -4.83), Vector3(1.6, 0.9, 0.04), screen)
		B.label(self, Vector3(x, 2.4, -4.8), "ПРОДУКТИВНОСТЬ\n0%" if x < 0 else "ДНЕЙ БЕЗ\nПОСЕТИТЕЛЕЙ: 14610", 28, Color(0.5, 0.9, 1.0))
	if not Game.abandoned:
		watchers.append(D.watcher(self, Vector3(4.6, 3.4, 4.6)))
		watchers.append(D.watcher(self, Vector3(-5.8, 3.4, -42.3)))
		hum = Sfx.loop_at(self, "hum_loop", Vector3(0, 3.5, 0), -10.0)
	else:
		D.dust(self, Vector3(0, 2, -18), Vector3(4, 2, 22), 400)
		ambient_sounds = ["drip", "clank"]

func _start_room():
	_slab(0, 0, 10.5, 10, 4)
	B.box(self, Vector3(0, 2, 5.25), Vector3(10.5, 4, 0.5), wall)
	B.box(self, Vector3(-5.25, 2, 0), Vector3(0.5, 4, 10), wall)
	B.box(self, Vector3(5.25, 2, 0), Vector3(0.5, 4, 10), wall)
	for x in [-3.15, 3.15]:
		B.box(self, Vector3(x, 2, -5.0), Vector3(4.2, 4, 0.3), wall)
	B.box(self, Vector3(0, 3.3, -5.0), Vector3(2.1, 1.4, 0.3), wall)
	door_start = door(Vector3(0, 1.3, -5.0), Vector3(2.1, 2.6, 0.2), Color(0.45, 0.6, 0.72), "Дверь коридора", _try_start_door)
	B.mesh_box(self, Vector3(0, 3.2, -4.82), Vector3(3.4, 0.6, 0.04), B.mat(Color(0.08, 0.1, 0.13)))
	B.label(self, Vector3(0, 3.2, -4.78), "ОБУЧАЮЩИЙ МОДУЛЬ 7-B", 48)
	_lamp(Vector3(-2, 3.95, 0))
	_lamp(Vector3(2, 3.95, 0))
	# Капсула сна и стол
	B.box(self, Vector3(0, 0.2, 4.4), Vector3(2.2, 0.4, 0.9), B.mat(Color(0.7, 0.75, 0.8), 0.2, 0.5))
	var top = B.prop(self, "desk", Vector3(-3.2, 0, -1.0), Vector3(0.9, 0.8, 2.2), Color(0.75, 0.77, 0.8), 90.0)
	if not Game.abandoned and not is_final():
		pickup("wrench", "гаечный ключ", Vector3(-3.2, top + 0.09, -1.6), Vector3(0.35, 0.12, 0.6), Color(0.7, 0.15, 0.1), "wrench")
		pickup("tablet", "планшет", Vector3(-3.2, top + 0.09, -1.0), Vector3(0.3, 0.06, 0.42), Color(0.1, 0.25, 0.5))
		pickup("flashlight", "фонарь", Vector3(-3.2, top + 0.09, -0.4), Vector3(0.14, 0.14, 0.38), Color(0.95, 0.7, 0.1))
	# Неисправный щиток
	B.usable(self, Vector3(4.9, 1.4, -1.5), Vector3(0.2, 1.0, 1.4), B.mat(Color(0.9, 0.45, 0.1), 0.4, 0.4), "Починить щиток", _use_panel)
	B.label(self, Vector3(4.78, 2.2, -1.5), "ЩИТОК", 40, Color(0.9, 0.45, 0.1), -90.0)
	B.prop(self, "plastic_crate", Vector3(4.2, 0, 3.8), Vector3(0.6, 0.4, 0.5), Color(0.2, 0.4, 0.7))

func _corridor():
	_slab(0, -18, 4.5, 26, 3.5)
	B.box(self, Vector3(2.25, 1.75, -18), Vector3(0.5, 3.5, 26), wall)
	B.box(self, Vector3(-2.25, 1.75, -18), Vector3(0.5, 3.5, 26), wall)
	for z in [-8, -16, -27]:
		_lamp(Vector3(0, 3.45, z))
	B.box(self, Vector3(0, 2.4, -12), Vector3(4, 2.2, 0.4), B.mat(Color(0.95, 0.6, 0.15), 0.5))
	B.label(self, Vector3(0, 1.8, -11.75), "ПРИГНИТЕСЬ", 48, Color.BLACK)
	B.box(self, Vector3(0, 0.3, -17), Vector3(4, 0.6, 0.3), B.mat(Color(0.95, 0.6, 0.15), 0.5))

func _systems_room():
	_slab(0, -37, 12.5, 12, 4)
	for x in [-6.25, 6.25]:
		B.box(self, Vector3(x, 2, -37), Vector3(0.5, 4, 12), wall)
	for x in [-4.125, 4.125]:
		B.box(self, Vector3(x, 2, -31), Vector3(4.25, 4, 0.3), wall)
	B.box(self, Vector3(3.71, 2, -43), Vector3(5.2, 4, 0.3), wall)
	# Слева от выхода - проём секретного прохода x -5..-3.
	B.box(self, Vector3(-5.66, 2, -43), Vector3(1.32, 4, 0.3), wall)
	B.box(self, Vector3(-2.06, 2, -43), Vector3(1.88, 4, 0.3), wall)
	B.box(self, Vector3(-4, 3.25, -43), Vector3(2, 1.5, 0.3), wall)
	if Game.abandoned:
		rust_door = door(Vector3(-4, 1.25, -43.05), Vector3(2.0, 2.5, 0.15), Color(0.36, 0.17, 0.07), "Открыть ржавую дверь", _open_rust)
	else:
		# Здесь проход заложен: странная стена теперь в переходе перед сектором 5.
		B.box(self, Vector3(-4, 1.25, -43), Vector3(2, 2.5, 0.3), wall)
	B.box(self, Vector3(0, 3.3, -43), Vector3(2.4, 1.4, 0.3), wall)
	door_exit = door(Vector3(0, 1.3, -43), Vector3(2.3, 2.6, 0.2), Color(0.3, 0.6, 0.4), "Выход", _try_exit_door)
	B.label(self, Vector3(0, 3.1, -42.8), "ВЫХОД", 56, Color(0.2, 0.8, 0.4))
	# Тупик за выходом
	_slab(0, -45, 4, 4, 3)
	if Game.abandoned:
		_breakable_end()
	else:
		B.box(self, Vector3(0, 1.5, -47), Vector3(4, 3, 0.3), wall)
	for x in [-2.0, 2.0]:
		B.box(self, Vector3(x, 1.5, -45), Vector3(0.3, 3, 4), wall)
	_lamp(Vector3(0, 3.95, -37), 1.8)
	var names = ["ВЕНТИЛЯЦИЯ", "СВЕТ", "СВЯЗЬ"]
	var xs = [3.5, -4.0, 0.5]
	var zs = [-40.0, -36.0, -33.5]
	lamps = []
	for i in 3:
		B.usable(self, Vector3(xs[i], 0.6, zs[i]), Vector3(0.8, 1.2, 0.5), B.mat(Color(0.2, 0.24, 0.3), 0.3, 0.7), "Включить: " + names[i], _system.bind(i))
		B.label(self, Vector3(xs[i], 1.6, zs[i]), names[i], 36, Color(0.1, 0.3, 0.5))
		lamps.append(B.mesh_box(self, Vector3(xs[i], 1.3, zs[i]), Vector3(0.15, 0.15, 0.15), B.mat(Color(1, 0.2, 0.2), 0.5, 0.0, 0.0, 2.0)))

func _passage():
	var concrete = B.mat(Color(0.32, 0.3, 0.27), 0.95, 0.0, 0.04)
	B.box(self, Vector3(-4, -0.25, -46.65), Vector3(2.0, 0.5, 7.3), concrete)
	B.box(self, Vector3(-4, 2.75, -46.65), Vector3(2.0, 0.5, 7.3), concrete)
	for x in [-5.2, -2.8]:
		B.box(self, Vector3(x, 1.25, -46.65), Vector3(0.4, 2.5, 7.0), concrete)
	B.box(self, Vector3(-4, 1.25, -50.5), Vector3(2.8, 2.5, 0.4), concrete)
	B.light(self, Vector3(-4, 2.2, -49), Color(1.0, 0.55, 0.2), 0.8, 5.0)

func on_item(_id):
	if not Game.abandoned and step == 0 and Game.has_item("wrench") and Game.has_item("tablet") and Game.has_item("flashlight"):
		step = 1
		Game.hud.set_goal("Почините щиток на восточной стене")
		Assistant.story("tools_done")

func _use_panel():
	if step != 1:
		locked()
		return
	wiring.open(_panel_done)

func _panel_done():
	step = 2
	open_door(door_start)
	Game.hud.set_goal("Пройдите тестовый коридор")
	Assistant.story("panel_done")

func _try_start_door():
	if step < 2 and not Game.abandoned:
		locked()

func _system(i):
	if step != 3:
		locked()
		return
	if i != system_index:
		system_index = 0
		for l in lamps:
			l.material_override = B.mat(Color(1, 0.2, 0.2), 0.5, 0.0, 0.0, 2.0)
		Assistant.react("wrong", 3.0)
		Sfx.play("wrong")
		Game.hud.toast("Сбой последовательности")
		return
	lamps[i].material_override = B.mat(Color(0.2, 1, 0.4), 0.5, 0.0, 0.0, 2.0)
	system_index += 1
	Sfx.play("success" if system_index == 3 else "tone_%d" % system_index)
	if system_index == 3:
		step = 4
		open_door(door_exit)
		Game.hud.set_goal("Пройдите в выход")
		Assistant.story("systems_done")

func _try_exit_door():
	if step < 4:
		locked()

func _open_rust():
	open_door(rust_door)

func _setup_abandoned():
	tablet_page = "abandoned"
	Game.add_item("flashlight")
	Game.add_item("tablet")
	pickup("wrench", "ржавый ключ", Vector3(-1.2, 0.1, -40.0), Vector3(0.35, 0.12, 0.6), Color(0.7, 0.25, 0.1), "wrench")
	Game.player.flash.visible = true
	open_door(door_start)
	open_door(door_exit)
	note("ab", Vector3(-2.0, 0.05, 0.0))
	Game.hud.set_goal("Осмотритесь. Здесь тихо.")
	D.writing(self, Vector3(-4.95, 2.0, 1.0), "ЕГО БОЛЬШЕ НЕТ?", 90.0)
	D.writing(self, Vector3(1.95, 1.9, -18.0), "ЗА ВЫХОДОМ НЕ СТЕНА", -90.0)
	D.writing(self, Vector3(-6.0, 2.6, -36.0), "МЫ НЕ УШЛИ", 90.0)
	for p in [Vector3(3.8, 0, -3.0), Vector3(-5.2, 0, -40.0), Vector3(1.4, 0, -28.0)]:
		stalkers.append(D.mannequin(self, p))
	add_horror(16.0)

# Треснувшая стена за выходом и тоннель за ней.
func _breakable_end():
	break_wall = B.usable(self, Vector3(0, 1.5, -47), Vector3(4, 3, 0.3), wall, "Стена в трещинах. Ударить ключом", _hit_wall)
	var crack = B.mat(Color(0.02, 0.02, 0.02))
	for v in [[0.0, 0.2, 40.0], [0.3, -0.3, -55.0], [-0.5, 0.5, -30.0], [0.6, 0.6, 70.0], [-0.3, -0.6, 15.0]]:
		B.mesh_box(break_wall, Vector3(v[0], v[1], 0.16), Vector3(0.04, 1.3, 0.02), crack).rotation_degrees.z = v[2]
	_slab(0, -50, 4, 6, 3)
	for x in [-2.0, 2.0]:
		B.box(self, Vector3(x, 1.5, -50), Vector3(0.3, 3, 6), wall)
	B.light(self, Vector3(0, 2, -52), Color(0.4, 0.6, 1.0), 1.0, 7.0)

func _hit_wall():
	if not Game.has_item("wrench"):
		Game.hud.toast("Нечем. Нужен ключ")
		return
	wall_hits += 1
	Game.player.shake = 0.07
	if wall_hits < 3:
		Sfx.play("wall_hit")
		break_wall.position.z -= 0.04
		return
	Sfx.play("wall_break")
	break_wall.queue_free()
	Game.hud.set_goal("Идите в пролом")
	for i in 24:
		var chunk = RigidBody3D.new()
		chunk.position = Vector3(randf_range(-1.7, 1.7), randf_range(0.3, 2.7), -47)
		chunk.collision_layer = 2
		var size = Vector3(randf_range(0.2, 0.55), randf_range(0.2, 0.55), 0.3)
		B.mesh_box(chunk, Vector3.ZERO, size, wall)
		var cs = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		chunk.add_child(cs)
		add_child(chunk)
		chunk.apply_impulse(Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-5, -2)))

func _physics_process(_delta):
	if Game.abandoned:
		if once("breach", wall_hits >= 3 and inside(-2, 2, -53, -50.5)):
			Game.main.load_level("abyss")
		return
	if once("left", Game.player.position.z < -8):
		left_start = true
	if left_start and inside(-5, 5, 0, 5):
		Assistant.react("return", 60.0)
	if once("corridor", step == 2 and inside(-2, 2, -31, -19)):
		Game.player.checkpoint = Vector3(0, 0.05, -20)
		Game.hud.set_goal("Пройдите в сектор 2")
		Assistant.story("corridor_done")
	if once("obedient", step == 4 and inside(-2, 2, -47, -44)):
		var box = Game.hud.open_window("Концовка: образцовый сотрудник", true)
		Game.hud.window_locked = true
		Game.hud.text_in(box, "Вы прошли обучение. Ассистент поставил вам «удовлетворительно» и разбудил заново, чтобы закрепить материал.\n\nКажется, в одном из переходов панель висела криво.")
		Game.hud.button_in(box, "Проснуться", Game.main.wake_in_module.bind(false))
