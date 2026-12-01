extends CanvasLayer
# Mapa do campus (autoload), aberto pelo menu: a imagem do mapa por telas
# (Assets/UI/mapa_campus.png, gerada por tests/tools_minimapa.py), com um ponto
# piscando onde a jogadora está e uma marca no objetivo atual.
# Uso:  await MapaCampus.open()      ESC ou ENTER fecham.

const FONT := preload("res://Assets/UI/pkmnfl.ttf")
const MAP_TEX := preload("res://Assets/UI/mapa_campus.png")
const WORLD := Rect2(8, 8, 3840, 2816)   # área do mapa (Town.tscn): 6x8 telas de 640x352
const FRAME := Color(0.40, 0.11, 0.15)
const GOLD := Color(0.85, 0.66, 0.28)
const TEXT := Color(0.95, 0.80, 0.40)

signal _closed

var active := false
var _accept := false
var _root: Control
var _img: TextureRect
var _you: ColorRect
var _goal: Control
var _legend: Label
var _blink := 0.0

func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _label(parent: Node, pos: Vector2, text: String, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _build() -> void:
	if _root:
		_root.queue_free()
	_root = Control.new()
	_root.size = Vector2(320, 180)
	add_child(_root)
	var frame := Panel.new()
	frame.size = Vector2(320, 180)
	var sb := StyleBoxFlat.new()
	sb.bg_color = FRAME
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", sb)
	_root.add_child(frame)
	_label(frame, Vector2(12, 4), "MAPA DO CAMPUS", TEXT)
	# Imagem do mapa, do maior tamanho que cabe mantendo a proporção.
	var area := Rect2(8, 22, 304, 136)
	var aspect := WORLD.size.x / WORLD.size.y
	var size := Vector2(area.size.y * aspect, area.size.y)
	if size.x > area.size.x:
		size = Vector2(area.size.x, area.size.x / aspect)
	_img = TextureRect.new()
	_img.texture = MAP_TEX
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_img.position = area.position + (area.size - size) / 2
	_img.size = size
	frame.add_child(_img)
	var border := Panel.new()
	border.position = _img.position - Vector2(1, 1)
	border.size = _img.size + Vector2(2, 2)
	var bsb := StyleBoxFlat.new()
	bsb.draw_center = false
	bsb.border_color = GOLD
	bsb.set_border_width_all(1)
	border.add_theme_stylebox_override("panel", bsb)
	frame.add_child(border)
	# Objetivo: losango amarelo; jogadora: ponto rosa.
	_goal = Control.new()
	_goal.size = Vector2(9, 9)
	_goal.draw.connect(func():
		var c := Vector2(4.5, 4.5)
		_goal.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)]), Color(0.15, 0.1, 0.05))
		_goal.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(3.5, 0), c + Vector2(0, 3.5), c + Vector2(-3.5, 0)]), Color(1, 0.85, 0.2)))
	frame.add_child(_goal)
	_you = ColorRect.new()
	_you.size = Vector2(5, 5)
	_you.color = Color(1, 0.35, 0.65)
	frame.add_child(_you)
	_legend = _label(frame, Vector2(12, 162), "", TEXT)

func _to_map(p: Vector2) -> Vector2:
	var f := (p - WORLD.position) / WORLD.size
	return _img.position + f * _img.size

func open() -> void:
	_build()
	var player = get_tree().get_first_node_in_group("player")
	var me: Vector2 = player.global_position if player else GameState.START_POS
	if GameState.current_interior != "" and GameState.INTERIORS.has(GameState.current_interior):
		me = GameState.INTERIORS[GameState.current_interior].exit
	_you.position = _to_map(me + Vector2(8, 8)) - _you.size / 2
	var finished: bool = GameState.step >= GameState.Step.FINISHED
	_goal.visible = not finished
	if not finished:
		_goal.position = _to_map(GameState.objective_target() + Vector2(8, 8)) - _goal.size / 2
	_legend.text = "Rosa: você.  Amarelo: objetivo." if not finished else "Rosa: você. Jornada concluída!"
	active = true
	visible = true
	if player:
		player.freeze()
	_accept = false
	await get_tree().create_timer(0.2).timeout
	_accept = true
	await _closed
	visible = false
	active = false
	if player and is_instance_valid(player):
		player.unfreeze()

func _process(delta: float) -> void:
	if not active:
		return
	_blink += delta
	_you.visible = fmod(_blink, 0.8) < 0.55

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey or event is InputEventAction:
		get_viewport().set_input_as_handled()
	if _accept and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu") or event.is_action_pressed("z")):
		_accept = false
		_closed.emit()
