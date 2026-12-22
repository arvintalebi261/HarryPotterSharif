class_name AudioManager
extends Node

static var instance: AudioManager = null

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _stream_cache: Dictionary = {}
var _music_fade_tween: Tween = null
var _loop_menu_music: bool = false
var _pending_menu_music_web: bool = false

const SFX_POOL_SIZE: int = 12

func _ready() -> void:
	instance = self

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MenuMusicPlayer"
	_music_player.volume_db = -4.0
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for i in range(SFX_POOL_SIZE):
		var player = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.volume_db = 0.0
		add_child(player)
		_sfx_pool.append(player)

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _input(event: InputEvent) -> void:
	# Web browsers suspend audio until the first user click/touch/key gesture
	if _pending_menu_music_web and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		if event.is_pressed():
			_pending_menu_music_web = false
			if _loop_menu_music and _music_player.stream != null and not _music_player.playing:
				_music_player.play()

func _load_audio_stream(base_name: String) -> AudioStream:
	if _stream_cache.has(base_name):
		return _stream_cache[base_name]

	for ext in [".ogg", ".mp3", ".wav"]:
		var path = "res://assets/audio/%s%s" % [base_name, ext]
		if ResourceLoader.exists(path):
			var stream = load(path) as AudioStream
			if stream != null:
				_stream_cache[base_name] = stream
				return stream

	_stream_cache[base_name] = null
	return null

func play_menu_music() -> void:
	var stream = _load_audio_stream("menu_music")
	if stream == null:
		return

	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()

	_loop_menu_music = true
	_music_player.stream = stream
	_music_player.volume_db = -4.0
	if not _music_player.playing:
		_music_player.play()
		if OS.has_feature("web"):
			_pending_menu_music_web = true

func fade_out_menu_music(duration: float = 0.5) -> void:
	_loop_menu_music = false
	_pending_menu_music_web = false
	if not _music_player.playing:
		return

	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()

	_music_fade_tween = create_tween()
	_music_fade_tween.tween_property(_music_player, "volume_db", -80.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_music_fade_tween.tween_callback(func():
		_music_player.stop()
		_music_player.volume_db = -4.0
	)

func _on_music_finished() -> void:
	if _loop_menu_music and _music_player.stream != null:
		_music_player.play()

func play_sfx(sound_name: String, volume_db: float = 0.0) -> void:
	var stream = _load_audio_stream(sound_name)
	if stream == null:
		return

	var player: AudioStreamPlayer = null
	for p in _sfx_pool:
		if not p.playing:
			player = p
			break

	if player == null:
		player = _sfx_pool[0]

	player.stream = stream
	player.volume_db = volume_db
	player.play()
