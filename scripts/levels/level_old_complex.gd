extends "res://scripts/levels/level_base.gd"
# Акты 3-4: заброшенный комплекс и зал Ассистента.

var concrete
var rust
var bridge
var door_hall
var door_pipes
var powered = false
var lamps = []
var pressure = 0
var gauge
var valves_solved = false
var jets = []
var presses = []
var clock = 0.0

func _ready():
	tablet_page = "old"
	concrete = B.surface("concrete", Color(0.36, 0.35, 0.32), 0.95, 0.0, 0.035)
	rust = B.surface("rust", Color(0.38, 0.19, 0.08), 0.7, 0.5, 0.08)
	Game.main.set_mood("old", Color(0.008, 0.007, 0.006), Color(0.45, 0.4, 0.34), 0.17, 0.026)
	Sfx.stop_music()  # тишина, пока не включено питание
	_hall()
	_pipes()
	_press_corridor()
	_exit_to_archive()
	_decorate()
	_horror_set()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	# На случай прямого запуска уровня инструменты выдаются.
	for id in ["wrench", "tablet", "flashlight"]:
		Game.add_item(id)
	Game.hud.set_goal("Восстановите питание моста: соберите предохранитель")
	Assistant.set_story_mode("nervous")
	Assistant.story("old_enter")

# Стена поперёк оси Z с проёмом шириной 3 по центру.
func _gate(z, half_width, height):
	var w = half_width - 1.5
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * (1.5 + w / 2.0), height / 2.0, z), Vector3(w, height, 0.6), concrete)
	B.box(self, Vector3(0, 3.0 + (height - 3.0) / 2.0, z), Vector3(3, height - 3.0, 0.6), concrete)

func _room(z_near, z_far, half_width, height):
	var length = z_near - z_far
	var zc = (z_near + z_far) / 2.0
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * (half_width + 0.3), height / 2.0, zc), Vector3(0.6, height, length), concrete)
	B.box(self, Vector3(0, height + 0.3, zc), Vector3(half_width * 2, 0.6, length), concrete)

func _floor(z_near, z_far, half_width):
	B.box(self, Vector3(0, -0.4, (z_near + z_far) / 2.0), Vector3(half_width * 2, 0.8, z_near - z_far), concrete)

func _lamp(pos, color, energy, rng, needs_power = false):
	var l = B.light(self, pos, color, 0.0 if needs_power else energy, rng)
	B.mesh_box(self, pos + Vector3(0, 0.25, 0), Vector3(0.5, 0.15, 0.5), rust)
	if needs_power:
		lamps.append([l, energy])

func _hall():
	_room(0, -30, 12, 10)
	_floor(0, -14, 12)
	_floor(-18, -30, 12)   # между ними пропасть
	B.box(self, Vector3(0, 5, 0.3), Vector3(24, 10, 0.6), concrete)
	_gate(-30, 12, 10)
	bridge = B.box(self, Vector3(-16, -0.2, -16), Vector3(2.4, 0.4, 4.4), rust)
	_lamp(Vector3(0, 5, -6), Color(1.0, 0.6, 0.25), 1.6, 14.0)
	_lamp(Vector3(-7, 7, -23), Color(1.0, 0.85, 0.6), 2.0, 18.0, true)
	_lamp(Vector3(7, 7, -23), Color(1.0, 0.85, 0.6), 2.0, 18.0, true)
	for z in [-5, -10, -22, -27]:
		for x in [-10.5, 10.5]:
			B.box(self, Vector3(x, 5, z), Vector3(1.2, 10, 1.2), concrete)
	for p in [Vector3(-8.5, 0, -3), Vector3(-7.6, 0, -3.4), Vector3(8, 0, -12)]:
		B.prop(self, "barrel", p, Vector3(0.6, 0.9, 0.6), Color(0.2, 0.3, 0.25))
	var mil_top = B.prop(self, "military_crate", Vector3(8.5, 0, -4), Vector3(1.2, 0.5, 0.6), Color(0.25, 0.3, 0.15))
	var crate_top = B.prop(self, "crate", Vector3(-8.5, 0, -11.5), Vector3(0.8, 0.8, 0.8), Color(0.45, 0.3, 0.15))
	B.prop(self, "shelves", Vector3(11, 0, -8), Vector3(0.6, 1.8, 1.6), Color(0.3, 0.3, 0.3), -90.0)
	pickup("wire", "медный провод", Vector3(-8.5, crate_top + 0.1, -11.5), Vector3(0.35, 0.15, 0.35), Color(0.9, 0.45, 0.2))
	pickup("ceramic", "керамический корпус", Vector3(8.5, mil_top + 0.12, -4), Vector3(0.2, 0.2, 0.35), Color(0.9, 0.9, 0.85))
	# Верстак и щит
	B.box(self, Vector3(-4, 0.4, -12), Vector3(2, 0.8, 0.9), rust)
	B.usable(self, Vector3(-4, 0.95, -12), Vector3(0.8, 0.3, 0.6), B.mat(Color(0.5, 0.5, 0.55), 0.4, 0.8), "Верстак: собрать предохранитель", _craft)
	B.label(self, Vector3(-4, 1.6, -12), "ВЕРСТАК", 40, Color(1, 0.75, 0.3))
	B.model(self, "tool_chest", Vector3(-6, 0, -12.2))
	B.usable(self, Vector3(4, 1.3, -13.2), Vector3(0.9, 1.2, 0.3), rust, "Щит питания моста", _fusebox)
	B.label(self, Vector3(4, 2.2, -13.0), "МОСТ / ПИТАНИЕ", 40, Color(1, 0.75, 0.3))
	B.box(self, Vector3(4, 0.35, -13.2), Vector3(0.3, 0.7, 0.25), rust)
	B.box(self, Vector3(5.2, 0.5, -13.2), Vector3(0.3, 1.0, 0.3), rust)
	B.model(self, "power_box", Vector3(5.2, 1.0, -13.2))
	note("n1", Vector3(10.5, 0.05, -2.5))
	note("n2", Vector3(-4.7, 0.83, -12))
	door_hall = door(Vector3(0, 1.5, -30), Vector3(3, 3, 0.3), Color(0.3, 0.22, 0.15), "Гермодверь", _open_hall)

func _craft():
	if Game.has_item("wire") and Game.has_item("ceramic"):
		Game.remove_item("wire")
		Game.remove_item("ceramic")
		Game.add_item("fuse")
		Game.hud.toast("Собран предохранитель")
		Sfx.play("success")
	else:
		Game.hud.toast("Нужны медный провод и керамический корпус")

func _fusebox():
	if powered:
		return
	if not Game.has_item("fuse"):
		Game.hud.toast("Пустое гнездо предохранителя")
		return
	Game.remove_item("fuse")
	powered = true
	Sfx.play("breaker")
	Sfx.music("old")
	Sfx.play_at(self, "elevator", Vector3(0, 0, -16), 4.0)
	for pair in lamps:
		pair[0].light_energy = pair[1]
	var t = create_tween()
	t.tween_property(bridge, "position:x", 0.0, 3.0)
	Game.hud.set_goal("Перейдите мост и откройте гермодверь")
	Assistant.story("power_on")

func _open_hall():
	if powered:
		open_door(door_hall)
	else:
		locked()

func _pipes():
	_room(-30, -56, 8, 6)
	_floor(-30, -56, 8)
	_gate(-56, 8, 6)
	for x in [-7.4, -6.8, 6.8, 7.4]:
		B.cylinder(self, Vector3(x, 4.6, -43), 0.25, 26.0, rust, Vector3(90, 0, 0))
	for z in [-33, -44, -52]:
		_lamp(Vector3(0, 5.2, z), Color(1.0, 0.5, 0.2), 1.5, 12.0)
	for i in 2:
		var z = -37.0 - i * 7.0
		var steam = D.particles(self, Vector3(0, 0.2, z), Vector3(8, 0.1, 0.25), 420, Color(0.9, 0.93, 0.96, 0.5), 0.55, 0.5, Vector3(0, 5.0, 0), 0.6)
		steam.preprocess = 0.0
		steam.emitting = false
		steam.process_material.spread = 14.0
		steam.process_material.initial_velocity_min = 3.0
		B.cylinder(self, Vector3(0, 0.05, z), 0.12, 16.0, rust, Vector3(0, 0, 90))
		jets.append({"node": steam, "sound": Sfx.loop_at(self, "steam_loop", Vector3(0, 1, z), -2.0, false), "z": z, "offset": i * 1.5})
	var data = [[-3.0, "А: +3", 3], [0.0, "Б: +5", 5], [3.0, "В: -2", -2]]
	for v in data:
		B.usable(self, Vector3(v[0], 1.1, -52.5), Vector3(0.7, 0.7, 0.3), B.mat(Color(0.6, 0.08, 0.05), 0.5, 0.6), "Повернуть вентиль " + v[1], _valve.bind(v[2]))
		B.label(self, Vector3(v[0], 1.8, -52.3), v[1], 48)
	gauge = B.label(self, Vector3(0, 3.6, -55.6), "ДАВЛЕНИЕ: 0 / 7", 96, Color(1.0, 0.7, 0.2))
	B.prop(self, "barrel_rust", Vector3(-6, 0, -49), Vector3(0.6, 0.9, 0.6), Color(0.4, 0.2, 0.1))
	B.prop(self, "utility_box", Vector3(6.5, 0, -50), Vector3(0.5, 1.2, 0.8), Color(0.3, 0.35, 0.3), -90.0)
	note("n3", Vector3(6, 0.05, -32))
	door_pipes = door(Vector3(0, 1.5, -56), Vector3(3, 3, 0.3), Color(0.3, 0.22, 0.15), "Гермодверь котельной", _try_pipes)

func _valve(amount):
	if valves_solved:
		return
	Sfx.play("valve")
	pressure = max(0, pressure + amount)
	if pressure > 10:
		pressure = 0
		Game.hud.flash_screen(Color(0.8, 0.8, 0.8))
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)
	gauge.text = "ДАВЛЕНИЕ: %d / 7" % pressure
	if pressure == 7:
		valves_solved = true
		Sfx.play("success")
		gauge.modulate = Color(0.3, 1.0, 0.4)
		open_door(door_pipes)
		Assistant.set_story_mode("threatening")
		Assistant.story("valves_done")
		Game.hud.set_goal("Пройдите прессовый цех")

func _try_pipes():
	if not valves_solved:
		locked()

func _press_corridor():
	_room(-56, -76, 2, 4)
	_floor(-56, -76, 2)
	_lamp(Vector3(0, 3.6, -58), Color(1.0, 0.25, 0.15), 1.2, 9.0)
	_lamp(Vector3(0, 3.6, -74), Color(1.0, 0.25, 0.15), 1.2, 9.0)
	var zs = [-61.0, -66.5, -72.0]
	for i in 3:
		var block = B.mesh_box(self, Vector3(0, 3.0, zs[i]), Vector3(3.9, 1.0, 1.6), rust)
		presses.append({"node": block, "z": zs[i], "offset": i * 0.9})

func _physics_process(delta):
	clock += delta
	var p = Game.player.position
	for j in jets:
		var on = fmod(clock + j["offset"], 3.0) < 1.3
		if on != j["node"].emitting:
			j["node"].emitting = on
			if on:
				j["sound"].play()
			else:
				j["sound"].stop()
		if on and abs(p.z - j["z"]) < 0.5:
			Game.player.respawn()
	for pr in presses:
		# Цикл 3.5 с: наверху 2 с, удар, внизу, подъём.
		var c = fmod(clock + pr["offset"], 3.5)
		var y = 3.0
		if c > 2.0 and c < 2.2:
			y = lerp(3.0, 0.5, (c - 2.0) / 0.2)
		elif c >= 2.2 and c < 2.8:
			y = 0.5
		elif c >= 2.8:
			y = lerp(0.5, 3.0, (c - 2.8) / 0.7)
		if y <= 0.5 and pr["node"].position.y > 0.5:
			Sfx.play_at(self, "press", pr["node"].position)
		pr["node"].position.y = y
		if y < 1.9 and abs(p.z - pr["z"]) < 0.9:
			Game.player.respawn()
	if once("cp_bridge", p.z < -19):
		Game.player.checkpoint = Vector3(0, 0.05, -20)
	if once("pipes", p.z < -31.5):
		Game.player.checkpoint = Vector3(0, 0.05, -32)
		Game.hud.set_goal("Доведите давление до 7")
		Assistant.story("pipes_enter")
	if once("press", p.z < -57):
		Game.player.checkpoint = Vector3(0, 0.05, -57.5)
		Assistant.story("press_enter")

func _exit_to_archive():
	door(Vector3(0, 1.5, -76), Vector3(3, 3, 0.3), Color(0.2, 0.2, 0.22), "Дверь на стройку", Game.main.load_level.bind("site1"))
	for x in [-1.75, 1.75]:
		B.box(self, Vector3(x, 2, -76), Vector3(0.5, 4, 0.6), concrete)
	B.box(self, Vector3(0, 3.5, -76), Vector3(3, 1, 0.6), concrete)

func _decorate():
	var steel = B.mat(Color(0.16, 0.14, 0.12), 0.6, 0.7)
	D.beams(self, 0, -30, 12, 10, steel, 7.5)
	D.beams(self, -30, -56, 8, 6, steel, 6.5)
	D.beams(self, -56, -76, 2, 4, steel, 4.0)
	D.dust(self, Vector3(0, 4, -15), Vector3(11, 4, 15), 500)
	D.dust(self, Vector3(0, 3, -43), Vector3(7, 3, 13), 250)
	for x in [-11.4, 11.4]:
		D.pipe_run(self, -0.5, -29.5, x, 7.5, 0.3, rust)
	for z in [-13.8, -18.2]:
		D.stripes(self, Vector3(0, 0, z), 6.0)
	for z in [-61.0, -66.5, -72.0]:
		D.stripes(self, Vector3(0, 0, z + 1.1), 4.0)
	# Перила у пропасти
	for z in [-13.95, -18.05]:
		for side in [-1.0, 1.0]:
			B.mesh_box(self, Vector3(side * 7.0, 1.05, z), Vector3(10, 0.08, 0.08), rust)
			for i in 6:
				B.mesh_box(self, Vector3(side * (2.0 + i * 2.0), 0.52, z), Vector3(0.08, 1.05, 0.08), rust)
	B.prop(self, "extinguisher", Vector3(-11.5, 0, -18.8), Vector3(0.22, 0.6, 0.22), Color(0.6, 0.05, 0.03))
	B.model(self, "ladder", Vector3(-11.7, 0, -25), 90.0, false)
	B.model(self, "sconce", Vector3(-7.9, 2.4, -48), 90.0, false)
	B.model(self, "pipe_lamp", Vector3(6.8, 0, -31.5), 0.0, false)
	for p in [Vector3(-10.5, 0, -28), Vector3(10.8, 0, -27), Vector3(10, 0, -28.5)]:
		B.prop(self, "barrel_rust", p, Vector3(0.6, 0.9, 0.6), Color(0.4, 0.2, 0.1))
	for i in 30:
		var p = Vector3(randf_range(-11, 11), 0.04, randf_range(-29, -19))
		var chunk = B.mesh_box(self, p, Vector3(randf_range(0.1, 0.5), 0.08, randf_range(0.1, 0.5)), concrete)
		chunk.rotation.y = randf() * TAU
	watchers.append(D.watcher(self, Vector3(11.4, 4.5, -28)))
	watchers.append(D.watcher(self, Vector3(-7.4, 4, -54)))
	ambient_sounds = ["drip", "clank"]

func _horror_set():
	D.writing(self, Vector3(-11.9, 2.4, -8), "НЕ ВЕРЬ ЕМУ", 90.0)
	D.writing(self, Vector3(11.9, 3.0, -23), "412 ИМЁН\nНИ ОДНОЙ МОГИЛЫ", -90.0)
	D.writing(self, Vector3(-7.9, 2.2, -40), "ГАЗ ШЁЛ СНИЗУ", 90.0)
	D.writing(self, Vector3(1.95, 1.8, -64), "БЕГИ", -90.0)
	for p in [Vector3(-9.5, 0, -27), Vector3(9.5, 0, -2), Vector3(6.5, 0, -41), Vector3(-6.8, 0, -53)]:
		stalkers.append(D.mannequin(self, p))
	# Подвешенные учебные манекены.
	for p in [Vector3(-5, 5.5, -16), Vector3(3, 6.2, -17), Vector3(8, 4.8, -15)]:
		D.mannequin(self, p)
		B.cylinder(self, p + Vector3(0, 3.2, 0), 0.015, 2.8, B.mat(Color(0.1, 0.08, 0.05)))
	for i in lamps.size() + 3:
		var l = B.light(self, Vector3(randf_range(-6, 6), 3.0, -34.0 - i * 4.0), Color(1.0, 0.25, 0.1), 0.6, 5.0)
		flickers.append([l, 0.6, randf() * 10.0])
	add_horror(15.0)
	for p in [Vector3(-11, 0, -25), Vector3(11, 0, -25), Vector3(-11, 0, -7)]:
		D.scaffold(self, p, 9.0)
