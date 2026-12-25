extends "res://scripts/levels/level_base.gd"
# Финал: поверхность, обрушение, выбор новой игры.

var tiles = []
var towers = []
var collapsing = false
var time = 0.0
var finished = false

func _ready():
	tablet_page = "core"
	step_sound = "concrete"
	Game.main.set_mood("surface", Color(0.75, 0.55, 0.4), Color(1.0, 0.85, 0.7), 0.7, 0.008)
	Assistant.disabled = true
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 30, 0)
	sun.light_color = Color(1.0, 0.75, 0.5)
	sun.shadow_enabled = true
	add_child(sun)
	var ground = B.mat(Color(0.35, 0.3, 0.22), 1.0, 0.0, 0.05)
	for ix in range(-3, 4):
		for iz in range(-9, 3):
			tiles.append(B.box(self, Vector3(ix * 6.0, -0.5, iz * 6.0), Vector3(6, 1, 6), ground))
	var concrete = B.mat(Color(0.45, 0.43, 0.4), 0.95, 0.0, 0.03)
	for i in 14:
		var s = -1.0 if i % 2 == 0 else 1.0
		var h = 8.0 + (i * 7) % 13
		towers.append(B.box(self, Vector3(s * (14 + (i * 3) % 6), h / 2.0, -i * 4.0), Vector3(3, h, 3), concrete))
	# Трава, камни, пыль на закате (растения падают вместе с плитами).
	var grass = B.mat(Color(0.55, 0.45, 0.15), 1.0)
	for tile in tiles:
		for i in 14:
			var blade = B.mesh_box(tile, Vector3(randf_range(-2.9, 2.9), 0.7, randf_range(-2.9, 2.9)), Vector3(0.04, randf_range(0.2, 0.55), 0.04), grass)
			blade.rotation = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		if randf() < 0.25:
			var rock = B.mesh_box(tile, Vector3(randf_range(-2, 2), 0.65, randf_range(-2, 2)), Vector3(randf_range(0.3, 1.0), 0.35, randf_range(0.3, 0.9)), concrete_rock())
			rock.rotation.y = randf() * TAU
	D.particles(self, Vector3(0, 2, -15), Vector3(20, 2, 30), 300, Color(1.0, 0.85, 0.5, 0.6), 0.05, 0.4)
	Sfx.play("elevator")
	Game.player.teleport(Vector3(0, 0.05, 8))
	Game.player.flash.visible = false
	Game.hud.set_goal("Идите к горизонту")

func concrete_rock():
	return B.surface("concrete", Color(0.4, 0.37, 0.33), 0.95, 0.0, 0.08)

func _physics_process(delta):
	if not collapsing:
		if Game.player.position.z < -14 or Game.player.position.y < -1:
			Game.player.may_fall = true
			collapsing = true
			Sfx.play("collapse")
			Game.hud.set_goal("")
			Game.hud.toast("Земля уходит из-под ног")
		return
	time += delta
	Game.player.shake = min(0.12, time * 0.03)
	for i in tiles.size():
		if time > 1.0 + (i * 37 % 84) * 0.06:
			tiles[i].position.y -= (time - 1.0) * 6.0 * delta
	for i in towers.size():
		towers[i].rotation.z += delta * 0.04 * time * (1.0 if i % 2 == 0 else -1.0) * 0.3
		towers[i].position.y -= delta * time * 0.8
	if time > 6.0 and not finished:
		finished = true
		_end()

func _end():
	Game.unlock_abandoned()
	Game.hud.fade(0.0, 1.0, 1.5)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	# Без выбора: после титра игрок снова просыпается, уже в заброшенном комплексе.
	Game.hud.show_speaker("...", "Всё упало. Где-то внизу выключился свет.")
	Game.hud.fade_rect.color = Color(0, 0, 0, 1)
	Sfx.stop_music()
	Sfx.play("heartbeat")
	await get_tree().create_timer(4.0).timeout
	if not is_inside_tree():
		return
	Game.main.wake_in_module(true)
