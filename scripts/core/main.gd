extends Node
# Корень игры: меню, пауза, загрузка уровней, окружение.

const Player = preload("res://scripts/player/player.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Credits = preload("res://scripts/ui/credits.gd")
const LEVELS = {
	"port1": preload("res://scripts/levels/level_lab.gd"),
	"port2": preload("res://scripts/levels/level_lab.gd"),
	"port3": preload("res://scripts/levels/level_lab.gd"),
	"port4": preload("res://scripts/levels/level_lab.gd"),
	"port5": preload("res://scripts/levels/level_lab.gd"),
	"lab1": preload("res://scripts/levels/level_lab.gd"),
	"lab2": preload("res://scripts/levels/level_lab.gd"),
	"lab3": preload("res://scripts/levels/level_lab.gd"),
	"lab4": preload("res://scripts/levels/level_lab.gd"),
	"lab5": preload("res://scripts/levels/level_lab.gd"),
	"lab6": preload("res://scripts/levels/level_lab.gd"),
	"lab7": preload("res://scripts/levels/level_lab.gd"),
	"lab8": preload("res://scripts/levels/level_lab.gd"),
	"lab9": preload("res://scripts/levels/level_lab.gd"),
	"lab10": preload("res://scripts/levels/level_lab.gd"),
	"lab11": preload("res://scripts/levels/level_lab.gd"),
	"lab12": preload("res://scripts/levels/level_lab.gd"),
	"site1": preload("res://scripts/levels/level_site1.gd"),
	"site2": preload("res://scripts/levels/level_site2.gd"),
	"site3": preload("res://scripts/levels/level_site3.gd"),
	"site4": preload("res://scripts/levels/level_site4.gd"),
	"sector2": preload("res://scripts/levels/level_sector2.gd"),
	"sector3": preload("res://scripts/levels/level_sector3.gd"),
	"sector4": preload("res://scripts/levels/level_sector4.gd"),
	"glitch": preload("res://scripts/levels/level_glitch.gd"),
	"sector5": preload("res://scripts/levels/level_sector5.gd"),
	"module_b": preload("res://scripts/levels/level_module_end.gd"),
	"lasers": preload("res://scripts/levels/level_lasers.gd"),
	"tiles": preload("res://scripts/levels/level_tiles.gd"),
	"timer": preload("res://scripts/levels/level_timer.gd"),
	"reception": preload("res://scripts/levels/level_reception.gd"),
	"chamber": preload("res://scripts/levels/level_chamber.gd"),
	"medical": preload("res://scripts/levels/level_medical.gd"),
	"abyss": preload("res://scripts/levels/level_abyss.gd"),
	"turrets": preload("res://scripts/levels/level_turrets.gd"),
	"ruin": preload("res://scripts/levels/level_ruin.gd"),
	"module": preload("res://scripts/levels/level_module7b.gd"),
	"old": preload("res://scripts/levels/level_old_complex.gd"),
	"archive": preload("res://scripts/levels/level_archive.gd"),
	"greenhouse": preload("res://scripts/levels/level_greenhouse.gd"),
	"reactor": preload("res://scripts/levels/level_reactor.gd"),
	"core": preload("res://scripts/levels/level_core.gd"),
	"surface": preload("res://scripts/levels/level_surface.gd")
}

var level = null
var current_id = ""
var entry_inventory = []   # для перезапуска уровня клавишей R
var env

const CHAPTERS = [["reception", "Приёмная"], ["chamber", "Полигон"], ["lasers", "Лучи"],
	["tiles", "Память"], ["timer", "На время"], ["lab1", "Тест: мост"], ["lab2", "Тест: луч"], ["medical", "Медосмотр"], ["module", "7-B: сектор 1"],
	["sector2", "7-B: сектор 2"], ["sector3", "7-B: сектор 3"], ["lab3", "Тест: катапульты"], ["lab4", "Тест: телепорты"], ["port1", "Порталы: пропасть"], ["port2", "Порталы: окно"], ["port3", "Порталы: разгон"], ["port4", "Порталы: луч"], ["port5", "Порталы: в тыл"], ["sector4", "7-B: сектор 4"],
	["sector5", "7-B: сектор 5"], ["module_b", "7-B: сектор 6"], ["old", "Старый комплекс"], ["site1", "Пролёт"], ["site2", "Камера турелей"], ["lab5", "Цех: прессы"], ["lab6", "Цех: два луча"], ["archive", "Архив"],
	["greenhouse", "Оранжерея"], ["site3", "Шахта"], ["site4", "Камера кубов"], ["lab7", "Цех: световой мост"], ["lab8", "Цех: экзамен"], ["reactor", "Реактор"], ["lab9", "Охлаждение"], ["core", "Зал машины"], ["surface", "Поверхность"]]
# Открываются после первого прохождения.
const HIDDEN = [["module", "Заброшенный 7-B"], ["abyss", "Бездна"], ["lab10", "Без питания"], ["lab11", "Брошенная камера"], ["turrets", "Турели"], ["lab12", "Гнездо"], ["ruin", "Руины"]]

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.main = self
	var we = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	Game.hud = Hud.new()
	add_child(Game.hud)
	Game.load_settings()
	show_menu()

func set_mood(mood, bg, ambient, energy, fog):
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.1
	env.fog_enabled = false
	env.volumetric_fog_enabled = fog > 0.0
	env.volumetric_fog_density = fog
	env.volumetric_fog_albedo = ambient
	if mood == "surface":
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.2, 0.3, 0.55)
		sky_mat.sky_horizon_color = Color(1.0, 0.6, 0.35)
		sky_mat.ground_horizon_color = Color(0.8, 0.45, 0.25)
		sky_mat.ground_bottom_color = Color(0.15, 0.1, 0.08)
		var sky = Sky.new()
		sky.sky_material = sky_mat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.volumetric_fog_enabled = false
		env.fog_enabled = true
		env.fog_density = fog
		env.fog_light_color = bg
		env.fog_sky_affect = 0.1
	Sfx.music(mood)

func _unload():
	Assistant.clear()
	if level:
		level.queue_free()
		level = null
	Game.player = null
	Game.hud.clear_speaker()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
	Game.hud.set_goal("")
	Game.hud.set_prompt("")

func start_game(abandoned):
	Game.autosave = true
	Game.abandoned = abandoned
	Assistant.disabled = abandoned
	Assistant.story_mode = "instructor"
	Game.reset_run()
	load_level("module" if abandoned else "reception")

# Вызывается и из физики/кнопок, поэтому фактическая загрузка отложена.
func continue_game():
	Game.autosave = true
	load_level(Game.restore_run())

# Пробуждение в 7-B после финала или побочной концовки (сохранение не трогаем).
func wake_in_module(abandoned):
	Game.abandoned = abandoned
	Assistant.disabled = abandoned
	Assistant.story_mode = "instructor"
	Game.reset_run()
	load_level("module")

func show_credits():
	_unload()
	Game.hud.close_window()
	Game.hud.fade_rect.color.a = 0.0
	Game.clear_run()
	add_child(Credits.new())

func load_level(id):
	_load.call_deferred(id)

func _load(id):
	Game.hud.close_window()
	_unload()
	level = Node3D.new()
	level.set_script(LEVELS[id])
	level.set_meta("id", id)
	current_id = id
	entry_inventory = Game.inventory.duplicate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	var player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	Game.player = player
	level.add_child(player)
	if Game.autosave:
		Game.save_run(id)
	add_child(level)
	Game.capture_mouse(true)
	Game.hud.fade(1.0, 0.0, 2.5)

func show_menu():
	_unload()
	Sfx.music("menu")
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.05)
	Game.hud.fade_rect.color.a = 0.0
	var box = Game.hud.open_window("projectX")
	Game.hud.text_in(box, "Обучающий модуль 7-B")
	if LEVELS.has(Game.saved_level()):
		Game.hud.button_in(box, "Продолжить", continue_game)
	Game.hud.button_in(box, "Новая игра", start_game.bind(false))
	Game.hud.button_in(box, "Выбор главы", show_chapters)
	_mode_button(box)
	_sliders(box)
	Game.hud.button_in(box, "Выход", get_tree().quit)
	Game.hud.text_in(box, "WASD, мышь, E — действие, F — фонарь, Tab — планшет, M — режим Ассистента\nМодели: Powered by Poly Haven (CC0)", 14)

func _mode_button(box):
	var b = Game.hud.button_in(box, "Ассистент: " + Assistant.MODE_NAMES[Assistant.user_mode], func(): pass)
	b.pressed.connect(func():
		b.text = "Ассистент: " + Assistant.cycle_user_mode()
		Game.save_settings())

func show_pause():
	var box = Game.hud.open_window("Пауза", true)
	Game.hud.button_in(box, "Продолжить", Game.hud.close_window)
	_mode_button(box)
	_sliders(box)
	Game.hud.button_in(box, "В главное меню", show_menu)

func show_chapters():
	var box = Game.hud.open_window("Выбор главы")
	var grid = GridContainer.new()
	grid.columns = 3
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	scroll.add_child(grid)
	for c in CHAPTERS:
		Game.hud.button_in(grid, c[1], start_chapter.bind(c[0], false)).custom_minimum_size = Vector2(250, 36)
	if Game.abandoned_unlocked:
		for c in HIDDEN:
			Game.hud.button_in(grid, c[1], start_chapter.bind(c[0], true)).custom_minimum_size = Vector2(250, 36)
	Game.hud.button_in(box, "Назад", show_menu)

func start_chapter(id, abandoned = false):
	Game.autosave = false
	Game.abandoned = abandoned
	Assistant.disabled = abandoned
	Assistant.story_mode = "instructor" if id in ["reception", "chamber", "lasers", "tiles", "timer", "medical", "module", "sector2", "sector3", "sector4", "sector5", "module_b"] else "nervous"
	Game.reset_run()
	load_level(id)

func _sliders(box):
	for bus in [["Music", "Музыка"], ["SFX", "Звуки"]]:
		Game.hud.text_in(box, bus[1], 14)
		var slider = HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Sfx.get_volume(bus[0])
		slider.value_changed.connect(func(v):
			Sfx.set_volume(bus[0], v)
			Game.save_settings())
		box.add_child(slider)

func _unhandled_input(event):
	if Game.player == null or Game.hud.window_locked:
		return
	if event.is_action_pressed("pause"):
		if Game.ui_open:
			Game.hud.close_window()
		else:
			show_pause()
	elif event.is_action_pressed("restart") and not Game.ui_open:
		Game.inventory = entry_inventory.duplicate()
		Game.inventory_changed.emit()
		load_level(current_id)
	elif event.is_action_pressed("assistant_mode") and not Assistant.disabled:
		Game.hud.toast("Режим Ассистента: " + Assistant.cycle_user_mode())
	elif event.is_action_pressed("tablet") and Game.has_item("tablet"):
		if Game.ui_open:
			Game.hud.close_window()
		else:
			var page = level.tablet_page
			Game.hud.show_note("Планшет", Assistant.bank.get("tablet", {}).get(page, ""))
