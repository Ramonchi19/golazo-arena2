class_name Carrera
extends RefCounted
# Carrera hecha por código (v308): ciclo de correr generado hueso por hueso, con un estilo distinto para cada titán.
# Las piernas, brazos y torso se ponen en ángulos absolutos del cuerpo (no dependen de la pose de reposo del modelo),
# la cadera sube y baja con cada paso (fase de vuelo marcada) y la velocidad se calcula para que el pie de apoyo no patine.

# ciclo de una pierna (u = 0 pisa, .3 despega, .3–.5 vuelo, .5–1 la pierna va por el aire hacia adelante). Grados.
const K_MUSLO := [[0.0, 28.0], [.15, 4.0], [.3, -34.0], [.45, -20.0], [.6, 30.0], [.75, 58.0], [.9, 44.0]]
const K_RODILLA := [[0.0, 16.0], [.15, 40.0], [.3, 12.0], [.45, 78.0], [.6, 115.0], [.75, 82.0], [.9, 26.0]]
const K_TOBILLO := [[0.0, -6.0], [.15, 4.0], [.3, 42.0], [.45, 32.0], [.6, 10.0], [.75, -6.0], [.9, -14.0]]

# estilos de ejemplo (el resto de los titanes tendría el suyo)
const ESTILOS := {
	# pesado, bajo y ancho, brazos colgando por fuera, pisotones
	"muralla": {"hz": 1.3, "inclina": 50.0, "muslo_k": .85, "muslo_ofs": 10.0, "rodilla_k": .9, "rodilla_ofs": 18.0, "pierna_abre": 10.0,
		"brazo_abre": 30.0, "brazo_c": 0.0, "brazo_amp": 38.0, "codo": 25.0, "codo_var": 10.0, "rebote": .07, "giro": 14.0, "cabeza": -20.0, "baja": .0},
	# zancada larga y exagerada, rodilla muy alta, brazos doblados con mucho recorrido
	"leon": {"hz": 1.45, "inclina": 38.0, "muslo_k": 1.18, "muslo_ofs": 2.0, "rodilla_k": 1.12, "rodilla_ofs": 0.0, "pierna_abre": 4.0,
		"brazo_abre": 12.0, "brazo_c": -6.0, "brazo_amp": 50.0, "codo": 72.0, "codo_var": 8.0, "rebote": .1, "giro": 18.0, "cabeza": -14.0, "baja": .0},
}

var t: Titan
var sk: Skeleton3D
var S: Dictionary
var order: Array[int] = []
var par := PackedInt32Array()
var lrest: Array[Transform3D] = []
var M := Basis()          # cuerpo -> esqueleto (direcciones)
var upm := 1.0            # unidades del esqueleto por metro
var B := {}               # huesos por nombre
var ofs_y := 0.0          # ajuste de altura de la cadera (m), calibrado
var velocidad := 6.0      # m/s para que el pie no patine, calibrado
var rest_dir := {}        # dirección de reposo de cada hueso (hacia su hijo), en el cuerpo

func _init(tt: Titan, st: Dictionary) -> void:
	t = tt; sk = tt.skel; S = st
	var n := sk.get_bone_count()
	var dep := []
	for b in n:
		par.append(sk.get_bone_parent(b)); lrest.append(sk.get_bone_rest(b)); B[sk.get_bone_name(b)] = b
	for b in n:
		var d := 0; var q := par[b]
		while q >= 0: d += 1; q = par[q]
		dep.append([d, b])
	dep.sort()
	for e in dep: order.append(e[1])
	# esqueleto respecto al titán
	var rel := Transform3D(); var nd: Node = sk
	while nd != null and nd != t:
		if nd is Node3D: rel = (nd as Node3D).transform * rel
		nd = nd.get_parent()
	upm = 1.0 / rel.basis.x.length()
	M = rel.basis.orthonormalized().inverse()

func _h(n: String) -> int: return B.get(n, -1)
func _rc(axis_c: Vector3, deg: float) -> Basis: return Basis((M * axis_c).normalized(), deg_to_rad(deg))
func _dir_c(d: Vector3) -> Vector3: return (M * d).normalized()

static func kf(keys: Array, u: float) -> float:
	u = fposmod(u, 1.0); var n := keys.size(); var i := n - 1
	for j in n:
		if float(keys[j][0]) > u: i = j - 1; break
	if i < 0: i = n - 1
	var i0 := (i - 1 + n) % n; var i2 := (i + 1) % n; var i3 := (i + 2) % n
	var u1: float = keys[i][0]; var u2: float = keys[i2][0]
	if u2 <= u1: u2 += 1.0
	var uu := u if u >= u1 else u + 1.0
	var x := (uu - u1) / (u2 - u1)
	var p0: float = keys[i0][1]; var p1: float = keys[i][1]; var p2: float = keys[i2][1]; var p3: float = keys[i3][1]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * x + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * x * x + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * x * x * x)

const P := Vector3(-1, 0, 0)   # eje "hacia adelante" (rota lo que cuelga hacia el frente)
const F := Vector3(0, 0, 1)
const U := Vector3(0, 1, 0)

# objetivo de cada hueso para la fase ph (0..1)
func _objetivos(ph: float, rebote := true) -> Dictionary:
	var o := {}
	for lado in [1, -1]:   # 1 = izquierda (+X)
		var u: float = ph if lado == 1 else ph + .5
		var nm := "Left" if lado == 1 else "Right"
		var th: float = kf(K_MUSLO, u) * S.muslo_k + S.muslo_ofs
		var kn: float = kf(K_RODILLA, u) * S.rodilla_k + S.rodilla_ofs
		var an: float = kf(K_TOBILLO, u)
		var ab: float = S.pierna_abre * lado
		var abd := Basis(F, deg_to_rad(ab))
		o[nm + "UpLeg"] = ["dir", abd * Basis(P, deg_to_rad(th)) * -U, nm + "Leg"]
		o[nm + "Leg"] = ["dir", abd * Basis(P, deg_to_rad(th - kn)) * -U, nm + "Foot"]
		o[nm + "Foot"] = ["dir", Basis(F, deg_to_rad(ab * .5)) * Basis(P, deg_to_rad(-an)) * rest_dir.get(nm + "Foot", F), nm + "ToeBase"]
		# brazo contrario a la pierna: el izquierdo va adelante cuando la pierna derecha va adelante (ph = .25)
		var ca: float = cos(TAU * (ph - (.25 if lado == 1 else .75)))
		var sw: float = S.brazo_c + S.brazo_amp * ca
		var cd: float = S.codo + S.codo_var * maxf(0.0, ca)
		var aab := Basis(F, deg_to_rad(S.brazo_abre * lado))
		o[nm + "Arm"] = ["dir", Basis(P, deg_to_rad(sw)) * aab * -U, nm + "ForeArm"]
		o[nm + "ForeArm"] = ["dir", Basis(P, deg_to_rad(sw + cd)) * Basis(F, deg_to_rad(S.brazo_abre * lado * .5)) * -U, nm + "Hand"]
	var gi: float = S.giro * cos(TAU * (ph - .75))   # la cadera gira hacia la pierna que va adelante; los hombros al revés
	o["Hips"] = ["rot", Basis(U, deg_to_rad(-gi)) * Basis(P, deg_to_rad(-S.inclina * .5))]
	o["Spine01"] = ["rot", Basis(U, deg_to_rad(gi * 1.2)) * Basis(P, deg_to_rad(-S.inclina * .3))]
	o["Spine02"] = ["rot", Basis(U, deg_to_rad(gi * .9)) * Basis(P, deg_to_rad(-S.inclina * .2))]
	o["Head"] = ["abs", Basis(P, deg_to_rad(S.cabeza))]   # la cabeza mira al frente aunque el cuerpo se incline
	var y: float = ofs_y - S.baja
	if rebote: y += S.rebote * cos(2.0 * TAU * (ph - .4))
	o["_y"] = y
	return o

func pose(ph: float, rebote := true) -> void:
	var o := _objetivos(ph, rebote)
	var G := {}
	for b in order:
		var g: Transform3D = (G[par[b]] if par[b] >= 0 else Transform3D()) * lrest[b]
		var nm := sk.get_bone_name(b)
		if nm == "Hips": g.origin += _dir_c(U) * float(o["_y"]) * upm
		if o.has(nm):
			var e: Array = o[nm]
			if e[0] == "rot":
				var rb: Basis = e[1]; g.basis = (M * rb * M.inverse()) * g.basis
			elif e[0] == "abs":
				var rb2: Basis = e[1]; g.basis = (M * rb2 * M.inverse()) * sk.get_bone_global_rest(b).basis
			else:
				var ch := _h(e[2])
				if ch >= 0:
					var cur := (g.basis * lrest[ch].origin).normalized(); var des := _dir_c(e[1])
					if cur.length() > .5: g.basis = Basis(Quaternion(cur, des)) * g.basis
		G[b] = g
		var loc: Transform3D = (G[par[b]].affine_inverse() if par[b] >= 0 else Transform3D()) * g
		sk.set_bone_pose_rotation(b, loc.basis.get_rotation_quaternion())
		if nm == "Hips": sk.set_bone_pose_position(b, loc.origin)
		else: sk.set_bone_pose_position(b, lrest[b].origin)

# punto del pie en el cuerpo (m), promedio del tobillo y la punta
func _pie(nm: String) -> Vector3:
	sk.force_update_all_bone_transforms()
	var a := sk.get_bone_global_pose(_h(nm + "Foot")).origin; var b2 := sk.get_bone_global_pose(_h(nm + "ToeBase")).origin
	return M.inverse() * ((a + b2) * .5) / upm

func calibrar() -> void:
	# dirección de reposo del pie (tobillo -> punta), en el cuerpo
	for nm in ["Left", "Right"]:
		var a := sk.get_bone_global_rest(_h(nm + "Foot")).origin; var b2 := sk.get_bone_global_rest(_h(nm + "ToeBase")).origin
		rest_dir[nm + "Foot"] = (M.inverse() * (b2 - a)).normalized()
	# altura: en el apoyo el pie toca el piso; velocidad: lo que el pie de apoyo va hacia atrás
	ofs_y = 0.0
	var ys := []; var zs := []
	for k in 21:
		var u := .02 + .24 * k / 20.0
		pose(u, false); var p := _pie("Left")
		ys.append(minf(p.y, (M.inverse() * sk.get_bone_global_pose(_h("LeftToeBase")).origin / upm).y)); zs.append([u, p.z])
	var ym := 0.0
	for y in ys: ym += y
	ofs_y = -ym / ys.size() + .03
	velocidad = -(float(zs[-1][1]) - float(zs[0][1])) / (float(zs[-1][0]) - float(zs[0][0])) * float(S.hz)
