extends Node
var chime := AudioStreamPlayer.new()
var click := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()

func setup(cfg: ConfigFile) -> void:
	for bus in ["Music","Effects","Ambient","UI"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	for i in AudioServer.bus_count:
		var bus := AudioServer.get_bus_name(i)
		volume(bus,cfg.get_value("audio",bus,.5 if bus=="Music" else .85))
	add_child(chime)
	add_child(music)
	chime.stream = preload("res://assets/audio/gift.wav")
	chime.bus = "Effects"
	add_child(click)
	click.bus = "UI"
	click.stream = chime.stream
	click.pitch_scale = 2.4
	click.volume_db = -15
	music.stream = preload("res://assets/audio/lanterns.wav")
	music.bus = "Music"
	music.finished.connect(func() -> void: music.play())
	music.play()

func volume(bus: String, value: float) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus),value)
