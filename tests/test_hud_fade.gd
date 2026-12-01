extends "res://tests/playthrough.gd"
# Faixa de objetivo do HUD sobre personagens: no final, o Vô Chico ficava
# escondido atrás dela. Agora ela fica quase transparente.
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
	sm = load("res://SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEHUD")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	GS.step = GS.Step.FINISHED
	check(await enter_building("medicina"), "entra na Medicina no final")
	await create_timer(0.8).timeout
	await pump(func(): return idle(), 40)
	var HUD = root.get_node("HUD")
	var chico = root.get_node("Story")._npcs.get("avo_chico_fim")
	check(chico != null and chico.is_visible_in_tree(), "Vô Chico está na sala")
	# Anda até a câmera pôr o Vô Chico sob a faixa (a jogadora desce na sala).
	var under := false
	for y in [112, 128, 144, 160, 176, 192]:
		await teleport(Vector2(80, y), Vector2(0, 1))
		await create_timer(0.5).timeout
		if HUD._covers_someone(player()):
			under = true
			break
	await shot("final")
	check(under, "algum ponto põe um personagem sob a faixa")
	check(HUD._banner.modulate.a < 0.5, "faixa transparente sobre o personagem: alfa %.2f" % HUD._banner.modulate.a)
	await teleport(Vector2(160, 112), Vector2(0, 1))
	await create_timer(0.6).timeout
	if not HUD._covers_someone(player()):
		check(HUD._banner.modulate.a > 0.9, "faixa volta ao normal: alfa %.2f" % HUD._banner.modulate.a)
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
