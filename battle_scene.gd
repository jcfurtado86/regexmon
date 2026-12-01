extends Node2D

@export var enemy_scene_path: String = "res://enemy_regexmonUI.tscn"

@onready var enemy_container := $EnemyRegexmon
@onready var dialog_control := $dialog_control
@onready var selector_menu := $selector_menu_control
@onready var battle_menu := $battle_menu_control

var enemy: Node = null
var enemy_data := {} 
var battle_phase: int = 1  # 1 = ataque, 2 = defesa


func setup_enemy(data: Dictionary) -> void:
	enemy_data = data

var _reported := false

# Informa o resultado ao GameState uma única vez (vitória, derrota ou fuga).
func report_result(won: bool) -> void:
	if _reported:
		return
	_reported = true
	GameState.report_battle(enemy_data, won)


func _ready() -> void:

	dialog_control.dialog_finished.connect(_on_dialog_finished)
	battle_menu.connect("back_to_selector", Callable(self, "_on_battle_menu_back"))
	
	spawn_enemy(enemy_scene_path)
	battle_menu.enemy = enemy
	_build_panel()
	_update_panel(1)
	_setup_player_box()

	# Câmera fixa: sem ela, a tela herdava o deslocamento da câmera do overworld
	# e a batalha aparecia em posições diferentes conforme onde a jogadora estava.
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()

	dialog_control.show_dialog(
		enemy.intro_line1,
		enemy.intro_line2,
		"battle_intro"
	)

func _on_battle_menu_back():
	battle_menu.close_battle_menu()
	
	if selector_menu.has_method("reset_selector"):
		selector_menu.reset_selector()
	else:
		selector_menu.visible = true
		selector_menu.screen_loaded = 0
	# Mantém a fase atual: voltar ao menu não pode repetir o ataque
	# (isso aplicava dano ao inimigo duas vezes).

func spawn_enemy(scene_path: String) -> void:

	var packed := load(scene_path)
	if not packed:
		push_error("Erro ao carregar a cena do inimigo: %s" % scene_path)
		return

	# limpar container
	for c in enemy_container.get_children():
		c.queue_free()

	enemy = packed.instantiate()
	enemy_container.add_child(enemy)

	enemy.setup(enemy_data)

# ---------------------------------------------------------
# Quadro do desafio: camada de tela no topo, visível enquanto o menu de
# resposta está aberto. Mostra o feitiço inteiro no ataque e as listas
# completas na defesa, que não cabem nas linhas do menu.
# ---------------------------------------------------------
var _panel: NinePatchRect
var _panel_label: Label

func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_panel = NinePatchRect.new()
	_panel.texture = preload("res://Assets/UI/menu_box_1.png")
	_panel.patch_margin_left = 6
	_panel.patch_margin_top = 6
	_panel.patch_margin_right = 6
	_panel.patch_margin_bottom = 6
	_panel.position = Vector2(4, 4)
	_panel.size = Vector2(312, 46)
	_panel.visible = false
	layer.add_child(_panel)
	_panel_label = Label.new()
	_panel_label.position = Vector2(7, 5)
	_panel_label.size = Vector2(298, 44)
	_panel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_label.add_theme_font_override("font", preload("res://Assets/UI/pkmnfl.ttf"))
	_panel_label.add_theme_font_size_override("font_size", 10)
	_panel_label.add_theme_color_override("font_color", Color(0.24, 0.24, 0.24))
	_panel_label.add_theme_constant_override("line_spacing", 5)
	_panel.add_child(_panel_label)

var _hint := ""
var _hint_phase := 0

# Dica do 2º erro: fica no quadro até o turno mudar.
func set_hint(text: String) -> void:
	_hint = text
	_hint_phase = battle_phase
	_update_panel(battle_phase)

func show_panel(on: bool) -> void:
	if _panel:
		_panel.visible = on

func _update_panel(phase: int) -> void:
	if _panel_label == null:
		return
	_panel.size.y = 46 if _hint == "" else 80
	_panel_label.size.y = _panel.size.y - 8
	if phase == 1:
		_panel_label.text = "ATAQUE: digite uma string que case com\n%s\n%s" % [
			enemy_data.get("attack_regex", ""), enemy_data.get("attack_intro_line2", "")]
	else:
		var acc: Array = enemy_data.get("defense_accepted", [])
		var rej: Array = enemy_data.get("defense_rejected", [])
		_panel_label.text = "DEFESA: escreva uma regex que\nACEITE:   %s\nREJEITE:   %s" % [
			"    ".join(acc), "    ".join(rej)]
	if _hint != "":
		_panel_label.text += "\nDICA: " + _hint

# Caixa da jogadora: nome, nível por vitórias e tentativas restantes.
func _setup_player_box() -> void:
	$Player/NameLabel.text = "MINI ME"
	_show_level(GameState.player_level())
	update_player_tries(battle_menu.max_errors, battle_menu.max_errors)

func refresh_player_level() -> void:
	_show_level(GameState.player_level())

# O "Lv" fazia parte da textura da caixa e o número vinha logo depois; com dois
# dígitos ("Lv10" ou mais) ele passava da borda. Agora um retângulo da cor da
# caixa cobre o "Lv" da textura e o Label mostra "Lv15" inteiro, alinhado à
# direita, terminando antes da borda.
const BOX_COLOR := Color(248 / 255.0, 248 / 255.0, 216 / 255.0)
var _level_ready := false

func _show_level(level: int) -> void:
	var lv: Label = $Player/LevelLabel
	if not _level_ready:
		_level_ready = true
		var cover := ColorRect.new()
		cover.color = BOX_COLOR
		cover.position = Vector2(-37, 50)
		cover.size = Vector2(9, 10)
		$Player.add_child(cover)
		$Player.move_child(cover, lv.get_index())
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.offset_left = -52.0
		lv.offset_right = -20.5
	lv.text = "Lv%d" % level

func update_player_tries(left: int, total: int) -> void:
	$Player/HealthLabel.text = str(left)
	$Player/MaxHealthLabel.text = "/" + str(total)

func setup_phase_1() -> void:
	# A dica vale para o turno inteiro: só some quando o turno muda
	# (voltar pelo LUTAR chama setup de novo e apagava a dica).
	if _hint_phase != 1:
		_hint = ""
	battle_phase = 1
	_update_panel(1)
	dialog_control.show_dialog(
		# O feitiço inteiro aparece no quadro do topo; aqui só cabem 2 linhas curtas.
		str(enemy.data.get("name", "Regexmon")) + " lançou um feitiço!",
		enemy.attack_intro_line2,
		"initial_attack"
	)
	battle_menu.current_mode = "attack_1"

func setup_phase_2() -> void:
	if _hint_phase != 2:
		_hint = ""
	battle_phase = 2
	_update_panel(2)

	dialog_control.show_dialog(
		str(enemy.data.get("name", "Regexmon")) + " desafia você!",
		"Escreva a regex pedida no quadro.",
		"defense_intro"
	)

	battle_menu.current_mode = "defense"

func _on_dialog_finished(dialog_type: String) -> void:
	match dialog_type:

		"battle_intro":
			pass
			
		"initial_attack":
			pass

		# ATAQUE
		"attack_success_round1":
			enemy.take_damage(0.5)
			battle_phase = 2  # avança para defesa

		"attack_fail_round1":
			battle_phase = 1  # repete fase

		# DEFESA
		"defense_intro":
			pass

		"defense_fail":
			battle_phase = 2

		"defense_success": #sem uso por enquanto
			enemy.take_damage(0.5)
			if enemy.data.get("hp", 0.0) <= 0.0:
				print("derrotado")
				_end_battle()
			else:
				setup_phase_2() 

		"defense_end":
			enemy.take_damage(0.5)
			report_result(true)
			_end_battle()

		"player_defeated":
			report_result(false)
			_end_battle()
			

		_:
			pass

func _end_battle() -> void:
	battle_menu.close_battle_menu()
