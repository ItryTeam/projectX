extends CanvasLayer
# Прицел, подсказки, субтитры Ассистента, окна (головоломка, записки, меню), затемнения.

const COLORS = {
	"instructor": Color(0.75, 0.92, 1.0), "observer": Color(0.82, 0.86, 0.9),
	"irritated": Color(1.0, 0.78, 0.4), "nervous": Color(1.0, 0.95, 0.55),
	"threatening": Color(1.0, 0.4, 0.35), "fading": Color(0.6, 0.65, 0.7),
	"silent": Color(0.6, 0.65, 0.7)
}

var fade_rect
var prompt_label
var sub_label
var goal_label
var inv_label
var toast_label
var speaker_label
var window = null
var window_locked = false  # окна концовок нельзя закрыть Esc или Tab
var type_pos = 0.0
var toast_time = 0.0
var fade_tween

func _ready():
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label("+", Control.PRESET_CENTER, Vector2(-8, -16), Vector2(16, 32), 22)
	prompt_label = _label("", Control.PRESET_CENTER, Vector2(-300, 24), Vector2(600, 30), 20)
	sub_label = _label("", Control.PRESET_CENTER_BOTTOM, Vector2(-450, -170), Vector2(900, 130), 24)
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label = _label("", Control.PRESET_TOP_LEFT, Vector2(20, 16), Vector2(800, 30), 20)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inv_label = _label("", Control.PRESET_TOP_RIGHT, Vector2(-520, 16), Vector2(500, 30), 18)
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast_label = _label("", Control.PRESET_CENTER_TOP, Vector2(-300, 60), Vector2(600, 30), 20)
	speaker_label = _label("", Control.PRESET_CENTER_TOP, Vector2(-430, 100), Vector2(860, 120), 22)
	speaker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speaker_label.modulate = Color(1.0, 0.82, 0.55)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Assistant.line_started.connect(_on_line)
	Assistant.line_cleared.connect(_on_cleared)
	Game.inventory_changed.connect(_on_inventory)

func _label(text, preset, offset, size, font):
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	l.set_anchors_preset(preset)
	l.offset_left = offset.x
	l.offset_top = offset.y
	l.offset_right = offset.x + size.x
	l.offset_bottom = offset.y + size.y
	return l

func set_prompt(text):
	prompt_label.text = "" if text == "" else "[E] " + text

func set_goal(text):
	goal_label.text = "" if text == "" else "Задача: " + text

func show_speaker(who, text):
	speaker_label.text = who + ":\n" + text

func clear_speaker():
	speaker_label.text = ""

func toast(text):
	toast_label.text = text
	toast_time = 3.0

func _on_inventory():
	var names = {"wrench": "Ключ", "tablet": "Планшет (Tab)", "flashlight": "Фонарь (F)",
		"wire": "Провод", "ceramic": "Корпус", "fuse": "Предохранитель", "badge": "Пропуск", "fuel": "Топливо",
		"card1": "Карта 1", "card2": "Карта 2", "card3": "Карта 3"}
	var parts = []
	for id in Game.inventory:
		parts.append(names.get(id, id))
	inv_label.text = "  |  ".join(parts)

func _on_line(text, mode):
	sub_label.text = "АССИСТЕНТ: " + text
	sub_label.modulate = COLORS.get(mode, Color.WHITE)
	sub_label.visible_characters = 0
	type_pos = 0.0

func _on_cleared():
	sub_label.text = ""

func _process(delta):
	if sub_label.text != "":
		type_pos += delta * 45.0
		var shown = int(type_pos)
		if int(shown / 3) > int(sub_label.visible_characters / 3) and shown < sub_label.text.length():
			Sfx.play("blip", -12.0, 0.08)
		sub_label.visible_characters = shown
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0:
			toast_label.text = ""

func fade(from_a, to_a, time):
	if fade_tween:
		fade_tween.kill()
	fade_rect.color = Color(0, 0, 0, from_a)
	fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color:a", to_a, time)

func flash_screen(color):
	if fade_tween:
		fade_tween.kill()
	fade_rect.color = color
	fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color:a", 0.0, 0.8)

# --- окна ---
func open_window(title, pause = false):
	close_window()
	window_locked = false
	Game.ui_open = true
	Game.capture_mouse(false)
	get_tree().paused = pause
	window = PanelContainer.new()
	add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.92)
	window.add_theme_stylebox_override("panel", style)
	var center = CenterContainer.new()
	window.add_child(center)
	var box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	text_in(box, title, 32)
	return box

func text_in(box, text, font = 20):
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	box.add_child(l)
	return l

func button_in(box, text, action):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func(): Sfx.play("click", -6.0))
	b.pressed.connect(action)
	box.add_child(b)
	return b

func close_window():
	if window:
		window.queue_free()
		window = null
	Game.ui_open = false
	get_tree().paused = false
	if Game.player and is_instance_valid(Game.player):
		Game.capture_mouse(true)

func show_note(title, body):
	var box = open_window(title)
	text_in(box, body)
	button_in(box, "Закрыть", close_window)
