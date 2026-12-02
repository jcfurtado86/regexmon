extends Node2D

@export var enemy_scene_path: String = "res://scenes/batalha/enemy_regexmonUI.tscn"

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
	_panel.texture = preload("res://assets/UI/menu_box_1.png")
	_panel.patch_margin_left = 6
	_panel.patch_margin_top = 6
	_panel.patch_margin_right = 6
	_panel.patch_margin_bottom = 6
	_panel.position = Vector2(4, 4)
	_panel.size = Vector2(312, 38)
	_panel.visible = false
	layer.add_child(_panel)
	_panel_label = Label.new()
	_panel_label.position = Vector2(7, 5)
	_panel_label.size = Vector2(298, 30)
	_panel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_label.add_theme_font_override("font", preload("res://assets/UI/pkmnfl.ttf"))
	_panel_label.add_theme_font_size_override("font_size", 10)
	_panel_label.add_theme_color_override("font_color", Color(0.24, 0.24, 0.24))
	_panel_label.add_theme_constant_override("line_spacing", 2)
	_panel.add_child(_panel_label)

var _hint := ""
var _hint_phase := 0

# Dica do 2º erro: fica no quadro até o turno mudar.
func set_hint(text: String) -> void:
	_hint = text
	_hint_phase = battle_phase
	_update_panel(battle_phase)
	show_panel(true)

var _hint_announced := ""

func show_panel(on: bool) -> void:
	if _panel:
		_panel.visible = on and _hint != ""
		# Som da dica quando o quadro aparece com uma dica nova.
		if _panel.visible and _hint != _hint_announced:
			_hint_announced = _hint
			Audio.sfx("dica")

# O desafio aparece na caixa de digitação (embaixo). O quadro do topo só mostra
# a dica do 2º erro, para não cobrir o Regexmon e a caixa dele.
func _update_panel(_phase: int) -> void:
	if _panel_label == null:
		return
	_panel_label.text = I18n.t("DICA: %s") % I18n.t(_hint) if _hint != "" else ""
	_panel.size.y = 9 + maxi(1, _panel_label.get_line_count()) * 12
	_panel_label.size.y = _panel.size.y - 8
	if _hint == "":
		_panel.visible = false

# Caixa da jogadora: nome e nível. As tentativas restantes aparecem só na barra
# de vida (os rótulos "3 /3" ficam escondidos na cena).
func _setup_player_box() -> void:
	$Player/NameLabel.text = "Mini me"
	_show_level(GameState.player_level())
	update_player_tries(battle_menu.max_errors, battle_menu.max_errors)

func refresh_player_level() -> void:
	_show_level(GameState.player_level())

# A caixa da jogadora usa a mesma moldura da caixa do Regexmon (cena): o "Lv"
# desenhado fica coberto e o texto traz "Lv" e o número, alinhado à direita.
func _show_level(level: int) -> void:
	$Player/LevelLabel.text = "Lv%d" % level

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
		I18n.t("%s lançou um feitiço!") % str(enemy.data.get("name", "Regexmon")),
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
		I18n.t("%s desafia você!") % str(enemy.data.get("name", "Regexmon")),
		"Prepare a regex de defesa.",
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
			Audio.jingle("vitoria")
			report_result(true)
			_end_battle()

		"player_defeated":
			report_result(false)
			_end_battle()
			

		_:
			pass

func _end_battle() -> void:
	battle_menu.close_battle_menu()
