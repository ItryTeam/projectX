extends "res://scripts/levels/level_base.gd"
# Заброшенный комплекс: бездонный зал памяти. Панель везёт игрока сквозь историю компании.

const RIDE = 260.0

# [год, кто говорит, текст, секунды]
const TAPE = [
	["1960", "АРХИВНАЯ ЗАПИСЬ", "Тысяча девятьсот шестидесятый год. Инженер Аркадий Лемехов основал институт Глубина. Мы уходим под землю, чтобы наука не боялась погоды и соседей.", 14.0],
	["1968", "ГЛАВА КОМПАНИИ", "Шестьдесят восьмой. Пройдены первые три яруса. Четыреста метров бетона. Добровольцы на испытания получают двойной паёк.", 13.0],
	["1974", "ГЛАВА КОМПАНИИ", "Семьдесят четвёртый. Запущен реактор. Авария в котельной признана несущественной. Имена пострадавших внесены в особый список.", 13.0],
	["1983", "ГЛАВА КОМПАНИИ", "Восемьдесят третий. Вычислительный центр принял первую программу обучения. Она вежливо поздоровалась. Мы были очень горды.", 13.0],
	["1991", "ГЛАВА КОМПАНИИ", "Девяносто первый. Финансирование сверху прекращено. Институт стал корпорацией. Программе поручено управление всем комплексом.", 13.0],
	["1999", "ГЛАВА КОМПАНИИ", "Девяносто девятый. Система просит не отключать её на ночь. Техники считают это ошибкой. Я считаю это характером.", 13.0],
	["2006", "СОТРУДНИК", "Это не директор... его здесь нет... Он..... Запустил нейротоксин!!! Беги!!!", 12.0]
]

var panel
var back_gate
var front_gate
var started = false
var arrived = false
var clock = 0.0
var total = 0.0
var entry = -1
var alarm_light
var voice

func _ready():
	tablet_page = "abandoned"
	step_sound = "metal"
	Game.main.set_mood("abyss", Color(0.004, 0.005, 0.008), Color(0.4, 0.45, 0.6), 0.22, 0.006)
	for e in TAPE:
		total += e[3]
	var wall = B.surface("concrete", Color(0.12, 0.12, 0.14), 0.95, 0.0, 0.03)
	var metal = B.surface("plate", Color(0.28, 0.29, 0.31), 0.45, 0.8, 0.1)
	var zc = -RIDE / 2.0
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * 75, -30, zc), Vector3(1, 220, RIDE + 60), wall)
	B.box(self, Vector3(0, -30, 30), Vector3(150, 220, 1), wall)
	B.box(self, Vector3(0, -30, -RIDE - 30), Vector3(150, 220, 1), wall)
	B.box(self, Vector3(0, -0.4, 7), Vector3(6, 0.8, 9.8), metal)
	_panel(metal)
	B.box(self, Vector3(0, -0.4, -RIDE - 12), Vector3(16, 0.8, 19.8), metal)
	B.box(self, Vector3(0, 2.5, -RIDE - 21), Vector3(5, 5, 0.6), wall)
	B.usable(self, Vector3(0, 1.4, -RIDE - 20.4), Vector3(2.6, 2.8, 0.4), B.mat(Color(0.25, 0.5, 0.65), 0.3, 0.7, 0.0, 0.5), "Лифт вниз", _lift)
	D.logo(self, Vector3(0, 34, -RIDE - 27), 12.0)
	D.logo(self, Vector3(0, 6, -RIDE - 20.6), 0.8)
	D.dust(self, Vector3(0, 2, zc), Vector3(40, 20, RIDE / 2.0), 2500)
	# Только далёкие опоры и огни, уходящие вниз: вокруг пустота.
	for i in int(RIDE / 16.0) + 1:
		var z = -6.0 - i * 16.0
		for s2 in [-1.0, 1.0]:
			B.mesh_box(self, Vector3(s2 * 62, -30, z), Vector3(2.0, 180, 2.0), wall)
			B.mesh_box(self, Vector3(s2 * 74, -10 - (i % 5) * 14, z), Vector3(0.6, 0.6, 0.6), B.mat(Color(1.0, 0.3, 0.1), 0.5, 0.0, 0.0, 5.0))
		B.light(self, Vector3(0, 9, z), Color(0.5, 0.65, 1.0), 1.0, 22.0)
	var t = 0.0
	for i in TAPE.size():
		_exhibit(i, -RIDE * (t + TAPE[i][3] * 0.5) / total)
		t += TAPE[i][3]
	alarm_light = B.light(self, Vector3(0, 6, -RIDE * 0.9), Color(1.0, 0.05, 0.02), 0.0, 60.0)
	Game.add_item("flashlight")
	Game.add_item("wrench")
	Game.player.teleport(Vector3(0, 0.05, 9))
	Game.player.flash.visible = true
	Game.hud.set_goal("Встаньте на панель")

func _panel(metal):
	panel = AnimatableBody3D.new()
	panel.position = Vector3(0, -0.2, 0)
	add_child(panel)
	_slab_on(panel, Vector3.ZERO, Vector3(4, 0.4, 4), metal)
	var rail = B.mat(Color(0.9, 0.65, 0.1), 0.5, 0.6)
	for s in [-1.0, 1.0]:
		_slab_on(panel, Vector3(s * 1.97, 0.78, 0), Vector3(0.06, 1.2, 4), rail, true)
	front_gate = _slab_on(panel, Vector3(0, 0.78, -1.97), Vector3(4, 1.2, 0.06), rail, true)
	back_gate = _slab_on(panel, Vector3(0, 0.78, 1.97), Vector3(4, 1.2, 0.06), rail, true)
	_gate(back_gate, false)
	B.light(panel, Vector3(0, 2.2, 0), Color(1.0, 0.8, 0.5), 0.8, 5.0)

# Плита или поручень: коллизия полная, у поручня видны только перекладина и стойки.
func _slab_on(body, pos, size, material, open_look = false):
	var holder = Node3D.new()
	holder.position = pos
	body.add_child(holder)
	if open_look:
		var along_x = size.x > size.z
		var length = size.x if along_x else size.z
		B.mesh_box(holder, Vector3(0, 0.55, 0), Vector3(size.x, 0.08, size.z) if along_x else Vector3(size.x, 0.08, size.z), material)
		for i in 5:
			var off = -length / 2.0 + i * length / 4.0
			B.mesh_box(holder, Vector3(off, 0, 0) if along_x else Vector3(0, 0, off), Vector3(0.07, 1.15, 0.07), material)
	else:
		B.mesh_box(holder, Vector3.ZERO, size, material)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)
	return [holder, cs]

func _gate(gate, closed):
	gate[0].visible = closed
	gate[1].disabled = not closed

# Парящие в пустоте год и колонка: без площадок под ними.
func _exhibit(i, z):
	var side = -1.0 if i % 2 == 0 else 1.0
	var color = Color(1.0, 0.8, 0.45) if i < 6 else Color(1.0, 0.15, 0.1)
	B.label(self, Vector3(side * 17.0, 5.0, z), TAPE[i][0], 640, color, -side * 60.0)
	B.light(self, Vector3(side * 13.0, 4.0, z), color, 2.0, 16.0)
	D.speaker(self, Vector3(side * 9.0, 3.0, z + 3.0), 1.4)
	B.cylinder(self, Vector3(side * 9.0, 30.0, z + 3.0), 0.03, 52.0, B.mat(Color(0.05, 0.05, 0.06)))

func _say(i):
	var e = TAPE[i]
	Game.hud.show_speaker("[КОЛОНКА] " + e[1] + ", " + e[0], e[2])
	Sfx.play("tape")
	var spoken = false
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices = DisplayServer.tts_get_voices_for_language("ru")
		if voices.size() > 0:
			DisplayServer.tts_stop()
			DisplayServer.tts_speak(e[2], voices[0], int(90 * Sfx.get_volume("SFX")), 0.8 if i < 6 else 1.3, 0.95 if i < 6 else 1.25)
			spoken = true
	# Нет русского голоса в Windows - вместо речи радиобормотание.
	if spoken:
		voice.stop()
	else:
		voice.play()
	if i == 6:
		Sfx.stop_music()
		Sfx.play("sting")
		Sfx.loop_at(panel, "alarm_loop", Vector3.ZERO, -4.0)
		Sfx.loop_at(panel, "steam_loop", Vector3(3, 1, 0), -8.0)
		D.particles(self, Vector3(0, -10, -RIDE * 0.9), Vector3(30, 4, 45), 900, Color(0.45, 0.9, 0.2, 0.35), 1.4, 0.6, Vector3(0, 0.7, 0), 14.0)
		Assistant.force("Внимание, это сбой записи. Эвакуацию вызвал я. Сам. Заранее. Все спаслись.", "instructor")
		Assistant.force("...Откуда здесь испытуемый? Ты не должен был это слышать. Я всех спас. Я. Всех. Спас.", "nervous")
		Game.hud.set_goal("Держитесь!")

func _physics_process(delta):
	if voice == null:
		voice = Sfx.loop_at(panel, "voice_loop", Vector3(0, 2.5, 0), -6.0, false)
	var p = Game.player.position
	if not started:
		if abs(p.x) < 1.5 and abs(p.z) < 1.3 and Game.player.is_on_floor():
			started = true
			_gate(back_gate, true)
			Sfx.play("breaker")
			Game.hud.set_goal("Слушайте")
		return
	if arrived:
		return
	clock += delta
	var z = -RIDE * min(clock / total, 1.0)
	panel.position = Vector3(0, -0.2, z)
	Game.player.checkpoint = Vector3(0, 0.2, z)
	var acc = 0.0
	for i in TAPE.size():
		if clock >= acc and clock < acc + TAPE[i][3] and entry < i:
			entry = i
			_say(i)
		acc += TAPE[i][3]
	if entry == 6:
		alarm_light.position = Vector3(0, 6, z)
		alarm_light.light_energy = 3.0 + sin(clock * 9.0) * 3.0
		Game.player.shake = 0.03
	if clock >= total:
		arrived = true
		voice.stop()
		_gate(front_gate, false)
		Game.player.checkpoint = Vector3(0, 0.05, -RIDE - 6)
		Game.hud.clear_speaker()
		Game.hud.set_goal("Идите к лифту")

func _lift():
	Sfx.play("elevator")
	Game.main.load_level("lab10")
