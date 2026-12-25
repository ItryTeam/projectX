extends "res://scripts/levels/level_base.gd"
# Основа недостроенных залов старого комплекса: кубы, щиты, плиты, турели, выход.

const Turret = preload("res://scripts/world/turret.gd")
const Block = preload("res://scripts/world/interactable.gd")
const COLORS = [Color(0.85, 0.2, 0.15), Color(0.2, 0.45, 0.95)]

var concrete
var rust
var cubes = []       # [узел, цвет (-1 = щит)]
var plates = []      # [позиция, цвет]
var half = 10.0
var length = 40.0

func begin(half_width, room_length, height, with_floor, panels, line, goal):
	half = half_width
	length = room_length
	tablet_page = "site"
	Game.main.set_mood("old", Color(0.012, 0.01, 0.009), Color(0.5, 0.43, 0.36), 0.22, 0.012)
	concrete = B.surface("concrete", Color(0.3, 0.29, 0.27), 0.95, 0.0, 0.04)
	rust = B.surface("rust", Color(0.34, 0.18, 0.08), 0.7, 0.5, 0.08)
	shell(0, -length, half, height, concrete, concrete, with_floor)
	D.construction(self, length, half, height, panels)
	D.dust(self, Vector3(0, 5, -length / 2.0), Vector3(half, 5, length / 2.0), 700)
	equip()
	Game.player.teleport(Vector3(0, 0.05, -2))
	Game.player.flash.visible = true
	Assistant.set_story_mode("nervous")
	Assistant.story(line)
	Game.hud.set_goal(goal)
	ambient_sounds = ["drip", "clank", "knock"]
	add_horror(24.0)

# Твёрдый пол/балка: верх на высоте y.
func deck(x, y, z, width, depth, material = null):
	return B.box(self, Vector3(x, y - 0.25, z), Vector3(width, 0.5, depth), rust if material == null else material)

func cover(x, z, width, depth = 0.6):
	B.box(self, Vector3(x, 0.95, z), Vector3(width, 1.9, depth), concrete)

func turret(pos, yaw = 0.0, working = true):
	var t = Turret.new()
	t.position = pos
	t.rotation_degrees.y = yaw
	add_child(t)
	t.setup(working)

func _block(pos, size, material, prompt, color):
	var block = Block.new()
	block.position = pos
	block.prompt = prompt
	add_child(block)
	B.mesh_box(block, Vector3.ZERO, size, material)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	block.add_child(cs)
	block.action = _grab.bind(block)
	block.set_meta("h", size.y)
	cubes.append([block, color])
	return block

func add_cube(pos, color):
	var cube = _block(pos + Vector3(0, 0.35, 0), Vector3(0.7, 0.7, 0.7), B.mat(COLORS[color], 0.4, 0.3), "Взять куб", color)
	B.mesh_box(cube, Vector3.ZERO, Vector3(0.74, 0.12, 0.74), rust)

# Щит закрывает от турелей, пока вы несёте его перед собой.
func add_shield(pos):
	var shield = _block(pos + Vector3(0, 0.7, 0), Vector3(1.2, 1.4, 0.15), rust, "Взять щит", -1)
	D.stripes(shield, Vector3(0, 0.45, 0.09), 1.0)

func add_plate(pos, color):
	plates.append([pos, color])
	B.mesh_box(self, pos + Vector3(0, 0.04, 0), Vector3(1.4, 0.08, 1.4), B.mat(COLORS[color], 0.4, 0.0, 0.0, 1.2))

func plates_ready():
	for plate in plates:
		var found = false
		for c in cubes:
			var p = c[0].position
			if c[0] != carried and c[1] == plate[1] and Vector2(p.x - plate[0].x, p.z - plate[0].z).length() < 1.1:
				found = true
		if not found:
			return false
	return true

func _grab(block):
	if carried != null:
		return
	carried = block
	block.collision_layer = 4    # не мешает игроку, но останавливает луч турели
	Sfx.play("pickup")

func drop():
	if carried == null:
		return
	var forward = -Game.player.transform.basis.z
	var p = Game.player.position + forward * 1.4
	p.x = clamp(p.x, -half + 0.8, half - 0.8)
	p.z = clamp(p.z, -length + 0.8, -0.8)
	var q = PhysicsRayQueryParameters3D.create(Vector3(p.x, Game.player.position.y + 1.5, p.z), Vector3(p.x, Game.player.position.y - 2.0, p.z))
	q.exclude = [Game.player.get_rid(), carried.get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		Game.hud.toast("Здесь некуда поставить")
		return
	var block_height = carried.get_meta("h")
	carried.position = Vector3(p.x, hit["position"].y + block_height / 2.0, p.z)
	carried.rotation = Vector3(0, Game.player.rotation.y, 0)
	carried.collision_layer = 1
	carried = null
	Sfx.play("land", -8.0)

func _is_shield(block):
	for c in cubes:
		if c[0] == block:
			return c[1] == -1
	return false

func carry_update():
	if carried == null:
		return
	var cam = Game.player.camera
	var low = -0.55 if _is_shield(carried) else -0.3
	carried.global_position = cam.global_position - cam.global_transform.basis.z * 1.0 + Vector3(0, low, 0)
	carried.rotation.y = Game.player.rotation.y

func exit_at(pos, next, ready = Callable()):
	door(pos, Vector3(3, 3, 0.3), Color(0.3, 0.22, 0.15), "Гермодверь дальше", _try_exit.bind(next, ready))
	B.label(self, pos + Vector3(0, 2.2, 0.3), "ДАЛЬШЕ", 72, Color(1.0, 0.7, 0.3))

func _try_exit(next, ready):
	if carried != null or (ready.is_valid() and not ready.call()):
		locked()
		return
	Game.main.load_level(next)

func _physics_process(_delta):
	carry_update()
