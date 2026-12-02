extends Control
# Abertura: logos do SERDE, do CCC e da UNIFAP (como no Code Trials), uma de cada
# vez; depois de 2 s somem juntas e o jogo abre na tela inicial. Qualquer tecla
# ou clique pula.

const NEXT := "res://scenes/SceneManager.tscn"

@onready var serde = $Centro/Logos/Serde
@onready var ccc = $Centro/Logos/CCC
@onready var unifap = $Centro/Logos/Unifap
var _leaving := false

func _ready() -> void:
	var tw := create_tween()
	for logo in [serde, ccc, unifap]:
		tw.tween_property(logo, "modulate:a", 1.0, 0.6)
		tw.tween_interval(0.3)
	tw.tween_interval(1.7)
	tw.tween_property(serde, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(ccc, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(unifap, "modulate:a", 0.0, 0.5)
	tw.tween_interval(0.3)
	tw.tween_callback(_go)

func _go() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(NEXT)

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_go()
