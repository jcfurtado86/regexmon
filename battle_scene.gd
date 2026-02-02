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


func _ready() -> void:
	#print(RegexGenerator.generate_regex("league_6"))
	#var challenge = DefenseGenerator.generate_defense_challenge('league_6')
	#print(challenge.solution_regex)
	#print(challenge.accepted)
	#print(challenge.rejected)

	dialog_control.dialog_finished.connect(_on_dialog_finished)
	battle_menu.connect("back_to_selector", Callable(self, "_on_battle_menu_back"))
	
	spawn_enemy(enemy_scene_path)
	battle_menu.enemy = enemy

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

	battle_phase = 0

# ----------------------------------------------------------
# INSTANCIA O REGEXMON INIMIGO
# ----------------------------------------------------------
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


# ----------------------------------------------------------
# FASE 1 — ATAQUE INICIAL
# ----------------------------------------------------------
func setup_phase_1() -> void:
	battle_phase = 1
	dialog_control.show_dialog(
		str(enemy.data.get("name", "Regexmon")) + " utilizou: " + enemy.attack_intro_line1 + "!",
		enemy.attack_intro_line2,
		"initial_attack"
	)
	battle_menu.current_mode = "attack_1"

# ----------------------------------------------------------
# FASE 2 — DEFESA
# ----------------------------------------------------------
func setup_phase_2() -> void:
	battle_phase = 2
	var accepted_text := ", ".join(enemy.defense_accepted)
	var rejected_text := ", ".join(enemy.defense_rejected)

	dialog_control.show_dialog(
		str(enemy.data.get("name", "Regexmon")) + " desafia você!",
		"Aceita: " + accepted_text + "\nNão aceita: " + rejected_text,
		"defense_intro"
	)

	battle_menu.current_mode = "defense"

# ----------------------------------------------------------
# EVENTOS DO DIALOG CONTROL
# ----------------------------------------------------------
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

		"defense_end", "battle_end":
			enemy.take_damage(0.5)
			_end_battle()

		_:
			pass

# ----------------------------------------------------------
# SAIR DA BATALHA
# ----------------------------------------------------------
func _end_battle() -> void:
	battle_menu.close_battle_menu()
