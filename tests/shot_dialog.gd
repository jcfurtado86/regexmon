extends "res://tests/playthrough.gd"
# Captura de uma fala com o nome de quem fala e de um aviso (toast), para
# conferir o texto centrado nas caixas.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_dialog.gd   (com janela)
# Apaga o save e a telemetria locais.
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate(); sm.name = "SceneManager"; root.add_child(sm); current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("FALA")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var DB = root.get_node("DialogueBox")
	DB.say("Mini me", "Teste de fala.")
	DB.toast("Biblioteca Central: sala de estudos aberta", 5.0)
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/fala.png")
	quit(0)
