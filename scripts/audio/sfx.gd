extends Node
# Все звуки игры: эффекты, позиционные петли, музыка с плавной сменой.

var cache = {}
var music_player
var current = ""
var music_tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)

func stream(sound):
	if not cache.has(sound):
		var path = "res://assets/sounds/%s.wav" % sound
		var s = load(path) if ResourceLoader.exists(path) else null
		if s and (sound.ends_with("_loop") or sound.begins_with("music_")):
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		cache[sound] = s
	return cache[sound]

func play(sound, volume = 0.0, pitch_spread = 0.0):
	var s = stream(sound)
	if s == null:
		return
	var p = AudioStreamPlayer.new()
	p.stream = s
	p.bus = "SFX"
	p.volume_db = volume
	p.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _player_3d(parent, sound, pos, volume):
	var p = AudioStreamPlayer3D.new()
	p.stream = stream(sound)
	p.bus = "SFX"
	p.volume_db = volume
	p.unit_size = 6.0
	p.max_distance = 45.0
	p.position = pos
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	parent.add_child(p)
	return p

func play_at(parent, sound, pos, volume = 0.0):
	var p = _player_3d(parent, sound, pos, volume)
	p.finished.connect(p.queue_free)
	p.play()

func loop_at(parent, sound, pos, volume = 0.0, autostart = true):
	var p = _player_3d(parent, sound, pos, volume)
	if autostart:
		p.play()
	return p

func music(mood):
	if mood == current:
		return
	current = mood
	if music_tween:
		music_tween.kill()
	music_tween = create_tween()
	if music_player.playing:
		music_tween.tween_property(music_player, "volume_db", -40.0, 0.8)
	music_tween.tween_callback(_swap.bind(mood))
	music_tween.tween_property(music_player, "volume_db", -8.0, 1.5)

# Резкий обрыв музыки, без затухания.
func stop_music():
	if music_tween:
		music_tween.kill()
	music_player.stop()
	current = ""

func _swap(mood):
	music_player.stream = stream("music_" + mood)
	music_player.volume_db = -40.0
	music_player.play()

func set_volume(bus, value):
	var i = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(max(value, 0.0001)))

func get_volume(bus):
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)))
