extends Node3D
# Случайные пугающие события: тень впереди, отключение света, стуки, шёпот.

var level = null
var interval = 18.0
var timer = 8.0
var figure = null
var figure_time = 0.0
var looked_time = 0.0
var dark = false
var still_dark = 0.0      # сколько игрок стоит в темноте
var rushing = null
var cooldown = 0.0
var warned = false

func _process(delta):
	if Game.player == null or not is_instance_valid(Game.player) or Game.ui_open:
		return
	if rushing:
		_update_rush(delta)
		return
	_watch_darkness(delta)
	if figure:
		_update_figure(delta)
	timer -= delta
	if timer > 0.0:
		return
	timer = randf_range(interval * 0.6, interval * 1.4)
	match randi() % 5:
		0:
			_spawn_figure()
		1:
			_blackout()
		2:
			Sfx.play_at(level, "knock", _around(7.0), 4.0)
		3:
			Sfx.play_at(level, "whisper", _around(2.0), 0.0)
		4:
			Sfx.play_at(level, "scream", _around(22.0), 6.0)

func _around(distance):
	var a = randf() * TAU
	return Game.player.position + Vector3(cos(a) * distance, 1.6, sin(a) * distance)

func _clear_line(from, to):
	var q = PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [Game.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _spawn_figure():
	if figure:
		return
	var cam = Game.player.camera
	var forward = -cam.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	for distance in [13.0, 10.0, 7.5]:
		var feet = Game.player.position + forward * distance
		var has_floor = not _clear_line(feet + Vector3(0, 0.5, 0), feet + Vector3(0, -1.0, 0))
		if has_floor and _clear_line(cam.global_position, feet + Vector3(0, 1.7, 0)):
			figure = _make_figure(feet, Color(0.0, 0.0, 0.0))
			figure.look_at(Vector3(Game.player.position.x, feet.y, Game.player.position.z), Vector3.UP, true)
			figure_time = 0.0
			looked_time = 0.0
			return

func _make_figure(feet, color):
	var body = Node3D.new()
	body.position = feet
	add_child(body)
	var skin = StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = color
	var eyes = StandardMaterial3D.new()
	eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eyes.albedo_color = Color(0.9, 0.95, 1.0)
	_part(body, CapsuleMesh.new(), Vector3(0, 1.05, 0), Vector3(0.7, 1.05, 0.5), skin)
	_part(body, SphereMesh.new(), Vector3(0, 2.3, 0), Vector3(0.36, 0.46, 0.36), skin)
	for x in [-0.07, 0.07]:
		_part(body, SphereMesh.new(), Vector3(x, 2.34, 0), Vector3(0.035, 0.02, 0.4), eyes)
	return body

func _part(body, mesh, pos, size, material):
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	# У примитивов по умолчанию разные размеры: капсула 1 x 2, сфера 1 x 1.
	mi.scale = size
	body.add_child(mi)

# Темно: фонарь выключен и рядом не горит ни одна лампа.
func _in_darkness():
	if Game.player.flash.visible:
		return false
	for l in level.find_children("*", "OmniLight3D", true, false):
		if l.is_visible_in_tree() and l.light_energy > 0.2 and l.global_position.distance_to(Game.player.camera.global_position) < l.omni_range * 0.6:
			return false
	return true

func _watch_darkness(delta):
	cooldown -= delta
	var moving = Vector2(Game.player.velocity.x, Game.player.velocity.z).length() > 0.5
	if cooldown > 0.0 or moving or not _in_darkness():
		still_dark = 0.0
		warned = false
		return
	still_dark += delta
	if still_dark > 3.0 and not warned:
		warned = true
		Sfx.play("heartbeat", 2.0)
		Sfx.play_at(level, "whisper", _around(1.5), 2.0)
	if still_dark > 6.0:
		_start_rush()

func _start_rush():
	var cam = Game.player.camera
	var forward = -cam.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var start = Game.player.position + forward * 2.5
	for distance in [12.0, 9.0, 6.0, 4.0]:
		var feet = Game.player.position + forward * distance
		if _clear_line(cam.global_position, feet + Vector3(0, 1.7, 0)):
			start = feet
			break
	if figure:
		figure.queue_free()
		figure = null
	rushing = _make_figure(start, Color(0.16, 0.17, 0.19))
	var glow = OmniLight3D.new()
	glow.position = Vector3(0, 2.3, 0)
	glow.light_color = Color(0.7, 0.8, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	rushing.add_child(glow)
	still_dark = 0.0
	warned = false
	cooldown = 45.0
	Sfx.play("rush", 6.0)

func _update_rush(delta):
	var to = Game.player.position - rushing.position
	rushing.position += to.normalized() * min(8.0 * delta, to.length())
	# Дёргается на бегу.
	rushing.rotation = Vector3(0.25, atan2(to.x, to.z), randf_range(-0.12, 0.12))
	Game.player.shake = 0.05
	if Vector2(to.x, to.z).length() < 0.9:
		rushing.queue_free()
		rushing = null
		Game.hud.flash_screen(Color(0.0, 0.0, 0.0, 1.0))
		Game.hud.toast("«Беги...»")
		Assistant.story("ghost")

func _update_figure(delta):
	figure_time += delta
	var cam = Game.player.camera
	var to = figure.global_position + Vector3(0, 1.8, 0) - cam.global_position
	if (-cam.global_transform.basis.z).dot(to.normalized()) > 0.95:
		looked_time += delta
	if looked_time > 0.7 or to.length() < 6.0 or figure_time > 7.0:
		if looked_time > 0.0:
			Sfx.play("sting", -2.0)
		figure.queue_free()
		figure = null

func _blackout():
	if dark:
		return
	dark = true
	Sfx.play("breaker", -6.0)
	Sfx.play("heartbeat", 0.0)
	if not Assistant.disabled:
		Assistant.force("Выключаю свет. Экономия. Не стой на месте.", Assistant.story_mode)
	var lights = level.find_children("*", "OmniLight3D", true, false)
	for l in lights:
		l.visible = false
	var t = create_tween()
	t.tween_interval(randf_range(8.0, 11.0))
	t.tween_callback(func():
		for l in lights:
			if is_instance_valid(l):
				l.visible = true
		dark = false)
