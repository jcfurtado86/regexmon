extends SceneTree
# Ferramenta: imagem do mapa inteiro do Town (sem jogo, sem save), na escala
# SCALE (padrão 0.5), e um JSON com os limites do mapa e os retângulos dos
# prédios e objetos grandes (para estudar telas/zonas).
# Uso: OUT=<pasta> [SCALE=0.5] [MAPA=res://scenes/mapa/Town.tscn] godot --path . -s res://tests/render_map.gd
func _initialize():
	await process_frame
	var scale := float(OS.get_environment("SCALE")) if OS.get_environment("SCALE") != "" else 0.5
	var town: Node2D = load(OS.get_environment("MAPA") if OS.get_environment("MAPA") != "" else "res://scenes/mapa/Town.tscn").instantiate()
	var tm: TileMap = town.get_node("OverworldTileMap")
	var used := tm.get_used_rect()
	var vp := SubViewport.new()
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(town)
	var a := tm.to_global(tm.map_to_local(used.position)) - Vector2(8, 8)
	var b := tm.to_global(tm.map_to_local(used.end)) - Vector2(8, 8)
	var r := Rect2(a, b - a)
	vp.size = Vector2i((r.size * scale).ceil())
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	cam.zoom = Vector2(scale, scale)
	cam.position = r.position
	vp.add_child(cam)
	cam.make_current()
	town.get_node("Node2D/Player").visible = false
	for i in 8:
		await process_frame
	var dir := OS.get_environment("OUT")
	vp.get_texture().get_image().save_png(dir + "/mapa.png")
	var items := []
	for f in ["Buildings", "Extras", "Trees"]:
		for n in town.get_node("Node2D/" + f).get_children():
			for c in n.get_children():
				if c is Sprite2D and c.texture:
					var sr: Rect2 = c.get_global_transform() * c.get_rect()
					if sr.size.x >= 40 and sr.size.y >= 40 and not str(n.name).begins_with("Bigtree"):
						items.append({"name": str(n.name), "scene": str(n.scene_file_path).get_file(),
							"rect": [sr.position.x, sr.position.y, sr.size.x, sr.size.y]})
	var gs = root.get_node("GameState")
	var doors := []
	for iid in gs.INTERIORS:
		doors.append({"id": iid, "rect": [gs.INTERIORS[iid].doors[0].position.x, gs.INTERIORS[iid].doors[0].position.y]})
	var f := FileAccess.open(dir + "/mapa.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"bounds": [r.position.x, r.position.y, r.size.x, r.size.y], "scale": scale, "items": items, "doors": doors}))
	print("mapa ", r, " imagem ", vp.size, " objetos ", items.size())
	quit(0)
