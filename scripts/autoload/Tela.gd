extends Node
# Tela cheia (autoload). O jogo abre em tela cheia; F11 ou Alt+Enter alternam
# a qualquer momento, e a escolha fica em user://config.cfg.
# Os testes (godot -s ...) ficam sempre em janela.

const CONFIG := "user://config.cfg"

var fullscreen := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_args()
	if args.has("-s") or args.has("--script"):
		return
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) == OK:
		fullscreen = bool(cfg.get_value("tela", "cheia", true))
	_apply()

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply()
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("tela", "cheia", on)
	cfg.save(CONFIG)

func toggle() -> void:
	set_fullscreen(not fullscreen)

func _apply() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			toggle()
			get_viewport().set_input_as_handled()
