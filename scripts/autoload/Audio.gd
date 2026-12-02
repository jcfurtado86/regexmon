extends Node
# Sons do jogo (autoload). Efeitos em assets/Audio/efeitos/<nome>.wav, gerados
# por tests/tools_sfx.py. Uso: Audio.sfx("confirmar"), Audio.sfx("fala", 1.2).
# Vários efeitos tocam ao mesmo tempo (um pequeno conjunto de tocadores); o
# mesmo efeito não se repete em menos de MIN_GAP_MS (evita "metralhadora").
# Volume: barramento "Efeitos" (0 a 1), salvo em user://config.cfg.
# Os testes (godot -s ...) ficam mudos, a não ser que REGEXMON_SOM=1.

const DIR := "res://assets/Audio/efeitos/"
const VOICES := 8
const MIN_GAP_MS := 45
const CONFIG := "user://config.cfg"

var volume := 0.8
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _last_ms := {}
var _next := 0
var _muted_for_tests := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_args()
	_muted_for_tests = (args.has("-s") or args.has("--script")) and OS.get_environment("REGEXMON_SOM") == ""
	if AudioServer.get_bus_index("Efeitos") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Efeitos")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) == OK:
		volume = float(cfg.get_value("som", "efeitos", volume))
	set_volume(volume)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_players.append(p)

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	var bus := AudioServer.get_bus_index("Efeitos")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("som", "efeitos", volume)
	cfg.save(CONFIG)

func _stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path := DIR + name + ".wav"
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
		if _streams[name] == null:
			push_warning("Som não encontrado: " + path)
	return _streams[name]

# Jingle (vitória, derrota, nível, símbolos, missão): corta os efeitos que
# estiverem tocando, para não embolar com eles.
func jingle(name: String) -> void:
	if _muted_for_tests:
		return
	for p in _players:
		p.stop()
	_last_ms.erase(name)
	sfx(name)

# Efeito "em seguida": toca depois de um pequeno atraso (ex.: o resultado logo
# depois do "zap" de lançar).
func sfx_after(name: String, seconds := 0.2, is_jingle := false) -> void:
	if _muted_for_tests:
		return
	await get_tree().create_timer(seconds).timeout
	if is_jingle:
		jingle(name)
	else:
		sfx(name)

# Toca um efeito. pitch muda o tom (ex.: blip de fala por personagem).
func sfx(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if _muted_for_tests:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(name, -100000)) < MIN_GAP_MS:
		return
	_last_ms[name] = now
	var s := _stream(name)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.play()
