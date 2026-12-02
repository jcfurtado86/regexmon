extends SceneTree
# Captura das caixas de nome e vida da batalha (Regexmon e jogadora) para
# comparar. Só monta a cena da batalha: não começa jogo novo nem toca no save.
# Uso: SHOTS=<pasta> [LEVEL=15] godot --path . -s res://tests/shot_battle_boxes.gd
func _initialize():
	await process_frame   # deixa os autoloads (GameState) terminarem o _ready
	var stub := Node.new()
	stub.name = "SceneManager"   # a cena da batalha procura o SceneManager
	root.add_child(stub)
	var gs = root.get_node("GameState")
	var lv := int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL") != "" else 1
	gs.unlocked = ["rep", "quant", "anchor"]
	gs.mastery = {"rep": (lv / 3) * 4, "quant": 0, "anchor": 0}
	var scene = load("res://scenes/batalha/battle_scene.tscn").instantiate()
	scene.setup_enemy(gs.enemy_data_for("ginasio3_2"))
	root.add_child(scene)
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/caixas_batalha.png")
	quit(0)
