extends Node
# Глобальное состояние: ввод, инвентарь, настройки, сохранение.

signal inventory_changed

const SAVE_PATH = "user://save.cfg"

var main = null
var hud = null
var player = null
var inventory = []
var abandoned = false            # режим "Заброшенный комплекс"
var abandoned_unlocked = false
var ui_open = false              # открыто окно: управление игроком отключено
var mouse_sensitivity = 0.0025
var autosave = true              # выбор главы не перезаписывает сохранение
var cfg = ConfigFile.new()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind("forward", KEY_W)
	_bind("back", KEY_S)
	_bind("left", KEY_A)
	_bind("right", KEY_D)
	_bind("jump", KEY_SPACE)
	_bind("crouch", KEY_CTRL)
	_bind("crouch", KEY_C)
	_bind("run", KEY_SHIFT)
	_bind("interact", KEY_E)
	_bind("flashlight", KEY_F)
	_bind("tablet", KEY_TAB)
	_bind("assistant_mode", KEY_M)
	_bind("pause", KEY_ESCAPE)
	_bind("restart", KEY_R)
	_bind_mouse("portal_a", MOUSE_BUTTON_LEFT)
	_bind_mouse("portal_b", MOUSE_BUTTON_RIGHT)
	cfg.load(SAVE_PATH)
	abandoned_unlocked = cfg.get_value("progress", "abandoned", false)

func _bind(action, key):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev = InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

func _bind_mouse(action, button):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev = InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func unlock_abandoned():
	abandoned_unlocked = true
	cfg.set_value("progress", "abandoned", true)
	cfg.save(SAVE_PATH)

# Автосохранение: уровень и то, с чем игрок в него вошёл.
func save_run(level_id):
	cfg.set_value("run", "level", level_id)
	cfg.set_value("run", "inventory", inventory.duplicate())
	cfg.set_value("run", "abandoned", abandoned)
	cfg.set_value("run", "story_mode", Assistant.story_mode)
	cfg.save(SAVE_PATH)

func saved_level():
	return cfg.get_value("run", "level", "")

func clear_run():
	if cfg.has_section("run"):
		cfg.erase_section("run")
		cfg.save(SAVE_PATH)

# Возвращает id сохранённого уровня, восстановив состояние.
func restore_run():
	inventory = cfg.get_value("run", "inventory", []).duplicate()
	abandoned = cfg.get_value("run", "abandoned", false)
	Assistant.disabled = abandoned
	Assistant.story_mode = cfg.get_value("run", "story_mode", "instructor")
	inventory_changed.emit()
	return saved_level()

func save_settings():
	cfg.set_value("settings", "music", Sfx.get_volume("Music"))
	cfg.set_value("settings", "sfx", Sfx.get_volume("SFX"))
	cfg.set_value("settings", "assistant", Assistant.user_mode)
	cfg.save(SAVE_PATH)

func load_settings():
	Sfx.set_volume("Music", cfg.get_value("settings", "music", 1.0))
	Sfx.set_volume("SFX", cfg.get_value("settings", "sfx", 1.0))
	Assistant.user_mode = cfg.get_value("settings", "assistant", "auto")

func has_item(id):
	return inventory.has(id)

func add_item(id):
	if not inventory.has(id):
		inventory.append(id)
		inventory_changed.emit()

func remove_item(id):
	inventory.erase(id)
	inventory_changed.emit()

func reset_run():
	inventory.clear()
	inventory_changed.emit()

func capture_mouse(on):
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
