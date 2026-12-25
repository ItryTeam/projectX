extends "res://scripts/levels/level_base.gd"
# Испытание: пол из плит. Кнопка на несколько секунд подсвечивает безопасный путь.

var tiles = {}
var safe = {}
var fallen = []
var showing = false

func _ready():
	tablet_page = "tiles"
	step_sound = "metal"
	Game.main.set_mood("clean", Color(0.5, 0.55, 0.62), Color(0.85, 0.9, 1.0), 0.3, 0.0)
	var wall = B.mat(Color(0.8, 0.83, 0.88), 0.35)
	var floor_m = B.mat(Color(0.35, 0.38, 0.44), 0.2, 0.2)
	shell(0, -28, 5, 6, wall, floor_m, false)
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * 5.3, -6, -14), Vector3(0.6, 12, 28), B.mat(Color(0.12, 0.13, 0.16), 0.8))
	B.box(self, Vector3(0, -0.4, -3), Vector3(10, 0.8, 6), floor_m)
	B.box(self, Vector3(0, -0.4, -25), Vector3(10, 0.8, 6), floor_m)
	D.water(self, Vector3(0, -9, -14), Vector2(10, 16))
	for z in [-3.0, -14.0, -25.0]:
		lamp_at(Vector3(0, 5.6, z), Color(0.95, 0.97, 1.0), 1.2, 12.0, false, false)
	B.label(self, Vector3(0, 4.6, -27.9), "ИСПЫТАНИЕ 3: ПАМЯТЬ", 80, Color(0.15, 0.2, 0.3))
	# Путь: в каждом ряду можно сместиться на соседнюю колонку.
	var col = randi() % 5
	for row in 8:
		safe[Vector2i(col, row)] = true
		col = clamp(col + randi_range(-1, 1), 0, 4)
		safe[Vector2i(col, row)] = true
	for c in 5:
		for row in 8:
			var tile = B.box(self, Vector3(-4.0 + c * 2.0, -0.15, -7.0 - row * 2.0), Vector3(1.94, 0.3, 1.94), _plain())
			tiles[Vector2i(c, row)] = tile
	B.usable(self, Vector3(3.5, 0.6, -5), Vector3(0.5, 1.2, 0.5), B.mat(Color(0.2, 0.7, 1.0), 0.3, 0.5, 0.0, 1.0), "Показать путь", _show)
	door(Vector3(0, 1.5, -27.85), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Дальше", Game.main.load_level.bind("timer"))
	Game.player.teleport(Vector3(0, 0.05, -2))
	Assistant.set_story_mode("instructor")
	Assistant.story("tiles")
	Game.hud.set_goal("Запомните путь и перейдите по плитам")

func _plain():
	return B.mat(Color(0.55, 0.6, 0.68), 0.25, 0.4)

func _show():
	if showing:
		return
	showing = true
	Sfx.play("tone_2")
	_paint(B.mat(Color(0.2, 1.0, 0.45), 0.3, 0.0, 0.0, 2.0))
	var t = create_tween()
	t.tween_interval(4.0)
	t.tween_callback(func():
		_paint(_plain())
		showing = false)

# Дочерний узел 0 у блока - его сетка.
func _paint(material):
	for key in safe:
		tiles[key].get_child(0).material_override = material

func _physics_process(_delta):
	var p = Game.player.position
	if Game.player.is_on_floor() and p.z < -6.0 and p.z > -22.0:
		var key = Vector2i(int(round((p.x + 4.0) / 2.0)), int(round((-7.0 - p.z) / 2.0)))
		if tiles.has(key) and not safe.has(key) and tiles[key].visible:
			tiles[key].visible = false
			tiles[key].collision_layer = 0
			fallen.append(tiles[key])
			Sfx.play("wall_hit")
			Assistant.react("wrong", 3.0)
	if p.y < -6.0:
		Game.player.respawn()
		for tile in fallen:
			tile.visible = true
			tile.collision_layer = 1
		fallen.clear()
