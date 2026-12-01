extends Node2D

var data: Dictionary = {}

@onready var name_label = $NameLabel
@onready var level_label = $LevelLabel
@onready var gender_icon = $GenderIcon
@onready var sprite = $RegexmonPartySprite
var health_tween: Tween
@onready var greenbar = $HealthBar/greenbar
@onready var yellowbar = $HealthBar/yellowbar
@onready var redbar = $HealthBar/redbar

var intro_line1: String
var intro_line2: String
var attack_intro_line1: String
var attack_intro_line2: String
var attack_success_line1: String
var attack_success_line2: String
var attack_fail_line1: String
var attack_fail_line2: String
var defense_accepted: Array[String] = []
var defense_rejected: Array[String] = []
var defense_success_line1: String
var defense_success_line2: String
var defense_fail_line1: String
var defense_fail_line2: String
var defense_solution: String

const DEFAULT_SPRITE_PATH = "res://Assets/Regexmon/a35pzdl5e5-1.png"

# ---------------------------------------------------------
# RECEBE OS DADOS COMPLETOS DO REGEXMON
# ---------------------------------------------------------
func setup(regexmon_data: Dictionary) -> void:
	data = regexmon_data

	name_label.text = str(data.get("name", "REGEXMON"))
	# O "Lv" desenhado na moldura fica coberto; o texto traz "Lv" e o número,
	# alinhado à direita (cabem dois dígitos), igual à caixa da jogadora.
	level_label.text = "Lv%d" % int(data.get("level", 1))
	_fit_name()

	# -----------------------------------------------------
	#  CARREGAR TODAS AS FALAS DO DICIONÁRIO
	# -----------------------------------------------------
	intro_line1 = data.get("intro_line1", "Um regexmon selvagem apareceu!")
	intro_line2 = data.get("intro_line2", "Prepare-se para testar sua regex!")

	attack_intro_line1 = data.get("attack_regex", "[a-z]")
	attack_intro_line2 = data.get("attack_intro_line2", "As listas indicam quais caracteres são aceitos.")

	attack_success_line1 = data.get("attack_success_line1", "Você acertou!")
	attack_success_line2 = data.get("attack_success_line2", "Argh... isso dói!")

	attack_fail_line1 = data.get("attack_fail_line1", "HAHA!")
	attack_fail_line2 = data.get("attack_fail_line2", "Você errou seu ataque!")

	defense_solution = data.get("defense_solution", "a")
	defense_accepted = data.get("defense_accepted", " açaí bacaba abacaxi")
	defense_rejected = data.get("defense_rejected", "açaí bacaba abacaxi")

	defense_success_line1 = data.get("defense_success_line1", " recua!")
	defense_success_line2 = data.get("defense_success_line2", "Isso não vai ficar assim!")

	defense_fail_line1 = data.get("defense_fail_line1", "HAHA!")
	defense_fail_line2 = data.get("defense_fail_line2", "Não conseguiu defender!")

	# -----------------------------------------------------------------------
	# 1. LÓGICA DO SPRITE
	# -----------------------------------------------------------------------
	var sprite_loaded = false
	
	if data.has("sprite"):
		var sp = data["sprite"]
		if sp is Texture2D:
			sprite.texture = sp
			sprite_loaded = true
		elif sp is String:
			var tex := load(sp)
			if tex: 
				sprite.texture = tex
				sprite_loaded = true
	
	if not sprite_loaded:
		var default_tex := load(DEFAULT_SPRITE_PATH)
		if default_tex:
			sprite.texture = default_tex
		else:
			push_error("ERRO: O sprite padrão não pôde ser carregado. Verifique o caminho: " + DEFAULT_SPRITE_PATH)

	_keep_sprite_on_screen()

	# -----------------------------------------------------------------------
	# 2. LÓGICA DO GÊNERO (POSICIONAMENTO E VISIBILIDADE)
	# -----------------------------------------------------------------------
	var gender: String = str(data.get("gender", "M")) 

	var font: Font = name_label.get_theme_font("font")
	var name_width = min(NAME_MAX_WIDTH, font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size("font_size")).x)
	var spacing = 4

	var new_x_position = name_label.position.x + name_width + spacing
	gender_icon.position.x = new_x_position

	gender_icon.frame = (0 if gender == "M" else 1)

	_update_hp_bars()

# Regexmons altos ficavam com a cabeça cortada no topo da tela: desce o
# sprite até a parte visível começar dentro da tela.
func _keep_sprite_on_screen() -> void:
	if sprite.texture == null:
		return
	var img: Image = sprite.texture.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var used := img.get_used_rect()
	var rect: Rect2 = sprite.get_global_transform() * sprite.get_rect()
	var scale_y: float = rect.size.y / float(img.get_height())
	var visible_top: float = rect.position.y + used.position.y * scale_y
	if visible_top < 2.0:
		sprite.global_position.y += 2.0 - visible_top

# Nomes longos encostavam no "Lv" da caixa: reduz a fonte e, se ainda não
# couber, corta com reticências.
const NAME_MAX_WIDTH := 52.0

func _fit_name() -> void:
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for size in [12, 11, 10]:
		name_label.add_theme_font_size_override("font_size", size)
		var font: Font = name_label.get_theme_font("font")
		if font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= NAME_MAX_WIDTH:
			break
	name_label.size.x = NAME_MAX_WIDTH

# ---------------------------------------------------------
# FUNÇÃO PARA APLICAR DANO
# ---------------------------------------------------------
func take_damage(damage_percent: float):
	var current_hp = data.get("hp", 1.0) 
	var max_hp = data.get("max_hp", 1.0) 
	
	var damage_amount = max_hp * damage_percent
	
	var new_hp = max(0.0, current_hp - damage_amount)
	data["hp"] = new_hp
	
	_animate_health_bar()

# ---------------------------------------------------------
# ANIMAÇÃO DA BARRA DE VIDA
# ---------------------------------------------------------
func _animate_health_bar():
	var hp = float(data.get("hp", 1))
	var max_hp = float(data.get("max_hp", 1))
	var target_pct = clamp(hp / max_hp, 0.0, 1.0)
	
	var bar_to_animate: CanvasItem = redbar

	if greenbar.visible:
		bar_to_animate = greenbar
	elif yellowbar.visible:
		bar_to_animate = yellowbar
	elif redbar.visible:
		bar_to_animate = redbar

	if health_tween and health_tween.is_valid():
		health_tween.stop()
	health_tween = create_tween()
	health_tween.tween_property(bar_to_animate, "scale:x", target_pct, 0.5) 
	health_tween.tween_callback(_update_bar_visibility)

func _update_bar_visibility():
	var hp := float(data.get("hp", 1))
	var max_hp := float(data.get("max_hp", 1))
	var pct = clamp(hp / max_hp, 0.0, 1.0)
	greenbar.visible = pct > 0.50
	yellowbar.visible = pct <= 0.50 and pct > 0.25
	redbar.visible = pct <= 0.25
	if greenbar.visible:
		greenbar.scale.x = pct
	elif yellowbar.visible:
		yellowbar.scale.x = pct
	else:
		redbar.scale.x = pct

func _update_hp_bars() -> void:
	_update_bar_visibility()
