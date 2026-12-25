extends "res://scripts/levels/level_base.gd"
# Реакторный колодец: подвижные платформы и цикл охлаждения (запомнить последовательность).

var movers = []
var rings = []
var rods = []
var rod_lights = []
var sequence = []
var entered = 0
var round_index = 0
var playing = false
var done = false
var clock = 0.0
var core_light
var exit_door

const COLORS = [Color(1.0, 0.2, 0.15), Color(0.2, 1.0, 0.35), Color(0.25, 0.5, 1.0), Color(1.0, 0.85, 0.15)]

func _ready():
	tablet_page = "reactor"
	step_sound = "metal"
	Game.main.set_mood("reactor", Color(0.02, 0.008, 0.006), Color(0.55, 0.35, 0.3), 0.3, 0.018)
	var wall = B.surface("concrete", Color(0.24, 0.21, 0.2), 0.95, 0.0, 0.04)
	var metal = B.surface("plate", Color(0.3, 0.3, 0.32), 0.45, 0.8, 0.1)
	var rust = B.surface("rust", Color(0.36, 0.17, 0.07), 0.7, 0.5, 0.08)
	shell(0, -44, 14, 24, wall, metal, false)
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * 14.3, -12, -22), Vector3(0.6, 24, 44), wall)
	B.box(self, Vector3(0, -12, -5.7), Vector3(28, 24, 0.6), wall)
	B.box(self, Vector3(0, -12, -30.8), Vector3(28, 24, 0.6), wall)
	# Уступы и остров
	B.box(self, Vector3(0, -0.3, -3), Vector3(10, 0.6, 6), metal)
	B.box(self, Vector3(0, -0.3, -17), Vector3(6, 0.6, 6), metal)
	B.box(self, Vector3(0, -0.3, -37.25), Vector3(28, 0.6, 13.5), metal)
	for z in [-5.8, -14.2, -19.8, -30.7]:
		D.stripes(self, Vector3(0, 0, z), 5.0)
	# Подвижные платформы: [центр, ось, размах, фаза]
	_mover(Vector3(0, -0.2, -10.0), Vector3(0, 0, 1), 2.4, 0.0, rust)
	_mover(Vector3(0, -0.2, -22.0), Vector3(1, 0, 0), 4.5, 1.3, rust)
	_mover(Vector3(0, -0.2, -27.0), Vector3(0, 0, 1), 1.9, 2.6, rust)
	# Активная зона
	var glow = B.mat(Color(1.0, 0.35, 0.08), 0.3, 0.0, 0.0, 3.0)
	B.cylinder(self, Vector3(9, 0, -18), 1.6, 44.0, glow)
	core_light = B.light(self, Vector3(8, 1, -18), Color(1.0, 0.4, 0.1), 5.0, 26.0)
	B.light(self, Vector3(0, -10, -18), Color(1.0, 0.25, 0.05), 4.0, 22.0)
	for i in 6:
		var ring = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = 2.4
		torus.outer_radius = 2.9
		ring.mesh = torus
		ring.material_override = rust
		ring.position = Vector3(9, -10 + i * 5.0, -18)
		add_child(ring)
		rings.append(ring)
	Sfx.loop_at(self, "core_loop", Vector3(9, 1, -18), 6.0)
	D.particles(self, Vector3(9, -6, -18), Vector3(3, 6, 3), 160, Color(1.0, 0.5, 0.1, 0.9), 0.08, 1.0, Vector3(0, 1.2, 0), 7.0)
	D.dust(self, Vector3(0, 4, -22), Vector3(13, 8, 21), 600)
	for x in [-12.5, -11.4]:
		D.pipe_run(self, -1.0, -43.0, x, 3.0 + (x + 12.5), 0.35, rust)
	for z in [-3.0, -17.0, -36.0]:
		lamp_at(Vector3(0, 6, z), Color(1.0, 0.7, 0.5), 1.4, 12.0, z == -17.0)
	# Стержни охлаждения
	for i in 4:
		var x = -4.5 + i * 3.0
		rods.append(B.usable(self, Vector3(x, 0.9, -40), Vector3(0.8, 1.8, 0.8), B.mat(COLORS[i].darkened(0.55), 0.3, 0.6), "Стержень %d" % (i + 1), _rod.bind(i)))
		rod_lights.append(B.light(self, Vector3(x, 2.3, -39.6), COLORS[i], 0.15, 4.0))
		B.mesh_box(self, Vector3(x, 1.95, -40), Vector3(0.5, 0.2, 0.5), B.mat(COLORS[i], 0.4, 0.0, 0.0, 1.0))
	B.usable(self, Vector3(7.5, 0.6, -38), Vector3(1.2, 1.2, 0.7), metal, "Пульт: показать цикл", _show_cycle)
	B.label(self, Vector3(7.5, 1.6, -38), "ЦИКЛ ОХЛАЖДЕНИЯ", 36, Color(1.0, 0.8, 0.5))
	note("n7", Vector3(-2, 0.05, -18))
	B.prop(self, "extinguisher", Vector3(-9, 0, -42.5), Vector3(0.25, 0.6, 0.25), Color(0.7, 0.05, 0.03))
	B.model(self, "ladder", Vector3(12.8, 0, -40), -90.0, false)
	watchers.append(D.watcher(self, Vector3(-13.3, 7, -20)))
	watchers.append(D.watcher(self, Vector3(0, 8, -43.3)))
	exit_door = door(Vector3(-9, 1.5, -43.85), Vector3(3, 3, 0.3), Color(0.2, 0.2, 0.22), "Дверь в зал", _exit)
	ambient_sounds = ["clank"]
	add_horror(24.0)
	equip()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	Assistant.set_story_mode("nervous")
	Assistant.story("reactor_enter")
	Game.hud.set_goal("Переберитесь на другую сторону колодца")

func _mover(center, axis, amplitude, phase, material):
	var body = AnimatableBody3D.new()
	body.position = center
	add_child(body)
	B.mesh_box(body, Vector3.ZERO, Vector3(3, 0.4, 3), material)
	B.mesh_box(body, Vector3(0, 0.205, 0), Vector3(2.6, 0.02, 0.12), B.mat(Color(1.0, 0.7, 0.1), 0.5, 0.0, 0.0, 1.5))
	var cs = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(3, 0.4, 3)
	cs.shape = box_shape
	body.add_child(cs)
	movers.append([body, center, axis, amplitude, phase])

func _show_cycle():
	if done or playing:
		return
	playing = true
	entered = 0
	sequence = []
	for i in round_index + 3:
		sequence.append(randi() % 4)
	var t = create_tween()
	t.tween_interval(0.4)
	for i in sequence:
		t.tween_callback(_flash.bind(i))
		t.tween_interval(0.75)
	t.tween_callback(func(): playing = false)

func _flash(i):
	Sfx.play("tone_%d" % i)
	rod_lights[i].light_energy = 4.0
	create_tween().tween_property(rod_lights[i], "light_energy", 0.15, 0.6)

func _rod(i):
	if done or playing:
		return
	_flash(i)
	if sequence.is_empty():
		Game.hud.toast("Сначала запустите цикл на пульте")
		return
	if sequence[entered] != i:
		sequence = []
		Sfx.play("wrong")
		Assistant.react("wrong", 3.0)
		Game.hud.toast("Сбой. Запустите цикл заново")
		return
	entered += 1
	if entered == sequence.size():
		sequence = []
		round_index += 1
		Sfx.play("success")
		Game.hud.toast("Контур %d / 3 стабилен" % round_index)
		if round_index == 3:
			done = true
			unlock(exit_door)
			Assistant.clear()
			Assistant.set_story_mode("fading")
			Assistant.story("quiet")
			Game.hud.set_goal("Идите в зал")

func _physics_process(delta):
	clock += delta
	for m in movers:
		m[0].position = m[1] + m[2] * sin(clock * 0.9 + m[4]) * m[3]
	for i in rings.size():
		rings[i].rotation.x = sin(clock * 0.5 + i) * 0.25
		rings[i].rotation.z = cos(clock * 0.4 + i) * 0.25
	core_light.light_energy = 4.0 + sin(clock * 2.0) * 1.2
	var p = Game.player.position
	if once("island", p.z < -15 and p.z > -19 and p.y > -0.5):
		Game.player.checkpoint = Vector3(0, 0.05, -16)
	if once("far", p.z < -32 and p.y > -0.5):
		Game.player.checkpoint = Vector3(0, 0.05, -33)
		Game.hud.set_goal("Охладите реактор: повторите три цикла на стержнях")
		Assistant.story("reactor_far")

func _exit():
	if done:
		Game.main.load_level("lab9")
	else:
		locked()
