extends CanvasLayer
# Mapa do campus (autoload), aberto pelo menu: a imagem do mapa por telas
# (assets/UI/mapa_campus.png, gerada por tests/tools_minimapa.py), com a tela
# atual piscando, um ponto onde a jogadora está e uma marca
# no objetivo atual. Como no Zelda, dá para aproximar: ENTER (ação z) troca o zoom (1x, 2x,
# 4x, centrado na jogadora) e as setas movem o mapa aproximado.
# Uso:  await MapaCampus.open()      ESC ou MENU fecham.

const FONT := preload("res://assets/UI/pkmnfl.ttf")
const MAP_TEX := preload("res://assets/UI/mapa_campus.png")
const MAPA := preload("res://scripts/mapa/MapaTelas.gd")
const WORLD := Rect2(8, 8, 3840, 2816)   # área do mapa (Town.tscn): 6x8 telas de 640x352
const AREA := Rect2(6, 16, 308, 146)     # onde o mapa aparece na tela
const ZOOMS := [1.0, 2.0, 4.0]
const PAN_STEP := 24.0
const GLASS := preload("res://assets/UI/vidro_fosco.tres")
const CLOUDS := preload("res://assets/UI/nuvens.gdshader")
const GOLD := Color(0.85, 0.66, 0.28)
const TEXT := Color(0.95, 0.80, 0.40)

signal _closed

var active := false
var _accept := false
var _root: Control
var _view: Control      # recorte do mapa (clip)
var _img: TextureRect
var _grid: Control
var _fog: ColorRect
var _you: ColorRect
var _goal: Control
var _legend: Label
var _zoom_label: Label
var _blink := 0.0
var _zoom := 0
var _fit := Vector2.ZERO
var _center := Vector2.ZERO   # ponto do mapa (em coordenadas do mundo) no meio da vista
var _me := Vector2.ZERO
var _target := Vector2.ZERO
var _show_goal := false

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
	# Fundo de vidro fosco: o jogo aparece atrás, desfocado.
	var glass := ColorRect.new()
	glass.size = Vector2(320, 180)
	glass.material = GLASS
	_root.add_child(glass)
	var frame := Control.new()
	frame.size = Vector2(320, 180)
	_root.add_child(frame)
	_label(frame, Vector2(8, 1), "MAPA DO CAMPUS", TEXT)
	_zoom_label = _label(frame, Vector2(250, 1), "", TEXT)
	_zoom_label.size = Vector2(62, 14)
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Fundo e moldura da área do mapa.
	var back := ColorRect.new()
	back.position = AREA.position
	back.size = AREA.size
	back.color = Color(0.12, 0.25, 0.14)
	frame.add_child(back)
	_view = Control.new()
	_view.position = AREA.position
	_view.size = AREA.size
	_view.clip_contents = true
	frame.add_child(_view)
	var aspect := WORLD.size.x / WORLD.size.y
	_fit = Vector2(AREA.size.y * aspect, AREA.size.y)
	if _fit.x > AREA.size.x:
		_fit = Vector2(AREA.size.x, AREA.size.x / aspect)
	_img = TextureRect.new()
	_img.texture = MAP_TEX
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.add_child(_img)
	# Tela atual (moldura piscando).
	_grid = Control.new()
	_grid.draw.connect(_draw_grid)
	_img.add_child(_grid)
	var border := Panel.new()
	border.position = AREA.position - Vector2(1, 1)
	border.size = AREA.size + Vector2(2, 2)
	var bsb := StyleBoxFlat.new()
	bsb.draw_center = false
	bsb.border_color = GOLD
	bsb.set_border_width_all(1)
	border.add_theme_stylebox_override("panel", bsb)
	frame.add_child(border)
	# Nuvens sobre o que não foi visitado.
	_fog = ColorRect.new()
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CLOUDS
	mat.set_shader_parameter("mask", _fog_mask())
	mat.set_shader_parameter("noise", _noise(0.012, 7))
	mat.set_shader_parameter("noise2", _noise(0.03, 21))
	_fog.material = mat
	_img.add_child(_fog)
	# Objetivo: losango amarelo; jogadora: ponto rosa. Tamanho fixo em qualquer zoom.
	_goal = Control.new()
	_goal.size = Vector2(9, 9)
	_goal.draw.connect(func():
		var c := Vector2(4.5, 4.5)
		_goal.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)]), Color(0.15, 0.1, 0.05))
		_goal.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(3.5, 0), c + Vector2(0, 3.5), c + Vector2(-3.5, 0)]), Color(1, 0.85, 0.2)))
	_img.add_child(_goal)
	_you = ColorRect.new()
	_you.size = Vector2(5, 5)
	_you.color = Color(1, 0.35, 0.65)
	_img.add_child(_you)
	_legend = _label(frame, Vector2(8, 163), "", TEXT)

# Nuvens sobre tudo o que ainda não foi visitado (inclusive a mata em volta).
# A máscara tem um pixel por tela (6x8); ampliada com suavização, dá bordas macias.
func _fog_mask() -> ImageTexture:
	var cols := int(WORLD.size.x / MAPA.SCREEN.x)
	var rows := int(WORLD.size.y / MAPA.SCREEN.y)
	var img := Image.create(cols, rows, false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	# Telas visitadas e, em volta delas, as células que são só mata (inclusive diagonais).
	var screen_cells := {}
	for code in MAPA.SCREENS:
		var c: Vector2 = (MAPA.origin_of(code) - WORLD.position) / MAPA.SCREEN
		screen_cells[Vector2i(c)] = code
	for cell in screen_cells:
		if not GameState.visited.has(screen_cells[cell]):
			continue
		img.set_pixelv(cell, Color.WHITE)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var nb: Vector2i = cell + Vector2i(dx, dy)
				if nb.x >= 0 and nb.y >= 0 and nb.x < cols and nb.y < rows and not screen_cells.has(nb):
					img.set_pixelv(nb, Color.WHITE)
	img.resize(cols * 8, rows * 8, Image.INTERPOLATE_NEAREST)
	img.resize(cols * 2, rows * 2, Image.INTERPOLATE_BILINEAR)
	img.resize(cols * 16, rows * 16, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)

func _noise(freq: float, seed: int) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.seamless = true
	t.width = 256
	t.height = 256
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = 4
	t.noise = n
	return t

func _draw_grid() -> void:
	var here := MAPA.code_of(_me - Vector2(8, 8))
	if MAPA.SCREENS.has(here) and fmod(_blink, 0.8) < 0.55:
		var r2 := Rect2(_to_img(MAPA.origin_of(here)), MAPA.SCREEN / WORLD.size * _img.size)
		_grid.draw_rect(r2.grow(-0.5), GOLD, false, 1.5)

# Ponto do mundo -> posição dentro da imagem (no tamanho atual).
func _to_img(p: Vector2) -> Vector2:
	return (p - WORLD.position) / WORLD.size * _img.size

func _layout() -> void:
	var z: float = ZOOMS[_zoom]
	_img.size = _fit * z
	_grid.size = _img.size
	_fog.size = _img.size
	# Centra a vista em _center; sem passar das bordas da imagem (ou centra a imagem, se couber).
	var pos := AREA.size / 2 - _to_img(_center)
	for axis in 2:
		if _img.size[axis] <= AREA.size[axis]:
			pos[axis] = (AREA.size[axis] - _img.size[axis]) / 2
		else:
			pos[axis] = clampf(pos[axis], AREA.size[axis] - _img.size[axis], 0.0)
	_img.position = pos.round()
	# Volta _center para o ponto que de fato ficou no meio (para o pan não "acumular" na borda).
	_center = WORLD.position + (AREA.size / 2 - _img.position) / _img.size * WORLD.size
	_you.position = (_to_img(_me) - _you.size / 2).round()
	_goal.visible = _show_goal
	_goal.position = (_to_img(_target) - _goal.size / 2).round()
	_zoom_label.text = "%dx" % int(z)
	_grid.queue_redraw()

func open() -> void:
	Audio.sfx("menu_abrir")
	_build()
	var player = get_tree().get_first_node_in_group("player")
	_me = (player.global_position if player else GameState.START_POS) + Vector2(8, 8)
	if GameState.current_interior != "" and GameState.INTERIORS.has(GameState.current_interior):
		_me = GameState.INTERIORS[GameState.current_interior].exit + Vector2(8, 8)
	var finished: bool = GameState.step >= GameState.Step.FINISHED
	_show_goal = not finished
	if _show_goal:
		_target = GameState.objective_target() + Vector2(8, 8)
	_legend.text = I18n.t("Rosa: você  Amarelo: objetivo" if _show_goal else "Rosa: você") + "   " + I18n.t("ENTER: zoom  ESC: sair")
	_zoom = 0
	_center = _me
	_layout()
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
	_grid.queue_redraw()

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey or event is InputEventAction:
		get_viewport().set_input_as_handled()
	if not _accept:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		Audio.sfx("voltar")
		_accept = false
		_closed.emit()
	elif event.is_action_pressed("z") or event.is_action_pressed("ui_accept"):
		Audio.sfx("confirmar")
		_zoom = (_zoom + 1) % ZOOMS.size()
		_center = _me
		_layout()
	elif _zoom > 0:
		var step: float = PAN_STEP / (_fit.x * ZOOMS[_zoom]) * WORLD.size.x
		for dir in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(dir[0], true):
				_center += dir[1] * step
				_layout()
