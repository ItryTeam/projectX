extends Node
# Ассистент: режимы + банк реплик (data/dialogue.json) + очередь с "печатью".
# Режим задаётся сюжетом; игрок может принудительно выбрать свой (клавиша M или меню).

signal line_started(text, mode)
signal line_cleared

const MODES = ["instructor", "observer", "irritated", "nervous", "threatening", "fading", "silent"]
const MODE_NAMES = {
	"auto": "По сюжету", "instructor": "Обучающий", "observer": "Наблюдающий",
	"irritated": "Раздражённый", "nervous": "Нервный", "threatening": "Угрожающий",
	"fading": "Затихающий", "silent": "Молчит"
}
const USER_MODES = ["auto", "instructor", "observer", "irritated", "silent"]

var story_mode = "instructor"
var user_mode = "auto"
var disabled = false        # заброшенный комплекс: ассистента нет
var bank = {}
var queue = []
var timer = 0.0
var busy = false
var cooldowns = {}

func _ready():
	var f = FileAccess.open("res://data/dialogue.json", FileAccess.READ)
	if f:
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary:
			bank = data
	if bank.is_empty():
		push_error("Не удалось прочитать data/dialogue.json")

func current_mode():
	return story_mode if user_mode == "auto" else user_mode

func set_story_mode(m):
	if MODES.has(m):
		story_mode = m

func cycle_user_mode():
	var i = (USER_MODES.find(user_mode) + 1) % USER_MODES.size()
	user_mode = USER_MODES[i]
	return MODE_NAMES[user_mode]

# Сюжетная реплика: звучит всегда (если ассистент вообще существует).
func story(key):
	if disabled or not bank.has("story") or not bank["story"].has(key):
		return
	for line in bank["story"][key]:
		queue.append([line, story_mode])

# Реакция на действие игрока: зависит от режима, имеет перезарядку.
func react(event, cooldown = 8.0):
	if disabled or current_mode() == "silent":
		return
	var now = Time.get_ticks_msec() / 1000.0
	if cooldowns.get(event, -999.0) + cooldown > now or queue.size() > 2:
		return
	var table = bank.get("react", {}).get(event, {})
	var lines = table.get(current_mode(), table.get("observer", []))
	if lines.is_empty():
		return
	cooldowns[event] = now
	queue.append([lines.pick_random(), current_mode()])

# Реплика вне правил: звучит, даже когда Ассистента "нет" (записи).
func force(text, mode):
	queue.append([text, mode])

func clear():
	queue.clear()
	busy = false
	timer = 0.0
	line_cleared.emit()

func _process(delta):
	if get_tree().paused:
		return
	if busy:
		timer -= delta
		if timer <= 0.0:
			busy = false
			line_cleared.emit()
	elif not queue.is_empty():
		var item = queue.pop_front()
		busy = true
		timer = 2.0 + item[0].length() * 0.055
		line_started.emit(item[0], item[1])
