extends "res://scripts/levels/level_task.gd"
# Строит тестовую камеру по описанию из labs_data.gd.

const Data = preload("res://scripts/levels/labs_data.gd")
const BEAM_Y = 1.0

var cfg
var signals = {}
var lab_plates = []     # [позиция, сигнал]
var receivers = []      # [тело, сигнал]
var timers = {}
var latched = {}
var bridges = []
var gates = []          # [дверь, сигнал]
var lasers = []         # [начало, направление]
var beams = []          # пул отрезков луча
var segments = []
var pads = []
var ports = []
var port_locked = false
var crushers = []
var indicators = []
var mirror_nodes = []
var burn = 0.0
var clock = 0.0
var pit = false
var portals = [null, null]   # {pos, n, node}
var portal_wait = 0.0

func _ready():
	cfg = Data.LEVELS[get_meta("id")]
	half = float(cfg["half"])
	length = float(cfg["length"])
	tablet_page = "portal" if cfg.has("gun") else "lab"
	var theme = cfg["theme"]
	var wall
	var floor_m
	if theme == "clean":
		step_sound = "clean"
		Game.main.set_mood("clean", Color(0.75, 0.78, 0.83), Color(0.9, 0.93, 1.0), 0.35, 0.0)
		wall = B.mat(Color(0.91, 0.93, 0.95), 0.3)
		floor_m = B.mat(Color(0.5, 0.55, 0.62), 0.2, 0.15)
		concrete = wall
		rust = B.mat(Color(0.35, 0.4, 0.48), 0.35, 0.7)
	else:
		Game.main.set_mood(theme, Color(0.012, 0.01, 0.009), Color(0.55, 0.47, 0.4), 0.28, 0.01)
		concrete = B.surface("concrete", Color(0.3, 0.29, 0.27), 0.95, 0.0, 0.04)
		rust = B.surface("rust", Color(0.34, 0.18, 0.08), 0.7, 0.5, 0.08)
		wall = concrete
		floor_m = B.surface("plate", Color(0.27, 0.25, 0.22), 0.55, 0.5, 0.08)
		ambient_sounds = ["drip", "clank", "knock"]
		add_horror(20.0 if theme == "ruin" else 28.0)
	pit = cfg.has("floors")
	shell(0, -length, half, 8, wall, floor_m, not pit)
	if theme == "clean":
		D.detail_room(self, 0, -length, half, 8)
	else:
		D.construction(self, length, half, 8, true)
		D.dust(self, Vector3(0, 3, -length / 2.0), Vector3(half, 3, length / 2.0), 350)
	var z = -4.0
	while z > -length:
		lamp_at(Vector3(0, 7.4, z), Color(0.95, 0.97, 1.0) if theme == "clean" else Color(1.0, 0.7, 0.45), 1.3, 13.0, theme == "ruin", false)
		z -= 9.0
	B.label(self, Vector3(0, 5.4, -length + 0.1), cfg["title"], 72, Color(0.15, 0.2, 0.3) if theme == "clean" else Color(1.0, 0.7, 0.3))
	if pit:
		_build_pit(floor_m)
	_build_objects()
	_build_exit()
	equip()
	if cfg.has("gun"):
		_build_gun.call_deferred()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = theme != "clean"
	Assistant.set_story_mode("instructor" if theme == "clean" else "nervous")
	if cfg["say"] != "":
		Assistant.force(cfg["say"], Assistant.story_mode)
	Game.hud.set_goal(cfg["goal"] + " (R - начать заново)")

func _list(key):
	return cfg.get(key, [])

func _build_pit(floor_m):
	var dark = B.mat(Color(0.08, 0.1, 0.1), 0.85)
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * (half + 0.3), -3, -length / 2.0), Vector3(0.6, 6, length), dark)
	B.mesh_box(self, Vector3(0, -3.2, -length / 2.0), Vector3(half * 2.0, 0.1, length), B.mat(Color(0.25, 0.75, 0.1), 0.15, 0.0, 0.0, 0.9))
	D.particles(self, Vector3(0, -3, -length / 2.0), Vector3(half, 0.1, length / 2.0), 120, Color(0.5, 1.0, 0.2, 0.5), 0.25, 0.3, Vector3(0, 0.4, 0), 3.0)
	for f in cfg["floors"]:
		B.box(self, Vector3(f[0], -0.4, f[1]), Vector3(f[2], 0.8, f[3]), floor_m)

func _build_objects():
	for p in _list("panels"):
		var panel = B.box(self, Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]), B.mat(Color(0.97, 0.97, 0.93), 0.25, 0.0, 0.0, 0.25))
		panel.set_meta("normal", Vector3(p[6], p[7], p[8]))
		panel.set_meta("size", Vector3(p[3], p[4], p[5]))
	for s in _list("steps"):
		# Лестница из шести ступеней, верх на высоте 4.2.
		for i in 6:
			var h = 0.7 * (i + 1)
			var depth = 1.4 if i < 5 else 2.6
			var z = float(s[1]) - i * 1.4 - (0.6 if i == 5 else 0.0)
			B.box(self, Vector3(s[0], h / 2.0, z), Vector3(3, h, depth), rust)
	for s in _list("pillars"):
		B.box(self, Vector3(s[0], s[3] / 2.0, s[1]), Vector3(s[2], s[3], 1.0), concrete)
	for s in _list("screens"):
		_screen(float(s[0]), float(s[1]))
	for w in _list("walls"):
		cover(w[0], w[1], w[2], w[3])
	for g in _list("gates"):
		var side = half - 1.5
		for s in [-1.0, 1.0]:
			B.box(self, Vector3(s * (1.5 + side / 2.0), 4, g[0]), Vector3(side, 8, 0.4), concrete)
		B.box(self, Vector3(0, 5.5, g[0]), Vector3(3, 5, 0.4), concrete)
		var d = door(Vector3(0, 1.5, g[0]), Vector3(3, 3, 0.25), Color(0.9, 0.55, 0.1), "Перегородка", func(): pass)
		gates.append([d, g[1]])
	for t in _list("turrets"):
		turret(Vector3(t[0], 0, t[1]), t[2], t[3])
	for c in _list("cubes"):
		add_cube(Vector3(c[0], 0, c[1]), 0)
	for c in _list("shields"):
		add_shield(Vector3(c[0], 0, c[1]))
	for m in _list("mirrors"):
		_add_mirror(Vector3(m[0], 0, m[1]))
	for p in _list("plates"):
		B.mesh_box(self, Vector3(p[0], 0.04, p[1]), Vector3(1.4, 0.08, 1.4), B.mat(Color(0.85, 0.2, 0.15), 0.4, 0.0, 0.0, 1.0))
		lab_plates.append([Vector3(p[0], 0, p[1]), p[2]])
	for b in _list("buttons"):
		var pos = Vector3(b[0], 0.55, b[1])
		B.usable(self, pos, Vector3(0.5, 1.1, 0.5), rust, "Нажать кнопку", _button.bind(b[2], b[3]))
		B.mesh_box(self, pos + Vector3(0, 0.62, 0), Vector3(0.3, 0.14, 0.3), B.mat(Color(1.0, 0.15, 0.1), 0.3, 0.0, 0.0, 2.0))
	for l in _list("lasers"):
		var dir = Vector3(l[2], 0, l[3]).normalized()
		var start = Vector3(l[0], BEAM_Y, l[1]) + dir * 0.4
		B.mesh_box(self, start - dir * 0.2, Vector3(0.45, 0.45, 0.45), B.mat(Color(0.15, 0.16, 0.18), 0.3, 0.9))
		lasers.append([start, dir])
	for r in _list("receivers"):
		var body = B.usable(self, Vector3(r[0], BEAM_Y, r[1]), Vector3(0.8, 0.8, 0.5), B.mat(Color(0.2, 0.22, 0.26), 0.3, 0.8), "Приёмник луча", Callable())
		B.mesh_box(body, Vector3.ZERO, Vector3(0.35, 0.35, 0.54), B.mat(Color(1.0, 0.3, 0.1), 0.3, 0.0, 0.0, 1.5))
		B.box(self, Vector3(r[0], (BEAM_Y - 0.4) / 2.0, r[1]), Vector3(0.2, BEAM_Y - 0.4, 0.2), rust)
		receivers.append([body, r[2]])
	for b in _list("bridges"):
		var glass = StandardMaterial3D.new()
		glass.albedo_color = Color(0.3, 0.8, 1.0, 0.55)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.emission_enabled = true
		glass.emission = Color(0.2, 0.6, 1.0)
		var body = B.box(self, Vector3(b[0], -0.1, b[1]), Vector3(b[2], 0.2, b[3]), glass)
		bridges.append([body, b[4]])
		_set_bridge(body, false)
	for p in _list("pads"):
		var pos = Vector3(p[0], 0.05, p[1])
		B.cylinder(self, pos, 0.75, 0.1, B.mat(Color(1.0, 0.55, 0.05), 0.4, 0.5, 0.0, 1.5))
		B.cylinder(self, pos + Vector3(0, 0.06, 0), 0.35, 0.05, B.mat(Color(0.08, 0.08, 0.1), 0.4, 0.8))
		pads.append([pos, Vector3(p[2], 0, p[3]), p[4]])
	for p in _list("ports"):
		var a = Vector3(p[0], 0.03, p[1])
		var b = Vector3(p[2], 0.03, p[3])
		for v in [[a, Color(0.2, 0.55, 1.0)], [b, Color(1.0, 0.5, 0.1)]]:
			B.cylinder(self, v[0], 0.8, 0.06, B.mat(v[1], 0.3, 0.0, 0.0, 2.0))
			D.particles(self, v[0] + Vector3(0, 0.3, 0), Vector3(0.6, 0.1, 0.6), 40, v[1], 0.08, 0.2, Vector3(0, 1.2, 0), 1.5)
		ports.append([a, b])
	for c in _list("crushers"):
		var block = B.mesh_box(self, Vector3(0, 3.5, c[0]), Vector3(3.9, 1.0, 1.6), rust)
		D.stripes(self, Vector3(0, 0, c[0] + 1.1), 4.0)
		crushers.append([block, float(c[0]), float(c[1])])
	for m in _list("marks"):
		for a in [45.0, -45.0]:
			B.mesh_box(self, Vector3(m[0], 0.012, m[1]), Vector3(0.12, 0.02, 0.9), B.mat(Color(1.0, 0.8, 0.1), 0.5, 0.0, 0.0, 1.0)).rotation_degrees.y = a

func _add_mirror(pos):
	var block = _block(pos + Vector3(0, 0.65, 0), Vector3(0.7, 1.3, 0.7), B.mat(Color(0.3, 0.34, 0.4), 0.25, 0.8), "Взять отражатель", -1)
	B.mesh_box(block, Vector3(0, 0.35, -0.37), Vector3(0.45, 0.35, 0.08), B.mat(Color(0.4, 0.9, 1.0), 0.1, 0.0, 0.0, 2.0))
	B.mesh_box(block, Vector3(0, 0.66, -0.15), Vector3(0.1, 0.04, 0.5), B.mat(Color(1.0, 0.6, 0.1), 0.4, 0.0, 0.0, 1.5))
	mirror_nodes.append(block)

# Отражатель встаёт на метровую сетку и поворачивается по сторонам света.
func drop():
	var block = carried
	super()
	if carried == null and block in mirror_nodes:
		block.position.x = round(block.position.x)
		block.position.z = round(block.position.z)
		block.rotation.y = round(block.rotation.y / (PI / 2.0)) * (PI / 2.0)

func _build_exit():
	var need = cfg["exit"]
	door(Vector3(0, 1.5, -length + 0.15), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Выход", _leave)
	for i in need.size():
		var x = (i - (need.size() - 1) / 2.0) * 0.8
		indicators.append([B.mesh_box(self, Vector3(x, 3.6, -length + 0.2), Vector3(0.4, 0.4, 0.1), B.mat(Color(1.0, 0.15, 0.1), 0.4, 0.0, 0.0, 2.0)), need[i]])

func _leave():
	for s in cfg["exit"]:
		if not signals.get(s, false):
			locked()
			return
	if carried != null:
		Game.hud.toast("Сначала поставьте предмет")
		return
	Game.main.load_level(cfg["next"])

func _button(sig, seconds):
	Sfx.play("click")
	if seconds > 0:
		timers[sig] = float(seconds)
	else:
		latched[sig] = true

func _set_bridge(body, on):
	body.visible = on
	body.collision_layer = 1 if on else 0

# Трассировка лучей: отражатели поворачивают, приёмники дают сигнал.
func _trace(active):
	segments.clear()
	var space = get_world_3d().direct_space_state
	for l in lasers:
		var from = l[0]
		var dir = l[1]
		var skip = [Game.player.get_rid()]
		if carried != null:
			skip.append(carried.get_rid())
		for bounce in 4:
			var q = PhysicsRayQueryParameters3D.create(from, from + dir * 60.0)
			q.exclude = skip
			var hit = space.intersect_ray(q)
			if hit.is_empty():
				segments.append([from, from + dir * 60.0])
				break
			var body = hit["collider"]
			if body in mirror_nodes:
				var center = Vector3(body.position.x, BEAM_Y, body.position.z)
				segments.append([from, center])
				from = center
				dir = -body.transform.basis.z
				dir.y = 0.0
				dir = dir.normalized()
				skip.append(body.get_rid())
				continue
			segments.append([from, hit["position"]])
			var through = _portal_at(hit["position"])
			if through >= 0 and portals[1 - through] != null and abs(portals[1 - through]["n"].y) < 0.5:
				var out = portals[1 - through]
				from = Vector3(out["pos"].x, BEAM_Y, out["pos"].z) + out["n"] * 0.1
				dir = out["n"]
				continue
			for r in receivers:
				if r[0] == body:
					active[r[1]] = true
			break
	var red = B.mat(Color(1.0, 0.08, 0.05), 0.3, 0.0, 0.0, 4.0)
	while beams.size() < segments.size():
		beams.append(B.mesh_box(self, Vector3.ZERO, Vector3(0.05, 0.05, 1.0), red))
	for i in beams.size():
		beams[i].visible = i < segments.size()
		if i >= segments.size():
			continue
		var a = segments[i][0]
		var b = segments[i][1]
		var way = b - a
		if way.length() < 0.05:
			beams[i].visible = false
			continue
		# Масштаб по локальной оси Z задаёт длину отрезка.
		var basis_to = Basis.looking_at(way.normalized(), Vector3.UP)
		basis_to.z *= way.length()
		beams[i].transform = Transform3D(basis_to, (a + b) / 2.0)

func _burn(delta):
	var p = Game.player.position
	var top = p.y + (1.0 if Game.player.crouched else 1.8)
	var touching = false
	if p.y < BEAM_Y and top > BEAM_Y + 0.02:
		var flat = Vector2(p.x, p.z)
		for s in segments:
			var a = Vector2(s[0].x, s[0].z)
			var b = Vector2(s[1].x, s[1].z)
			if flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, a, b)) < 0.3:
				touching = true
	if not touching:
		burn = 0.0
		return
	burn += delta
	Game.player.shake = 0.03
	if burn > 0.3:
		burn = 0.0
		Game.player.respawn()

func _physics_process(delta):
	clock += delta
	carry_update()
	var p = Game.player.position
	var active = latched.duplicate()
	for key in timers.keys():
		timers[key] -= delta
		if timers[key] > 0.0:
			active[key] = true
		else:
			timers.erase(key)
	for plate in lab_plates:
		var at = plate[0]
		var pressed = Vector2(p.x - at.x, p.z - at.z).length() < 0.7 and Game.player.is_on_floor()
		for c in cubes:
			if c[0] != carried and Vector2(c[0].position.x - at.x, c[0].position.z - at.z).length() < 1.1:
				pressed = true
		if pressed:
			active[plate[1]] = true
	if not lasers.is_empty():
		_trace(active)
		_burn(delta)
	for key in active:
		if not signals.get(key, false):
			Sfx.play("success")
	signals = active
	for b in bridges:
		_set_bridge(b[0], signals.get(b[1], false))
	for g in gates:
		if signals.get(g[1], false):
			open_door(g[0])
	for i in indicators:
		var on = signals.get(i[1], false)
		i[0].material_override = B.mat(Color(0.2, 1.0, 0.4) if on else Color(1.0, 0.15, 0.1), 0.4, 0.0, 0.0, 2.0)
	_pads_and_ports()
	_crushers()
	if cfg.has("gun"):
		_portal_step(delta)
	for c in _list("checks"):
		if Game.player.is_on_floor() and Vector2(p.x - c[0], p.z - c[1]).length() < 3.0:
			Game.player.checkpoint = Vector3(c[0], 0.05, c[1])
	if pit and p.y < -2.0:
		Game.player.respawn()

func _pads_and_ports():
	var p = Game.player.position
	if Game.player.is_on_floor():
		for pad in pads:
			var at = pad[0]
			if Vector2(p.x - at.x, p.z - at.z).length() < 0.8:
				var t = float(pad[2])
				var v = (pad[1] - p) / t
				v.y = (pad[1].y - p.y) / t + 6.0 * t    # 6 = половина гравитации игрока
				Game.player.launch(v, t)
				Sfx.play("jump", 4.0)
				Sfx.play("breaker", -8.0)
	var on_port = false
	for pair in ports:
		for i in 2:
			var at = pair[i]
			if Vector2(p.x - at.x, p.z - at.z).length() < 0.8:
				on_port = true
				if not port_locked:
					var other = pair[1 - i]
					Game.player.position = Vector3(other.x, 0.1, other.z)
					Game.player.velocity = Vector3.ZERO
					Game.hud.flash_screen(Color(0.4, 0.7, 1.0, 0.8))
					Sfx.play("elevator", -6.0)
					port_locked = true
					return
	if not on_port:
		port_locked = false

func _crushers():
	var p = Game.player.position
	for c in crushers:
		var t = fmod(clock + c[2], 3.5)
		var y = 3.5
		if t > 2.0 and t < 2.2:
			y = lerp(3.5, 0.5, (t - 2.0) / 0.2)
		elif t >= 2.2 and t < 2.8:
			y = 0.5
		elif t >= 2.8:
			y = lerp(0.5, 3.5, (t - 2.8) / 0.7)
		if y <= 0.5 and c[0].position.y > 0.5:
			Sfx.play_at(self, "press", c[0].position)
		c[0].position.y = y
		if y < 1.9 and abs(p.z - c[1]) < 0.9:
			Game.player.respawn()

# ---------- портальный прибор ----------

# Глухая перегородка с окном: пролезть нельзя, выстрелить сквозь него можно.
func _screen(z, wx):
	var glass = concrete
	var left = wx - 1.0 + half
	var right = half - wx - 1.0
	B.box(self, Vector3(-half + left / 2.0, 4, z), Vector3(left, 8, 0.4), glass)
	B.box(self, Vector3(half - right / 2.0, 4, z), Vector3(right, 8, 0.4), glass)
	B.box(self, Vector3(wx, 0.8, z), Vector3(2, 1.6, 0.4), glass)
	B.box(self, Vector3(wx, 5.4, z), Vector3(2, 5.2, 0.4), glass)

func _build_gun():
	var cam = Game.player.camera
	B.mesh_box(cam, Vector3(0.28, -0.24, -0.55), Vector3(0.12, 0.14, 0.45), B.mat(Color(0.92, 0.93, 0.95), 0.25, 0.3))
	B.mesh_box(cam, Vector3(0.28, -0.24, -0.8), Vector3(0.07, 0.07, 0.08), B.mat(Color(0.3, 0.8, 1.0), 0.3, 0.0, 0.0, 2.0))
	B.mesh_box(cam, Vector3(0, 0, -0.5), Vector3(0.004, 0.004, 0.001), B.mat(Color(0.1, 0.1, 0.1), 0.5))

func _unhandled_input(event):
	if not cfg.has("gun") or Game.ui_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("portal_a"):
		_fire(0)
	elif event.is_action_pressed("portal_b"):
		_fire(1)

func _fire(index):
	var cam = Game.player.camera
	var from = cam.global_position
	var q = PhysicsRayQueryParameters3D.create(from, from - cam.global_transform.basis.z * 60.0)
	q.exclude = [Game.player.get_rid()]
	if carried != null:
		q.exclude = [Game.player.get_rid(), carried.get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit["collider"].has_meta("normal"):
		Sfx.play("click", 0.0)
		return
	var panel = hit["collider"]
	var n = panel.get_meta("normal")
	if hit["normal"].dot(n) < 0.9:
		Sfx.play("click", 0.0)
		return
	var size = panel.get_meta("size")
	var pos = hit["position"]
	# Портал целиком помещается на панели.
	for axis in 3:
		if abs(n[axis]) > 0.5:
			continue
		var margin = 1.0 if axis == 1 else 0.6
		var room = max(0.0, size[axis] / 2.0 - margin)
		pos[axis] = clamp(pos[axis], panel.position[axis] - room, panel.position[axis] + room)
	if abs(n.y) < 0.5:
		var bottom = panel.position.y - size.y / 2.0
		if pos.y - bottom < 2.2:
			pos.y = bottom + 1.0
	pos += n * 0.02
	var other = portals[1 - index]
	if other != null and other["pos"].distance_to(pos) < 1.2:
		Sfx.play("click", 0.0)
		return
	if portals[index] != null:
		portals[index]["node"].queue_free()
	portals[index] = {"pos": pos, "n": n, "node": _portal_visual(pos, n, index)}
	Sfx.play("portal", -4.0, 0.05)

func _portal_visual(pos, n, index):
	var color = Color(0.15, 0.55, 1.0) if index == 0 else Color(1.0, 0.5, 0.05)
	var node = Node3D.new()
	node.position = pos
	add_child(node)
	var up = Vector3.UP if abs(n.y) < 0.5 else Vector3.FORWARD
	node.basis = Basis.looking_at(n, up)
	var tall = 1.0 if abs(n.y) < 0.5 else 0.6
	for part in [[0.62, color, 0.0], [0.5, color.darkened(0.75), -0.012]]:
		var mesh = B.cylinder(node, Vector3(0, 0, part[2]), part[0], 0.02, B.mat(part[1], 0.3, 0.0, 0.0, 2.0), Vector3(90, 0, 0))
		# После поворота цилиндра его локальная ось Z смотрит по вертикали портала.
		mesh.scale = Vector3(1.0, 1.0, tall / 0.62)
	return node

func _portal_at(point):
	for i in 2:
		if portals[i] == null:
			continue
		var d = point - portals[i]["pos"]
		if Vector2(d.x, d.z).length() < 0.65 and abs(d.y) < 1.05:
			return i
	return -1

func _inside_portal(portal):
	var p = Game.player
	var n = portal["n"]
	var v = p.pre_velocity
	if n.y > 0.5:
		var flat = Vector2(p.position.x - portal["pos"].x, p.position.z - portal["pos"].z)
		var height = p.position.y - portal["pos"].y
		return flat.length() < 0.6 and height > -0.2 and height < 0.35 and v.y <= 0.0
	var rel = p.position + Vector3(0, 0.9, 0) - portal["pos"]
	var depth = rel.dot(n)
	var side = rel - n * depth
	return depth < 0.55 and depth > -0.2 and abs(side.y) < 0.9 and Vector2(side.x, side.z).length() < 0.55 and v.dot(n) < -0.3

func _portal_step(delta):
	portal_wait -= delta
	if portal_wait > 0.0 or portals[0] == null or portals[1] == null:
		return
	for i in 2:
		if not _inside_portal(portals[i]):
			continue
		var inp = portals[i]
		var out = portals[1 - i]
		var p = Game.player
		var n = out["n"]
		var speed = max(-p.pre_velocity.dot(inp["n"]), 5.0 if n.y > 0.5 else 3.0)
		if n.y > 0.5:
			p.position = out["pos"] + Vector3(0, 0.1, 0)
		else:
			p.position = out["pos"] + n * 0.6 - Vector3(0, 0.9, 0)
			p.rotation.y = atan2(-n.x, -n.z)
			if abs(inp["n"].y) > 0.5:
				p.head.rotation.x = 0.0
		p.launch(n * speed, 2.0)
		p.pre_velocity = n * speed
		Sfx.play("portal", -2.0, 0.1)
		portal_wait = 0.15
		return
