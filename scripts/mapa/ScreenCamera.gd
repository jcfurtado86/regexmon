extends Camera2D
# Câmera do mapa por telas (estilo Zelda de Game Boy), gravada em Town.tscn.
# Fica parada na tela onde a jogadora está; quando ela passa para a tela
# vizinha andando, a câmera desliza até lá e a jogadora espera parada. Num salto
# (início do jogo, volta de batalha, porta, teletransporte), a câmera vai direto.
# Tela: 640x352 px do mapa (40x22 tiles), vista com zoom 0,5 (640x360 na janela
# de 320x180); a sobra de 8 px embaixo fica coberta por uma faixa preta
# (BarraRodape, em Town.tscn), para nada da tela de baixo vazar.

const SCREEN := Vector2(640, 352)
const ORIGIN := Vector2(8, 8)    # canto da tela A1 (o Town fica em (8, 8))
const SLIDE_TIME := 0.4

var _cell := Vector2i(-9999, -9999)
var _sliding := false
var _last_pos := Vector2.INF   # posição da jogadora no quadro anterior

func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	zoom = Vector2(0.5, 0.5)
	position_smoothing_enabled = false
	make_current()

func cell_of(p: Vector2) -> Vector2i:
	var q := (p + Vector2(8, 8) - ORIGIN) / SCREEN
	return Vector2i(floori(q.x), floori(q.y))

func screen_rect(c: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(c) * SCREEN, SCREEN)

func _process(_delta: float) -> void:
	if _sliding:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var c := cell_of(player.global_position)
	var jumped: bool = _last_pos == Vector2.INF or player.global_position.distance_to(_last_pos) > 24.0
	_last_pos = player.global_position
	if c == _cell:
		return
	var target := screen_rect(c).position
	# Salto (teletransporte, porta, tela que não é a vizinha): vai direto.
	if jumped or absi(c.x - _cell.x) + absi(c.y - _cell.y) != 1:
		_cell = c
		global_position = target
		return
	# Tela vizinha: espera o passo terminar e desliza.
	if player.is_moving:
		return
	_cell = c
	_sliding = true
	player.stop_input = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", target, SLIDE_TIME).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if is_instance_valid(player):
		player.stop_input = false
	_sliding = false
