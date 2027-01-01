# Portero nuevo (port de assets/gk2.js de la web, v238):
# - pasos mezclados según hacia dónde se mueve (de lado / al frente / atrás) mirando al balón
# - atajadas encadenadas: la animación arranca para que manos/pie/puño lleguen justo con el balón (tiempos de contacto medidos)
# - lo que avanza y gira la cadera en las atajadas se saca de la animación y se aplica al cuerpo (no patina ni da vueltas solo)
# La pose se arma a mano (Godot no mezcla más de 2 animaciones con un AnimationPlayer).
class_name GK2
extends RefCounted

const ACT := ["gk_estrella", "gk_recoge", "gk_dive_l", "gk_getup_ball", "gk_catch_jump", "gk_scoop", "gk_throw", "gk_roll", "gk_punch1", "gk_miss", "gk_dropkick", "gk_block_l", "gk_slap_high"]
const K := {
	"dive": {"n": "gk_dive_l", "from": .9, "to": 2.3, "ts": 2.5, "key": 1.45}, "diveEnd": {"n": "gk_dive_l", "from": 2.3, "to": 2.8, "ts": 2.8}, "getup": {"n": "gk_getup_ball", "from": .5, "to": 2.9, "ts": 3.3, "drift": 1},
	"pie": {"n": "gk_estrella", "from": .3, "to": 1.15, "ts": 2.3, "key": .95}, "pieEnd": {"n": "gk_estrella", "from": 2.55, "to": 3.3, "ts": 2.4},
	"puno": {"n": "gk_punch1", "from": .85, "to": 2.5, "ts": 2.4, "key": 1.38},
	"slap": {"n": "gk_slap_high", "from": 1.25, "to": 2.75, "ts": 2.3, "key": 2.067},
	"alta": {"n": "gk_catch_jump", "from": 1.2, "to": 2.7, "ts": 2.3, "key": 1.95},
	"pecho": {"n": "gk_recoge", "from": 2.75, "to": 3.32, "ts": 1.9, "key": 3.1},
	"recoge": {"n": "gk_recoge", "from": .3, "to": 3.6, "ts": 2.4, "key": 1.55, "drift": 1},
	"achique": {"n": "gk_recoge", "from": .3, "to": 3.6, "ts": 2.7, "key": 1.55, "drift": 1},
	"agarra": {"n": "gk_recoge", "from": 1.3, "to": 3.6, "ts": 2.6},
	"throw": {"n": "gk_throw", "from": .8, "to": 3.0, "ts": 2.4, "key": 2.0, "drift": 1}, "roll": {"n": "gk_roll", "from": .6, "to": 3.1, "ts": 2.3, "key": 1.78, "drift": 1},
	"kick": {"n": "gk_dropkick", "from": 1.45, "to": 2.9, "ts": 2.2, "key": 2.03, "drift": 1},
	"block": {"n": "gk_block_l", "from": .35, "to": 2.2, "ts": 2.7, "key": 1.07},
	"miss": {"n": "gk_miss", "from": .5, "to": 3.4, "ts": 2.0}}
const KP := {   # v386: hechos por pisadas, siempre viendo a donde va el balón (tools/claude/caida/porte.py)
	"throw": {"n": "pk_saque", "from": 0.0, "to": 1.13, "ts": 1.0, "key": .54, "drift": 1}, "roll": {"n": "pk_rueda", "from": 0.0, "to": 1.0, "ts": 1.0, "key": .46, "drift": 1}, "kick": {"n": "pk_despeje", "from": 0.0, "to": .96, "ts": 1.0, "key": .38, "drift": 1}}
func _kp(k: String) -> Dictionary: return KP[k] if A.has(KP[k].n) else K[k]
const REL := {"mano": .54, "corto": .46, "largo": .54}
const VMAXL := 5.2; const VMAXF := 4.2
const RM := ["pr_paso", "pr_trote", "pr_carrera"]; const RV := [1.3, 2.9, 5.4]   # v392: reversa propia (tools/claude/caida/reversa_gk.py)
const LOOPS := ["gk_base", "gk_lado", "gk_lado_l", "gk_frente", "atras", "run"]

var t: Titan; var sk: Skeleton3D; var sim
var A := {}; var TR := {}; var CV := {}
var w := {"gk_base": 1.0, "gk_lado": 0.0, "gk_lado_l": 0.0, "gk_frente": 0.0, "atras": 0.0, "run": 0.0}
var lt := {"gk_base": 0.0, "gk_lado": 0.0, "gk_lado_l": 0.0, "gk_frente": 0.0, "atras": 0.0, "run": 0.0}
var ts := {"gk_base": 1.0, "gk_lado": 1.0, "gk_lado_l": 1.0, "gk_frente": 1.0, "atras": 1.0, "run": 1.0}
var seq = null; var hold = null; var ev := {}
var off := {"x": 0.0, "z": 0.0, "y": 0.0}
var cae_cb := Callable()
var pw := 0.0; var pf := 0.0; var ptr := 0.0   # v389: paso con el balón: cuánto, en qué parte de la zancada, camina 0 / trota 1
var face := 0.0; var on := false; var u := .01; var hips := -1

func _init(titan: Titan, s) -> void:
	t = titan; sk = t.skel; sim = s; hips = t.hips
	u = t.hips_rest.y * (t.global_transform.affine_inverse() * sk.global_transform).basis.get_scale().y / 100.0   # v394: con la escala real del esqueleto (el Gigante trae una en medio y salía volando 15 m)
	var lib := t.ap.get_animation_library("")
	var get_a := func(n): return lib.get_animation(n) if lib.has_animation(n) else null
	for n in ["gk_base", "gk_lado", "gk_frente"]: A[n] = get_a.call(n)
	A["gk_lado_l"] = Titan._mirror(A["gk_lado"]) if A["gk_lado"] else null
	A["atras"] = A["gk_frente"]
	A["run"] = get_a.call("sprint")
	for n in ACT:
		var a = get_a.call(n)
		if not a: continue
		A[n] = a; A[n + "_m"] = Titan._mirror(a)
		CV[n] = _rootify(A[n]); CV[n + "_m"] = _rootify(A[n + "_m"])
	_carga_pz()
	for n in A:
		if A[n]: TR[n] = _tracks(A[n])

# v384: lances con física calculados aparte (tools/claude/caida/lanzada.py): salto, caída y levantada seguidos, con el balón simulado
var PZ := {}   # nombre -> {tc, caer, piso, bola, mano}
func _carga_pz() -> void:
	var f := "res://anims/portero/%s.res" % t.id
	if not ResourceLoader.exists(f): return
	var lib: AnimationLibrary = load(f); var sp := ""; var k := 1.0 / t._kcad()
	for i in A["gk_base"].get_track_count():
		if String(A["gk_base"].track_get_path(i)).ends_with(":Hips"): sp = String(A["gk_base"].track_get_path(i)).get_slice(":", 0)
	for n in lib.get_animation_list():
		var a := lib.get_animation(n).duplicate(true) as Animation
		for q in a.get_track_count():
			a.track_set_path(q, NodePath(sp + ":" + String(a.track_get_path(q)).trim_prefix(":")))
			if a.track_get_type(q) == Animation.TYPE_POSITION_3D:
				for i in a.track_get_key_count(q): a.track_set_key_value(q, i, (a.track_get_key_value(q, i) as Vector3) * k)
		var B: PackedVector3Array = a.get_meta("bola"); var Bm := PackedVector3Array()
		for v in B: Bm.append(Vector3(-v.x, v.y, v.z))
		A[n] = a; A[n + "_m"] = Titan._mirror(a)
		if B.size() > 0: PZ[n] = {"tc": a.get_meta("tc"), "caer": a.get_meta("caer"), "piso": a.get_meta("piso"), "tj": a.get_meta("tj", 0.0), "bola": B, "mano": a.get_meta("mano")}
		if B.size() > 0: PZ[n + "_m"] = PZ[n].duplicate(); PZ[n + "_m"].bola = Bm
		for m in [n, n + "_m"]:
			CV[m] = _rootify(A[m]); CV[m].yt = []; CV[m].y = []   # el rumbo ya viene resuelto: siempre termina viendo a la cancha
# v388: el clip sale del lance que escogió el juego (distancia, altura, si está tirado) y ya no de un volado
func _pz_nombre(p, sd: String, tipo: String) -> String:
	var y: float = p.hitY if p.hitT > 0 else (p.diveH if p.diveH else 1.0)
	var alt := "raso" if y < .9 else ("medio" if y < 2.0 else "alto"); var m := "_m" if sd == "r" else ""
	var L: String = p.lance if p.lance else "vuelo"
	if L != "vuelo" and A.has("pz_%s_%s_a1" % [L, alt]): return "pz_%s_%s_%s1%s" % [L, alt, "d" if tipo == "d" else "a", m]
	var v := (1 if y < .45 else 2) if alt == "raso" else ((1 if y < 1.45 else 2) if alt == "medio" else (1 if y < 2.4 else 2))
	return "pz_%s_%s%d%s" % [alt, "a" if tipo == "u" and y < .9 else tipo, v, m]
# el mismo lance con otro final: a = la atrapa, d = la desvía, u = a una mano
func _pz_tipo(n: String, tipo: String) -> String:
	var m := n.trim_suffix("_m"); return m.substr(0, m.length() - 2) + tipo + m.right(1) + ("_m" if n.ends_with("_m") else "")
# pistas de cada hueso: [hueso, pista, tipo]
func _tracks(a: Animation) -> Array:
	var r := []
	for i in a.get_track_count():
		var bn := String(a.track_get_path(i)).get_slice(":", 1); var b := sk.find_bone(bn)
		if b < 0: continue
		var ty := a.track_get_type(i)
		if ty == Animation.TYPE_ROTATION_3D: r.append([b, i, 0])
		elif ty == Animation.TYPE_POSITION_3D and b == hips: r.append([b, i, 1])
	return r
# saca de la cadera lo que avanza (x, z en cm) y lo que gira (y)
func _rootify(a: Animation) -> Dictionary:
	var cv := {"t": [], "x": [], "z": [], "yt": [], "y": []}
	var pt := -1; var rt := -1
	for i in a.get_track_count():
		if String(a.track_get_path(i)).get_slice(":", 1) == "Hips":
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D: pt = i
			elif a.track_get_type(i) == Animation.TYPE_ROTATION_3D: rt = i
	if pt >= 0:
		var v0: Vector3 = a.track_get_key_value(pt, 0)
		for k in a.track_get_key_count(pt):
			var v: Vector3 = a.track_get_key_value(pt, k); cv.t.append(a.track_get_key_time(pt, k)); cv.x.append(v.x - v0.x); cv.z.append(v.z - v0.z)
		cv["x0"] = v0.x; cv["z0"] = v0.z
	if rt >= 0:
		var y0 = null; var prev := 0.0
		for k in a.track_get_key_count(rt):
			var q: Quaternion = a.track_get_key_value(rt, k); var f: Vector3 = q * Vector3(0, 0, 1); var y := atan2(f.x, f.z)
			if y0 == null: y0 = y
			var d: float = y - y0
			while d - prev > PI: d -= 2 * PI
			while d - prev < -PI: d += 2 * PI
			prev = d; cv.yt.append(a.track_get_key_time(rt, k)); cv.y.append(d)
	return cv
static func _at(T: Array, V: Array, x: float) -> float:
	if T.is_empty(): return 0.0
	if x <= T[0]: return V[0]
	for i in range(1, T.size()):
		if x <= T[i]: return lerpf(V[i - 1], V[i], (x - T[i - 1]) / maxf(1e-6, T[i] - T[i - 1]))
	return V[V.size() - 1]
func _cv(n: String, x: float) -> Vector2:
	var c = CV.get(n)
	if not c: return Vector2.ZERO
	return Vector2(_at(c.t, c.x, x), _at(c.t, c.z, x))
func _yaw(n: String, x: float) -> float:
	var c = CV.get(n)
	if not c: return 0.0
	return _at(c.yt, c.y, x)

# pose de una animación en un tiempo: {hueso: Quaternion}, y altura de cadera (cm)
func _pose(n: String, x: float) -> Array:
	var a: Animation = A[n]; var q := {}; var hy := 90.0
	if n == "atras": x = a.length - fposmod(x, a.length)
	var yaw := _yaw(n, x) if CV.has(n) else 0.0
	for tr in TR[n]:
		if tr[2] == 0:
			var r: Quaternion = a.rotation_track_interpolate(tr[1], x)
			if tr[0] == hips and yaw != 0.0: r = Quaternion(Vector3.UP, -yaw) * r
			q[tr[0]] = r
		else: hy = (a.position_track_interpolate(tr[1], x) as Vector3).y
	return [q, hy]
static func _mix(acc: Array, p: Array, wt: float) -> void:
	# acc = [{hueso: [Quaternion, peso]}, [altura*peso, peso]]
	if wt <= 1e-4: return
	for b in p[0]:
		var e = acc[0].get(b)
		if e == null: acc[0][b] = [p[0][b], wt]
		else:
			var tw: float = e[1] + wt; e[0] = (e[0] as Quaternion).slerp(p[0][b], wt / tw); e[1] = tw
	acc[1][0] += p[1] * wt; acc[1][1] += wt

# ---------- secuencias ----------
func _step(spec: Dictionary, o := {}) -> Dictionary:
	var s := spec.duplicate(); s.merge(o, true); return s
func _mir(spec: Dictionary, sd: String) -> Dictionary: return _step(spec, {"n": spec.n + ("_m" if sd == "r" else "")})
func _begin(p, kind: String, steps: Array, lead) -> void:
	if hold and pw > .3: hold = {"n": "pk_trota" if ptr > .5 else "pk_camina", "time": pf * A["pk_trota" if ptr > .5 else "pk_camina"].length}   # si venía caminando, el saque sale de ese paso
	var s0: Dictionary = steps[0]; var wait := 0.0
	if s0.has("key") and lead != null:
		var need: float = (s0.key - s0.from) / s0.ts
		if lead > need: wait = lead - need
		else: s0.from = maxf(s0.from, s0.key - lead * s0.ts * 1.7)   # v383: con poco tiempo va más rápido, no se brinca el impulso
	var de = null; var w1 := 1.0 if hold else 0.0   # v383: si interrumpe otra acción sale de esa pose, sin pasar por la de parado
	if seq:
		if seq.n != "" and seq.w > .2: de = {"n": seq.n, "time": seq.time}; w1 = seq.w; wait = 0.0; hold = null
		_end(p, true)
	seq = {"kind": kind, "steps": steps, "i": -1, "n": "", "time": 0.0, "prev": null, "xf": 1.0, "w": w1, "de": de, "wait": wait, "bx": 0.0, "bz": 0.0, "by": 0.0, "ending": false, "followed": false, "sd": "l", "sx": 0.0, "sz": 0.0, "C": null, "toco": false}
	if p.hitT > 0: seq.C = Vector3(p.hitX, p.hitY, p.hitZ)
	if wait <= 0: _next(p)
func _next(p) -> void:
	var Q = seq
	if Q.i >= 0 and Q.n != "":
		var st: Dictionary = Q.steps[Q.i]
		if CV.has(st.n):
			var d := _cv(st.n, st.to) - _cv(st.n, st.from)
			if st.get("drift"): var r := _rot(d.x, d.y, Q.by); Q.bx += r.x; Q.bz += r.y
			Q.by += _yaw(st.n, st.to) - _yaw(st.n, st.from)
	Q.i += 1
	if Q.i >= Q.steps.size(): Q.ending = true; return
	var st2: Dictionary = Q.steps[Q.i]
	if not A.get(st2.n): Q.ending = true; return
	if Q.n != "" and Q.n != st2.n: Q.prev = {"n": Q.n, "time": Q.time}
	elif Q.i == 0 and Q.de: Q.prev = Q.de
	elif Q.i == 0 and hold: Q.prev = hold.duplicate(); hold = null
	else: Q.prev = null
	Q.xf = 0.0 if Q.prev else 1.0; Q.n = st2.n; Q.time = st2.from
func _rot(dx: float, dz: float, by: float) -> Vector2:
	var y := face + by; var c := cos(y); var s := sin(y)
	return Vector2((dx * c + dz * s) * u, (-dx * s + dz * c) * u)
func _end(p, interrupt: bool) -> void:
	var Q = seq
	if not Q: return
	if (not interrupt or Q.kind in ["dive", "contra", "gol"]) and absf(off.x) + absf(off.z) > .01: p.x += off.x; p.z += off.z; off.x = 0.0; off.z = 0.0
	if Q.n != "" and sim.ball.gk == p and not interrupt: hold = {"n": "pk_espera", "time": 0.0, "de": {"n": Q.n, "time": Q.time}, "xf": 0.0} if A.has("pk_espera") else {"n": Q.n, "time": Q.time}
	seq = null
func _side(p, dz: float, dx := 0.0) -> String: return "r" if -cos(p.face) * dx + sin(p.face) * dz > 0 else "l"
var quieto := 0.0
const TRISTE := ["cabeza", "arrodillado", "sentado", "enojado"]
func _gol(p) -> bool: return p.react is String and p.react in TRISTE and A.has("gv_cabeza")
var _ult := {}   # la pose tal como se vio en el cuadro anterior, ya con las manos en el balón
func _golpazo(p) -> void:   # v394: el súper tiro lo tumba: sale de la pose en que le pegó y desde ahí manda la física
	var k: String = p.golpazo; var n := "pg_" + k; var fuera := k in ["rollo", "tronco", "plancha"]
	var sd: String = seq.sd if fuera and seq and seq.kind == "dive" else (_side(p, float(p.hitZ) - float(p.z)) if fuera or k == "trompo" else ("l" if randi() % 2 else "r"))
	if sd == "r": n += "_m"
	_begin(p, "dive", [{"n": n, "from": 0.0, "to": A[n].length, "ts": 1.12, "key": 0.0, "fis": true}], null)
	seq.prev = null; seq.xf = 1.0; seq.w = 1.0
	if not _ult.is_empty(): seq["cap"] = _ult.duplicate(true); seq["capt"] = 0.0; t._su_n = [0, 0]
	seq.sd = sd; seq.followed = true; seq.toco = true; seq.fijo = 1; seq.C = Vector3(p.hitX, p.hitY, p.hitZ)
	var d: float = sim.dirOf(p.team); var gx: float = -d * Sim.L; var hay: float = (p.x - gx) * d - .25; var mx := .01; var poste: float = absf(p.z)   # no atraviesa la red ni el poste: se acorta el vuelo
	if poste > Sim.GW - .9 and poste < Sim.GW + 1.3: hay -= 1.1
	for z in CV[n].z: mx = maxf(mx, -float(z) * u)
	seq["corta"] = clampf(maxf(hay, .5) / mx, .15, 1.0)
func _events(p) -> void:
	var E := ev; var held: bool = sim.ball.gk == p
	if int(sim.or0(p.golpN)) != int(E.get("gn", 0)):
		E.gn = int(sim.or0(p.golpN))
		if A.has("pg_" + str(p.golpazo)): _golpazo(p); return
	if sim.or0(p.contraT) > 0 and not E.get("co") and A.has("gv_contra"):
		E.co = 1; var sc := "r" if sin(face) * float(p.diveDir) > 0 else "l"; var nc: String = "gv_contra" + ("_m" if sc == "r" else ""); _begin(p, "contra", [{"n": nc, "from": 0.0, "to": A[nc].length, "ts": .9, "drift": 1}], null); return
	if not (sim.or0(p.contraT) > 0):
		E.co = 0
		if seq and seq.kind == "contra" and seq.time > 1.95 and sim.pause <= 0: seq.ending = true
	if _gol(p):   # le metieron gol: manos a la cabeza, o se hinca y golpea el aire
		if seq and seq.kind == "contra": E.go = 1   # el contrapié ya es su reacción
		if not E.get("go") and (not seq or seq.ending or (seq.kind == "dive" and seq.n != "" and float(seq.time) > A[seq.n].length - .38)):
			E.go = 1; _begin(p, "gol", [{"n": "gv_cabeza", "from": 0.0, "to": A["gv_cabeza"].length, "ts": 1.0, "drift": 1}], null)
		return
	E.go = 0
	if seq and seq.kind == "gol" and not seq.ending: seq.ending = true; seq.w = 0.0; quieto = 0.0   # ya se va a sacar del centro
	if p.dive > 0 and not E.get("dive"):
		E.dive = 1; var sd := _side(p, p.diveDir if p.diveDir else 1.0); var arr := maxf(.05, p.diveArrive if p.diveArrive else .12)
		if seq and seq.kind == "dive" and seq.i > 0 and arr < .16: return   # v383: apenas se está parando y ya le pegó: sigue levantándose, no se avienta tarde
		var vb := Vector3(sim.ball.vx, sim.ball.vy, sim.ball.vz).length()   # v385: los fuertes los para a una mano
		var pz := _pz_nombre(p, sd, "u" if sim.ball.super or ((vb >= Sim.GK_UNA or float(p.needT if p.needT else 0.0) > 2.75) and vb < float(sim.gkP(p).catchV)) else ("a" if vb < float(sim.gkP(p).catchV) else "d"))
		if p.plan == "tapa" and A.has("pz_tapa_a1"): pz = "pz_tapa_a%d" % (1 + randi() % 2)
		if A.has(pz):
			_begin(p, "dive", [{"n": pz, "from": float(PZ[pz].tc) * .4 if p.suelo and not (p.lance in ["hinca", "piso"]) else 0.0, "to": A[pz].length, "ts": 1.15, "key": PZ[pz].tc, "fis": true}], arr); if seq: seq.sd = sd; seq.followed = true
			return
		_begin(p, "dive", [_mir(K.dive, sd)], arr); if seq: seq.sd = sd
		return
	if not (p.dive > 0): E.dive = 0
	if p.smother > 0 and not E.get("sm"): E.sm = 1; _begin(p, "achique", [_step(K.achique)], .22); return
	if not (p.smother > 0): E.sm = 0
	if p.swipeT > 0 and not E.get("sw"):
		E.sw = 1; var sd2 := _side(p, p.swipeTgt.z - p.z, p.swipeTgt.x - p.x) if p.swipeTgt else "l"; _begin(p, "swipe", [_mir(K.block, sd2)], maxf(.05, p.swipeHit if p.swipeHit else .25)); return
	if not (p.swipeT > 0): E.sw = 0
	if p.clearT > 0 and not E.get("cl"): E.cl = 1; _begin(p, "despeje", [_step(_kp("kick"))], p.clearT); return
	if not (p.clearT > 0): E.cl = 0
	if p.prepT > 0 and not E.get("pr"):
		E.pr = 1; var k: String = p.prepKind if p.prepKind else "puno"; var sd3 := _side(p, p.prepZ if p.prepZ else 1.0); var lead := maxf(.04, p.prepT)
		var ps := "pz_paso_%s_a1%s" % ["raso" if float(p.hitY) < .9 else ("medio" if float(p.hitY) < 2.0 else "alto"), "_m" if sd3 == "r" else ""]
		if sim.ball.super and A.has(ps):   # v394: un súper tiro al centro lo recibe con las dos manos, no de puño
			_begin(p, "dive", [{"n": ps, "from": 0.0, "to": A[ps].length, "ts": 1.15, "key": PZ[ps].tc, "fis": true}], lead); seq.sd = sd3; seq.followed = true; return
		if k == "pie": _begin(p, "pie", [_mir(K.pie, sd3), _mir(K.pieEnd, sd3)], lead)
		elif k == "recoge": _begin(p, "recoge", [_step(K.recoge)], lead)
		elif k == "pecho": _begin(p, "pecho", [_step(K.pecho)], lead)
		elif k == "alta": _begin(p, "alta", [_step(K.alta)], lead)
		elif k == "slap": _begin(p, "slap", [_mir(K.slap, sd3)], lead)
		else: _begin(p, "puno", [_step(K.puno)], lead)
		return
	if not (p.prepT > 0) and not p.alert: E.pr = 0
	if p.highT > 0 and not E.get("hi") and not held and not hold and not (seq and seq.kind in ["alta", "dive"]): E.hi = 1; _begin(p, "alta", [_step(K.alta)], .1); return
	if not (p.highT > 0): E.hi = 0
	if p.saveT > .6 and not E.get("sv") and str(p.saveKind) in ["puno", "pie", "slap"] and not (seq and seq.kind in ["puno", "pie", "slap", "dive"]):
		E.sv = 1; var sd4 := _side(p, p.saveZ if p.saveZ else 1.0); var kk: String = p.saveKind
		var spec := _mir(K.pie, sd4) if kk == "pie" else (_mir(K.slap, sd4) if kk == "slap" else _step(K.puno))
		spec.from = maxf(spec.from, spec.key - .06 * spec.ts); _begin(p, kk, [spec], null); return
	if not (p.saveT > .6): E.sv = 0
	if p.saveT > 0 and p.saveKind == "fallo" and not (p.dive > 0) and not E.get("mi") and (p.saveY if p.saveY else 0.0) > 1.6 and not seq: E.mi = 1; _begin(p, "miss", [_step(K.miss)], null); return
	if not (p.saveT > 0): E.mi = 0
	if p.distrib and not E.get("di"):
		E.di = 1; var ty: String = p.distrib.type; var spec2: Dictionary = _kp("throw") if ty == "mano" else (_kp("roll") if ty == "corto" else K.kick)
		var rel: float = REL.get(ty, .5) - p.distrib.get("t", 0.0); _begin(p, "saque", [_step(spec2)], maxf(.05, rel)); return
	if not p.distrib: E.di = 0
	if held and not E.get("hd"):
		E.hd = 1
		if not seq or not (seq.kind in ["dive", "recoge", "achique", "alta", "agarra", "pecho"]): _begin(p, "agarra", [_step(K.agarra)], null)
	if not held: E.hd = 0
func _dive_follow(p) -> void:
	var Q = seq
	if not Q or Q.kind != "dive" or Q.followed or Q.i != Q.steps.size() - 1: return
	var st: Dictionary = Q.steps[Q.i]
	if Q.time < st.key - .02: return
	Q.followed = true
	if sim.ball.gk == p: Q.steps.append(_step(K.getup))
	else: Q.steps.append(_step(K.diveEnd, {"n": K.diveEnd.n + ("_m" if Q.sd == "r" else "")})); Q.steps.append(_step(K.getup))
func _seq_step(p, dt: float) -> float:
	var Q = seq
	if Q.wait > 0:
		Q.wait -= dt
		if Q.wait <= 0: _next(p)
		else: return 0.0
	if not Q.ending and not Q.toco and dt > .004:   # el tiro se desvió o ya no viene: no se queda esperando el balón
		Q["hs"] = (float(Q.get("hs", 0.0)) + dt) if float(p.hitT) > 0 and is_equal_approx(float(p.hitT), float(Q.get("hp", -1.0))) else 0.0; Q["hp"] = p.hitT
		if Q.hs > .10 and Q.steps[Q.i].has("key"):
			if Q.time < float(Q.steps[Q.i].key) * .6 or String(Q.n).contains("paso"): Q.ending = true
			else: Q["solo"] = 1
	if not Q.ending and not Q.toco and Q.C != null and float(p.hitT) > 0.0 and String(Q.n).begins_with("pz_tapa"):   # v394: el balón suelto rueda y bota: lo va corrigiendo en vez de brincar al final
		var bl = sim.ball; Q.C = (Q.C as Vector3).lerp(Vector3(bl.x + bl.vx * p.hitT, maxf(Sim.BR, bl.y), bl.z + bl.vz * p.hitT), 1.0 - exp(-dt * 22.0))
	if not Q.ending:
		var st: Dictionary = Q.steps[Q.i]
		# v383: el momento de contacto de la animación cae justo cuando llega el balón (reloj del juego, no de la pantalla)
		if st.has("key") and Q.C != null and Q.time < st.key and p.hitT > 0 and not Q.has("solo"): Q.time = minf(st.key, Q.time + (st.key - Q.time) * dt / maxf(p.hitT + dt, dt))
		elif st.has("key") and Q.C != null and not Q.toco and p.saveT > 0:
			Q.time = maxf(Q.time, st.key); Q.toco = true; Q.C = Vector3(p.hitX, p.hitY, p.hitZ)
			if st.get("fis"): _pz_cambia(p, st)
		else: Q.time += dt * st.ts
		_dive_follow(p)
		if Q.time >= st.to - 1e-3:
			if Q.kind == "alta" and Q.steps.size() == 1 and sim.ball.gk == p: pass   # v387: pasa a la espera (agachado, cambiando el peso)   # v383: baja y se queda parado con el balón (antes quedaba agachado)
			if Q.i == Q.steps.size() - 1 and sim.ball.gk == p and not p.distrib: _end(p, false); return 1.0
			_next(p)
	Q.w = maxf(0, Q.w - dt / .2) if Q.ending else minf(1, Q.w + dt / .08); Q.xf = minf(1, Q.xf + dt / .09)
	if Q.prev and Q.xf >= 1: Q.prev = null
	var ox := 0.0; var oz := 0.0; var oy := 0.0
	if not Q.ending and Q.n != "":
		var st2: Dictionary = Q.steps[Q.i]
		if CV.has(st2.n):
			var d := _cv(st2.n, Q.time) - _cv(st2.n, st2.from)
			if st2.get("drift"): var r := _rot(d.x, d.y, Q.by); ox = r.x; oz = r.y
			oy = _yaw(st2.n, Q.time) - _yaw(st2.n, st2.from)
	off.x = Q.bx + ox + Q.sx; off.z = Q.bz + oz + Q.sz; off.y = Q.by + oy
	if not Q.ending and Q.toco and Q.steps[Q.i].get("fis"):   # tras el contacto el cuerpo de verdad avanza lo que dice la física (el juego lo sigue, no patina)
		var stf: Dictionary = Q.steps[Q.i]; var dv := _cv(stf.n, maxf(Q.time, stf.key)) - _cv(stf.n, stf.key); var rv := _rot(dv.x, dv.y * float(Q.get("corta", 1.0)), 0.0)
		off.x = Q.bx + rv.x + Q.sx; off.z = Q.bz + rv.y + Q.sz; off.y = 0.0
		p.x += off.x; p.z += off.z; Q.bx -= off.x; Q.bz -= off.z; off.x = 0.0; off.z = 0.0
	if not Q.ending and Q.kind == "dive" and Q.toco and sim.ball.gk != p and not (p.down > 0) and not (p.dive > 0) and Q.time > float(Q.steps[Q.i].key) + .3 and Q.steps[Q.i].get("fis"): Q.ending = true   # v388: ya está listo: suelta la levantada y se va con pasos a tapar
	if Q.ending and Q.toco and Q.steps[0].get("fis"): off.x = 0.0; off.z = 0.0   # v394: el cuerpo ya avanzó con la física; antes al terminar se regresaba de golpe a donde empezó
	if Q.toco and not Q.has("cayo") and not Q.ending and Q.steps[Q.i].get("fis") and PZ.has(Q.n) and Q.time >= float(PZ[Q.n].tc) + float(PZ[Q.n].caer):   # v388: el cuerpo toca el pasto
		Q.cayo = 1; var fc: float = {"corto": .65, "piso": .6, "hinca": .12, "paso": .3 if String(Q.n).contains("raso") else 0.0}.get(p.lance if p.lance else "vuelo", 1.0)
		if String(Q.n).begins_with("pg_"): fc = 1.2
		if fc > 0 and cae_cb.is_valid(): var ld := Vector3(cos(face), 0, -sin(face)) * (1.0 if Q.sd == "l" else -1.0); cae_cb.call(_gp("Hips") + ld * .5, ld, fc)
	if Q.ending and Q.w <= 0: _end(p, false); return 0.0
	if Q.ending and sim.ball.gk == p: _end(p, false); return 1.0
	return Q.w

# al contacto ya se sabe si la atrapó: sigue por la caída que toca (el salto es el mismo)
func _pz_cambia(p, st: Dictionary) -> void:
	var a: bool = sim.ball.gk == p; var n := String(st.n)
	var tp := n.trim_suffix("_m").right(2).left(1)
	if (tp == "d") == a:
		var m := _pz_tipo(n, "a" if a else "d")
		if A.has(m): seq.prev = {"n": n, "time": seq.time}; seq.xf = 0.0; st.n = m; st.to = A[m].length; st.key = PZ[m].tc; seq.n = m; seq.time = st.key
	if not a: st.ts = 1.5
# devuelve true si este cuadro lo dibuja el portero nuevo
var _px := Vector2(); var _lo := Vector2(); var _lt := 9.0; var _lp := Vector2(); var _cl := ""   # v391: acomodo suave del lugar al pasar de una jugada a otra
# v392: pisadas del portero. No repite una animación de pasos: levanta el pie que se quedó atrás, lo pone donde va a estar el cuerpo y ahí se
# queda clavado hasta que le toque otra vez. Sirve igual de reversa, de lado o en diagonal, y nunca patina ni cruza las piernas.
var F := []; var fw := 0.0; var fult := 1; var fvel := Vector2(); var fcad := 0.0; var fas := 0.0; var fB := Vector2()
func _pasos_ini() -> void:
	if t._ik.is_empty(): t._ik_init()
	for i in 2: F.append({"p": Vector2(), "de": Vector2(), "a": Vector2(), "t": 1.0, "T": .2, "y": .18, "b": Basis(), "h": Vector2(), "q": 9.0, "u0": 0.0, "z": 0.0})
	# de la guardia salen la separación de los pies, su altura y cómo se apoyan
	var g := _pose("gk_base", 0.0); var ant := {}
	for b in g[0]: ant[b] = sk.get_bone_pose_rotation(b); sk.set_bone_pose_rotation(b, g[0][b][0] if g[0][b] is Array else g[0][b])
	var hp := sk.get_bone_pose_position(hips); sk.set_bone_pose_position(hips, Vector3(t.hips_rest.x, g[1] * t.hips_rest.y / 100.0, t.hips_rest.z))
	for i in 2:
		var gp := sk.get_bone_global_pose(t._ik[i].f); var w3: Vector3 = t.to_local(sk.global_transform * gp.origin)
		F[i].h = Vector2(w3.x, w3.z); F[i].y = w3.y; F[i].b = gp.basis
	for b in ant: sk.set_bone_pose_rotation(b, ant[b])
	sk.set_bone_pose_position(hips, hp)
	var ym: float = minf(F[0].y, F[1].y); F[0].y = ym; F[1].y = ym
	var zm: float = (F[0].h.y + F[1].h.y) * .5; var an: float = clampf((F[0].h.x - F[1].h.x) * .5, .30, .46)
	for i in 2: F[i].h = Vector2(an * (1.0 if i == 0 else -1.0), lerpf(zm, F[i].h.y, .35))
# prueba: el paso lo manda un reloj (galope de lado, reversa o al frente, mezclados según el rumbo) y cada pie cae adelante de donde va el cuerpo
const GM := ["gm_lado", "gm_lado_m", "gm_atras", "gm_frente"]
var gw := [0.0, 0.0, 0.0, 0.0]; var gm := 0.0; var vw := 0.0; var vt := -1.0; var vdes := 0.0; var vlado := ""; var ven := Vector2()
func _amenaza(p) -> float:   # 0 a 1: qué tan cerca está de que le tiren
	var o = sim.ball.owner
	if not o or o.team == p.team or sim.pause > 0: return 0.0
	var d := Vector2(o.x - p.x, o.z - p.z); var l := d.length()
	if l > 19.0 or absf(o.x) < 8.0: return 0.0
	return 1.0 if o.charging or (o.queue and String(o.queue.get("fn", "")) == "shoot") else .8 * (1.0 - smoothstep(11.0, 15.0, l))
var gmarcha := false; var gms := 0.0; var gmv := 0.0   # gms = gm sin escalones; mezcla por rumbo, cuánto se mueve
func _reloj(sp: float, lx: float, lz: float, dt: float) -> void:
	var an := lz / maxf(sp, .01)   # -1 = derecho para atrás. De lado y al frente va la guardia con sus pisadas; para atrás, la reversa mecida
	var mueve: bool = sp > (.55 if gmarcha else .8) and an < (-.45 if gmarcha else -.62)
	var a := absf(lx); var b := absf(lz); var fx := smoothstep(.25, .75, a / maxf(a + b, .01)); var tg := [fx * .5 if lx > 0 else 0.0, fx * .5 if lx <= 0 else 0.0, 1.0 - fx * .5, 0.0]
	if mueve and not gmarcha:   # arranca empujando con la pierna contraria: el primer pie que se levanta es el del lado a donde va
		if gms < .12: gw = tg.duplicate(); rph = .47 if lx > 0 else .97
	if mueve != gmarcha:   # un pie que venga en el aire sigue desde donde está
		for f in F:
			if f.t < 1.0: f.de = f.p; f.t = 0.0; f.u0 = -1.0
	gmarcha = mueve
	if mueve:
		for i in 4: gw[i] = lerpf(gw[i], tg[i], minf(1.0, dt * 9.0))
		rph = fposmod(rph + dt * _cad(sp), 1.0)
	gm = move_toward(gm, smoothstep(.4, 2.4, sp) if mueve else 0.0, dt / (.28 if mueve else .34))
	for i in 2: gmv += ((gm - gms) * 170.0 - gmv * 26.0) * dt * .5; gms = clampf(gms + gmv * dt * .5, 0.0, 1.0)
func _cad(sp: float) -> float: return lerpf(1.75, 2.75, clampf((sp - .8) / 4.6, 0.0, 1.0)) * (1.0 - .12 * (gw[2] + gw[3]))
func _pasos(p, dt: float) -> void:
	if not A.has("gm_lado") or t._ik.size() > 0 and t._ik[0] == null: return
	if F.is_empty(): _pasos_ini()
	var v := Vector2(p.vx, p.vz); fvel = fvel.lerp(v, minf(1.0, dt * 18.0)); var s := fvel.length()
	var on2: bool = not (vt >= 0.0 and vw > .02) and not seq and not hold and w.run < (.55 if fw > 0.0 else .25) and p.flyY <= .05 and s < 7.5 and not Titan.IK_PIES == false
	if on2 and fw <= 0.0 and CF.size() == 2 and CF[0].ok:   # toma los pies donde de veras están
		for i in 2: F[i].p = Vector2(CF[i].p.x, CF[i].p.z); F[i].z = maxf(0.0, CF[i].p.y - t.position.y - F[i].y); F[i].t = 1.0
		for i in 2:
			if F[i].z > .07 and F[1 - i].t >= 1.0: F[i].de = F[i].p; F[i].t = .35; F[i].T = .22; F[i].u0 = -1.0   # y si lo agarra en el aire, termina el paso
	fr = move_toward(fr, 1.0, dt / .20) if on2 else 0.0
	fw = 1.0 if on2 else 0.0   # al soltarlos los agarra el candado (_candado)
	var X := sk.global_transform; var Xi := X.affine_inverse(); var B := Vector2(t.position.x, t.position.z) - ven
	if B.distance_to(fB) > .6: fw = 0.0
	fB = B
	if fw <= 0.0:
		return
	if p.frozen > 0: return
	var c := cos(face); var se := sin(face); var ig: float = maxf(gw[0] + gw[1] + gw[2] + gw[3], .01); var T := 1.0 / _cad(s); var S := s * T; var dirv := fvel / maxf(s, .01)
	var W: float = absf(F[0].h.x)
	for i in 2:
		var f: Dictionary = F[i]; var ld: bool = i == 0
		var hx: float = f.h.x; var hz: float = f.h.y; var casa := Vector2(hx * c + hz * se, -hx * se + hz * c)
		if gmarcha:
			# ventana de apoyo: izq/der de cada paso, en el mismo reloj
			var ini: float = ((0.0 * gw[0] - .12 * gw[1] + 0.0 * gw[2] + 0.0 * gw[3]) if ld else (.38 * gw[0] + .5 * gw[1] + .5 * gw[2] + .5 * gw[3])) / ig
			var du := .40; var u2 := fposmod(rph - ini, 1.0)
			var vuela: bool = u2 > du
			if vuela and f.t >= 1.0: f.t = 0.0; f.de = f.p; f.u0 = u2; f.yaw = 1
			if f.t < 1.0:
				if f.u0 < 0.0: f.u0 = u2 if vuela else 0.0
				var k: float = 1.0 if not vuela else clampf((u2 - float(f.u0)) / maxf(1.0 - float(f.u0), .02), 0.0, 1.0)
				var falta: float = (1.0 - u2) * T if vuela else 0.0
				# dónde cae: el que abre cae adelante, el que cierra cae junto al otro
				var lat: float = gw[0] if ld else gw[1]; var cie: float = gw[1] if ld else gw[0]; var rec: float = (gw[2] + gw[3])
				var cen: Vector2 = (dirv * (.18 * S + .10 * W) + Vector2(0, 0)) * lat + (dirv * (-.27 * S - .38 * W)) * cie + casa * rec + Vector2(hz * se, hz * c) * (1.0 - rec)
				f.a = B + cen / ig + fvel * (falta + du * T * .5)
				var e := smoothstep(.12, .90, k); var pd: Vector2 = (f.de as Vector2).lerp(f.a, e)
				f.p = (f.p as Vector2).move_toward(pd, (6.0 + 2.4 * s) * dt); f.t = minf(k, .97)
				if not vuela and (f.p as Vector2).distance_to(pd) < .02: f.t = 1.0
	if not gmarcha:   # levanta el que se quedó atrás y lo pone donde va a estar el cuerpo
		var ts2: float = lerpf(.23, .15, clampf(s / 5.5, 0.0, 1.0)); var cs := []
		for i in 2: var h: Vector2 = F[i].h; cs.append(Vector2(h.x * c + h.y * se, -h.x * se + h.y * c))
		var aire: bool = F[0].t < 1.0 or F[1].t < 1.0
		if not aire or (s > 3.0 and maxf(F[0].t if F[0].t < 1.0 else 0.0, F[1].t if F[1].t < 1.0 else 0.0) > .86 and (F[0].t >= 1.0 or F[1].t >= 1.0)):
			var e := [0.0, 0.0]
			for i in 2: e[i] = ((B + cs[i] + fvel * ts2 * .5) as Vector2).distance_to(F[i].p) if F[i].t >= 1.0 else -1.0
			var i2: int = 0 if e[0] > e[1] else 1
			if e[1 - fult] > e[fult] * .55: i2 = 1 - fult
			if e[i2] > .13 + .015 * s and F[i2].t >= 1.0:
				var f: Dictionary = F[i2]; f.de = f.p; f.t = 0.0; f.T = ts2 * clampf(e[i2] / .5, .8, 1.15); fult = i2
		for i in 2:
			var f: Dictionary = F[i]
			if f.t < 1.0:
				f.t = minf(1.0, f.t + dt / f.T); f.a = B + cs[i] + fvel * ((1.0 - f.t) * f.T + ts2 * .5)
				var x: float = f.t; f.p = (f.p as Vector2).move_toward((f.de as Vector2).lerp(f.a, smoothstep(.14, .88, x)), (6.0 + 2.6 * s) * dt)
				fas = (0.0 if i == 0 else .5) - .5 * (1.0 - f.t)
		var fd := wrapf(fas - rph, -.5, .5); rph = fposmod(rph + clampf(fd * minf(1.0, dt * 12.0), -dt * 1.2, dt * 4.2), 1.0)
	var k2 := fw * fw * (3.0 - 2.0 * fw); var bajar := 0.0; var obj := []; var esc: float = X.basis.get_scale().y
	for i in 2:
		var f: Dictionary = F[i]; var al: float = pow(sin(PI * pow(float(f.t), .85)), .7) if f.t < 1.0 else 0.0
		f.z = lerpf(f.z, al * (.12 + .055 * s), minf(1.0, dt * 42.0)); al = clampf(float(f.z) / (.12 + .055 * s), 0.0, 1.0)
		var o := Vector3(f.p.x, t.position.y + f.y + float(f.z), f.p.y); var an2: Vector3 = X * sk.get_bone_global_pose(t._ik[i].f).origin
		o = an2.lerp(o, k2); obj.append([o, al]); var u3: Vector3 = X * sk.get_bone_global_pose(t._ik[i].u).origin
		bajar = maxf(bajar, u3.distance_to(o) - (t._ik[i].a + t._ik[i].b) * esc * .965)
	fcad = lerpf(fcad, clampf(bajar, 0.0, .30), minf(1.0, dt * 16.0))
	if fcad > .002: sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) - Vector3(0, fcad / esc, 0))
	t._ik_dt = dt
	for i in 2:
		var bs: Basis = (F[i].b as Basis); var at: float = clampf(-(fvel.x * se + fvel.y * c) / 3.0, -1.0, 1.0)
		bs = Basis(Vector3.RIGHT, (.22 + .30 * absf(at)) * float(obj[i][1])) * bs
		var ac := sk.get_bone_global_pose(t._ik[i].f).basis
		t._ik[i].w = k2; t._ik[i].on = false
		t._dos_huesos(t._ik[i], Xi * (obj[i][0] as Vector3), Basis(ac.get_rotation_quaternion().slerp(bs.get_rotation_quaternion(), fr)).scaled(ac.get_scale()))
		t._ik[i].w = 0.0
# el peso: al arrancar el cuerpo se va hacia donde va, al frenar se pasa tantito y regresa; los brazos llegan después
var li := Vector2(); var lv := Vector2(); var bi := Vector2(); var bv := Vector2(); var la := Vector2()
func _peso(p, dt: float) -> void:
	if dt <= 0: return
	var c := cos(face); var s := sin(face); var v := Vector2(p.vx * c - p.vz * s, p.vx * s + p.vz * c); var ac := ((v - la) / dt).limit_length(22.0); la = v
	var ob := (ac * .0125).limit_length(.20) if not seq and not hold else Vector2()
	for i in 2:
		var h := dt * .5; lv += ((ob - li) * 150.0 - lv * 13.0) * h; li += lv * h; bv += ((li - bi) * 90.0 - bv * 7.5) * h; bi += bv * h
	var W := func(b: int, q: Quaternion):
		if b < 0: return
		var g := sk.get_bone_global_pose(b).basis.orthonormalized(); t._set_global_rot(b, Basis(q) * g)
	var li0 := li * gms
	if li0.length() > .003: W.call(hips, Quaternion(Vector3.RIGHT, li0.y) * Quaternion(Vector3.BACK, -li0.x))
	var d := (bi - li) * gms
	if d.length() > .003:
		for n in ["LeftArm", "RightArm"]: W.call(_b(n), Quaternion(Vector3.RIGHT, -d.y * 2.0) * Quaternion(Vector3.BACK, d.x * 2.0))
	if absf(gadel) > .01:   # al voltearse: primero la cabeza, luego los hombros, al final la cadera
		for n in ["Spine", "Spine01", "Spine02"]: W.call(_b(n), Quaternion(Vector3.UP, gadel * .15))
var gadel := 0.0
# candado: en cualquier jugada, pie que pisa se queda clavado en el pasto. Si el cuerpo se le aleja o la animación lo levanta, da un paso hasta su lugar
var CF := []; var fr := 0.0
func _candado(p, dt: float) -> void:
	if F.is_empty() or t._ik.is_empty() or t._ik[0] == null or not Titan.IK_PIES: return
	if CF.is_empty():
		for i in 2: CF.append({"ok": false, "lk": false, "p": Vector3(), "off": Vector3(), "t": 9.0, "q": Quaternion()})
	var X := sk.global_transform; var Xi := X.affine_inverse(); var Wq := X.basis.orthonormalized().get_rotation_quaternion()
	var tirado: bool = (_gp("Hips").y - t.position.y) < t.hips_rest.y * X.basis.get_scale().y * .42 or p.flyY > .05 or (seq != null and String(seq.n).begins_with("pg_") and not seq.ending)
	var salto: bool = CF[0].ok and Vector2(CF[0].p.x - t.position.x, CF[0].p.z - t.position.z).length() > 2.6
	t._ik_dt = dt
	for i in 2:
		var C: Dictionary = CF[i]; var gp := sk.get_bone_global_pose(t._ik[i].f); var a: Vector3 = X * gp.origin; var qa: Quaternion = (Wq * gp.basis.orthonormalized().get_rotation_quaternion()).normalized()
		if fw > 0.0 or tirado or salto or not C.ok:
			C.ok = true; C.p = a; C.q = qa; C.off = Vector3(); C.t = 9.0; C.lk = fw > 0.0 and F[i].t >= 1.0; C["pas"] = fw > 0.0 and not C.lk
			continue
		if C.get("pas", false): C["pas"] = false; C.off = C.p - a; C.t = 0.0   # venía en el aire: sigue desde donde está
		var piso: float = t.position.y + F[i].y; var baja: bool = a.y < piso + (.12 if C.lk else .05); var fin := a
		if C.lk:
			var dv := Vector2(C.p.x - a.x, C.p.z - a.z).length()
			if not baja or dv > .36: C.lk = false; C.off = C.p - a; C.t = 0.0
			else: fin = Vector3(C.p.x, a.y, C.p.z)
		if not C.lk:
			C.t += dt; var l: float = (C.off as Vector3).length(); var x: float = clampf(C.t / clampf(l / 5.0, .17, .30), 0.0, 1.0)
			fin = a + (C.off as Vector3) * (1.0 - smoothstep(.12, .90, x)); fin.y += pow(sin(PI * x), .7) * minf(l * .35, .16) if x < 1.0 else 0.0
			if x >= 1.0 and baja: C.lk = true; fin = a
		var q: Quaternion = (C.q as Quaternion).slerp(qa, 1.0 - exp(-dt * (20.0 if C.lk or C.t < .2 else 60.0)))
		C.p = fin; C.q = q
		if fin.distance_to(a) > .004:
			t._ik[i].w = 1.0; t._ik[i].on = false
			t._dos_huesos(t._ik[i], Xi * fin, Basis((Wq.inverse() * q).normalized()).scaled(gp.basis.get_scale()))
			t._ik[i].w = 0.0
			C.p = X * sk.get_bone_global_pose(t._ik[i].f).origin
			if C.lk and Vector2(C.p.x - fin.x, C.p.z - fin.z).length() > .03: C.lk = false; C.off = C.p - a; C.t = 0.0   # no alcanza la pierna: paso
var gy := 0.0; var gys := 0.0; var rph := 0.0; var rk := 0.0   # v392: giro para correr de regreso; paso y marcha de la reversa
func anim(p, dt: float) -> bool:
	var react: bool = (p.react and not _gol(p) and not (seq and p.react is String)) or p.stun > 0 or p.elecT > 0 or p.flyY > .05 or p.flyVy > 0 or p.slip > 0 or p.spinT > 0
	if react:
		_pf = {}; _bf.clear()
		if on: on = false; seq = null; hold = null; off = {"x": 0.0, "z": 0.0, "y": 0.0}; t.cur = ""; _px = Vector2(); _lt = 9.0; gy = 0.0; gys = 0.0; CF.clear(); fw = 0.0
		return false
	if not on and _bf.is_empty() and t.visible:   # v394: vuelve de una caída o golpe: arranca de la pose que se estaba viendo
		var y0 := Quaternion(Vector3.UP, t.rotation.y); _pf = {"o": Vector2(t.position.x, t.position.z), "v": Vector2(), "f": Vector2(), "t": 9.0, "T": .2}
		for n in FIN:
			var b := _b(n)
			if b >= 0: var q := sk.get_bone_pose_rotation(b); _bf[b] = {"o": (y0 * q).normalized() if n == "Hips" else q, "d": Quaternion(), "w": 0.0, "f": Quaternion(), "t": 9.0}
	on = true
	if sim.hitstop > 0: dt *= .34 if seq and seq.kind == "dive" else .06   # v387: en el aire no se congela tieso, se sigue doblando despacio   # v383: el golpe del balón también lo congela a él
	face -= gys
	if seq and seq.kind in ["contra", "gol"]: quieto = .45   # a contrapié y en el lamento no lo gira el balón: se queda dando la cara a la cancha
	elif quieto > 0 and not (seq and seq.kind == "dive"): quieto -= dt; face = lerp_angle(face, p.face, minf(1.0, dt * lerpf(26.0, 5.0, clampf(quieto / .45, 0.0, 1.0))))
	elif not (seq and seq.kind == "dive"): face = p.face   # en el lance no gira: si no, el cuerpo volteaba en el aire
	else: face = lerp_angle(face, p.face, minf(1, dt * (2.0 if not PZ.has(seq.n) else (7.0 if seq.time > A[seq.n].length - .5 else 0.0)))) if seq.toco else (lerp_angle(face, p.face, minf(1, dt * 14.0)) if String(seq.n).begins_with("pz_tapa") else face)
	_events(p)
	var vx: float = p.vx; var vz: float = p.vz; var sp := Vector2(vx, vz).length()
	# v392: de lejos regresa volteado, corriendo; el cuerpo gira hacia donde va y al llegar vuelve a dar la cara
	var gq: float = wrapf(atan2(vx, vz) - face, -PI, PI) if sim.or0(p.corre) > 0.0 and sp > 3.0 and not seq and not hold else 0.0
	if gq != 0.0 and gy != 0.0 and absf(gq - gy) > PI: gq += TAU * signf(gy - gq)   # siempre por el mismo lado
	gadel = lerpf(gadel, clampf(gq - gy, -1.2, 1.2) if not seq else 0.0, minf(1.0, dt * 14.0))
	gy = move_toward(gy, gq, dt * (24.0 if seq else 11.0) * clampf(absf(gq - gy) * 1.6, .25, 1.0))
	face += gy; gys = gy; var cy := cos(face); var sy := sin(face)
	var lx := vx * cy - vz * sy; var lz := vx * sy + vz * cy
	var sx := absf(lx) / VMAXL; var sz := absf(lz) / VMAXF; var mv := minf(1, maxf(sx, sz) / .12); var fx := sx / (sx + sz + 1e-6)
	var run := minf(1, (sp - 5.4) / 1.4) if sp > 5.4 and lz > sp * .6 else 0.0
	var tgt := {"gk_base": 1 - mv, "gk_lado": mv * fx if lx < 0 else 0.0, "gk_lado_l": mv * fx if lx > 0 else 0.0, "gk_frente": mv * (1 - fx) * (1 - run) if lz > 0 else 0.0, "atras": mv * (1 - fx) if lz < 0 else 0.0, "run": run}
	if A.has("pr_trote"):   # v392: el cuerpo sale de la guardia y del paso; los pies los pone _pasos, hacia donde vaya
		var m2: float = smoothstep(.25, 2.2, sp) * lerpf(.5, 1.0, smoothstep(2.4, 5.0, sp)) * (1 - run); tgt = {"gk_base": 1 - m2 - run, "gk_lado": 0.0, "gk_lado_l": 0.0, "gk_frente": 0.0, "atras": m2, "run": run}
	_reloj(sp, lx, lz, dt if p.frozen <= 0 else 0.0)
	var seqW := 0.0
	if seq: seqW = _seq_step(p, dt)
	if hold and hold.has("xf") and not seq:   # v387: con el balón nunca se queda firme: espera simulada, entra suave desde donde venga
		hold.time = fposmod(hold.time + dt, A["pk_espera"].length); hold.xf = minf(1.0, hold.xf + dt / .28)
	if hold and sim.ball.gk != p and not seq: hold = null
	if A.has("pk_camina"):
		var quiere := 1.0 if hold and not seq and sp > .35 else 0.0; pw = move_toward(pw, quiere, dt / (.16 if quiere > 0 else .20))
		var tq := smoothstep(2.6, 4.2, sp); ptr = lerpf(ptr, tq, minf(1.0, dt * 8.0)) if pw > .05 else tq
		if pw <= 0: pf = 0.0
		else: pf = fposmod(pf + dt * maxf(sp, .5) / lerpf(2.3 * A["pk_camina"].length, 4.7 * A["pk_trota"].length, ptr), 1.0)
	var offw := maxf(seqW, 1.0 if hold else 0.0)
	var rs := clampf(1.1 + absf(lx) / VMAXL * 2.6, 1.1, 3.7); var rf := clampf(1.1 + absf(lz) / VMAXF * 1.9, 1.1, 3.0)
	ts.gk_lado = rs; ts.gk_lado_l = rs; ts.gk_frente = rf; ts.atras = rf; ts.run = clampf(sp / 7.6, .8, 1.7)
	for n in LOOPS:
		w[n] = lerpf(w[n], tgt[n], minf(1, dt * 8)); lt[n] += dt * ts[n] * (0.0 if p.frozen > 0 else 1.0)
	if A.has("pr_trote"): rk = clampf(lerpf(rk, remap(sp, 1.3, 2.9, 0.0, 1.0) if sp < 2.9 else remap(sp, 2.9, 5.4, 1.0, 2.0), minf(1.0, dt * 10.0)), 0.0, 2.0)
	if hold and hold.has("xf") and not seq:   # el vaivén de la cadera (los pies quedan plantados)
		var ce := _cv("pk_espera", hold.time) * float(smoothstep(0.0, 1.0, hold.xf)); var re := _rot(ce.x, ce.y, 0.0); off.x = re.x; off.z = re.y; off.x *= 1.0 - pw; off.z *= 1.0 - pw; off.y *= 1.0 - minf(1, dt * 8.0)
	elif not seq:
		var k := minf(1, dt * 10); off.x *= 1 - k; off.z *= 1 - k; off.y *= 1 - k
	# pose: pasos mezclados, encima la secuencia (y la anterior desvaneciéndose) o el balón en las manos
	var loops := [{}, [0.0, 0.0]]
	for n in LOOPS:
		if n == "atras" and A.has("pr_trote"):
			if w[n] > .001:
				for q in RM.size():   # paso, trote y carrera en la misma fase: la zancada sale de lo que de veras avanza
					var wq: float = maxf(0.0, 1.0 - absf(rk - q)); if wq > .001: _mix(loops, _pose(RM[q], rph * A[RM[q]].length), w[n] * wq)
		elif A.get(n) and w[n] > .001: _mix(loops, _pose(n, fposmod(lt[n], A[n].length)), w[n])
	# se planta: ve que le van a tirar, brinquito, cae abierto y bajo de frente al balón y ahí se queda rebotando hasta que sale el tiro
	var tira: bool = _amenaza(p) >= 1.0 and not seq and not hold; ven = Vector2()
	vdes = .35 if tira else maxf(0.0, vdes - dt)
	if vt < 0.0 and tira and sp < 2.4 and A.has("gv_listo"): vt = 0.0
	if vt >= 0.0:
		var sale: bool = vdes <= 0.0 or seq != null or hold != null or sp > 3.4
		vt += dt
		if vt > 2.30: vt -= .90
		vw = move_toward(vw, 0.0 if sale else 1.0, dt / (.10 if not sale or seq != null else .30))
		if sale and vw <= 0.0: vt = -1.0
	if vt >= 0.0 and vw > .001:
		var kv := vw * vw * (3.0 - 2.0 * vw); var va := [{}, [0.0, 0.0]]; _mix(va, _pose("gv_listo", vt), 1.0)
		var mv2 := [{}, [0.0, 0.0]]; _mix_raw(mv2, loops, 1.0 - kv); _mix_raw(mv2, va, kv); loops = mv2
		ven = _rot(_at(CV["gv_listo"].t, CV["gv_listo"].x, vt) * kv, 0.0, 0.0)
	if gms > .001 and A.has("gm_atras"):   # el paso atrás
		var at := [{}, [0.0, 0.0]]; var ig: float = maxf(gw[0] + gw[1] + gw[2], .01)
		for i in 3:
			if gw[i] > .001: _mix(at, _pose(GM[i], fposmod(rph - (.5 if i == 1 else 0.0), 1.0) * A[GM[i]].length), gw[i] / ig)
		var mz := [{}, [0.0, 0.0]]; var gk: float = gms * (1.0 - w.run); _mix_raw(mz, loops, 1.0 - gk); _mix_raw(mz, at, gk); loops = mz
	var acc := loops
	if offw > 0:
		var top := [{}, [0.0, 0.0]]
		if seq and seq.n != "" and not seq.ending or (seq and seq.ending and seq.n != ""):
			var pr = seq.prev
			if pr: _mix(top, _pose(pr.n, pr.time), 1 - seq.xf)
			_mix(top, _pose(seq.n, seq.time), seq.xf if pr else 1.0)
		elif hold:
			var xe: float = smoothstep(0.0, 1.0, float(hold.get("xf", 1.0)))
			if xe < 1.0: _mix(top, _pose(hold.de.n, hold.de.time), 1.0 - xe)
			var kp := smoothstep(0.0, 1.0, pw); _mix(top, _pose(hold.n, hold.time), maxf(xe * (1.0 - kp), .001))
			if kp > .001: _mix(top, _pose("pk_camina", pf * A["pk_camina"].length), xe * kp * (1.0 - ptr) + .0002); _mix(top, _pose("pk_trota", pf * A["pk_trota"].length), xe * kp * ptr + .0002)
		if not top[0].is_empty():
			acc = [{}, [0.0, 0.0]]; _mix_raw(acc, loops, 1 - offw); _mix_raw(acc, top, offw)
	for b in saved: sk.set_bone_pose_rotation(b, saved[b])
	saved.clear()
	for b in acc[0]: sk.set_bone_pose_rotation(b, acc[0][b][0])
	var hy: float = acc[1][0] / acc[1][1] if acc[1][1] > 0 else 90.0
	sk.set_bone_pose_position(hips, Vector3(t.hips_rest.x, hy * t.hips_rest.y / 100.0, t.hips_rest.z))
	var cap: Dictionary = seq.cap if seq and seq.has("cap") else {}
	if not cap.is_empty():   # v394: el golpe sale de la pose exacta en que estaba y en una décima y media se vuelve la caída
		seq.capt += dt; var xc := clampf(float(seq.capt) / .22, 0.0, 1.0); var ec := 1.0 - xc * xc * (3.0 - 2.0 * xc)
		for b in cap.q:
			var qn: Quaternion = sk.get_bone_pose_rotation(b)
			if not cap.has("ok"):   # se guarda la diferencia, no la pose: así aunque el cuerpo gire rápido nada se voltea
				var qc: Quaternion = cap.q[b]
				if b == hips: qc = Quaternion(Vector3.UP, float(cap.yaw) - face - off.y) * qc
				var df := (qc * qn.inverse()).normalized(); cap.q[b] = df if df.w >= 0.0 else -df
			sk.set_bone_pose_rotation(b, (Quaternion().slerp(cap.q[b], ec) * qn).normalized())
		cap["ok"] = 1
		var hp := sk.get_bone_pose_position(hips); hp.y = lerpf(hp.y, cap.hy, ec); sk.set_bone_pose_position(hips, hp)
		if xc >= 1.0: seq.erase("cap")
	# v391: ni la pose ni el lugar brincan al pasar de una jugada a otra (atajar, levantarse, abrazar, caminar, sacar)
	var clave: String = (String(seq.n) + str(seq.get("i", 0))) if seq else ("h" if hold else "l")
	var lug := Vector2(p.x + off.x, p.z + off.z)
	if clave != _cl:
		var d0 := _lp - lug
		if d0.length() > .10 and d0.length() < 1.6: _lo = d0; _lt = 0.0
		if not cap.is_empty(): _lo = (cap.pos as Vector2) - lug; _lt = 0.0
		_cl = clave
	_px = Vector2()
	if _lt < .26: _lt += dt; var xl := clampf(_lt / .26, 0.0, 1.0); _px = _lo * (1.0 - xl * xl * (3.0 - 2.0 * xl))
	_px += ven; _lp = lug + _px
	t.position = Vector3(p.x + off.x + _px.x, p.flyY, p.z + off.z + _px.y); t.rotation = Vector3(0, face + off.y, 0)
	_peso(p, dt)
	if seq and String(seq.n).begins_with("pg_") and not seq.ending and float(seq.time) < A[seq.n].length - .45: t._su_n = [0, 0]   # v394: la caída ya viene suave de la física; el filtro la retrasaba y luego la soltaba de golpe
	if Titan.SUAVE: t.suave_gk(dt, clave, _pasos.bind(p, dt))
	_sacude(p, dt); _alcanza(p); _candado(p, dt)
	if Titan.SUAVE: t.suave_brazos(dt, clave, seq != null and not seq.toco)   # si cambia de atajada en el último instante los brazos no saltan
	_abraza(p, dt)
	_lamento(p); _contrapie(p, dt)
	_palmas_vence()
	_sin_brincos(p, dt)
	if sim.ball.super:
		_ult = {"q": {}, "hy": sk.get_bone_pose_position(hips).y, "yaw": face + off.y, "pos": Vector2(t.position.x, t.position.z)}
		for b in acc[0]: _ult.q[b] = sk.get_bone_pose_rotation(b)
	elif not _ult.is_empty(): _ult = {}
	_head(p, dt); _fingers(p, dt)
	t.cur = "gk2"
	return true

# ---------- v383: el cuerpo va al balón ----------
# lance: inclina el cuerpo entero desde la cadera y sube o baja la cadera según la altura del tiro; luego los brazos llevan las manos al balón.
# de pie: solo los brazos (y un poco el cuerpo). Q.C = punto del contacto, lo calcula el juego.
const MANOS := {"despeje": 0, "dive": 2, "pecho": 2, "recoge": 2, "alta": 2, "puno": 1, "slap": 1, "pie": 0}
var bz := {}
func _b(n: String) -> int:
	if not bz.has(n): bz[n] = sk.find_bone(n)
	return bz[n]
func _gp(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(_b(n)).origin
func _alcanza(p) -> void:
	var Q = seq
	if not Q or Q.n == "" or Q.C == null or Q.i >= Q.steps.size() or not MANOS.has(Q.kind) or String(Q.n).begins_with("pg_"): return
	var st: Dictionary = Q.steps[Q.i]
	if not st.has("key"): return
	var key: float = st.key; var x: float = Q.time; var pre := x < key; var w0 := clampf((x - st.from) / maxf(key - st.from, .01), 0, 1) if pre else 1.0
	var w := smoothstep(0.0, 1.0, w0) if pre else 1.0 - smoothstep(key + .1, minf(st.to, key + .75), x)
	var wm := smoothstep(.45, 1.0, w0) if pre else 1.0 - smoothstep(key + .12, key + .5, x)
	if w <= .001 and wm <= .001: return
	var dive: bool = Q.kind == "dive"; var C: Vector3 = Q.C
	t.position = Vector3(p.x + off.x + _px.x, p.flyY, p.z + off.z + _px.y); t.rotation.y = face + off.y
	var fis0: bool = st.get("fis", false); var fin: Array = ["LeftHand", "RightHand"]; var nm: int = MANOS[Q.kind]
	if nm == 1: fin = ["LeftHand"] if String(Q.n).ends_with("_m") else ["RightHand"]
	elif Q.kind == "despeje": fin = ["RightFoot"]
	elif nm == 0: fin = ["LeftFoot"] if _gp("LeftFoot").distance_to(C) < _gp("RightFoot").distance_to(C) else ["RightFoot"]
	if fis0 and String(Q.n).contains("_u"): fin = ["RightHand" if String(Q.n).ends_with("_m") else "LeftHand"]
	if not Q.has("fin") or (pre and w0 < .4): Q.fin = fin
	fin = Q.fin
	var medio := func() -> Vector3:
		var m := Vector3.ZERO
		for n in fin: m += _gp(n)
		return m / fin.size()
	var esc: float = sk.global_transform.basis.y.length()
	var fis: bool = st.get("fis", false)
	if fis:   # el lance de física ya va a la altura; aquí solo se afina para que las manos den justo en el balón
		var cae: float = PZ[st.n].caer
		if not pre: w = 1.0 - smoothstep(key, key + maxf(.10, cae * .9), x); wm = 0.0 if sim.ball.gk == p else 1.0 - smoothstep(key + .03, key + .14, x)
		var y0: float = (medio.call() as Vector3).y; _cadera(clampf(C.y - y0, -.5, .5) * .6 * w, esc)
		var Hf := _gp("Hips"); var vf: Vector3 = medio.call() - Hf; var Lf := vf.length(); var hz := Vector2(vf.x, vf.z); var dyf := clampf(C.y - Hf.y, -Lf * .38, Lf * .9)   # v388: rasa: el cuerpo no se clava de cabeza, bajan los brazos
		if hz.length() > .05:
			var lejos := smoothstep(.15, .70, hz.length()); hz = hz.normalized() * sqrt(maxf(Lf * Lf - dyf * dyf, .01)); var gq := Quaternion(vf / Lf, Vector3(hz.x, dyf, hz.y).normalized()); _gira(Quaternion.IDENTITY.slerp(gq, w * (lejos * minf(1.0, .40 / maxf(gq.get_angle(), .01)) if String(Q.n).contains("_paso_") or String(Q.n).begins_with("pz_tapa") else lejos * minf(1.0, 1.0 / maxf(gq.get_angle(), .01)))))   # v394: de pie el cuerpo no se voltea para alcanzar una rasa, bajan los brazos
	elif dive:
		var H0 := _gp("Hips"); var hh := lerpf(H0.y, remap(clampf(C.y, .4, 2.8), .4, 2.8, .62, 1.6), w)
		_cadera(hh - H0.y, esc); var H := _gp("Hips"); var v0: Vector3 = medio.call() - H; var L := v0.length()
		var lado := Vector3(cos(face), 0, -sin(face)) * (1.0 if Q.sd == "l" else -1.0); var fr := Vector3(sin(face), 0, cos(face)); var dy := clampf(C.y - H.y, -L * .5, L * .8)
		var D := ((lado * .95 + fr * .3).normalized() * sqrt(L * L - dy * dy) + Vector3(0, dy, 0)).normalized()
		var R := Quaternion.IDENTITY.slerp(Quaternion(v0 / L, D), w); _gira(R)
	var M: Vector3 = medio.call(); var e := C - M
	if pre or not Q.has("fijo"):   # lo que falta en el piso lo pone el cuerpo (queda fijo al contacto)
		var lim := (1.7 if sim.ball.super or p.qteRes == "ok" else 1.25) if dive else (.95 if nm == 0 else .55)
		var n := Vector2(Q.sx + e.x, Q.sz + e.z)
		if fis and not String(Q.n).begins_with("pz_tapa"):   # se puede echar tantito para atrás para estirar los brazos, no de más
			var ld := Vector2(cos(face), -sin(face)) * (1.0 if Q.sd == "l" else -1.0); var av := n.dot(ld); n += ld * (maxf(av, -(.4 + .55 * minf(1.0, float(p.diveGoal)))) - av)
		n = n.limit_length(lim) * w; var d := n - Vector2(Q.sx, Q.sz)
		Q.sx = n.x; Q.sz = n.y; off.x += d.x; off.z += d.y; t.position.x += d.x; t.position.z += d.y
		if not pre: Q.fijo = 1
	e = C - (medio.call() as Vector3)
	if (Q.kind in ["alta", "slap"] or dive) and not fis:   # altura: el salto llega justo a donde va el balón
		var pies := minf(_gp("LeftFoot").y, _gp("RightFoot").y); _cadera(maxf(clampf(e.y, -.9, .35) * w, .14 - pies), esc)
	if nm == 2 and wm > .001 and fin.size() == 1:   # a una mano: la palma se planta detrás del balón, dedos hacia donde apunta el brazo
		if sim.ball.gk != p:
			var sdu: String = "Left" if fin[0] == "LeftHand" else "Right"
			_palma(sdu, C, -Vector3(sin(face), 0, cos(face)), (_gp(fin[0]) - _gp(sdu + "Arm")).normalized(), wm)
	elif nm == 2 and wm > .001:
		if sim.ball.gk != p: _toma(C, (_gp("RightHand") - _gp("LeftHand")).normalized(), (C - (_gp("RightArm") + _gp("LeftArm")) * .5).normalized(), wm)
	elif nm > 0 and wm > .001:
		var sep := Vector3.ZERO
		if nm == 2: sep = (_gp("RightHand") - _gp("LeftHand")).normalized() * .40
		for n in fin:
			var sd: String = "Left" if n == "LeftHand" else "Right"; var T := C + (sep if sd == "Right" else -sep) if nm == 2 else C - Vector3(sin(face), 0, cos(face)) * .3
			_brazo(_b(sd + "Arm"), _b(sd + "ForeArm"), _b(n), sk.global_transform.affine_inverse() * _gp(n).lerp(T, wm))
# con el balón atrapado: va pegado al cuerpo desde el contacto y lo jala al pecho; cada palma mira al balón y lo toca, los dedos lo rodean
var abz := 0.0; var agz := 0.0; var bola := Vector3.ZERO; var bo := Vector3.ZERO; var bs := Vector3.ZERO; var bf := Vector3.ZERO
func _abraza(p, dt: float) -> void:
	if sim.ball.gk != p: abz = 0.0; agz = 0.0; return
	var saca: bool = p.distrib != null
	if saca:   # al sacar las manos se sueltan suave hacia la animación del saque
		abz = 0.0; agz -= dt / .14
		if agz <= 0: agz = 0.0; return
	t.position = Vector3(p.x + off.x + _px.x, p.flyY, p.z + off.z + _px.y); t.rotation.y = face + off.y
	var a := _gp("LeftArm"); var b := _gp("RightArm"); var S := (b - a).normalized(); var up := (a + b) * .5 - _gp("Hips"); var fr := up.cross(S).normalized()
	var M := Transform3D(Basis(S, fr.cross(S).normalized() * -1.0, fr), (a + b) * .5)   # marco del pecho
	if M.basis.y.dot(up) < 0: M.basis.y *= -1.0
	var iv := M.basis.inverse()
	if saca: bola = M * Vector3(0, -.50, .92); _toma(M * Vector3(0, -.50, .92), M.basis.x, (M.basis * Vector3(0, .25, 1)).normalized(), smoothstep(0.0, 1.0, agz)); return
	if abz <= 0.0:   # primer cuadro con el balón: de dónde lo trae y cómo venían las manos
		var c: bool = seq != null and seq.C != null and seq.toco and MANOS.get(seq.kind, 0) == 2
		bo = iv * ((seq.C if c else Vector3(sim.ball.x, sim.ball.y, sim.ball.z)) - M.origin); if not c: bo.z = maxf(bo.z, .6)
		bs = iv * (_gp("RightHand") - _gp("LeftHand")).normalized() if c else Vector3(1, 0, 0); bf = bo.normalized() if c else Vector3(0, 0, 1); agz = (1.0 if minf(_gp("LeftHand").distance_to(seq.C), _gp("RightHand").distance_to(seq.C)) < .62 and maxf(_gp("LeftHand").distance_to(seq.C), _gp("RightHand").distance_to(seq.C)) < .8 else .15) if c else 0.0
	abz = minf(1, abz + dt / .28); agz = minf(1, agz + dt / .1); var k := smoothstep(0.0, 1.0, abz)
	bola = M * bo.lerp(Vector3(0, -.50, .92), k); var wd := 1.0; var wi := 1.0; var ks := k; var uno := {}
	if seq and seq.n != "" and PZ.has(seq.n) and seq.toco:   # el balón va donde lo puso la física, y una mano se suelta para empujarse al levantarse
		var Z: Dictionary = PZ[seq.n]; var fx := clampf(seq.time * 60.0, 0, Z.bola.size() - 1.001); var i0 := int(fx); var v: Vector3 = (Z.bola[i0] as Vector3).lerp(Z.bola[i0 + 1], fx - i0); var fy := face
		if seq.C.y < .9: v.y = minf(v.y, maxf(seq.C.y, .34) + .12 + 1.4 * smoothstep(float(Z.tc) + .55, float(Z.tc) + 1.15, seq.time))   # v388: rasa: la prensa contra el pasto, no brinca a sus manos
		var F := Vector3(t.position.x + v.x * cos(fy) + v.z * sin(fy), v.y, t.position.z - v.x * sin(fy) + v.z * cos(fy))
		var fin := smoothstep(A[seq.n].length - .4, A[seq.n].length - .1, seq.time)
		bola = (seq.C as Vector3).lerp(F, smoothstep(float(Z.tc), float(Z.tc) + (.05 if Z.tj > 0 else .14), seq.time)).lerp(M * Vector3(0, -.50, .92), fin)
		var mn: float = Z.mano[i0]
		if String(seq.n).ends_with("_m"): wi = mn
		else: wd = mn
		if Z.tj > 0 and seq.time < Z.tj + .2:   # una mano: sigue al brazo que se va para atrás; al llegar la otra pasan a apretar de lado
			var ku := smoothstep(float(Z.tj) + .02, float(Z.tj) + .18, seq.time); var su := "Right" if String(seq.n).ends_with("_m") else "Left"
			if H.is_empty(): _hands_setup()
			var fdu: Vector3 = (sk.global_transform.basis * (sk.get_bone_global_pose(H[su].b).basis * H[su].dedo)).normalized()
			var dp: Vector3 = (_gp(su + "Hand") + fdu * H[su].largo * sk.global_transform.basis.y.length() * .8 - bola).normalized()
			uno = {"sd": su, "dir": dp, "f": fdu, "k": ku}
	bola.y = maxf(bola.y, Sim.BR)
	_uno = uno
	_toma(bola, (M.basis * bs.lerp(Vector3(1, 0, 0), ks)).normalized(), (M.basis * bf.lerp(Vector3(0, .25, 1).normalized(), ks)).normalized(), agz, wi, wd)
# pone las dos palmas en los costados del balón: S = de la izquierda a la derecha, f = hacia dónde apuntan los dedos
const RB := .34; const GUANTE := .13
func _toma(B: Vector3, S: Vector3, f: Vector3, wt: float, wi := 1.0, wd := 1.0) -> void:
	if H.is_empty(): _hands_setup()
	var W := sk.global_transform; var inv := W.affine_inverse(); var wb := W.basis.orthonormalized(); var ib := wb.inverse()
	f = (f - S * f.dot(S)).normalized()
	for sd in H:
		var sg := 1.0 if sd == "Right" else -1.0; var dir := (S * sg - f * .30).normalized(); var ff := f
		if _uno.get("sd", "") == sd: dir = (_uno.dir as Vector3).lerp(dir, _uno.k).normalized(); ff = (_uno.f as Vector3).lerp(f, _uno.k).normalized()
		_palma(sd, B, dir, ff, wt * (wi if sd == "Left" else wd))
	_uno = {}
var _uno := {}
var ctw := 0.0; var cty := 0.0
func _contrapie(p, dt: float) -> void:   # la palma de veras apoyada en el pasto, y la cara siguiendo al balón
	var en: bool = seq != null and seq.kind == "contra"; var tm: float = seq.time if en else 0.0
	if en:
		var dr: bool = String(seq.n).ends_with("_m"); var sg := -1.0 if dr else 1.0
		var w0: float = smoothstep(.16, .40, tm) * (1.0 - smoothstep(1.46, 1.74, tm)) * float(seq.w)
		var iz := Vector3(cos(face), 0, -sin(face)) * sg; var ad := Vector3(sin(face), 0, cos(face))
		var B := Vector3(p.x, t.position.y - RB + .02 + .55 * smoothstep(1.46, 1.74, tm) + .55 * (1.0 - smoothstep(.16, .38, tm)), p.z) + iz * 2.05 + ad * .80
		_palma("Right" if dr else "Left", B, (Vector3.UP + iz * .18).normalized(), (iz * .75 + ad * .66).normalized(), w0)
	var mq: float = smoothstep(.34, .60, tm) * (1.0 - smoothstep(1.30, 1.62, tm)) if en else 0.0
	ctw += (mq - ctw) * minf(1.0, dt * 14.0)
	if ctw < .01: cty = 0.0; return
	var hb := _b("Head"); var X := sk.global_transform.basis.orthonormalized() * sk.get_bone_global_pose(hb).basis.orthonormalized() * sk.get_bone_global_rest(hb).basis.orthonormalized().inverse()
	var fr: Vector3 = X * Vector3.BACK; var ob := Vector2(sim.ball.x - t.position.x, sim.ball.z - t.position.z)
	var dif := clampf(wrapf(atan2(ob.x, ob.y) - atan2(fr.x, fr.z), -PI, PI), -1.35, 1.35); cty = lerpf(cty, dif, minf(1.0, dt * 13.0)) if absf(cty) > .001 else dif * .3
	for q in [["neck", .4], ["Head", .6]]:
		var b := _b(q[0])
		if b < 0: b = hb
		var g := sk.get_bone_global_pose(b).basis.orthonormalized(); t._set_global_rot(b, Basis(Vector3.UP, cty * ctw * float(q[1])) * g)
func _palmas_vence() -> void:   # palmas al balón
	if vt < 0.0 or vw <= .01 or seq: return
	if H.is_empty(): _hands_setup()
	var w0: float = vw * smoothstep(.14, .36, vt)
	var iz := Vector3(cos(face), 0, -sin(face)); var ad := Vector3(sin(face), 0, cos(face)); var wb := sk.global_transform.basis.orthonormalized()
	for q in [["Left", Vector3.UP * .8 + iz * .6, ad - Vector3.UP * .12 - iz * .1], ["Right", Vector3.UP * .8 - iz * .6, ad - Vector3.UP * .12 + iz * .1]]:
		var h: Dictionary = H[q[0]]; var hb: int = h.b; var g: Basis = wb * sk.get_bone_global_pose(hb).basis.orthonormalized(); var n: Vector3 = (q[2] as Vector3).normalized(); var fd: Vector3 = q[1]; fd = (fd - n * fd.dot(n)).normalized()
		var nc: Vector3 = (g * h.palm).normalized(); var fc: Vector3 = g * h.dedo; fc = (fc - nc * fc.dot(nc)).normalized()
		var R := Basis(n, fd, n.cross(fd)) * Basis(nc, fc, nc.cross(fc)).inverse(); var g2 := sk.get_bone_global_pose(hb).basis.orthonormalized().get_rotation_quaternion()
		var q2: Quaternion = (wb.inverse() * (R * g)).orthonormalized().get_rotation_quaternion()   # la muñeca gira hasta donde da, no más
		t._set_global_rot(hb, Basis(g2.slerp(q2, w0 * minf(1.0, deg_to_rad(58.0) / maxf(g2.angle_to(q2), .01)))))
func _lamento(p) -> void:   # las palmas pegadas a los lados de la cabeza
	if not seq or seq.kind != "gol" or not String(seq.n).begins_with("gv_cabeza"): return
	var w0: float = float(seq.w)
	var hb := _b("Head"); var X := sk.global_transform * sk.get_bone_global_pose(hb); var R0 := sk.get_bone_global_rest(hb).basis.orthonormalized(); var Q := X.basis.orthonormalized() * R0.inverse()
	var iz: Vector3 = (Q * Vector3.RIGHT).normalized(); var ar: Vector3 = (Q * Vector3.UP).normalized(); var fr: Vector3 = (Q * Vector3.BACK).normalized(); var cc: Vector3 = X.origin + ar * .24 - fr * .02
	for sd in ["Left", "Right"]:
		var g := 1.0 if sd == "Left" else -1.0
		_palma(sd, cc, (iz * g + ar * .30).normalized(), (ar * 1.0 - iz * g * .45 - fr * .45).normalized(), w0 * smoothstep(.36 if g > 0 else .42, .74 if g > 0 else .80, float(seq.time)) * (1.0 - smoothstep(1.42 if g > 0 else 1.50, 2.06 if g > 0 else 2.16, float(seq.time))))
# v394: lo último que se toca antes de dibujar: si de un cuadro a otro el cuerpo o un hueso da un brinco (llega la otra mano, suelta el balón,
# cambia de jugada, el juego lo mueve de lugar) sigue con lo que traía y la diferencia se apaga sola en una o dos décimas
const FIN := {"Hips": .42, "Spine": .30, "Spine01": .30, "Spine02": .30, "LeftArm": .30, "LeftForeArm": .30, "LeftHand": .30, "RightArm": .30, "RightForeArm": .30, "RightHand": .30,
	"LeftUpLeg": .40, "LeftLeg": .45, "LeftFoot": .45, "RightUpLeg": .40, "RightLeg": .45, "RightFoot": .45}
var _bf := {}; var _pf := {}
func _sin_brincos(p, dt: float) -> void:
	# va por el balón: la mano tiene que llegar, así que solo se corrigen los brincos grandes y muy rápido
	var yendo: bool = seq != null and not seq.toco and seq.C != null and float(p.hitT) > 0.0 and seq.i >= 0 and seq.i < seq.steps.size() and float(seq.time) < float(seq.steps[seq.i].get("key", -1.0)); var kt := .5 if yendo else 1.0; var ku := .30 if yendo else 0.0
	var P := Vector2(t.position.x, t.position.z)
	if _pf.is_empty() or P.distance_to(_pf.o) > 4.5: _pf = {"o": P, "v": Vector2(), "f": Vector2(), "t": 9.0, "T": .2}; _bf.clear()
	else:
		var R := P
		if _pf.t < _pf["T"]:
			_pf.t += dt; var xp := clampf(float(_pf.t) / float(_pf["T"]), 0.0, 1.0); R = P + (_pf.f as Vector2) * (1.0 - xp * xp * (3.0 - 2.0 * xp))
		if dt > 0.0 and (R - (_pf.o as Vector2) - (_pf.v as Vector2)).length() > (.32 if yendo else .17):
			var pd: Vector2 = (_pf.o as Vector2) + (_pf.v as Vector2).limit_length(.18) * .8; _pf.f = pd - P; _pf.t = 0.0; _pf["T"] = clampf(.12 + (_pf.f as Vector2).length() * .10, .14, .34) * kt; R = pd
		_pf.v = R - (_pf.o as Vector2); _pf.o = R
		if R != P:
			t.position.x = R.x; t.position.z = R.y
			_px += R - P   # match_view vuelve a poner el lugar con _px
	var yw := Quaternion(Vector3.UP, t.rotation.y)
	for n in FIN:
		var b := _b(n)
		if b < 0: continue
		var cad: bool = n == "Hips"; var q := sk.get_bone_pose_rotation(b); var e = _bf.get(b); var um: float = FIN[n]
		if cad: q = (yw * q).normalized()
		if e == null: _bf[b] = {"o": q, "d": Quaternion(), "w": 0.0, "f": Quaternion(), "t": 9.0}; continue
		var r := q; var T := .15 * kt
		if e.t < T:
			e.t += dt; var x := clampf(e.t / T, 0.0, 1.0); r = (Quaternion().slerp(e.f, 1.0 - x * x * (3.0 - 2.0 * x)) * q).normalized()
		var w: float = r.angle_to(e.o)
		if dt > 0.0 and w > um + ku and w > float(e.w) * 1.5 + .10:
			var pr: Quaternion = (Quaternion().slerp(e.d, .8) * (e.o as Quaternion)).normalized(); var f := (pr * q.inverse()).normalized()
			e.f = f if f.w >= 0.0 else -f; e.t = 0.0; r = pr; w = r.angle_to(e.o)
		var dq := (r * (e.o as Quaternion).inverse()).normalized(); e.d = dq if dq.w >= 0.0 else -dq; e.w = w; e.o = r
		if r != q: sk.set_bone_pose_rotation(b, (yw.inverse() * r).normalized() if cad else r)
func _palma(sd: String, B: Vector3, dir: Vector3, f: Vector3, w: float) -> void:   # dir = de qué lado del balón va la palma; f = hacia dónde van los dedos
	if w <= .001: return
	if H.is_empty(): _hands_setup()
	var W := sk.global_transform; var inv := W.affine_inverse(); var wb := W.basis.orthonormalized(); var ib := wb.inverse()
	var h: Dictionary = H[sd]; var hb: int = h.b; var n := -dir; var fd := f - n * f.dot(n)
	fd = fd.normalized() if fd.length() > .05 else n.cross(Vector3.RIGHT).normalized()
	var g: Basis = wb * sk.get_bone_global_pose(hb).basis.orthonormalized()
	var nc: Vector3 = (g * h.palm).normalized(); var fc: Vector3 = g * h.dedo; fc = (fc - nc * fc.dot(nc)).normalized()
	var R := Basis(n, fd, n.cross(fd)) * Basis(nc, fc, nc.cross(fc)).inverse()
	var T: Vector3 = B + dir * (RB + GUANTE) - fd * h.largo * W.basis.y.length() * .8
	_brazo(_b(sd + "Arm"), _b(sd + "ForeArm"), hb, inv * _gp(sd + "Hand").lerp(T, w))
	var g2 := sk.get_bone_global_pose(hb).basis.orthonormalized().get_rotation_quaternion()
	t._set_global_rot(hb, Basis(g2.slerp((ib * (R * g)).orthonormalized().get_rotation_quaternion(), w)))
# v385: el golpe se siente en todo el cuerpo: el torso se va para atrás (y gira si pegó con una mano) y regresa; al sacar gira completo
var gT := 9.0; var gF := 0.0; var gY := 0.0
func _sacude(p, dt: float) -> void:
	var px := 0.0; var gy := 0.0
	if seq and seq.toco and seq.kind != "dive" and not seq.has("gol"):
		seq.gol = 1; gT = 0.0; gF = clampf((float(p.hitV) - 16.0) / 30.0, 0.0, 1.0); gY = {"puno": -1.0, "slap": -1.0}.get(seq.kind, 0.0) * (-1.0 if String(seq.n).ends_with("_m") else 1.0)
	if gT < .7:
		gT += dt; var e := exp(-6.5 * gT) * sin(minf(gT * 17.0, 9.0)) * 1.55 if gT < .53 else 0.0
		px = -.42 * gF * e; gy = .5 * gF * gY * e
	if seq and seq.kind == "saque" and String(seq.n) == "gk_throw":
		var x: float = seq.time; gy += -.55 * smoothstep(1.0, 1.55, x) * (1.0 - smoothstep(1.75, 2.0, x)) + .5 * smoothstep(1.85, 2.15, x) * (1.0 - smoothstep(2.3, 2.9, x)); px += .22 * smoothstep(1.9, 2.15, x) * (1.0 - smoothstep(2.3, 2.9, x))
	if absf(px) + absf(gy) < .002: return
	for bn in ["Spine", "Spine01", "Spine02"]:
		var i := _b(bn)
		if i < 0: continue
		var par := sk.get_bone_parent(i); var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis(); var q := Quaternion(Vector3.UP, gy / 3.0) * Quaternion(Vector3.RIGHT, px / 3.0)
		_brot(i, (pb.inverse() * Basis(q) * pb).get_rotation_quaternion() * sk.get_bone_pose_rotation(i))
# v386: al sacar el balón va en la palma derecha (viene de las dos manos, sin brinco)
func palma_bola(p) -> Vector3:
	if H.is_empty(): _hands_setup()
	var h: Dictionary = H["Right"]; var W := sk.global_transform; var g: Basis = W.basis.orthonormalized() * sk.get_bone_global_pose(h.b).basis.orthonormalized()
	var P: Vector3 = _gp("RightHand") + (g * h.dedo) * h.largo * W.basis.y.length() * .8 + (g * h.palm).normalized() * (RB + GUANTE)
	return bola.lerp(P, smoothstep(0.0, .16, float(p.distrib.get("t", 1.0)) if p.distrib else 1.0))
func _cadera(dy: float, esc: float) -> void: sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0, dy / esc, 0))
func _gira(R: Quaternion) -> void:   # R en el mundo
	var B := sk.global_transform.basis.orthonormalized(); var g := sk.get_bone_global_pose(hips).basis.orthonormalized()
	t._set_global_rot(hips, B.inverse() * Basis(R) * B * g)
func _brazo(u_: int, l: int, h: int, T: Vector3) -> void:
	var A0 := sk.get_bone_global_pose(u_).origin; var B0 := sk.get_bone_global_pose(l).origin; var C0 := sk.get_bone_global_pose(h).origin
	var a := A0.distance_to(B0); var b := B0.distance_to(C0); var d := clampf(A0.distance_to(T), absf(a - b) + 1e-3, (a + b) * .995)
	if A0.distance_to(T) < 1e-3: return
	var eje := (T - A0).normalized(); var polo := (B0 - A0) - eje * (B0 - A0).dot(eje)
	if polo.length() < 1e-4: polo = eje.cross(Vector3.RIGHT)
	polo = polo.normalized(); var x := (a * a - b * b + d * d) / (2.0 * d); var B2 := A0 + eje * x + polo * sqrt(maxf(a * a - x * x, 0.0))
	t._set_global_rot(u_, Basis(Quaternion((B0 - A0).normalized(), (B2 - A0).normalized())) * sk.get_bone_global_pose(u_).basis.orthonormalized())
	var ln := sk.get_bone_global_pose(l).origin; var hn := sk.get_bone_global_pose(h).origin
	t._set_global_rot(l, Basis(Quaternion((hn - ln).normalized(), (A0 + eje * d - ln).normalized())) * sk.get_bone_global_pose(l).basis.orthonormalized())

# ---------- cabeza: sigue al balón; con el balón en las manos voltea a ver a sus compañeros (analiza a quién mandarla) ----------
var scan := 0.0; var hy_ := 0.0; var hd := -2
var saved := {}   # rotación antes de cabeza/dedos (se regresa cada cuadro, como restoreFingers de la web)
func _brot(b: int, q: Quaternion) -> void:
	if not saved.has(b): saved[b] = sk.get_bone_pose_rotation(b)
	sk.set_bone_pose_rotation(b, q)
func _head(p, dt: float) -> void:
	if hd == -2: hd = sk.find_bone("Head")
	if hd < 0: return
	var b = sim.ball; var a := 0.0
	if b.gk == p and not p.distrib: scan += dt; a = sin(scan * 2.6) * .55
	else:
		scan = 0.0; a = wrapf(atan2(b.x - p.x, b.z - p.z) - face, -PI, PI); a = clampf(a, -.55, .55) * (0.0 if seq else 1.0)
	hy_ += (a - hy_) * minf(1, dt * 6)
	var par := sk.get_bone_parent(hd); var pb: Basis = sk.get_bone_global_pose(par).basis if par >= 0 else Basis()
	var ax := (pb.inverse() * Vector3.UP).normalized()
	_brot(hd, Quaternion(ax, hy_) * sk.get_bone_pose_rotation(hd))

# ---------- dedos: aprieta el balón, cierra el puño o deja la mano plana ----------
const CURL := {"f": [.7, .95, .8], "t": [.3, .45, .35]}
const FIST := {"f": [1.35, 1.6, 1.25], "t": [.55, .8, .6]}
var H := {}
func _hands_setup() -> void:
	for sd in ["Left", "Right"]:
		var h := sk.find_bone(sd + "Hand"); var mi := sk.find_bone(sd + "HandMiddle1"); var ix := sk.find_bone(sd + "HandIndex1"); var pk := sk.find_bone(sd + "HandPinky1")
		if h >= 0 and (mi < 0 or ix < 0 or pk < 0):   # v394: manos sin huesos de dedos (Gigante): se calcula del antebrazo, palma hacia abajo en reposo
			var g0 := sk.get_bone_global_rest(h); var fa := g0.origin - sk.get_bone_global_rest(sk.get_bone_parent(h)).origin; var gb := g0.basis.orthonormalized(); var pn := (Vector3.DOWN - fa.normalized() * Vector3.DOWN.dot(fa.normalized())).normalized()
			H[sd] = {"b": h, "dedo": (gb.inverse() * fa).normalized(), "largo": fa.length() * .38, "palm": (gb.inverse() * pn).normalized(), "F": [], "g": 0.0}
		if h < 0 or mi < 0 or ix < 0 or pk < 0: continue
		var R := func(i): return sk.get_bone_global_rest(i)
		var hp: Vector3 = R.call(h).origin; var f: Vector3 = R.call(mi).origin - hp; var sv: Vector3 = R.call(ix).origin - R.call(pk).origin
		var n := f.cross(sv).normalized() * (1.0 if sd == "Left" else -1.0)
		var palm: Vector3 = (R.call(h).basis.inverse() * n).normalized()
		var F := []
		for fn in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
			var js := [1, 2, 3].map(func(i): return sk.find_bone(sd + "Hand" + fn + str(i)))
			if js.has(-1): continue
			F.append({"fn": fn, "js": js, "tip": sk.find_bone(sd + "Hand" + fn + "4")})
		H[sd] = {"b": h, "dedo": (R.call(h).basis.inverse() * f).normalized(), "largo": f.length(), "palm": palm, "F": F, "g": 0.0}
func _fingers(p, dt: float) -> void:
	if H.is_empty(): _hands_setup()
	var Q = seq; var kind: String = Q.kind if Q and not Q.ending else ""; var held: bool = sim.ball.gk == p
	var one: bool = p.distrib and (p.distrib.type == "mano" or p.distrib.type == "corto")
	var flat = kind == "slap" or (kind == "dive" and not held and Q and float(Q.time) < K.dive.key + .2); var fist: bool = kind == "puno" or (kind == "gol" and String(Q.n).begins_with("gv_enojo") and float(Q.time) > 1.4 and float(Q.time) < 3.0)
	for sd in H:
		var h: Dictionary = H[sd]
		var tg := ((0.0 if one and sd == "Left" else 1.0) if held else 0.0)
		if flat and not held: tg = -.35
		if fist: tg = 1.0
		h.g += (tg - h.g) * minf(1, dt * ((24.0 if fist else 16.0) if tg > h.g else 12.0))
		if absf(h.g) < .01: continue
		var n: Vector3 = (sk.get_bone_global_pose(h.b).basis * h.palm).normalized()
		for f in h.F:
			var C: Dictionary = FIST if fist else CURL; var amt: Array = C.t if f.fn == "Thumb" else C.f
			for i in 3:
				var j: int = f.js[i]; var nx: int = f.js[i + 1] if i < 2 else f.tip
				if nx < 0: continue
				var gj := sk.get_bone_global_pose(j); var d := (sk.get_bone_global_pose(nx).origin - gj.origin).normalized()
				var ax := d.cross(n)
				if ax.length_squared() < 1e-6: continue
				ax = (gj.basis.inverse() * ax.normalized()).normalized()
				_brot(j, sk.get_bone_pose_rotation(j) * Quaternion(ax, float(amt[i]) * h.g))
static func _mix_raw(acc: Array, src: Array, wt: float) -> void:
	if wt <= 1e-4: return
	var p := [{}, 0.0]
	for b in src[0]: p[0][b] = src[0][b][0]
	p[1] = src[1][0] / src[1][1] if src[1][1] > 0 else 90.0
	_mix(acc, p, wt)
