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
	u = t.hips_rest.y * t.model.scale.y / 100.0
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
	if (not interrupt or Q.kind == "dive") and absf(off.x) + absf(off.z) > .01: p.x += off.x; p.z += off.z; off.x = 0.0; off.z = 0.0
	if Q.n != "" and sim.ball.gk == p and not interrupt: hold = {"n": "pk_espera", "time": 0.0, "de": {"n": Q.n, "time": Q.time}, "xf": 0.0} if A.has("pk_espera") else {"n": Q.n, "time": Q.time}
	seq = null
func _side(p, dz: float, dx := 0.0) -> String: return "r" if -cos(p.face) * dx + sin(p.face) * dz > 0 else "l"
func _events(p) -> void:
	var E := ev; var held: bool = sim.ball.gk == p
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
	if not Q.ending:
		var st: Dictionary = Q.steps[Q.i]
		# v383: el momento de contacto de la animación cae justo cuando llega el balón (reloj del juego, no de la pantalla)
		if st.has("key") and Q.C != null and Q.time < st.key and p.hitT > 0: Q.time = minf(st.key, Q.time + (st.key - Q.time) * dt / maxf(p.hitT + dt, dt))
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
		var stf: Dictionary = Q.steps[Q.i]; var dv := _cv(stf.n, maxf(Q.time, stf.key)) - _cv(stf.n, stf.key); var rv := _rot(dv.x, dv.y, 0.0)
		off.x = Q.bx + rv.x + Q.sx; off.z = Q.bz + rv.y + Q.sz; off.y = 0.0
		p.x += off.x; p.z += off.z; Q.bx -= off.x; Q.bz -= off.z; off.x = 0.0; off.z = 0.0
	if not Q.ending and Q.kind == "dive" and Q.toco and sim.ball.gk != p and not (p.down > 0) and not (p.dive > 0) and Q.time > float(Q.steps[Q.i].key) + .3 and Q.steps[Q.i].get("fis"): Q.ending = true   # v388: ya está listo: suelta la levantada y se va con pasos a tapar
	if Q.toco and not Q.has("cayo") and not Q.ending and Q.steps[Q.i].get("fis") and PZ.has(Q.n) and Q.time >= float(PZ[Q.n].tc) + float(PZ[Q.n].caer):   # v388: el cuerpo toca el pasto
		Q.cayo = 1; var fc: float = {"corto": .65, "piso": .6, "hinca": .12, "paso": .3 if String(Q.n).contains("raso") else 0.0}.get(p.lance if p.lance else "vuelo", 1.0)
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
func anim(p, dt: float) -> bool:
	var react: bool = (p.react and not (seq and p.react is String)) or p.stun > 0 or p.elecT > 0 or p.flyY > .05 or p.flyVy > 0 or p.slip > 0 or p.spinT > 0
	if react:
		if on: on = false; seq = null; hold = null; off = {"x": 0.0, "z": 0.0, "y": 0.0}; t.cur = ""
		return false
	on = true
	if sim.hitstop > 0: dt *= .34 if seq and seq.kind == "dive" else .06   # v387: en el aire no se congela tieso, se sigue doblando despacio   # v383: el golpe del balón también lo congela a él
	if not (seq and seq.kind == "dive"): face = p.face   # en el lance no gira: si no, el cuerpo volteaba en el aire
	else: face = lerp_angle(face, p.face, minf(1, dt * (2.0 if not PZ.has(seq.n) else (7.0 if seq.time > A[seq.n].length - .5 else 0.0)))) if seq.toco else (lerp_angle(face, p.face, minf(1, dt * 14.0)) if String(seq.n).begins_with("pz_tapa") else face)
	_events(p)
	var vx: float = p.vx; var vz: float = p.vz; var sp := Vector2(vx, vz).length(); var cy := cos(face); var sy := sin(face)
	var lx := vx * cy - vz * sy; var lz := vx * sy + vz * cy
	var sx := absf(lx) / VMAXL; var sz := absf(lz) / VMAXF; var mv := minf(1, maxf(sx, sz) / .12); var fx := sx / (sx + sz + 1e-6)
	var run := minf(1, (sp - 5.4) / 1.4) if sp > 5.4 and lz > sp * .6 else 0.0
	var tgt := {"gk_base": 1 - mv, "gk_lado": mv * fx if lx < 0 else 0.0, "gk_lado_l": mv * fx if lx > 0 else 0.0, "gk_frente": mv * (1 - fx) * (1 - run) if lz > 0 else 0.0, "atras": mv * (1 - fx) if lz < 0 else 0.0, "run": run}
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
	if hold and hold.has("xf") and not seq:   # el vaivén de la cadera (los pies quedan plantados)
		var ce := _cv("pk_espera", hold.time) * float(smoothstep(0.0, 1.0, hold.xf)); var re := _rot(ce.x, ce.y, 0.0); off.x = re.x; off.z = re.y; off.x *= 1.0 - pw; off.z *= 1.0 - pw; off.y *= 1.0 - minf(1, dt * 8.0)
	elif not seq:
		var k := minf(1, dt * 10); off.x *= 1 - k; off.z *= 1 - k; off.y *= 1 - k
	# pose: pasos mezclados, encima la secuencia (y la anterior desvaneciéndose) o el balón en las manos
	var loops := [{}, [0.0, 0.0]]
	for n in LOOPS:
		if A.get(n) and w[n] > .001: _mix(loops, _pose(n, fposmod(lt[n], A[n].length)), w[n])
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
	_sacude(p, dt); _alcanza(p); _abraza(p, dt)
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
	if not Q or Q.n == "" or Q.C == null or Q.i >= Q.steps.size() or not MANOS.has(Q.kind): return
	var st: Dictionary = Q.steps[Q.i]
	if not st.has("key"): return
	var key: float = st.key; var x: float = Q.time; var pre := x < key; var w0 := clampf((x - st.from) / maxf(key - st.from, .01), 0, 1) if pre else 1.0
	var w := smoothstep(0.0, 1.0, w0) if pre else 1.0 - smoothstep(key + .1, minf(st.to, key + .75), x)
	var wm := smoothstep(.45, 1.0, w0) if pre else 1.0 - smoothstep(key + .12, key + .5, x)
	if w <= .001 and wm <= .001: return
	var dive: bool = Q.kind == "dive"; var C: Vector3 = Q.C
	t.position = Vector3(p.x + off.x, p.flyY, p.z + off.z); t.rotation.y = face + off.y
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
			hz = hz.normalized() * sqrt(maxf(Lf * Lf - dyf * dyf, .01)); _gira(Quaternion.IDENTITY.slerp(Quaternion(vf / Lf, Vector3(hz.x, dyf, hz.y).normalized()), w))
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
	t.position = Vector3(p.x + off.x, p.flyY, p.z + off.z); t.rotation.y = face + off.y
	var a := _gp("LeftArm"); var b := _gp("RightArm"); var S := (b - a).normalized(); var up := (a + b) * .5 - _gp("Hips"); var fr := up.cross(S).normalized()
	var M := Transform3D(Basis(S, fr.cross(S).normalized() * -1.0, fr), (a + b) * .5)   # marco del pecho
	if M.basis.y.dot(up) < 0: M.basis.y *= -1.0
	var iv := M.basis.inverse()
	if saca: bola = M * Vector3(0, -.50, .92); _toma(M * Vector3(0, -.50, .92), M.basis.x, (M.basis * Vector3(0, .25, 1)).normalized(), smoothstep(0.0, 1.0, agz)); return
	if abz <= 0.0:   # primer cuadro con el balón: de dónde lo trae y cómo venían las manos
		var c: bool = seq != null and seq.C != null and seq.toco and MANOS.get(seq.kind, 0) == 2
		bo = iv * ((seq.C if c else Vector3(sim.ball.x, sim.ball.y, sim.ball.z)) - M.origin); if not c: bo.z = maxf(bo.z, .6)
		bs = iv * (_gp("RightHand") - _gp("LeftHand")).normalized() if c else Vector3(1, 0, 0); bf = bo.normalized() if c else Vector3(0, 0, 1); agz = 1.0 if c else 0.0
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
	var flat = kind == "slap" or (kind == "dive" and not held and Q and float(Q.time) < K.dive.key + .2); var fist := kind == "puno"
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
