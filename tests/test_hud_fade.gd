extends "res://tests/playthrough.gd"
# Faixa de objetivo do HUD sobre personagens: quem fica embaixo dela (a
# jogadora ou um personagem) não pode sumir; a faixa fica quase transparente.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/test_hud_fade.gd
# Apaga o save e a telemetria locais.

var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(shots + "/hud_" + name + ".png")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEHUD")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var HUD = root.get_node("HUD")
	# A faixa fica no canto de cima da tela. Põe a jogadora no alto da tela
	# atual (a câmera não muda de tela) até ela ficar sob a faixa.
	var origin: Vector2 = map().get_node("CameraTelas").global_position
	var under := false
	for y in [64, 48, 32, 16]:
		await teleport(origin + Vector2(96, y), Vector2(0, 1))
		await create_timer(0.5).timeout
		if HUD._covers_someone(player()):
			under = true
			break
	await shot("faixa")
	check(under, "algum ponto põe um personagem sob a faixa")
	check(HUD._banner.modulate.a < 0.5, "faixa transparente sobre o personagem: alfa %.2f" % HUD._banner.modulate.a)
	await teleport(origin + Vector2(320, 176), Vector2(0, 1))
	await create_timer(0.6).timeout
	if not HUD._covers_someone(player()):
		check(HUD._banner.modulate.a > 0.9, "faixa volta ao normal: alfa %.2f" % HUD._banner.modulate.a)
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
