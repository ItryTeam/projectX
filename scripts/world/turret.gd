extends StaticBody3D
# Старая турель: треножник, ствол, красный глаз. Часть турелей сломана.

const B = preload("res://scripts/world/builder.gd")

var working = true
var prompt = "Старая турель"
var head
var eye_light
var laser
var exposure = 0.0
var shot_timer = 0.0
var seeing = false
var clock = 0.0

func setup(is_working):
	working = is_working
	clock = randf() * 6.0
	var rust = B.surface("rust", Color(0.3, 0.2, 0.12), 0.8, 0.6, 0.12)
	var dark = B.mat(Color(0.08, 0.08, 0.09), 0.4, 0.8)
	for a in [0.0, 2.1, 4.2]:
		var leg = B.cylinder(self, Vector3(sin(a) * 0.25, 0.4, cos(a) * 0.25), 0.045, 0.9, dark)
		leg.rotation = Vector3(-cos(a) * 0.5, 0, sin(a) * 0.5)
	head = Node3D.new()
	head.position.y = 1.05
	add_child(head)
	B.mesh_box(head, Vector3.ZERO, Vector3(0.55, 0.42, 0.7), rust)
	B.mesh_box(head, Vector3(0, 0.27, -0.05), Vector3(0.4, 0.14, 0.45), dark)
	for x in [-0.34, 0.34]:
		B.mesh_box(head, Vector3(x, -0.02, 0.05), Vector3(0.14, 0.3, 0.5), dark)
		B.cylinder(head, Vector3(x, -0.02, 0.45), 0.05, 0.4, dark, Vector3(90, 0, 0))
	var color = Color(1.0, 0.08, 0.04) if working else Color(0.12, 0.08, 0.08)
	B.cylinder(head, Vector3(0, 0.02, 0.37), 0.09, 0.06, B.mat(color, 0.3, 0.0, 0.0, 4.0 if working else 0.0), Vector3(90, 0, 0))
	eye_light = B.light(head, Vector3(0, 0, 0.6), Color(1.0, 0.1, 0.05), 0.6 if working else 0.0, 3.0)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(0.7, 1.3, 0.7)
	cs.shape = shape
	cs.position.y = 0.65
	add_child(cs)
	if working:
		laser = B.mesh_box(head, Vector3(0, 0.02, 4.4), Vector3(0.012, 0.012, 8.0), B.mat(color, 0.5, 0.0, 0.0, 2.0))
		prompt = "Отключить турель (только сзади, ключом)"
	else:
		head.rotation = Vector3(0.5, randf_range(-0.7, 0.7), randf_range(-0.3, 0.3))
		prompt = "Турель сломана"

func interact():
	if not working:
		return
	var to = to_local(Game.player.global_position).normalized()
	if not Game.has_item("wrench") or to.z > 0.2:
		Game.hud.toast("Подойдите сзади с ключом")
		return
	working = false
	laser.queue_free()
	eye_light.light_energy = 0.0
	head.rotation = Vector3(0.6, 0, 0.2)
	prompt = "Турель отключена"
	Sfx.play_at(get_parent(), "turret_die", position, 4.0)

func _can_see():
	var cam = Game.player.camera.global_position
	var to = cam - head.global_position
	if to.length() > 14.0:
		return false
	if head.global_transform.basis.z.dot(to.normalized()) < 0.8:
		return false
	var q = PhysicsRayQueryParameters3D.create(head.global_position, cam)
	q.exclude = [get_rid(), Game.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta):
	clock += delta
	if not working:
		if randf() < delta * 0.15:
			head.rotation.z += randf_range(-0.15, 0.15)
			Sfx.play_at(get_parent(), "click", position, -4.0)
		return
	if Game.ui_open:
		return
	var now = _can_see()
	if now and not seeing:
		Sfx.play_at(get_parent(), "turret_beep", position, 4.0)
	seeing = now
	if not seeing:
		exposure = max(0.0, exposure - delta)
		head.rotation.y = sin(clock * 0.8) * 0.35
		return
	exposure += delta
	if exposure < 0.6:
		return
	shot_timer -= delta
	if shot_timer <= 0.0:
		shot_timer = 0.14
		Sfx.play_at(get_parent(), "turret_shot", position, 2.0)
		Game.player.shake = 0.06
		eye_light.light_energy = 3.0 if eye_light.light_energy < 2.0 else 0.6
	if exposure > 1.8:
		exposure = 0.0
		Game.player.respawn()
