extends RefCounted
# Украшения: пыль, растения, вода, камеры Ассистента, трубы, балки, разметка.

const B = preload("res://scripts/world/builder.gd")

static func particles(parent, pos, extents, amount, color, size, velocity, gravity = Vector3.ZERO, life = 8.0):
	var p = GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = velocity * 0.4
	pm.initial_velocity_max = velocity
	pm.gravity = gravity
	p.process_material = pm
	var quad = QuadMesh.new()
	quad.size = Vector2(size, size)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_color = color
	var grad = Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tex
	quad.material = m
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(-extents - Vector3(6, 6, 6), extents * 2.0 + Vector3(12, 12, 12))
	parent.add_child(p)
	return p

static func dust(parent, pos, extents, amount = 200):
	return particles(parent, pos, extents, amount, Color(1.0, 0.92, 0.75, 0.35), 0.035, 0.08)

static func plant(parent, pos, scale = 1.0):
	var keys = ["plant_a", "plant_b", "plant_c", "fern"]
	var inst = B.model(parent, keys[randi() % keys.size()], pos, randf() * 360.0, false)
	if inst:
		inst.scale = Vector3.ONE * scale
		return
	B.cylinder(parent, pos + Vector3(0, 0.3 * scale, 0), 0.05 * scale, 0.6 * scale, B.mat(Color(0.25, 0.18, 0.08)))
	for i in 7:
		var leaf = MeshInstance3D.new()
		var s = SphereMesh.new()
		s.radius = 0.28 * scale
		s.height = 0.22 * scale
		leaf.mesh = s
		leaf.material_override = B.mat(Color(0.1 + randf() * 0.1, 0.35 + randf() * 0.25, 0.12), 0.8)
		leaf.position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.35, 0.9), randf_range(-0.3, 0.3)) * scale
		leaf.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
		parent.add_child(leaf)

static func tree(parent, pos, height = 7.0):
	B.cylinder(parent, pos + Vector3(0, height / 2.0, 0), 0.45, height, B.mat(Color(0.22, 0.15, 0.09), 0.95, 0.0, 0.1))
	for i in 40:
		var leaf = MeshInstance3D.new()
		var s = SphereMesh.new()
		s.radius = randf_range(0.6, 1.3)
		s.height = s.radius * 1.3
		leaf.mesh = s
		leaf.material_override = B.mat(Color(0.12, 0.3 + (i % 5) * 0.05, 0.14), 0.85)
		leaf.position = pos + Vector3(randf_range(-2.8, 2.8), height + randf_range(-0.8, 2.2), randf_range(-2.8, 2.8))
		parent.add_child(leaf)

static func water(parent, pos, size):
	var shader = Shader.new()
	shader.code = """shader_type spatial;
render_mode blend_mix, cull_disabled;
void vertex() {
	VERTEX.y += sin(VERTEX.x * 1.7 + TIME * 1.3) * 0.04 + cos(VERTEX.z * 2.1 + TIME) * 0.04;
}
void fragment() {
	float w = sin(UV.x * 70.0 + TIME * 1.6) * sin(UV.y * 90.0 - TIME * 1.2);
	ALBEDO = vec3(0.03, 0.22, 0.22) + vec3(0.04, 0.1, 0.09) * w;
	ALPHA = 0.82;
	ROUGHNESS = 0.05;
	METALLIC = 0.4;
}"""
	var m = ShaderMaterial.new()
	m.shader = shader
	var mi = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 48
	plane.subdivide_depth = 48
	mi.mesh = plane
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

# Камера Ассистента. Возвращает узел, который уровень поворачивает к игроку.
static func watcher(parent, pos):
	var head = Node3D.new()
	head.position = pos
	parent.add_child(head)
	B.mesh_box(head, Vector3.ZERO, Vector3(0.35, 0.3, 0.5), B.mat(Color(0.15, 0.16, 0.18), 0.3, 0.8))
	B.cylinder(head, Vector3(0, 0, 0.28), 0.09, 0.08, B.mat(Color(1.0, 0.2, 0.1), 0.3, 0.0, 0.0, 4.0), Vector3(90, 0, 0))
	B.light(head, Vector3(0, 0, 0.5), Color(1.0, 0.2, 0.1), 0.4, 2.5)
	return head

static func pipe_run(parent, from_z, to_z, x, y, radius, material):
	var length = abs(from_z - to_z)
	var zc = (from_z + to_z) / 2.0
	B.cylinder(parent, Vector3(x, y, zc), radius, length, material, Vector3(90, 0, 0))
	var z = max(from_z, to_z) - 2.0
	while z > min(from_z, to_z):
		B.cylinder(parent, Vector3(x, y, z), radius * 1.35, 0.18, material, Vector3(90, 0, 0))
		z -= 4.0

static func beams(parent, from_z, to_z, half_width, height, material, step = 5.0):
	var z = from_z - step / 2.0
	while z > to_z:
		B.mesh_box(parent, Vector3(0, height - 0.2, z), Vector3(half_width * 2.0, 0.35, 0.35), material)
		for s in [-1.0, 1.0]:
			B.mesh_box(parent, Vector3(s * (half_width - 0.15), height / 2.0, z), Vector3(0.3, height, 0.35), material)
		z -= step

static func stripes(parent, center, width):
	var n = int(width / 0.5)
	for i in n:
		var color = Color(0.95, 0.75, 0.05) if i % 2 == 0 else Color(0.04, 0.04, 0.04)
		B.mesh_box(parent, center + Vector3(-width / 2.0 + 0.25 + i * 0.5, 0.006, 0), Vector3(0.5, 0.012, 0.35), B.mat(color, 0.6))

# Плинтусы, швы панелей, потолочные балки, вентиляция и кабель-каналы.
static func detail_room(parent, z_near, z_far, half_width, height):
	var trim = B.mat(Color(0.25, 0.29, 0.34), 0.35, 0.6)
	var seam = B.mat(Color(0.55, 0.6, 0.66), 0.5, 0.3)
	var glow = B.mat(Color(1.0, 0.55, 0.12), 0.4, 0.0, 0.0, 1.0)
	var length = z_near - z_far
	var zc = (z_near + z_far) / 2.0
	for s in [-1.0, 1.0]:
		var x = s * (half_width - 0.03)
		B.mesh_box(parent, Vector3(x, 0.12, zc), Vector3(0.08, 0.24, length), trim)
		B.mesh_box(parent, Vector3(x, height - 0.12, zc), Vector3(0.12, 0.24, length), trim)
		B.mesh_box(parent, Vector3(x, 1.15, zc), Vector3(0.02, 0.05, length), glow)
		B.mesh_box(parent, Vector3(s * (half_width - 0.1), height - 0.55, zc), Vector3(0.18, 0.12, length), trim)
		var z = z_near - 2.0
		while z > z_far:
			B.mesh_box(parent, Vector3(s * (half_width - 0.008), height / 2.0, z), Vector3(0.015, height, 0.04), seam)
			z -= 2.0
		z = z_near - 4.0
		while z > z_far:
			B.mesh_box(parent, Vector3(x, height - 1.1, z), Vector3(0.05, 0.5, 0.9), trim)
			for i in 4:
				B.mesh_box(parent, Vector3(s * (half_width - 0.065), height - 1.27 + i * 0.11, z), Vector3(0.02, 0.03, 0.8), seam)
			z -= 8.0
	var cz = z_near - 3.0
	while cz > z_far:
		B.mesh_box(parent, Vector3(0, height - 0.07, cz), Vector3(half_width * 2.0, 0.14, 0.25), trim)
		B.mesh_box(parent, Vector3(0, 0.003, cz), Vector3(half_width * 2.0, 0.006, 0.03), seam)
		cz -= 3.0

# Логотип корпорации "Глубина": два кольца и три уходящих вниз треугольника.
static func logo(parent, pos, size = 1.0, rot_y = 0.0):
	var root = Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	var orange = B.mat(Color(1.0, 0.5, 0.08), 0.4, 0.3, 0.0, 1.4)
	var dark = B.mat(Color(0.08, 0.1, 0.14), 0.5, 0.5)
	B.cylinder(root, Vector3(0, 0, -0.05), 1.15, 0.08, dark, Vector3(90, 0, 0))
	for r in [1.0, 1.18]:
		var ring = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = r
		torus.outer_radius = r + 0.08
		ring.mesh = torus
		ring.material_override = orange
		ring.rotation_degrees.x = 90
		root.add_child(ring)
	for i in 3:
		var tri = MeshInstance3D.new()
		var prism = PrismMesh.new()
		prism.size = Vector3(1.2 - i * 0.33, 0.38, 0.1)
		tri.mesh = prism
		tri.material_override = orange
		tri.rotation_degrees.z = 180
		tri.position = Vector3(0, 0.45 - i * 0.46, 0.06)
		root.add_child(tri)
	B.label(root, Vector3(0, -1.65, 0.05), "Г Л У Б И Н А", 72, Color(1.0, 0.65, 0.25))

static func poster(parent, pos, text, rot_y):
	var root = Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	parent.add_child(root)
	B.mesh_box(root, Vector3.ZERO, Vector3(2.6, 1.5, 0.04), B.mat(Color(0.08, 0.14, 0.24), 0.6))
	B.mesh_box(root, Vector3(0, -0.6, 0.025), Vector3(2.4, 0.08, 0.01), B.mat(Color(1.0, 0.5, 0.1), 0.5, 0.0, 0.0, 0.8))
	B.label(root, Vector3(0, 0.05, 0.03), text, 34, Color(0.92, 0.95, 1.0))

static func writing(parent, pos, text, rot_y):
	var l = B.label(parent, pos, text, 96, Color(0.45, 0.02, 0.02), rot_y)
	l.outline_size = 4
	l.outline_modulate = Color(0.12, 0.0, 0.0)

static func mannequin(parent, pos):
	var root = Node3D.new()
	root.position = pos
	parent.add_child(root)
	var skin = B.mat(Color(0.62, 0.55, 0.42), 0.55, 0.0, 0.3)
	var dark = B.mat(Color(0.03, 0.03, 0.03), 0.3)
	for x in [-0.13, 0.13]:
		B.cylinder(root, Vector3(x, 0.45, 0), 0.085, 0.9, skin)
		B.cylinder(root, Vector3(x * 2.5, 1.12, 0), 0.055, 0.75, skin, Vector3(0, 0, x * 60.0))
	B.cylinder(root, Vector3(0, 1.2, 0), 0.2, 0.65, skin)
	var head = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.4
	head.mesh = sphere
	head.material_override = skin
	head.position = Vector3(0.02, 1.74, 0)
	head.rotation_degrees.z = 14
	root.add_child(head)
	for x in [-0.05, 0.07]:
		B.mesh_box(root, Vector3(x, 1.77, 0.15), Vector3(0.05, 0.03, 0.02), dark)
	return root

static func speaker(parent, pos, size = 1.0):
	var root = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	B.mesh_box(root, Vector3.ZERO, Vector3(1.2, 1.8, 0.7), B.mat(Color(0.12, 0.09, 0.06), 0.7, 0.1, 0.2))
	for v in [[0.4, -0.3], [0.2, 0.45]]:
		B.cylinder(root, Vector3(0, v[1], 0.36), v[0], 0.05, B.mat(Color(0.02, 0.02, 0.02), 0.5), Vector3(90, 0, 0))
		B.cylinder(root, Vector3(0, v[1], 0.4), v[0] * 0.35, 0.05, B.mat(Color(0.3, 0.3, 0.32), 0.3, 0.9), Vector3(90, 0, 0))

static func cables(parent, from_z, to_z):
	var rubber = B.mat(Color(0.03, 0.03, 0.035), 0.5, 0.2)
	var pulse = B.mat(Color(0.2, 0.6, 1.0), 0.4, 0.0, 0.0, 2.0)
	for x in [-0.55, -0.2, 0.3]:
		B.cylinder(parent, Vector3(x, 0.06, (from_z + to_z) / 2.0), 0.06, abs(from_z - to_z), rubber, Vector3(90, 0, 0))
	var z = max(from_z, to_z) - 3.0
	while z > min(from_z, to_z):
		B.mesh_box(parent, Vector3(-0.2, 0.125, z), Vector3(0.14, 0.02, 0.5), pulse)
		z -= 5.0

static func scaffold(parent, pos, height = 9.0):
	var pipe = B.mat(Color(0.45, 0.35, 0.12), 0.6, 0.7)
	var plank = B.mat(Color(0.35, 0.24, 0.12), 0.95, 0.0, 0.2)
	for x in [-0.9, 0.9]:
		for z in [-1.6, 1.6]:
			B.cylinder(parent, pos + Vector3(x, height / 2.0, z), 0.06, height, pipe)
	var y = 2.6
	while y < height:
		B.mesh_box(parent, pos + Vector3(0, y, 0), Vector3(2.0, 0.08, 3.4), plank)
		B.mesh_box(parent, pos + Vector3(0, y + 1.0, 1.6), Vector3(1.8, 0.06, 0.06), pipe)
		B.mesh_box(parent, pos + Vector3(0, y + 1.0, -1.6), Vector3(1.8, 0.06, 0.06), pipe)
		y += 2.6

# Стройка: леса, балки, подвешенные плиты, кран, арматура и недоделанная белая обшивка.
static func construction(parent, length, half_width, height, panels = false):
	var steel = B.mat(Color(0.3, 0.16, 0.08), 0.75, 0.7, 0.15)
	var slab = B.mat(Color(0.34, 0.33, 0.31), 0.95, 0.0, 0.05)
	var white = B.mat(Color(0.72, 0.74, 0.73), 0.45, 0.1, 0.04)
	var z = -7.0
	var index = 0
	while z > -length:
		var side = 1.0 if index % 2 == 0 else -1.0
		scaffold(parent, Vector3(side * (half_width - 1.2), 0, z), min(height - 1.0, 11.0))
		B.mesh_box(parent, Vector3(0, height - 1.0, z), Vector3(half_width * 2.0, 0.5, 0.35), steel)
		B.light(parent, Vector3(-side * (half_width - 3.0), min(height - 2.0, 7.0), z), Color(1.0, 0.72, 0.42), 1.8, 16.0)
		B.mesh_box(parent, Vector3(-side * (half_width - 3.0), min(height - 2.0, 7.0) + 0.3, z), Vector3(0.4, 0.25, 0.4), B.mat(Color(1.0, 0.8, 0.45), 0.5, 0.0, 0.0, 3.0))
		# Плита, так и не поставленная на место.
		var p = Vector3(randf_range(-half_width * 0.6, half_width * 0.6), randf_range(height * 0.55, height * 0.8), z - 4.0)
		var hung = B.mesh_box(parent, p, Vector3(3.5, 0.4, 2.5), slab)
		hung.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
		B.cylinder(parent, Vector3(p.x, (p.y + height) / 2.0, p.z), 0.03, height - p.y, steel)
		z -= 11.0
		index += 1
	# Кран под потолком.
	B.mesh_box(parent, Vector3(-half_width * 0.3, height - 2.5, -length / 2.0), Vector3(0.7, 0.7, length * 0.8), B.mat(Color(0.8, 0.55, 0.05), 0.6, 0.5))
	B.cylinder(parent, Vector3(-half_width * 0.3, height - 5.5, -length * 0.6), 0.04, 6.0, steel)
	for i in int(length / 3.0):
		var side = 1.0 if i % 2 == 0 else -1.0
		var rod = B.cylinder(parent, Vector3(side * (half_width - 0.5), randf_range(3.0, height - 2.0), -i * 3.0), 0.025, 1.6, steel)
		rod.rotation = Vector3(randf_range(-0.6, 0.6), 0, side * 1.1)
	if not panels:
		return
	for s in [-1.0, 1.0]:
		var pz = -1.5
		while pz > -length + 1.0:
			for row in 4:
				if randf() < 0.45:
					var panel = B.mesh_box(parent, Vector3(s * (half_width - 0.08), 1.0 + row * 2.0, pz), Vector3(0.1, 1.94, 1.94), white)
					if randf() < 0.12:
						panel.rotation.x = randf_range(-0.3, 0.3)
			pz -= 2.0
