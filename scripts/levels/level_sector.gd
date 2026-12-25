extends "res://scripts/levels/level_base.gd"
# Общая основа секторов модуля 7-B: белый зал, выходная дверь, реплики.

var wall
var floor_m

func build(length, half_width, title, line, goal, with_floor = true):
	tablet_page = "sector"
	step_sound = "clean"
	Game.main.set_mood("clean", Color(0.75, 0.78, 0.83), Color(0.9, 0.93, 1.0), 0.35, 0.0)
	wall = B.mat(Color(0.92, 0.94, 0.95), 0.3)
	floor_m = B.mat(Color(0.62, 0.66, 0.70), 0.2, 0.1)
	shell(0, -length, half_width, 5, wall, floor_m, with_floor)
	D.detail_room(self, 0, -length, half_width, 5)
	var z = -4.0
	while z > -length:
		lamp_at(Vector3(0, 4.8, z), Color(0.95, 0.97, 1.0), 1.1, 11.0, false, false)
		z -= 9.0
	B.label(self, Vector3(0, 3.7, -length + 0.1), title, 64, Color(0.15, 0.2, 0.3))
	watchers.append(D.watcher(self, Vector3(half_width - 0.6, 4.3, -2)))
	Game.player.teleport(Vector3(0, 0.05, -2))
	equip()
	Assistant.set_story_mode("instructor")
	Assistant.story(line)
	Game.hud.set_goal(goal)

func exit_to(length, next):
	return door(Vector3(0, 1.5, -length + 0.15), Vector3(3, 3, 0.3), Color(0.45, 0.6, 0.72), "Следующий сектор", Game.main.load_level.bind(next))

# Пропасть под залом: тёмные стенки, чтобы не было видно пустоты.
func pit(length, half_width):
	var dark = B.mat(Color(0.1, 0.11, 0.14), 0.8)
	for s in [-1.0, 1.0]:
		B.box(self, Vector3(s * (half_width + 0.3), -6, -length / 2.0), Vector3(0.6, 12, length), dark)
	D.water(self, Vector3(0, -9, -length / 2.0), Vector2(half_width * 2.0, length))

func ledge(z_near, z_far, half_width):
	B.box(self, Vector3(0, -0.4, (z_near + z_far) / 2.0), Vector3(half_width * 2.0, 0.8, z_near - z_far), floor_m)
	D.stripes(self, Vector3(0, 0, z_far + 0.3 if z_near == 0.0 else z_near - 0.3), half_width * 2.0)
