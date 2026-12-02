extends SceneTree
# Todo efeito usado no código (Audio.sfx("nome")) existe em Assets/Audio/efeitos.
# Uso: godot --headless --path . -s res://tests/test_audio.gd
var failures := 0

func _initialize() -> void:
	var rx := RegEx.create_from_string('Audio\\.(?:sfx|sfx_after|jingle)\\("([a-z_]+)"')
	var used := {}
	for f in DirAccess.get_files_at("res://"):
		if f.ends_with(".gd"):
			for m in rx.search_all(FileAccess.get_file_as_string("res://" + f)):
				used[m.get_string(1)] = f
	for name in used:
		var path := "res://Assets/Audio/efeitos/%s.wav" % name
		var ok := ResourceLoader.exists(path) and load(path) is AudioStream
		print(("  ok   " if ok else "  FALHA ") + "%s (%s)" % [name, used[name]])
		if not ok:
			failures += 1
	print("\n%d efeitos usados, %d falha(s)." % [used.size(), failures])
	quit(1 if failures > 0 else 0)
