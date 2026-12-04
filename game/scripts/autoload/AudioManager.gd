extends Node

## Manages audio buses, pooled 2D/UI/combat SFX playback, and layered ambient nature soundscapes.

var _ambient_wind: AudioStreamPlayer
var _ambient_birds: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}


func _ready() -> void:
	_ensure_bus("Ambient", "Master")
	_ensure_bus("SFX", "Master")
	_ensure_bus("Music", "Master")

	for _i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)

	_ambient_wind = AudioStreamPlayer.new()
	_ambient_wind.bus = "Ambient"
	add_child(_ambient_wind)

	_ambient_birds = AudioStreamPlayer.new()
	_ambient_birds.bus = "Ambient"
	add_child(_ambient_birds)

	_preload_audio()
	apply_volumes()


func _ensure_bus(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, send_to)


func _preload_audio() -> void:
	var map := {
		"footstep": "res://assets/audio/footstep_earth.ogg",
		"sword_swing": "res://assets/audio/sword_swing.ogg",
		"sword_clash": "res://assets/audio/sword_clash.ogg",
		"water_splash": "res://assets/audio/water_splash.ogg",
		"birds": "res://assets/audio/forest_birds_loop.ogg",
		"wind": "res://assets/audio/forest_wind_loop.ogg",
		"river": "res://assets/audio/river_loop.ogg",
		"waterfall": "res://assets/audio/waterfall_loop.ogg",
	}
	for k in map:
		var path: String = map[k]
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st:
				_streams[k] = st


func apply_volumes() -> void:
	if not SettingsManager:
		return
	_set_bus_linear("Master", SettingsManager.master_volume)
	_set_bus_linear("Ambient", SettingsManager.ambient_volume)
	_set_bus_linear("SFX", SettingsManager.sfx_volume)
	_set_bus_linear("Music", SettingsManager.music_volume)


func _set_bus_linear(bus_name: String, lin: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, lin)))
		AudioServer.set_bus_mute(idx, lin <= 0.001)


func start_world_ambience() -> void:
	if _streams.has("wind") and not _ambient_wind.playing:
		var s: AudioStream = _streams["wind"]
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_ambient_wind.stream = s
		_ambient_wind.volume_db = -8.0
		_ambient_wind.play()
	if _streams.has("birds") and not _ambient_birds.playing:
		var b: AudioStream = _streams["birds"]
		if b is AudioStreamOggVorbis:
			(b as AudioStreamOggVorbis).loop = true
		_ambient_birds.stream = b
		_ambient_birds.volume_db = -11.0
		_ambient_birds.play()


func stop_world_ambience() -> void:
	if _ambient_wind:
		_ambient_wind.stop()
	if _ambient_birds:
		_ambient_birds.stop()


func get_stream(key: String) -> AudioStream:
	return _streams.get(key, null) as AudioStream


func play_sfx(key: String, pitch_jitter: float = 0.08, volume_db: float = -3.0) -> void:
	if not _streams.has(key):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _streams[key]
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.volume_db = volume_db
			p.play()
			return
	var p0 := _sfx_players[0]
	p0.stream = _streams[key]
	p0.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p0.volume_db = volume_db
	p0.play()
