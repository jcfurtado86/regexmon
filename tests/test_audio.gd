extends SceneTree
# Todo efeito usado no código (Audio.sfx("nome")) existe em assets/Audio/efeitos.
# Uso: godot --headless --path . -s res://tests/test_audio.gd
var failures := 0

func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + f)
	for d in DirAccess.get_directories_at(dir):
		out += _scripts(dir + d + "/")
	return out

func _initialize() -> void:
	var rx := RegEx.create_from_string('Audio\\.(?:sfx|sfx_after|jingle)\\("([a-z_]+)"')
	var used := {}
	for f in _scripts("res://scripts/"):
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			used[m.get_string(1)] = f.get_file()
	for name in used:
		var path := "res://assets/Audio/efeitos/%s.wav" % name
		var ok := ResourceLoader.exists(path) and load(path) is AudioStream
		print(("  ok   " if ok else "  FALHA ") + "%s (%s)" % [name, used[name]])
		if not ok:
			failures += 1
	print("\n%d efeitos usados, %d falha(s)." % [used.size(), failures])
	quit(1 if failures > 0 else 0)
