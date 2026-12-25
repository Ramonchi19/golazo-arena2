# Progreso del jugador (local por ahora): titanes y cartas desbloqueados, alineación, capitán y mazo.
class_name Partida
const F := "user://partida.json"
const POWERS := {
	"bomba": {"n": "Bomba", "c": 3}, "cascara": {"n": "Cáscara", "c": 1}, "rayo": {"n": "Rayo", "c": 4},
	"turbo": {"n": "Turbo", "c": 4}, "hielo": {"n": "Hielo", "c": 3}, "punetazo": {"n": "Puñetazo", "c": 2},
	"lodo": {"n": "Lodo", "c": 2}, "superbalon": {"n": "Súper balón", "c": 3}, "tornado": {"n": "Tornado", "c": 4, "arena": 1},
	"enredadera": {"n": "Enredadera", "c": 2, "arena": 1}, "rafaga": {"n": "Ráfaga", "c": 3, "arena": 2},
	"escudo": {"n": "Escudo", "c": 4, "arena": 2}, "iman": {"n": "Imán", "c": 4, "arena": 3},
	"bolapicos": {"n": "Bola de picos", "c": 5, "arena": 4}, "meteorito": {"n": "Meteorito", "c": 6, "arena": 5}}
const PRECIO := {"comun": 100, "rara": 300, "epica": 800, "legendaria": 2000}   # gemas (provisional)
const FORMS := {
	"ataque": {"n": "ATAQUE", "t": "1-1-2", "s": [[-15, 0, "DEF"], [-9, 0, "MED"], [-3, -7, "DEL"], [-3, 7, "DEL"]]},
	"diamante": {"n": "DIAMANTE", "t": "1-2-1", "s": [[-16, 0, "DEF"], [-9, -8, "MED"], [-9, 8, "MED"], [-3, 0, "DEL"]]},
	"cuadrado": {"n": "CUADRADO", "t": "2-0-2", "s": [[-15, -6, "DEF"], [-15, 6, "DEF"], [-4, -6, "DEL"], [-4, 6, "DEL"]]}}
const ORDEN_F := ["ataque", "diamante", "cuadrado"]

static var d := {}
static var ver := "leon"     # titán abierto en la ficha
static var eq := {}          # equipos de la partida (buscar → VS → resultado)
static var res := {}         # resultado del último partido
static var _web := {}
static var _tit := []
static var _by := {}

static func base() -> Dictionary:
	return {"nombre": "Jugador", "monedas": 1250, "gemas": 120, "trofeos": 0,
		"titanes": ["leon", "toro", "cazador", "goblin", "hongo", "sangre", "muralla"],
		"cartas": ["bomba", "cascara", "rayo", "turbo", "hielo", "punetazo", "lodo", "superbalon"],
		"form": "ataque", "gk": "muralla", "f": ["sangre", "toro", "leon", "cazador"], "capitan": "leon",
		"mazo": ["bomba", "cascara", "rayo", "turbo"], "heroe": "leon", "nivel": {}}

static func datos() -> Dictionary:
	if d.is_empty(): cargar()
	return d

static func cargar() -> void:
	d = base()
	if FileAccess.file_exists(F):
		var j = JSON.parse_string(FileAccess.get_file_as_string(F))
		if j is Dictionary:
			for k in j: d[k] = j[k]
	for c in ["leon", "turbo", "nebula"]:   # los 3 capitanes siempre desbloqueados
		if not c in d.titanes: d.titanes.append(c)

static func guardar() -> void:
	var f := FileAccess.open(F, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))

static func titanes() -> Array:
	if _tit.is_empty():
		_tit = JSON.parse_string(FileAccess.get_file_as_string("res://data/titanes.json"))
		for t in _tit: _by[t.id] = t
	return _tit

static func titan(id: String) -> Dictionary:
	titanes(); return _by.get(id, {})

static func capitan() -> String:
	var D := datos(); var en: Array = [D.gk] + D.f
	return D.capitan if D.capitan in en else D.f[0]

# datos de la ficha (titanes.js de la web)
static func web(id: String) -> Dictionary:
	if _web.is_empty(): _web = JSON.parse_string(FileAccess.get_file_as_string("res://data/titanes_web.json"))
	return _web.get(id, {})

static func tabla() -> Dictionary:
	if _web.is_empty(): web("leon")
	return _web["_"]

static func nivel(id: String) -> int:
	var D := datos()
	if D.nivel.has(id): return int(D.nivel[id])
	return int(tabla().nivel.get(id, 1))

const RIVALES := ["Hikari", "Gato Lunar", "MiguelRQ", "Xx_Lobo", "ElChaparro", "Mariana_9", "ZurdoKing", "Kenshi_77"]
# tu capitán + 4 y los del rival (como equipos() de p_partida.js)
static func armar_equipos() -> Dictionary:
	var D := datos()
	var mios: Array = [D.gk] + D.f
	var cap := capitan()
	var C: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	var op: Dictionary = C.opp
	var rv: Array = op.f.duplicate(); rv.append(op.gk)
	eq = {"yo": {"n": String(D.nombre), "tr": int(D.trofeos), "cap": cap, "eq": mios.filter(func(x): return x != cap)},
		"riv": {"n": RIVALES[randi() % RIVALES.size()], "tr": maxi(0, int(D.trofeos) + randi_range(-12, 14)), "cap": rv[0], "eq": rv.slice(1)}}
	return eq
