extends "res://scripts/levels/level_sector.gd"
# Сектор 5: двигаться можно только на зелёный.

var green = true
var warned = false
var time_left = 3.0
var lamp
var exit_door

func _ready():
	build(34, 5, "СЕКТОР 5: НАБЛЮДЕНИЕ", "sector5", "Идите на зелёный. На красный замрите")
	lamp = B.light(self, Vector3(0, 4.2, -26), Color(0.2, 1.0, 0.4), 3.0, 30.0)
	watchers.append(D.watcher(self, Vector3(0, 4.4, -33.4)))
	exit_door = exit_to(34, "module_b")

func _physics_process(delta):
	var p = Game.player.position
	if p.z < -31.0:
		lamp.light_color = Color(0.2, 1.0, 0.4)
		return
	time_left -= delta
	if green and not warned and time_left < 0.6:
		warned = true
		Sfx.play("turret_beep")
		lamp.light_color = Color(1.0, 0.8, 0.1)
	if time_left <= 0.0:
		green = not green
		warned = false
		time_left = randf_range(2.2, 3.6) if green else randf_range(1.6, 2.6)
		lamp.light_color = Color(0.2, 1.0, 0.4) if green else Color(1.0, 0.1, 0.05)
		Sfx.play("click" if green else "locked")
	# Первые 0.25 с после переключения прощаются.
	if not green and time_left < 2.0 and p.z < -4.0 and Vector2(Game.player.velocity.x, Game.player.velocity.z).length() > 0.4:
		Game.player.respawn()
		green = true
		warned = false
		time_left = 3.0
		lamp.light_color = Color(0.2, 1.0, 0.4)
