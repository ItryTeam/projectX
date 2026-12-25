extends RefCounted
# Головоломка "щиток": каждая кнопка переключает свою лампу и соседние. Нужно зажечь все.

var lamps = [false, true, false, false]
var buttons = []
var on_solved = Callable()
var solved = false

func open(callback):
	on_solved = callback
	var box = Game.hud.open_window("Щиток 7-B")
	Game.hud.text_in(box, "Зажгите все четыре линии. Переключатель меняет свою линию и соседние.")
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	buttons = []
	for i in 4:
		var b = Button.new()
		b.custom_minimum_size = Vector2(120, 90)
		b.pressed.connect(_press.bind(i))
		row.add_child(b)
		buttons.append(b)
	Game.hud.button_in(box, "Отойти", Game.hud.close_window)
	_refresh()

func _press(i):
	Sfx.play("click")
	for j in [i - 1, i, i + 1]:
		if j >= 0 and j < lamps.size():
			lamps[j] = not lamps[j]
	_refresh()
	if not lamps.has(false) and not solved:
		solved = true
		Sfx.play("success")
		Game.hud.close_window()
		on_solved.call()

func _refresh():
	for i in buttons.size():
		buttons[i].text = "Линия %d\n%s" % [i + 1, "ВКЛ" if lamps[i] else "выкл"]
		buttons[i].modulate = Color(0.5, 1.0, 0.6) if lamps[i] else Color(1.0, 0.55, 0.5)
