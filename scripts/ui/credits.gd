extends CanvasLayer
# Финальные титры. Пробел/Enter - быстрее, Esc - выйти в меню.

const TEXT = """projectX

Обучающий модуль 7-B


Идея и сюжет
автор проекта projectX

Код, уровни, звуки и музыка
Claude (Anthropic)

Движок
Godot Engine

Модели и текстуры
Poly Haven (CC0)


В ролях

Ассистент - Ассистент
Испытуемый - вы
Директор Лемехов - запись на плёнке
Р. Ковальчук
Бригадир Сотникова
Садовник и фикус
Манекены (они не двигались)


Памяти 389 сотрудников
НИИ «Глубина», 1960 - 2006


При создании игры ни один куб
не был признан живым.


Спасибо за прохождение

"""

var label
var done = false

func _ready():
	layer = 20
	var bg = ColorRect.new()
	bg.color = Color.BLACK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label = Label.new()
	label.text = TEXT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	add_child(label)
	var view = get_viewport().get_visible_rect().size
	label.position = Vector2(0, view.y)
	label.size.x = view.x
	Game.capture_mouse(false)
	Sfx.music("surface")

func _process(delta):
	var speed = 240.0 if Input.is_action_pressed("jump") or Input.is_key_pressed(KEY_ENTER) else 55.0
	label.position.y -= speed * delta
	if label.position.y + label.get_minimum_size().y < 0.0:
		_finish()

func _unhandled_input(event):
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish()

func _finish():
	if done:
		return
	done = true
	Game.main.show_menu()
	queue_free()
