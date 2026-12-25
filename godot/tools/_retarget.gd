extends SceneTree
# Pasa las carreras de Uthana (esqueleto estilo Unreal) a nuestro esqueleto (estilo Mixamo) y corta un ciclo que se repite limpio.
# Salida: anims/sprint_<g>.res (Animation) + anims/sprint_<g>.json (dur, root).  G=peq|med|gra|atl|fla  REF=titán de referencia
const MAPA := {"Hips": "pelvis", "Spine": "spine_01", "Spine01": "spine_03", "Spine02": "spine_05", "neck": "neck_01", "Head": "head",
	"LeftShoulder": "clavicle_l", "LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l", "LeftToeBase": "ball_l",
	"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r", "RightToeBase": "ball_r"}
# huesos de extremidad: después de copiar el giro, se corrige para que apunten exactamente igual (hacia su hijo)
const HIJO := {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase"}
var S: Skeleton3D; var sap: AnimationPlayer; var T: Skeleton3D
var order: Array[int] = []; var lrest: Array[Transform3D] = []; var grest_t: Array[Transform3D] = []
var A := Basis(); var hip_k := 1.0

func _frame(sk: Skeleton3D, nmL: String, nmR: String, nmUp0: String, nmUp1: String) -> Basis:
	var g := func(n): return sk.get_bone_global_rest(fb(n) if sk == S else sk.find_bone(n)).origin
	var up: Vector3 = (g.call(nmUp1) - g.call(nmUp0)).normalized(); var lat: Vector3 = (g.call(nmL) - g.call(nmR)).normalized()
	var fw := lat.cross(up).normalized(); lat = up.cross(fw).normalized()
	return Basis(lat, up, fw)

func _init():
	var gname := OS.get_environment("G"); var NOM := OS.get_environment("NOM"); if NOM == "": NOM = "sprint"
	var src: Node = load("res://anims/uthana/%s_%s.glb" % [NOM, gname]).instantiate(); root.add_child(src)
	S = src.find_child("*", true, false) as Skeleton3D
	if S == null: S = src.find_children("*", "Skeleton3D", true, false)[0]
	sap = src.find_children("*", "AnimationPlayer", true, false)[0]
	if S.find_bone("pelvis") < 0:   # esqueleto con nuestros nombres: el mapa se invierte
		for k in MAPA: R[MAPA[k]] = k
	var an: String = sap.get_animation_list()[0]; var aobj := sap.get_animation(an)
	var dd0 := []
	for b in S.get_bone_count():
		var d := 0; var q := S.get_bone_parent(b)
		while q >= 0: d += 1; q = S.get_bone_parent(q)
		dd0.append([d, b])
	dd0.sort()
	for e in dd0: _sord.append(e[1])
	for b in S.get_bone_count(): S.set_bone_pose(b, S.get_bone_rest(b))
	var t := Titan.new(); root.add_child(t); t.setup(OS.get_environment("REF")); T = t.skel; t.ap.stop()
	var n := T.get_bone_count(); var dep := []
	for b in n:
		lrest.append(T.get_bone_rest(b)); grest_t.append(T.get_bone_global_rest(b))
		var d := 0; var q := T.get_bone_parent(b)
		while q >= 0: d += 1; q = T.get_bone_parent(q)
		dep.append([d, b])
	dep.sort()
	for e in dep: order.append(e[1])
	# marco del cuerpo de cada esqueleto (izquierda, arriba, adelante) para alinear
	var Bs := _frame(S, "thigh_l", "thigh_r", "pelvis", "head"); var Bt := _frame(T, "LeftUpLeg", "RightUpLeg", "Hips", "Head")
	A = Bt * Bs.inverse()
	var hs: float = S.get_bone_global_rest(fb("pelvis")).origin.y - minf(S.get_bone_global_rest(fb("foot_l")).origin.y, 0.0)
	var ht: float = grest_t[T.find_bone("Hips")].origin.y
	hip_k = ht / maxf(S.get_bone_global_rest(fb("pelvis")).origin.y, 1e-4)
	print("ALINEA ", A.get_euler() * 57.3, " hip_k ", hip_k, " dur ", aobj.length, " anim ", an)
	print("TRACKS ", aobj.get_track_count(), " ej ", aobj.track_get_path(0))
	# buscar el ciclo: la pose que más se parece a la del segundo 1.0
	var t0 := 1.0
	_src_at(1.0); var pa := sgp(fb("foot_l")).origin; _src_at(1.3); for i in 4: print("K ", aobj.track_get_path(i), " t", aobj.track_get_type(i), " n", aobj.track_get_key_count(i), " ", aobj.rotation_track_interpolate(i,1.0) if aobj.track_get_type(i)==Animation.TYPE_ROTATION_3D else "", " ", aobj.rotation_track_interpolate(i,1.3) if aobj.track_get_type(i)==Animation.TYPE_ROTATION_3D else "", " comp ", aobj.track_is_compressed(i))
	print("TRK ", _trk.size(), " S ", S.name, " bones ", S.get_bone_count(), " foot ", pa, " -> ", sgp(fb("foot_l")).origin, " rest ", S.get_bone_global_rest(fb("pelvis")).origin)
	var d0 := _desc(t0); var best := 9e9; var per := 0.7
	var tt := 0.35
	while tt < 1.6:
		var dd := _dist(d0, _desc(t0 + tt))
		if dd < best: best = dd; per = tt
		tt += 1.0 / 120.0
	# el ciclo más corto que cierra casi igual de bien
	tt = 0.35
	while tt < per - 0.05:
		if _dist(d0, _desc(t0 + tt)) < maxf(best * 2.5, 0.04): per = tt; break
		tt += 1.0 / 120.0
	print("CICLO ", per, " s  error ", best)
	# hornear
	var fps := 60; var nf := int(round(per * fps)); var tracks := {}
	var hipsP := []; var rots := {}; var feet := []
	for k in nf + 1:
		var G := _pose(t0 + per * k / nf)
		for b in order:
			var p := T.get_bone_parent(b)
			var loc: Transform3D = (G[p].affine_inverse() if p >= 0 else Transform3D()) * G[b]
			if not rots.has(b): rots[b] = []
			rots[b].append(loc.basis.get_rotation_quaternion())
			if T.get_bone_name(b) == "Hips": hipsP.append(loc.origin)
		feet.append([G[T.find_bone("LeftFoot")].origin, G[T.find_bone("RightFoot")].origin, G[T.find_bone("Hips")].origin])
	# cadera sin avanzar: quitar la deriva horizontal del ciclo
	var drift: Vector3 = hipsP[-1] - hipsP[0]; drift.y = 0
	for k in hipsP.size(): hipsP[k] -= drift * (float(k) / nf)
	var GG := _pose(1.0); print("TGT hips ", GG[T.find_bone("Hips")].origin, " footL ", GG[T.find_bone("LeftFoot")].origin, " kneeL ", GG[T.find_bone("LeftLeg")].origin, " restfoot ", grest_t[T.find_bone("LeftFoot")].origin, " SRC knee ", sgp(fb("calf_l")).origin, " thigh ", sgp(fb("thigh_l")).origin)
	_src_at(1.0); print("PELV pose ", sgp(fb("pelvis")).origin, " rest ", S.get_bone_global_rest(fb("pelvis")).origin, " foot ", sgp(fb("foot_l")).origin, " skelxf ", S.global_transform.basis.get_scale(), " hips0 ", hipsP[0], " grest ", grest_t[T.find_bone("Hips")].origin)
	var mh := Vector3()
	for h in hipsP: mh += h
	mh /= hipsP.size(); mh.y = 0; mh -= Vector3(grest_t[T.find_bone("Hips")].origin.x, 0, grest_t[T.find_bone("Hips")].origin.z)
	for k in hipsP.size(): hipsP[k] -= mh
	# cierre limpio: las últimas 6 muestras se funden hacia la primera
	for b in rots:
		var L: Array = rots[b]
		for k in 6:
			var i: int = L.size() - 6 + k; var w := (k + 1) / 6.0
			L[i] = (L[i] as Quaternion).slerp(L[0], w)
	for k in 6:
		var i2: int = hipsP.size() - 6 + k; hipsP[i2] = (hipsP[i2] as Vector3).lerp(hipsP[0], (k + 1) / 6.0)
	var a := Animation.new(); a.length = per; a.loop_mode = Animation.LOOP_LINEAR
	for b in order:
		var nm := T.get_bone_name(b)
		if nm.contains("Hand") and nm != "LeftHand" and nm != "RightHand": continue   # dedos: quietos
		if nm.ends_with("_End") or nm == "head_end": continue
		var ti := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(ti, NodePath(nm))
		for k in nf: a.rotation_track_insert_key(ti, per * k / nf, rots[b][k])
		if nm == "Hips":
			var tp := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, NodePath(nm))
			for k in nf: a.position_track_insert_key(tp, per * k / nf, Vector3(0, (hipsP[k] as Vector3).y / ht * 100.0, 0))   # como las demás: cm crudos, 100 = de pie
	# velocidad a la que el pie de apoyo no patina: lo que va el pie hacia atrás cuando está abajo
	var v := 0.0; var cnt := 0
	for side in 2:
		var ymin := 9e9
		for f in feet: ymin = minf(ymin, (f[side] as Vector3).y)
		for k in range(1, feet.size()):
			var a0: Vector3 = feet[k - 1][side] - feet[k - 1][2]; var a1: Vector3 = feet[k][side] - feet[k][2]
			if (feet[k][side] as Vector3).y < ymin + 0.025 * ht / 0.4:
				v += -(a1.z - a0.z) * fps; cnt += 1
	v /= maxf(cnt, 1)
	# zancada por contacto: lo que barre cada pie mientras está apoyado (de cuando toca a cuando despega)
	var zan := 0.0
	for side in 2:
		var ym := 9e9
		for f in feet: ym = minf(ym, (f[side] as Vector3).y)
		var en := false; var z0 := 0.0; var zl := 0.0
		for k in feet.size():
			var rel: Vector3 = feet[k][side] - feet[k][2]; var abajo: bool = (feet[k][side] as Vector3).y < ym + 0.06 * ht / 0.4
			if abajo and not en: en = true; z0 = rel.z
			if abajo: zl = rel.z
			if not abajo and en: en = false; zan += absf(z0 - zl)
		if en: zan += absf(z0 - zl)
	print("ZANCADA contacto ", zan / ht, " altcad/ciclo  (pie-vel ", v * per / ht, ")  dur ", per)
	print("PIES ", feet[0], " ", feet[int(nf/2)], " cnt ", cnt)
	_src_at(t0); var pA := sgp(fb("pelvis")).origin; _src_at(t0 + per); var pB := sgp(fb("pelvis")).origin
	var hp: float = S.get_bone_global_rest(fb("pelvis")).origin.y
	print("RAIZ fuente ", Vector2(pB.x - pA.x, pB.z - pA.z).length() / hp, " altcad/ciclo  vs pie ", v * per / ht)
	var meta := {"dur": per, "root": [0.0, v * per / ht], "loop": 1}
	ResourceSaver.save(a, "res://anims/%s_%s.res" % [NOM, gname])
	var fj := FileAccess.open("res://anims/%s_%s.json" % [NOM, gname], FileAccess.WRITE); fj.store_string(JSON.stringify(meta)); fj.close()
	print("LISTO ", gname, " v_pie ", v, " (unid/s)  ht ", ht, " root ", meta.root)
	quit()

var _trk := []
var R := {}
func fb(n: String) -> int: return S.find_bone(R.get(n, n))
func _src_at(time: float) -> void:
	var a := sap.get_animation(sap.get_animation_list()[0])
	if _trk.is_empty():
		for i in a.get_track_count():
			var bn := S.find_bone(String(a.track_get_path(i).get_concatenated_subnames()))
			if bn >= 0: _trk.append([i, bn, a.track_get_type(i)])
	var tt := fmod(time, a.length)
	for e in _trk:
		match e[2]:
			Animation.TYPE_ROTATION_3D: S.set_bone_pose_rotation(e[1], a.rotation_track_interpolate(e[0], tt))
			Animation.TYPE_POSITION_3D: S.set_bone_pose_position(e[1], a.position_track_interpolate(e[0], tt))
			Animation.TYPE_SCALE_3D: S.set_bone_pose_scale(e[1], a.scale_track_interpolate(e[0], tt))
	_SG.clear()
	for b in _sord:
		var tr := Transform3D(Basis(S.get_bone_pose_rotation(b)).scaled(S.get_bone_pose_scale(b)), S.get_bone_pose_position(b))
		var p := S.get_bone_parent(b); _SG[b] = (_SG[p] * tr) if p >= 0 else tr
var _SG := {}; var _sord: Array[int] = []
func sgp(b: int) -> Transform3D: return _SG[b]

func _desc(time: float) -> Array:
	_src_at(time); var o := []
	for pr in [["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["upperarm_l", "lowerarm_l"], ["upperarm_r", "lowerarm_r"]]:
		o.append((sgp(fb(pr[1])).origin - sgp(fb(pr[0])).origin).normalized())
	return o
func _dist(a: Array, b: Array) -> float:
	var s := 0.0
	for i in a.size(): s += (a[i] as Vector3).distance_squared_to(b[i])
	return s

func _pose(time: float) -> Dictionary:
	_src_at(time)
	var G := {}
	for b in order:
		var p := T.get_bone_parent(b); var nm := T.get_bone_name(b)
		var g: Transform3D = (G[p] if p >= 0 else Transform3D()) * lrest[b]
		if MAPA.has(nm):
			var sb := fb(MAPA[nm])
			var rs: Basis = sgp(sb).basis.orthonormalized(); var r0: Basis = S.get_bone_global_rest(sb).basis.orthonormalized()
			g.basis = (A * (rs * r0.inverse()) * A.inverse()) * grest_t[b].basis
			if nm == "Hips":
				var dp: Vector3 = sgp(sb).origin - S.get_bone_global_rest(sb).origin
				g.origin = grest_t[b].origin + A * dp * hip_k
			if HIJO.has(nm):
				var ch := T.find_bone(HIJO[nm]); var sc := fb(MAPA[HIJO[nm]])
				var des: Vector3 = (A * (sgp(sc).origin - sgp(sb).origin)).normalized()
				var cur: Vector3 = (g.basis * lrest[ch].origin).normalized()
				if des.length() > .5 and cur.length() > .5: g.basis = Basis(Quaternion(cur, des)) * g.basis
		G[b] = g
	return G
