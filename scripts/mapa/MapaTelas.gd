extends RefCounted
# Telas do mapa (Town.tscn): saídas de cada tela, coluna das ruas norte-sul
# (vx) e linha da rua leste-oeste (row_y), em px dentro da tela.

const SCREEN := Vector2(640, 352)
const ORIGIN := Vector2(8, 8)
const ROWS := "ABCDEFGH"
const SCREENS := {
	"A3": {"exits": "S", "row_y": 328, "vx": {"S": 80}},
	"B1": {"exits": "ES", "row_y": 176, "vx": {"S": 80}},
	"B2": {"exits": "WE", "row_y": 176, "vx": {}},
	"B3": {"exits": "WN", "row_y": 176, "vx": {"N": 80}},
	"C1": {"exits": "NS", "row_y": 176, "vx": {"N": 80, "S": 80}},
	"D1": {"exits": "NES", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"D2": {"exits": "WE", "row_y": 300, "vx": {}},
	"D3": {"exits": "WS", "row_y": 300, "vx": {"S": 80}},
	"D6": {"exits": "S", "row_y": 300, "vx": {"S": 80}},
	"E1": {"exits": "NES", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"E2": {"exits": "WE", "row_y": 300, "vx": {}},
	"E3": {"exits": "WNES", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"E4": {"exits": "WS", "row_y": 300, "vx": {"S": 80}},
	"E6": {"exits": "NS", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"F1": {"exits": "NE", "row_y": 300, "vx": {"N": 80}},
	"F2": {"exits": "WE", "row_y": 300, "vx": {}},
	"F3": {"exits": "WNES", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"F4": {"exits": "WNES", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"F5": {"exits": "WES", "row_y": 300, "vx": {"S": 80}},
	"F6": {"exits": "WNS", "row_y": 300, "vx": {"N": 80, "S": 80}},
	"G3": {"exits": "NES", "row_y": 316, "vx": {"N": 80, "S": 360}},
	"G4": {"exits": "WNE", "row_y": 316, "vx": {"N": 80}},
	"G5": {"exits": "WNE", "row_y": 316, "vx": {"N": 80}},
	"G6": {"exits": "WN", "row_y": 316, "vx": {"N": 80}},
	"H3": {"exits": "N", "row_y": 176, "vx": {"N": 360}},
}

static func code_of(p: Vector2) -> String:
	var q := (p + Vector2(8, 8) - ORIGIN) / SCREEN
	var r := floori(q.y)
	var c := floori(q.x)
	if r < 0 or r >= ROWS.length() or c < 0:
		return ""
	return ROWS[r] + str(c + 1)

static func origin_of(code: String) -> Vector2:
	return ORIGIN + Vector2((int(code.substr(1)) - 1) * SCREEN.x, ROWS.find(code[0]) * SCREEN.y)

static func neighbor(code: String, side: String) -> String:
	var r := ROWS.find(code[0])
	var c := int(code.substr(1))
	var d: Vector2i = {"N": Vector2i(0, -1), "S": Vector2i(0, 1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}[side]
	if r + d.y < 0 or r + d.y >= ROWS.length() or c + d.x < 1:
		return ""
	return ROWS[r + d.y] + str(c + d.x)

# Saída (lado) da tela "from" que leva, pelo menor número de telas, até "to".
static func first_side(from: String, to: String) -> String:
	var prev := {from: ""}
	var queue: Array = [from]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to:
			break
		for side in SCREENS[cur].exits:
			var n := neighbor(cur, side)
			if SCREENS.has(n) and not prev.has(n):
				prev[n] = [cur, side]
				queue.append(n)
	if not prev.has(to) or to == from:
		return ""
	var step := to
	while prev[step][0] != from:
		step = prev[step][0]
	return prev[step][1]

# Ponto da rua na beirada da tela, do lado da saída.
static func exit_point(code: String, side: String) -> Vector2:
	var o := origin_of(code)
	var sc: Dictionary = SCREENS[code]
	var y := float(sc.row_y) - 8.0
	match side:
		"N": return o + Vector2(float(sc.vx.get("N", 80)) - 8.0, 0)
		"S": return o + Vector2(float(sc.vx.get("S", 80)) - 8.0, SCREEN.y - 16)
		"W": return o + Vector2(0, y)
	return o + Vector2(SCREEN.x - 16, y)
