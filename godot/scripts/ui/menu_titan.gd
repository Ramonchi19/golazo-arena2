# Titán 3D de los menús, igual que la web (lobby3d.js / vs3d.js): modelo u_/v_ con su textura "viva",
# luces de COLOR3D.luces, sin tonemapping, contorno delgado, reposo de ida y vuelta, de frente a la cámara y se gira arrastrando.
class_name MenuTitan
extends SubViewportContainer
const CAP := {"leon": {"base": "v_leon", "idle": "u_leon", "lob": ["a_leon_lobby1", "a_leon_lobby2"], "corte": {0: 3.05}},
	"turbo": {"base": "v_turbo", "idle": "u_turbo", "lob": ["a_turbo_lobby1", "a_turbo_lobby2"]}}
const CONT := preload("res://shaders/contorno.gdshader")
var vp: SubViewport
var cam: Camera3D
var modelo: Node3D
var ap: AnimationPlayer
var sk: Skeleton3D
var base_rot := 0.0
var giro := 0.0
var lob: Array = []
var t_auto := 0.0
var ocupado := false
var auto_lobby := false
var arrastra := true
var _on := false
var _lx := 0.0
var _mov := 0.0
signal tocado
# postura (encima de la animación): más derecho, cara a la cámara, pies en el piso, presumidos con la barbilla arriba
const CREIDOS := ["leon", "turbo", "ruleta", "campeon", "reina", "rey", "sangre", "vampira", "expreso"]
var postura := true
var poster := false     # pose de póster: manos en la cintura, cabeza ladeada (pase, tienda)
var ladeo := 7.0
var grosor := 0.0022     # contorno (fracción de la pantalla)
var duro := false        # luz de póster: más contraste
var tinte := Color.WHITE # aspecto de color (multiplica las texturas)
var aspecto := {}        # aspecto (data/aspectos.json): material, accesorios y partículas
var abre := 0.0         # grados para separar los brazos del cuerpo (faldas anchas)
var piel := ""           # aspecto 3D propio (res://skins/s_<id>_<n>.glb): usa las animaciones del titán original
var alto_real := 2.8
var tope_real := 2.8
var mira := 0.75        # cuánto voltea la cabeza a la cámara
var endereza := 0.35    # cuánto se quita la inclinación de la espalda
var barbilla := 0.0     # radianes extra hacia arriba
var _hb := {}
var _toe_h := 0.0
var _y0 := 0.0

func build(id: String, sz: Vector2, cpos: Vector3, look: Vector3, fov: float, alto := 2.8, contorno := true) -> void:
	stretch = true; custom_minimum_size = sz; size = sz; mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.size = Vector2i(sz); add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/cielo_hemi.gdshader"); sky.sky_material = sm; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 1.0; e.ambient_light_energy = 0.6 if duro else 0.85
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e; vp.add_child(we)
	for L in [[Color("fff4e6"), 1.25, Vector3(2.5, 5, 6)], [Color("9fd8ff"), 1.0, Vector3(-4, 3, -5)], [Color("ffc89a"), 0.8, Vector3(4, 2, -4)]]:
		var d := DirectionalLight3D.new(); d.light_color = L[0]; d.light_energy = L[1] * (1.35 if duro else 1.0); vp.add_child(d)
		d.look_at_from_position(L[2], Vector3.ZERO, Vector3.UP); d.light_specular = 0.5
	cam = Camera3D.new(); cam.fov = fov; vp.add_child(cam); cam.position = cpos; cam.look_at(look)
	var C: Dictionary = CAP.get(id, {})
	var archivo: String = C.get("base", "u_" + id)
	var path := "res://menu3d/%s.glb" % archivo
	if piel != "" and ResourceLoader.exists("res://skins/%s.glb" % piel): path = "res://skins/%s.glb" % piel
	if piel != "":
		var PJ = JSON.parse_string(FileAccess.get_file_as_string("res://data/pieles.json"))
		if PJ is Dictionary and PJ.has(piel): abre = float(PJ[piel].get("abre", 0.0))
	if not ResourceLoader.exists(path): return
	modelo = load(path).instantiate(); vp.add_child(modelo)
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(s)
			if mt is BaseMaterial3D:
				var nm: BaseMaterial3D = mt.duplicate(); nm.cull_mode = BaseMaterial3D.CULL_DISABLED
				if tinte != Color.WHITE: nm.albedo_color = nm.albedo_color * tinte
				if not aspecto.is_empty() and nm.albedo_texture:
					var am := Aspectos.material(nm, aspecto)
					if contorno:
						var o2 := ShaderMaterial.new(); o2.shader = CONT; o2.render_priority = -1; o2.set_shader_parameter("grosor", grosor); am.next_pass = o2
					mi.set_surface_override_material(s, am); continue
				if contorno:
					var o := ShaderMaterial.new(); o.shader = CONT; o.render_priority = -1; o.set_shader_parameter("grosor", grosor); nm.next_pass = o
				mi.set_surface_override_material(s, nm)
	sk = modelo.find_children("*", "Skeleton3D", true, false)[0] if modelo.find_children("*", "Skeleton3D", true, false).size() > 0 else null
	ap = modelo.find_child("AnimationPlayer", true, false)
	# altura: caja en pose de enlace
	var bb := _caja()
	var s := alto / maxf(bb.size.y, 0.01)
	modelo.scale = Vector3.ONE * s; modelo.position.y = -bb.position.y * s; _y0 = modelo.position.y
	alto_real = alto; tope_real = modelo.position.y + bb.end.y * s
	barbilla = deg_to_rad(9.0) if id in CREIDOS else deg_to_rad(2.0)
	if sk:
		for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot", "LeftLeg", "RightLeg"]:
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).ends_with(n) and not _hb.has(n): _hb[n] = i
	if ap == null and piel != "":
		ap = AnimationPlayer.new(); modelo.add_child(ap); ap.root_node = ap.get_path_to(modelo)
		ap.add_animation_library("", AnimationLibrary.new())
	if ap == null: return
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var lib: AnimationLibrary = ap.get_animation_library("")
	var propia: String = ap.get_animation_list()[0] if ap.get_animation_list().size() > 0 else ""
	var idle: Animation = null
	if C.has("idle"): idle = _anim_de(C.idle)
	elif piel != "": idle = _anim_de("u_" + id)
	elif propia != "": idle = ap.get_animation(propia).duplicate(true)
	if idle:
		idle.loop_mode = Animation.LOOP_PINGPONG
		lib.add_animation("idle", idle)
	if C.has("lob"):
		var corte: Dictionary = C.get("corte", {})
		for i in C.lob.size():
			var a := _anim_de(C.lob[i])
			if a == null: continue
			if corte.has(i): a.length = corte[i]
			a.loop_mode = Animation.LOOP_NONE
			lib.add_animation("lob%d" % i, a); lob.append("lob%d" % i)
	if idle:
		_de_frente()
		ap.play("idle"); ap.advance(0.0)
		_toe_h = _altura_pies()   # en reposo: a esta altura deben quedar siempre los pies
	t_auto = 8 + randf() * 7
	if not aspecto.is_empty(): Aspectos.vestir(self, aspecto)
	ap.animation_finished.connect(func(n):
		if n != "idle": ap.play("idle", 0.6); ocupado = false; t_auto = 8 + randf() * 7)

func _caja() -> AABB:
	var bb := AABB(); var primero := true
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var a: AABB = (modelo.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		if primero: bb = a; primero = false
		else: bb = bb.merge(a)
	return bb

# animación de otro .glb, con las pistas apuntando al esqueleto de este modelo
func _anim_de(nombre: String) -> Animation:
	var path := "res://menu3d/%s.glb" % nombre
	if not ResourceLoader.exists(path): return null
	var sc: Node = load(path).instantiate()
	var p2: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	var a: Animation = null
	if p2 and p2.get_animation_list().size() > 0:
		a = p2.get_animation(p2.get_animation_list()[0]).duplicate(true)
		var skp := String(ap.get_node(ap.root_node).get_path_to(sk)) if sk else "Armature/Skeleton3D"
		for k in a.get_track_count():
			var tp := String(a.track_get_path(k))
			var hueso := tp.get_slice(":", 1) if tp.contains(":") else tp.get_slice("/", tp.get_slice_count("/") - 1)
			a.track_set_path(k, NodePath(skp + ":" + hueso))
	sc.free()
	return a

# de frente: que la cabeza mire a la cámara en promedio durante el reposo (solo se gira el modelo)
func _de_frente() -> void:
	if sk == null: return
	var h := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Head"): h = i; break
	if h < 0: return
	var q0 := (sk.global_transform.basis * sk.get_bone_global_pose(h).basis).get_rotation_quaternion().inverse()
	ap.play("idle"); var L := ap.get_animation("idle").length
	var sx := 0.0; var sz := 0.0
	for i in 16:
		ap.seek(L * i / 16.0, true); sk.force_update_all_bone_transforms()
		var qa := (sk.global_transform.basis * sk.get_bone_global_pose(h).basis).get_rotation_quaternion()
		var f := (qa * q0) * Vector3(0, 0, 1); sx += f.x; sz += f.z
	base_rot = -atan2(sx, sz); ap.seek(0, true)

func accion() -> void:
	if lob.is_empty() or ocupado: return
	ocupado = true; ap.play(lob[randi() % lob.size()], 0.35)

func _altura_pies() -> float:
	var m := 1e9
	for n in ["LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]:
		if _hb.has(n): m = minf(m, (sk.global_transform * sk.get_bone_global_pose(_hb[n]).origin).y)
	return m

func _postura() -> void:
	if sk == null: return
	# 1) espalda más derecha: acerca la rotación de la columna a la de reposo
	for n in ["Spine", "Spine1", "Spine2"]:
		if _hb.has(n):
			var i: int = _hb[n]
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(), endereza))
	# 2) cuello y cabeza miran al frente del titán (hacia donde queda la cámara sin girarlo):
	#    al girarlo con el dedo la cabeza gira con el cuerpo, como en la web; no persigue a la cámara
	var piv := modelo.global_position
	var cam_fija := piv + Basis(Vector3.UP, giro) * (cam.global_position - piv)
	var cam_sk := sk.global_transform.affine_inverse() * cam_fija
	for par in [["Neck", mira * 0.4], ["Head", mira]]:
		if not _hb.has(par[0]): continue
		var i: int = _hb[par[0]]
		var g := sk.get_bone_global_pose(i)
		var rest_g := sk.get_bone_global_rest(i)
		var f := (g.basis * rest_g.basis.inverse() * Vector3(0, 0, 1)).normalized()
		var t := (cam_sk - g.origin).normalized()
		t = (t + Vector3(0, barbilla * (1.0 if par[0] == "Head" else 0.5), 0)).normalized()
		var ang := f.angle_to(t)
		if ang < 0.001: continue
		var eje := f.cross(t).normalized()
		var q := Quaternion(eje, minf(ang, deg_to_rad(45.0)) * float(par[1]))
		var nueva := Basis(q) * g.basis
		var p := sk.get_bone_parent(i)
		var pg := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
		sk.set_bone_pose_rotation(i, (pg.inverse() * nueva).get_rotation_quaternion())
	# 3) plantas planas: cada pie conserva hacia dónde apunta (giro sobre el eje vertical) pero sin inclinarse ni de punta ni de lado
	var arriba := (sk.global_transform.basis.orthonormalized().inverse() * Vector3.UP).normalized()
	for lado in ["Left", "Right"]:
		var fn: String = lado + "Foot"; var tn: String = lado + "ToeBase"
		if not _hb.has(fn): continue
		var i: int = _hb[fn]
		var bc := sk.get_bone_global_pose(i).basis.orthonormalized()
		var br := sk.get_bone_global_rest(i).basis.orthonormalized()
		var dlt := bc * br.inverse()
		var fw := dlt * Vector3(0, 0, 1); fw = (fw - arriba * fw.dot(arriba))
		if fw.length() < 0.001: continue
		var r0 := Vector3(0, 0, 1) - arriba * arriba.z
		var yaw := r0.normalized().signed_angle_to(fw.normalized(), arriba)
		var meta := Basis(arriba, yaw) * br
		var q := bc.get_rotation_quaternion().slerp(meta.get_rotation_quaternion(), 0.9)
		var pidx := sk.get_bone_parent(i)
		var pg := sk.get_bone_global_pose(pidx).basis.orthonormalized() if pidx >= 0 else Basis()
		sk.set_bone_pose_rotation(i, (pg.inverse() * Basis(q)).get_rotation_quaternion())
		if _hb.has(tn):   # dedos rectos, sin doblar
			var t: int = _hb[tn]
			sk.set_bone_pose_rotation(t, sk.get_bone_pose_rotation(t).slerp(sk.get_bone_rest(t).basis.get_rotation_quaternion(), 0.85))
	# 4) pies en el piso: sube o baja el cuerpo para que el pie más bajo quede a la altura del reposo
	var d := _toe_h - _altura_pies()
	modelo.position.y += d

func _process(dt: float) -> void:
	if modelo == null: return
	modelo.rotation.y = base_rot + giro
	if ap:
		ap.advance(dt)
		if postura: _postura()
		if poster: _poster()
		if abre != 0.0: _abrir()
	if auto_lobby and not ocupado and lob.size() > 0:
		t_auto -= dt
		if t_auto <= 0: accion()

func _gui_input(e: InputEvent) -> void:
	if not arrastra: return
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		_on = e.pressed
		if e.pressed: _lx = e.position.x; _mov = 0
		elif _mov < 8: tocado.emit()
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and _on:
		var dx: float = e.position.x - _lx; _lx = e.position.x; _mov += absf(dx); giro += dx * 0.012

# ---- pose de póster: IK de dos huesos que lleva cada mano a la cintura, codos hacia afuera ----
func _hueso(n: String) -> int:
	for i in sk.get_bone_count():
		var b := sk.get_bone_name(i)
		if b == n or b.ends_with(":" + n) or b.ends_with("_" + n): return i
	return -1

func _gp(i: int) -> Transform3D:
	return sk.get_bone_global_pose(i)

func _apunta(b: int, hijo: int, destino: Vector3) -> void:
	# gira el hueso b (en espacio del esqueleto) para que su hijo quede en dirección al destino
	var g := _gp(b); var v := (_gp(hijo).origin - g.origin).normalized(); var w := (destino - g.origin).normalized()
	if v.dot(w) > 0.9999: return
	var nb := Basis(Quaternion(v, w)) * g.basis.orthonormalized()
	var pa := sk.get_bone_parent(b)
	var pb := _gp(pa).basis.orthonormalized() if pa >= 0 else Basis()
	sk.set_bone_pose_rotation(b, (pb.inverse() * nb).get_rotation_quaternion())
	sk.force_update_all_bone_transforms()

func _poster() -> void:
	if sk == null: return
	var hips := _hueso("Hips"); var head := _hueso("Head")
	if hips < 0 or head < 0: return
	sk.force_update_all_bone_transforms()
	var up := (_gp(head).origin - _gp(hips).origin).normalized()
	for lado in ["Left", "Right"]:
		var A := _hueso(lado + "Arm"); var F := _hueso(lado + "ForeArm"); var H := _hueso(lado + "Hand"); var U := _hueso(lado + "UpLeg")
		if A < 0 or F < 0 or H < 0 or U < 0: continue
		var pa := _gp(A).origin; var pf := _gp(F).origin; var ph := _gp(H).origin
		var l1 := pa.distance_to(pf); var l2 := pf.distance_to(ph)
		var o := _gp(U).origin - _gp(hips).origin; o = (o - up * o.dot(up)).normalized()
		# mano en la cintura: arriba de la cadera, un poco hacia afuera
		var T := _gp(U).origin + up * (l1 * 0.62) + o * (l2 * 0.42)
		var d := clampf(pa.distance_to(T), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
		var dir := (T - pa).normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
		var pole := o - dir * o.dot(dir); pole = pole.normalized()
		var codo := pa + dir * a + pole * h
		_apunta(A, F, codo)
		_apunta(F, H, T)
	# cabeza un poco ladeada (actitud)
	var hd := _hueso("Head")
	if hd >= 0 and ladeo != 0.0:
		var q := sk.get_bone_pose_rotation(hd)
		sk.set_bone_pose_rotation(hd, q * Quaternion(Vector3(0, 0, 1), deg_to_rad(ladeo)))

# separa los brazos del cuerpo unos grados (para que las manos no atraviesen faldas anchas)
func _abrir() -> void:
	if sk == null: return
	var hp := _hueso("Hips"); var hd := _hueso("Head"); var s2 := _hueso("Spine2")
	if hp < 0 or hd < 0 or s2 < 0: return
	sk.force_update_all_bone_transforms()
	var abajo := (sk.get_bone_global_pose(hp).origin - sk.get_bone_global_pose(hd).origin).normalized()
	for lado in ["Left", "Right"]:
		var b := _hueso(lado + "Arm")
		if b < 0: continue
		var g := sk.get_bone_global_pose(b)
		var afuera := g.origin - sk.get_bone_global_pose(s2).origin
		afuera = (afuera - abajo * afuera.dot(abajo)).normalized()
		var eje := abajo.cross(afuera).normalized()
		var ng := Transform3D(Basis(eje, deg_to_rad(abre)) * g.basis, g.origin)
		var pa := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(pa) if pa >= 0 else Transform3D()
		sk.set_bone_pose_rotation(b, (pg.basis.inverse() * ng.basis).get_rotation_quaternion())
	sk.force_update_all_bone_transforms()
