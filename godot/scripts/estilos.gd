class_name Estilos
# v357: personalidad al correr, encima de la carrera de cada grupo. Un rasgo fuerte por titán.
# inc = echado adelante, jor = espalda encorvada (- = pecho afuera), cab = cabeza (+ abajo, - arriba), cabr = ladeada, cabo = la mueve de lado a lado
# roll = se mece, rolf = hombro caído fijo, giro = giro de hombros, reb = rebote (parte de la estatura), baj = agachado, ancho = separación de pies, cad = pasos por segundo, rod = levanta rodillas, cojo = cojea
# L/R = brazos [balanceo base, cuánto balancea, abrir, codo] en grados; w = cuánto manda el estilo sobre el brazo de la animación
const E := {
	"duende": {"cab": -0.06, "inc": -0.3, "reb": .050, "cad": 1.22, "rod": .7, "roll": .05, "cabr": .0, "cabo": .10, "caro": .20, "w": 1.0, "L": [8, 26, 62, 55], "R": [8, 26, 62, 55]},
	"goblin": {"inc": .30, "jor": .16, "baj": .09, "cab": -.42, "cabo": .45, "cad": 1.18, "w": 1.0, "L": [72, 9, 4, 118], "R": [72, 9, 4, 118]},
	"vikingo": {"inc": .30, "cab": .16, "roll": .11, "ancho": 1.7, "cad": 1.12, "w": 1.0, "L": [8, 46, 42, 98], "R": [8, 46, 42, 98]},
	"hongo": {"inc": -0.32, "reb": .062, "roll": .17, "caro": .18, "w": 1.0, "L": [4, 34, 48, 28], "R": [4, 34, 48, 28]},
	"monje": {"inc": -0.46, "w": 1.0, "L": [-48, 3, 6, 42], "R": [-48, 3, 6, 42]},
	"campeon": {"jor": -.13, "inc": -0.12, "w": 1.0, "L": [-10, 56, 14, 96], "R": [-10, 56, 14, 96]},
	"turbo": {"inc": .30, "cab": -.10, "cad": 1.08, "w": 1.0, "L": [-64, 6, 24, 10], "R": [-64, 6, 24, 10]},
	"ciclon": {"inc": -0.02, "w": 1.0, "L": [14, 3, 20, 84], "R": [-38, 8, 20, 30]},
	"malabares": {"inc": -0.2, "roll": .17, "giro": .34, "reb": .030, "caro": .16, "w": 1.0, "L": [6, 42, 40, 66], "R": [6, 42, 40, 66]},
	"expreso": {"inc": -0.32, "jor": -.08, "w": 1.0, "L": [-46, 3, 6, 98], "R": [6, 34, 14, 58]},
	"zurdito": {"inc": 0.16, "baj": .0, "cab": -.30, "cad": .94, "w": 1.0, "L": [18, 22, 14, 82], "R": [18, 22, 14, 82]},
	"valkiria": {"inc": 0, "giro": .16, "w": 1.0, "L": [-6, 52, 22, 100], "R": [-6, 52, 22, 100]},
	"vampira": {"inc": .18, "cab": -0.26, "w": 1.0, "L": [-22, 5, 16, 10], "R": [-22, 5, 16, 10]},
	"nebula": {"cab": -0.28, "inc": -0.2, "reb": .026, "caro": .08, "w": 1.0, "L": [-14, 12, 76, 22], "R": [-14, 12, 76, 22]},
	"reina": {"inc": -0.42, "cab": -0.3, "jor": -.06, "w": 1.0, "L": [0, 15, 16, 36], "R": [0, 15, 16, 36]},
	"princesa": {"cab": -0.22, "inc": -0.05, "roll": .19, "cad": .88, "ancho": 1.6, "w": 1.0, "L": [0, 44, 46, 20], "R": [0, 44, 46, 20]},
	"gato": {"inc": 0.3, "baj": 0.06, "cab": -.55, "w": 1.0, "L": [76, 46, 12, 16], "R": [76, 46, 12, 16]},
	"coletazo": {"inc": .24, "baj": 0.05, "cab": -.24, "roll": .08, "ancho": 1.8, "w": 1.0, "L": [56, 10, 62, 96], "R": [56, 10, 62, 96]},
	"leon": {"jor": -.12, "inc": -0.1, "giro": .16, "roll": .06, "w": 1.0, "L": [-8, 54, 42, 74], "R": [-8, 54, 42, 74]},
	"ruleta": {"inc": .16, "w": 1.0, "L": [74, 4, 10, 94], "R": [-12, 50, 24, 80]},
	"rey": {"inc": -0.34, "w": 1.0, "L": [0, 30, 10, 62], "R": [0, 30, 10, 62]},
	"perro": {"inc": .42, "jor": .12, "baj": 0.075, "cab": -.52, "w": 1.0, "L": [66, 46, 22, 22], "R": [66, 46, 22, 22]},
	"toro": {"inc": .42, "cab": .08, "ancho": 1.35, "roll": .05, "w": 1.0, "L": [4, 42, 40, 58], "R": [4, 42, 40, 58]},
	"muralla": {"inc": -0.28, "roll": .24, "giro": .18, "ancho": 1.8, "cad": .92, "w": 1.0, "L": [2, 24, 32, 24], "R": [2, 24, 32, 24]},
	"gigante": {"inc": -.18, "jor": .10, "cab": -.16, "roll": .12, "w": 1.0, "L": [8, 36, 32, 72], "R": [8, 36, 32, 72]},
	"yeti": {"inc": -0.06, "roll": .16, "reb": .022, "w": 1.0, "L": [16, 26, 68, 46], "R": [16, 26, 68, 46]},
	"sangre": {"inc": .24, "jor": .12, "cab": -.16, "giro": .24, "w": 1.0, "L": [8, 46, 46, 74], "R": [8, 46, 46, 74]},
	"cazador": {"inc": -0.1, "cojo": .085, "w": 1.0, "L": [2, 24, 30, 40], "R": [-6, 48, 26, 72]},
	"remiendo": {"inc": 0, "rolf": .16, "cojo": .045, "cabr": -.20, "w": 1.0, "L": [6, 9, 10, 8], "R": [4, 44, 32, 62]},
	"pausa": {"inc": -0.05, "cab": -.34, "cad": .88, "roll": .07, "w": 1.0, "L": [0, 18, 24, 46], "R": [0, 18, 24, 46]},
	"momia": {"cabr": .15, "caro": .07},   # su carrera elástica no se toca; solo la cabeza
}
# v358: al usuario no le gustaron estos ajustes sobre la carrera del grupo; se apagan. Cada titán va a tener su carrera propia (ciclo.py)
const ON := false
static func de(id: String) -> Dictionary: return E.get(id, {}) if ON else {}
