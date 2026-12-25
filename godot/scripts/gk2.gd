# Portero nuevo (port de assets/gk2.js de la web, v238):
# - pasos mezclados según hacia dónde se mueve (de lado / al frente / atrás) mirando al balón
# - atajadas encadenadas: la animación arranca para que manos/pie/puño lleguen justo con el balón (tiempos de contacto medidos)
# - lo que avanza y gira la cadera en las atajadas se saca de la animación y se aplica al cuerpo (no patina ni da vueltas solo)
# La pose se arma a mano (Godot no mezcla más de 2 animaciones con un AnimationPlayer).
class_name GK2
extends RefCounted

const ACT := ["gk_estrella", "gk_recoge", "gk_dive_l", "gk_getup_ball", "gk_catch_jump", "gk_scoop", "gk_throw", "gk_roll", "gk_punch1", "gk_miss", "gk_dropkick", "gk_block_l", "gk_slap_high"]
const K := {
	"dive": {"n": "gk_dive_l", "from": .9, "to": 2.3, "ts": 2.5, "key": 1.7}, "diveEnd": {"n": "gk_dive_l", "from": 2.3, "to": 2.8, "ts": 2.8}, "getup": {"n": "gk_getup_ball", "from": .5, "to": 2.9, "ts": 3.0, "drift": 1},
	"pie": {"n": "gk_estrella", "from": .3, "to": 1.15, "ts": 2.3, "key": .95}, "pieEnd": {"n": "gk_estrella", "from": 2.55, "to": 3.3, "ts": 2.4},
	"puno": {"n": "gk_punch1", "from": .85, "to": 2.5, "ts": 2.4, "key": 1.38},
	"slap": {"n": "gk_slap_high", "from": 1.25, "to": 2.75, "ts": 2.3, "key": 2.067},
	"alta": {"n": "gk_catch_jump", "from": 1.2, "to": 2.7, "ts": 2.3, "key": 1.95},
	"recoge": {"n": "gk_recoge", "from": .3, "to": 3.6, "ts": 2.4, "key": 1.55, "drift": 1},
	"achique": {"n": "gk_recoge", "from": .3, "to": 3.6, "ts": 2.7, "key": 1.55, "drift": 1},
	"agarra": {"n": "gk_recoge", "from": 1.3, "to": 3.6, "ts": 2.6},
	"throw": {"n": "gk_throw", "from": .8, "to": 3.0, "ts": 2.4, "key": 2.0, "drift": 1}, "roll": {"n": "gk_roll", "from": .6, "to": 3.1, "ts": 2.3, "key": 1.78, "drift": 1},
	"kick": {"n": "gk_dropkick", "from": 1.45, "to": 2.9, "ts": 2.2, "key": 2.03, "drift": 1},
	"block": {"n": "gk_block_l", "from": .35, "to": 2.2, "ts": 2.7, "key": 1.07},
	"miss": {"n": "gk_miss", "from": .5, "to": 3.4, "ts": 2.0}}
const REL := {"mano": .6, "corto": .6, "largo": .45}
const VMAXL := 5.2; const VMAXF := 4.2
const LOOPS := ["gk_base", "gk_lado", "gk_lado_l", "gk_frente", "atras", "run"]

var t: Titan; var sk: Skeleton3D; var sim
var A := {}; var TR := {}; var CV := {}
var w := {"gk_base": 1.0, "gk_lado": 0.0, "gk_lado_l": 0.0, "gk_frente": 0.0, "atras": 0.0, "run": 0.0}
var lt := {"gk_base": 0.0, "gk_lado": 0.0, "gk_lado_l": 0.0, "gk_frente": 0.0, "atras": 0.0, "run": 0.0}
var ts := {"gk_base": 1.0, "gk_lado": 1.0, "gk_lado_l": 1.0, "gk_frente": 1.0, "atras": 1.0, "run": 1.0}
var seq = null; var hold = null; var ev := {}
var off := {"x": 0.0, "z": 0.0, "y": 0.0}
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
	for n in A:
		if A[n]: TR[n] = _tracks(A[n])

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
	var s0: Dictionary = steps[0]; var wait := 0.0
	if s0.has("key") and lead != null:
		var need: float = (s0.key - s0.from) / s0.ts
		if lead > need: wait = lead - need
		else: s0.from = maxf(0, s0.key - lead * s0.ts)
	if seq: _end(p, true)
	seq = {"kind": kind, "steps": steps, "i": -1, "n": "", "time": 0.0, "prev": null, "xf": 1.0, "w": 1.0 if hold else 0.0, "wait": wait, "bx": 0.0, "bz": 0.0, "by": 0.0, "ending": false, "followed": false, "sd": "l"}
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
	elif Q.i == 0 and hold: Q.prev = hold.duplicate(); hold = null
	else: Q.prev = null
	Q.xf = 0.0 if Q.prev else 1.0; Q.n = st2.n; Q.time = st2.from
func _rot(dx: float, dz: float, by: float) -> Vector2:
	var y := face + by; var c := cos(y); var s := sin(y)
	return Vector2((dx * c + dz * s) * u, (-dx * s + dz * c) * u)
func _end(p, interrupt: bool) -> void:
	var Q = seq
	if not Q: return
	if not interrupt and absf(off.x) + absf(off.z) > .01 and not (p.dive > 0): p.x += off.x; p.z += off.z; off.x = 0.0; off.z = 0.0
	if Q.n != "" and sim.ball.gk == p and not interrupt: hold = {"n": Q.n, "time": Q.time}
	seq = null
func _side(p, dz: float, dx := 0.0) -> String: return "r" if -cos(p.face) * dx + sin(p.face) * dz > 0 else "l"
func _events(p) -> void:
	var E := ev; var held: bool = sim.ball.gk == p
	if p.dive > 0 and not E.get("dive"):
		E.dive = 1; var sd := _side(p, p.diveDir if p.diveDir else 1.0); var arr := maxf(.05, p.diveArrive if p.diveArrive else .12)
		_begin(p, "dive", [_mir(K.dive, sd)], arr); if seq: seq.sd = sd
		return
	if not (p.dive > 0): E.dive = 0
	if p.smother > 0 and not E.get("sm"): E.sm = 1; _begin(p, "achique", [_step(K.achique)], .22); return
	if not (p.smother > 0): E.sm = 0
	if p.swipeT > 0 and not E.get("sw"):
		E.sw = 1; var sd2 := _side(p, p.swipeTgt.z - p.z, p.swipeTgt.x - p.x) if p.swipeTgt else "l"; _begin(p, "swipe", [_mir(K.block, sd2)], maxf(.05, p.swipeHit if p.swipeHit else .25)); return
	if not (p.swipeT > 0): E.sw = 0
	if p.clearT > 0 and not E.get("cl"): E.cl = 1; _begin(p, "despeje", [_step(K.kick)], p.clearT); return
	if not (p.clearT > 0): E.cl = 0
	if p.prepT > 0 and not E.get("pr"):
		E.pr = 1; var k: String = p.prepKind if p.prepKind else "puno"; var sd3 := _side(p, p.prepZ if p.prepZ else 1.0); var lead := maxf(.04, p.prepT)
		if k == "pie": _begin(p, "pie", [_mir(K.pie, sd3), _mir(K.pieEnd, sd3)], lead)
		elif k == "recoge": _begin(p, "recoge", [_step(K.recoge)], lead)
		elif k == "alta": _begin(p, "alta", [_step(K.alta)], lead)
		elif k == "slap": _begin(p, "slap", [_mir(K.slap, sd3)], lead)
		else: _begin(p, "puno", [_step(K.puno)], lead)
		return
	if not (p.prepT > 0) and not p.alert: E.pr = 0
	if p.highT > 0 and not E.get("hi") and not held and not hold and not (seq and seq.kind == "alta"): E.hi = 1; _begin(p, "alta", [_step(K.alta)], .1); return
	if not (p.highT > 0): E.hi = 0
	if p.saveT > .6 and not E.get("sv") and str(p.saveKind) in ["puno", "pie", "slap"] and not (seq and seq.kind in ["puno", "pie", "slap", "dive"]):
		E.sv = 1; var sd4 := _side(p, p.saveZ if p.saveZ else 1.0); var kk: String = p.saveKind
		var spec := _mir(K.pie, sd4) if kk == "pie" else (_mir(K.slap, sd4) if kk == "slap" else _step(K.puno))
		spec.from = maxf(spec.from, spec.key - .06 * spec.ts); _begin(p, kk, [spec], null); return
	if not (p.saveT > .6): E.sv = 0
	if p.saveT > 0 and p.saveKind == "fallo" and not (p.dive > 0) and not E.get("mi") and (p.saveY if p.saveY else 0.0) > 1.6 and not seq: E.mi = 1; _begin(p, "miss", [_step(K.miss)], null); return
	if not (p.saveT > 0): E.mi = 0
	if p.distrib and not E.get("di"):
		E.di = 1; var ty: String = p.distrib.type; var spec2: Dictionary = K.throw if ty == "mano" else (K.roll if ty == "corto" else K.kick)
		var rel: float = REL.get(ty, .5) - p.distrib.get("t", 0.0); _begin(p, "saque", [_step(spec2)], maxf(.05, rel)); return
	if not p.distrib: E.di = 0
	if held and not E.get("hd"):
		E.hd = 1
		if not seq or not (seq.kind in ["dive", "recoge", "achique", "alta", "agarra"]): _begin(p, "agarra", [_step(K.agarra)], null)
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
		var st: Dictionary = Q.steps[Q.i]; Q.time += dt * st.ts
		_dive_follow(p)
		if Q.time >= st.to - 1e-3:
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
	off.x = Q.bx + ox; off.z = Q.bz + oz; off.y = Q.by + oy
	if Q.ending and Q.w <= 0: _end(p, false); return 0.0
	if Q.ending and sim.ball.gk == p: _end(p, false); return 1.0
	return Q.w

# devuelve true si este cuadro lo dibuja el portero nuevo
func anim(p, dt: float) -> bool:
	var react: bool = p.react or p.stun > 0 or p.elecT > 0 or p.flyY > .05 or p.flyVy > 0 or p.slip > 0 or p.spinT > 0
	if react:
		if on: on = false; seq = null; hold = null; off = {"x": 0.0, "z": 0.0, "y": 0.0}; t.cur = ""
		return false
	on = true
	face = p.face
	_events(p)
	var vx: float = p.vx; var vz: float = p.vz; var sp := Vector2(vx, vz).length(); var cy := cos(face); var sy := sin(face)
	var lx := vx * cy - vz * sy; var lz := vx * sy + vz * cy
	var sx := absf(lx) / VMAXL; var sz := absf(lz) / VMAXF; var mv := minf(1, maxf(sx, sz) / .12); var fx := sx / (sx + sz + 1e-6)
	var run := minf(1, (sp - 5.4) / 1.4) if sp > 5.4 and lz > sp * .6 else 0.0
	var tgt := {"gk_base": 1 - mv, "gk_lado": mv * fx if lx < 0 else 0.0, "gk_lado_l": mv * fx if lx > 0 else 0.0, "gk_frente": mv * (1 - fx) * (1 - run) if lz > 0 else 0.0, "atras": mv * (1 - fx) if lz < 0 else 0.0, "run": run}
	var seqW := 0.0
	if seq: seqW = _seq_step(p, dt)
	if hold and sim.ball.gk != p and not seq: hold = null
	var offw := maxf(seqW, 1.0 if hold else 0.0)
	var rs := clampf(1.1 + absf(lx) / VMAXL * 2.6, 1.1, 3.7); var rf := clampf(1.1 + absf(lz) / VMAXF * 1.9, 1.1, 3.0)
	ts.gk_lado = rs; ts.gk_lado_l = rs; ts.gk_frente = rf; ts.atras = rf; ts.run = clampf(sp / 7.6, .8, 1.7)
	for n in LOOPS:
		w[n] = lerpf(w[n], tgt[n], minf(1, dt * 8)); lt[n] += dt * ts[n] * (0.0 if p.frozen > 0 else 1.0)
	if not seq:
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
		elif hold: _mix(top, _pose(hold.n, hold.time), 1.0)
		if not top[0].is_empty():
			acc = [{}, [0.0, 0.0]]; _mix_raw(acc, loops, 1 - offw); _mix_raw(acc, top, offw)
	for b in saved: sk.set_bone_pose_rotation(b, saved[b])
	saved.clear()
	for b in acc[0]: sk.set_bone_pose_rotation(b, acc[0][b][0])
	var hy: float = acc[1][0] / acc[1][1] if acc[1][1] > 0 else 90.0
	sk.set_bone_pose_position(hips, Vector3(t.hips_rest.x, hy * t.hips_rest.y / 100.0, t.hips_rest.z))
	_head(p, dt); _fingers(p, dt)
	t.cur = "gk2"
	return true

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
		H[sd] = {"b": h, "palm": palm, "F": F, "g": 0.0}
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
