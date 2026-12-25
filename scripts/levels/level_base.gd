extends Node3D

const B = preload("res://scripts/world/builder.gd")
const D = preload("res://scripts/world/decor.gd")
const Horror = preload("res://scripts/world/horror.gd")

var tablet_page = "module"
var step_sound = "concrete"
var fired = {}
var watchers = []
var flickers = []
var ambient_sounds = []      # случайные звуки окружения: капли, лязг
var ambient_timer = 4.0
var carried = null           # предмет в руках
var stalkers = []            # манекены: поворачиваются, пока на них не смотрят

func drop():
	pass

func add_horror(interval):
	var h = Horror.new()
	h.level = self
	h.interval = interval
	add_child(h)

# Мерцание ламп, слежка камер, далёкие звуки.
func _process(delta):
	var now = Time.get_ticks_msec() / 1000.0
	for f in flickers:
		var v = sin(now * 23.0 + f[2]) * sin(now * 7.3 + f[2] * 2.0)
		f[0].light_energy = f[1] * (0.25 if v > 0.55 else 1.0)
	if Game.player and is_instance_valid(Game.player):
		var target = Game.player.camera.global_position
		for w in watchers:
			if w.global_position.distance_to(target) > 1.0:
				w.look_at(target, Vector3.UP, true)
		var forward = -Game.player.camera.global_transform.basis.z
		for s in stalkers:
			var to = s.global_position - target
			if forward.dot(to.normalized()) < 0.35:
				s.rotation.y = atan2(-to.x, -to.z)
	if not ambient_sounds.is_empty() and Game.player and is_instance_valid(Game.player):
		ambient_timer -= delta
		if ambient_timer <= 0.0:
			ambient_timer = randf_range(4.0, 11.0)
			var p = Game.player.position + Vector3(randf_range(-10, 10), randf_range(1, 5), randf_range(-10, 10))
			Sfx.play_at(self, ambient_sounds.pick_random(), p, -4.0)

# Срабатывает один раз, когда условие стало истинным.
func once(key, condition):
	if condition and not fired.has(key):
		fired[key] = true
		return true
	return false

func inside(x1, x2, z1, z2):
	var p = Game.player.position
	return p.x >= x1 and p.x <= x2 and p.z >= z1 and p.z <= z2

func equip():
	for id in ["wrench", "tablet", "flashlight"]:
		Game.add_item(id)

# Закрытый зал от z_near до z_far. with_floor = false, если пол строит уровень.
func shell(z_near, z_far, half_width, height, wall, floor_material, with_floor = true):
	var length = z_near - z_far
	var zc = (z_near + z_far) / 2.0
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * (half_width + 0.3), height / 2.0, zc), Vector3(0.6, height, length), wall)
	B.box(self, Vector3(0, height / 2.0, z_near + 0.3), Vector3(half_width * 2.0, height, 0.6), wall)
	B.box(self, Vector3(0, height / 2.0, z_far - 0.3), Vector3(half_width * 2.0, height, 0.6), wall)
	B.box(self, Vector3(0, height + 0.3, zc), Vector3(half_width * 2.0, 0.6, length), wall)
	if with_floor:
		B.box(self, Vector3(0, -0.4, zc), Vector3(half_width * 2.0, 0.8, length), floor_material)

func lamp_at(pos, color, energy, rng, flicker = false, hanging = true):
	var l = B.light(self, pos - Vector3(0, 0.3, 0), color, energy, rng)
	if not hanging or B.model(self, "hanging_lamp", pos + Vector3(0, 1.2, 0), 0.0, false, "top") == null:
		B.cylinder(self, pos + Vector3(0, 0.1, 0), 0.4, 0.2, B.mat(Color(0.12, 0.12, 0.12), 0.4, 0.8))
		B.cylinder(self, pos, 0.28, 0.05, B.mat(color, 0.5, 0.0, 0.0, 3.0))
	if hanging:
		B.cylinder(self, pos + Vector3(0, 1.0, 0), 0.02, 1.8, B.mat(Color(0.05, 0.05, 0.05)))
	if flicker:
		flickers.append([l, energy, randf() * 10.0])
	return l

func pickup(id, title, pos, size, color, model_key = ""):
	var body = B.usable(self, pos, size, B.mat(color, 0.4, 0.6), "Взять: " + title, Callable(), false)
	var shown = null
	if model_key != "":
		shown = B.model(body, model_key, Vector3(0, -size.y / 2.0, 0), 35.0, false)
	if shown == null:
		B.mesh_box(body, Vector3.ZERO, size * 0.8, B.mat(color, 0.4, 0.6, 0.0, 0.6))
	B.light(body, Vector3(0, 0.3, 0), color, 0.35, 1.6)
	body.action = _take.bind(id, title, body)
	return body

func _take(id, title, body):
	Game.add_item(id)
	Game.hud.toast("Получено: " + title)
	Sfx.play("pickup")
	Assistant.react("pickup", 15.0)
	body.queue_free()
	on_item(id)

func on_item(_id):
	pass

func note(id, pos):
	B.usable(self, pos, Vector3(0.3, 0.05, 0.4), B.mat(Color(0.9, 0.85, 0.65), 0.9, 0.0, 0.0, 0.5), "Читать записку", _read.bind(id))

func _read(id):
	Sfx.play("paper")
	Game.hud.show_note("Записка", Assistant.bank.get("notes", {}).get(id, "..."))

# Дверь: при открытии уезжает вверх.
func door(pos, size, color, prompt, action):
	var d = B.usable(self, pos, size, B.mat(color, 0.5, 0.6, 0.04), prompt, action)
	for y in [-0.8, 0.0, 0.8]:
		B.mesh_box(d, Vector3(0, y, 0), Vector3(size.x * 1.02, 0.08, size.z * 1.15), B.mat(color.darkened(0.45), 0.4, 0.8))
	return d

func open_door(d):
	if d.has_meta("open"):
		return
	d.set_meta("open", true)
	d.prompt = "Открыто"
	Sfx.play_at(self, "door", d.position)
	var t = d.create_tween()
	t.tween_property(d, "position:y", d.position.y + 3.2, 1.4)

# Выходная дверь остаётся на месте: E по открытому замку ведёт дальше.
func unlock(d):
	d.prompt = "Войти"
	Sfx.play_at(self, "door", d.position)

func locked():
	Game.hud.toast("Заперто")
	Sfx.play("locked")
	Assistant.react("locked")
