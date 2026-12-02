extends Node
# Idioma do jogo (autoload). O texto em português é a referência: os arquivos
# locale/<idioma>/*.json trazem a tradução de cada frase ("frase": "tradução"),
# carregados aqui como uma tradução do Godot (sem .po: o leitor de .po troca
# "\\b" por um caractere de controle, e regex tem muitas barras). Rótulos (Label) e
# caixas de texto traduzem sozinhos quando o texto bate com uma frase do .po;
# frases montadas no código passam por I18n.t() antes de receber os valores.
# A escolha fica em user://config.cfg. Para testes: REGEXMON_LANG=en.

signal changed

const LANGS := ["pt_BR", "en"]
const NAMES := {"pt_BR": "PORTUGUÊS", "en": "ENGLISH"}
const CONFIG := "user://config.cfg"

var lang := "pt_BR"

func _load_translations() -> void:
	for code in LANGS:
		var dir := "res://locale/%s/" % code
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var tr := Translation.new()
		tr.locale = code
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".json"):
				continue
			var data = JSON.parse_string(FileAccess.get_file_as_string(dir + f))
			if data is Dictionary:
				for k in data:
					if str(data[k]) != "" and data[k] != k:
						tr.add_message(k, data[k])
		TranslationServer.add_translation(tr)

func _ready() -> void:
	_load_translations()
	var env := OS.get_environment("REGEXMON_LANG")
	var cfg := ConfigFile.new()
	# Os testes (godot -s ...) rodam em português, a não ser que REGEXMON_LANG diga outro.
	var testing := OS.get_cmdline_args().has("-s") or OS.get_cmdline_args().has("--script")
	if env != "":
		lang = env
	elif testing:
		lang = "pt_BR"
	elif cfg.load(CONFIG) == OK:
		lang = str(cfg.get_value("jogo", "idioma", "pt_BR"))
	if not LANGS.has(lang):
		lang = "pt_BR"
	TranslationServer.set_locale(lang)

func set_language(code: String) -> void:
	if not LANGS.has(code):
		return
	lang = code
	TranslationServer.set_locale(code)
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("jogo", "idioma", code)
	cfg.save(CONFIG)
	changed.emit()

func next_language() -> void:
	set_language(LANGS[(LANGS.find(lang) + 1) % LANGS.size()])

# Arquivo de dados no idioma atual: data/en/x.json se existir, senão data/x.json.
# Os desafios, livros e missões têm versão própria por idioma porque os padrões
# e exemplos (e as respostas certas) mudam junto com o texto.
static func data_path(file: String, code := "") -> String:
	if code == "":
		code = TranslationServer.get_locale()
	if code != "pt_BR":
		var p := "res://data/%s/%s" % [code, file]
		if FileAccess.file_exists(p):
			return p
	return "res://data/" + file

# Tradução de uma frase (o português é a chave).
static func t(text: String) -> String:
	var out := String(TranslationServer.translate(text))
	if out == text and _log_missing and TranslationServer.get_locale() != "pt_BR":
		_report(text)
	return out

# Diagnóstico (REGEXMON_I18N_LOG=1): imprime uma vez cada frase em português sem tradução.
static var _log_missing := OS.get_environment("REGEXMON_I18N_LOG") != ""
static var _seen := {}
static var _pt := RegEx.create_from_string("[ãõçáéíóúâêôà]|\\b(você|para|com|não|uma|que|seu|sua|está|de|da|do|na|no)\\b")

static func _report(text: String) -> void:
	if _seen.has(text) or _pt.search(text.to_lower()) == null:
		return
	_seen[text] = true
	print("SEM TRADUÇÃO: ", text.c_escape())
