extends Node
# Registro local de tentativas (para a avaliação empírica com o IAQJEd e pré/pós-testes).
# Uma linha por resposta submetida, em user://telemetria.csv.
# Nada é enviado pela rede.

const PATH := "user://telemetria.csv"
const HEADER := ["data_hora", "participante", "sessao", "batalha", "tipo", "grupo", "nivel", "turno",
	"padrao", "aceitas", "rejeitadas", "resposta", "acertou", "segundos", "dominio_grupo"]

var session := ""

func _ready() -> void:
	session = ("%d-%d" % [Time.get_unix_time_from_system(), randi()]).md5_text().substr(0, 8)
	_ensure_header()

func _ensure_header() -> void:
	if not FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		if f:
			f.store_line(",".join(HEADER))

func log_attempt(data: Dictionary, phase: String, answer: String, correct: bool, seconds: float) -> void:
	var is_attack := phase.begins_with("attack")
	var row := [
		Time.get_datetime_string_from_system(),
		GameState.participant,
		session,
		data.get("battle_id", ""),
		data.get("kind", ""),
		data.get("group", ""),
		str(data.get("level", "")),
		"ataque" if is_attack else "defesa",
		data.get("attack_regex", "") if is_attack else data.get("defense_solution", ""),
		"" if is_attack else " | ".join(data.get("defense_accepted", [])),
		"" if is_attack else " | ".join(data.get("defense_rejected", [])),
		answer,
		"1" if correct else "0",
		"%.1f" % seconds,
		str(GameState.mastery_level(data.get("group", ""))) if GameState.GROUPS.has(data.get("group", "")) else "",
	]
	_ensure_header()
	var f := FileAccess.open(PATH, FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(",".join(row.map(_csv)))

static func _csv(v) -> String:
	var s := str(v)
	if s.contains(",") or s.contains("\"") or s.contains("\n"):
		return "\"" + s.replace("\"", "\"\"") + "\""
	return s

func file_path() -> String:
	return ProjectSettings.globalize_path(PATH)
