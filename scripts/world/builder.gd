extends RefCounted
# Помощники построения уровней: материалы, блоки, свет, текст, модели.

const Interactable = preload("res://scripts/world/interactable.gd")

static var _cache = {}
static var _models = {}

static func mat(color, rough = 0.8, metal = 0.0, noise = 0.0, emit = 0.0):
	var key = str([color, rough, metal, noise, emit])
	if _cache.has(key):
		return _cache[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if noise > 0.0:
		var n = FastNoiseLite.new()
		n.frequency = noise
		var tex = NoiseTexture2D.new()
		tex.noise = n
		tex.seamless = true
		var ramp = Gradient.new()
		ramp.set_color(0, Color(0.55, 0.55, 0.55))
		ramp.set_color(1, Color(1, 1, 1))
		tex.color_ramp = ramp
		m.albedo_texture = tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.25, 0.25, 0.25)
		var bump = NoiseTexture2D.new()
		bump.noise = n
		bump.seamless = true
		bump.as_normal_map = true
		bump.bump_strength = 4.0
		m.normal_enabled = true
		m.normal_texture = bump
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	_cache[key] = m
	return m

# PBR-текстура Poly Haven (assets/textures/<id>/), иначе процедурный материал.
static func surface(role, color, rough = 0.8, metal = 0.0, noise = 0.05):
	var ids = {"concrete": "concrete_wall_006", "rust": "rusty_metal_02", "plate": "metal_plate"}
	var dir = "res://assets/textures/%s/" % ids.get(role, role)
	if not ResourceLoader.exists(dir + "diff.jpg"):
		return mat(color, rough, metal, noise)
	var key = "tex_" + role
	if _cache.has(key):
		return _cache[key]
	var m = StandardMaterial3D.new()
	m.albedo_texture = load(dir + "diff.jpg")
	if ResourceLoader.exists(dir + "nor.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + "nor.jpg")
	if ResourceLoader.exists(dir + "rough.jpg"):
		m.roughness_texture = load(dir + "rough.jpg")
	m.metallic = metal * 0.5
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.4, 0.4, 0.4)
	_cache[key] = m
	return m

static func mesh_box(parent, pos, size, material):
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func box(parent, pos, size, material):
	var body = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	mesh_box(body, Vector3.ZERO, size, material)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body

static func cylinder(parent, pos, radius, height, material, rot = Vector3.ZERO):
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

static func light(parent, pos, color, energy, rng):
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	return l

static func label(parent, pos, text, size = 48, color = Color.WHITE, rot_y = 0.0):
	var t = Label3D.new()
	t.text = text
	t.font_size = size
	t.pixel_size = 0.005
	t.modulate = color
	t.position = pos
	t.rotation_degrees.y = rot_y
	parent.add_child(t)
	return t

# Интерактивный блок. action — Callable без аргументов.
static func usable(parent, pos, size, material, prompt, action, visible_mesh = true):
	var body = Interactable.new()
	body.position = pos
	body.prompt = prompt
	body.action = action
	parent.add_child(body)
	if visible_mesh:
		mesh_box(body, Vector3.ZERO, size, material)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body

# Модель Poly Haven из assets/models/<id>/<id>.gltf; если её нет — null.
static func model(parent, key, pos, rot_y = 0.0, solid = true, anchor = "floor"):
	if _models.is_empty():
		var f = FileAccess.open("res://data/models.json", FileAccess.READ)
		if f:
			_models = JSON.parse_string(f.get_as_text())
	var id = _models.get(key, "")
	var path = "res://assets/models/%s/%s.gltf" % [id, id]
	if id == "" or not ResourceLoader.exists(path):
		return null
	var scene = load(path)
	if scene == null:
		return null
	var inst = scene.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	parent.add_child(inst)
	# Выравниваем по габаритам: origin у разных моделей разный.
	var bounds = _bounds(inst)
	var y = bounds.end.y if anchor == "top" else bounds.position.y
	inst.position -= inst.transform.basis * Vector3(bounds.get_center().x, y, bounds.get_center().z)
	if solid:
		if bounds.size.length() > 0.01:
			var body = StaticBody3D.new()
			var cs = CollisionShape3D.new()
			var shape = BoxShape3D.new()
			shape.size = bounds.size
			cs.shape = shape
			cs.position = bounds.get_center()
			body.add_child(cs)
			inst.add_child(body)
	return inst

static func _bounds(root):
	var result = AABB()
	var first = true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var xf = mi.transform
		var p = mi.get_parent()
		while p != root and p is Node3D:
			xf = p.transform * xf
			p = p.get_parent()
		var a = xf * mi.get_aabb()
		if first:
			result = a
			first = false
		else:
			result = result.merge(a)
	return result

# Модель или простая замена той же роли.
static func prop(parent, key, pos, fallback_size, color, rot_y = 0.0):
	# Возвращает высоту верхней грани, чтобы класть предметы сверху.
	var inst = model(parent, key, pos, rot_y)
	if inst == null:
		box(parent, pos + Vector3(0, fallback_size.y / 2.0, 0), fallback_size, mat(color, 0.7, 0.3, 0.05))
		return pos.y + fallback_size.y
	return pos.y + _bounds(inst).size.y
