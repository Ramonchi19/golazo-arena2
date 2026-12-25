# Aspectos de titán: material con cambios de color + accesorios pegados a los huesos + partículas.
# Datos en data/aspectos.json. Lo usa MenuTitan (var aspecto) en ficha, tienda, pase y vitrina.
class_name Aspectos
const SH := preload("res://shaders/aspecto.gdshader")
const CONT := preload("res://shaders/contorno.gdshader")
const CAPA := preload("res://shaders/capa.gdshader")
static var _datos := {}

static func todos() -> Dictionary:
	if _datos.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/aspectos.json"))
		_datos = j if j is Dictionary else {}
	return _datos

static func de(id: String) -> Array:
	return todos().get(id, [])

# ---------- material ----------
static func material(base: BaseMaterial3D, a: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = SH
	m.set_shader_parameter("tex", base.albedo_texture)
	m.set_shader_parameter("base_col", base.albedo_color)
	var src := []; var dst := []
	for r in a.get("sw", []):
		if r.has("blancos"):
			src.append(Vector4(0, -1, 0, float(r.get("v", 0.7))))
			var cb := Color(r.c); dst.append(Vector4(cb.r, cb.g, cb.b, float(r.get("smax", 0.15))))
		else:
			src.append(Vector4(float(r.get("h", 0.645)), float(r.get("w", 0.07)), float(r.get("s", 0.35)), float(r.get("v", 0.12))))
			var cc := Color(r.c); dst.append(Vector4(cc.r, cc.g, cc.b, 1.0))
	if a.has("uni"):   # atajo: el uniforme azul
		src.append(Vector4(0.645, float(a.get("uni_w", 0.065)), 0.35, 0.1)); var cu := Color(a.uni); dst.append(Vector4(cu.r, cu.g, cu.b, 1.0))
	while src.size() < 6: src.append(Vector4.ZERO); dst.append(Vector4.ZERO)
	m.set_shader_parameter("sw_src", src); m.set_shader_parameter("sw_dst", dst)
	m.set_shader_parameter("nsw", mini(a.get("sw", []).size() + (1 if a.has("uni") else 0), 6))
	var modos := {"": 0, "metal": 1, "hielo": 2, "lava": 3, "sombra": 4, "neon": 5, "fantasma": 6, "giro": 7}
	m.set_shader_parameter("modo", modos.get(a.get("mat", ""), 0))
	var MET := {"oro": ["6b3d00", "ffe27a"], "bronce": ["4a2210", "e8a060"], "plata": ["3c4250", "f4f8ff"], "jade": ["03301c", "58d898"],
		"obsidiana": ["06060c", "5a4a7a"], "hierro": ["24262c", "b4bcc8"]}
	if MET.has(a.get("metal", "")):
		var mm: Array = MET[a.metal]; m.set_shader_parameter("ma", _v3(mm[0])); m.set_shader_parameter("mb", _v3(mm[1]))
	if a.has("brillo"): m.set_shader_parameter("brillo", _v3(a.brillo))
	m.set_shader_parameter("giro", float(a.get("giro", 0.0))); m.set_shader_parameter("sat_mul", float(a.get("sat", 1.0)))
	return m

static func _v3(h: String) -> Vector3:
	var c := Color(h); return Vector3(c.r, c.g, c.b)

# ---------- accesorios ----------
static func vestir(t: MenuTitan, a: Dictionary) -> void:
	var sk := t.sk
	if sk == null: return
	sk.force_update_all_bone_transforms()
	var H := {}
	for n in ["Hips", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftShoulder", "RightShoulder", "LeftHand", "RightHand"]:
		var i := t._hueso(n)
		if i >= 0: H[n] = i
	if not H.has("Head") or not H.has("Hips"): return
	var W := func(n: String) -> Vector3: return (sk.global_transform * sk.get_bone_global_pose(H[n])).origin
	var alto := t.alto_real
	var top := t.tope_real
	var cab: Vector3 = W.call("Head")
	var cuello: Vector3 = W.call("Neck") if H.has("Neck") else cab - Vector3(0, alto * 0.06, 0)
	var pecho: Vector3 = W.call("Spine2") if H.has("Spine2") else cuello - Vector3(0, alto * 0.1, 0)
	var hom_i: Vector3 = W.call("LeftArm") if H.has("LeftArm") else pecho
	var hom_d: Vector3 = W.call("RightArm") if H.has("RightArm") else pecho
	var anchoh := hom_i.distance_to(hom_d)
	var cad: Vector3 = W.call("Hips")
	var esc := alto / 2.8
	for p in a.get("props", []):
		var tp: String = p.t
		var col := Color(p.get("c", "ffd23a"))
		match tp:
			"corona", "tiara", "laurel", "aureola", "gorro", "cinta", "penacho", "tricornio", "tocado", "gorrofiesta", "gorrotur":
				var KD := {"tricornio": 0.62, "tocado": 0.52, "gorrotur": 0.5, "gorro": 0.55, "laurel": 0.5, "cinta": 0.5, "corona": 0.42, "tiara": 0.42, "aureola": 0.45, "penacho": 0.5, "gorrofiesta": 0.4}
				var hr := maxf(top - cab.y, anchoh * 0.28) * float(p.get("k", KD.get(tp, 0.45)))
				var y := top - hr * 0.5
				if tp in ["laurel", "cinta"]: y = top - hr * 0.5
				elif tp == "aureola": y = top - hr * 0.45
				elif tp in ["tocado", "gorrotur", "penacho"]: y = top - hr * 0.75
				var p2: Dictionary = p.duplicate(); p2["r"] = hr / esc
				var n := _cabeza(tp, col, Color(p.get("c2", "ffffff")), esc, p2)
				_pegar(t, H.Head, n, Vector3(cab.x, y, cab.z))
			"capa":
				var cp := _capa(hom_i, hom_d, cad, alto, col, Color(p.get("b", "ffd23a")), p)
				_pegar(t, H.Spine2 if H.has("Spine2") else H.Hips, cp, cp.get_meta("offset"))
			"bufanda", "panuelo":
				var n2 := _bufanda(col, esc, anchoh, bool(p.get("cola", false)), p)
				_pegar(t, H.Spine2 if H.has("Spine2") else H.Neck, n2, cuello.lerp(pecho, 0.25) + Vector3(0, 0, anchoh * 0.04))
			"collar", "cadena", "flores":
				var n3 := _collar(tp, col, esc, anchoh, p)
				_pegar(t, H.Spine2 if H.has("Spine2") else H.Neck, n3, cuello.lerp(pecho, 0.3) + Vector3(0, 0, anchoh * 0.2))
			"hombreras":
				for lado in [[H.get("LeftArm", -1), hom_i, -1.0], [H.get("RightArm", -1), hom_d, 1.0]]:
					if lado[0] < 0: continue
					var hm := _hombrera(col, esc, p)
					_pegar(t, H.Spine2 if H.has("Spine2") else lado[0], hm, lado[1] + Vector3(0, 0.06 * esc, 0))
			"cinturon":
				var ui: Vector3 = W.call("LeftUpLeg") if H.has("LeftUpLeg") else cad; var ud: Vector3 = W.call("RightUpLeg") if H.has("RightUpLeg") else cad
				_pegar(t, H.Hips, _cinturon(col, Color(p.get("c2", "ffd23a")), ui.distance_to(ud), esc), cad + Vector3(0, 0.07 * esc, 0))
			"alas":
				_pegar(t, H.Spine2 if H.has("Spine2") else H.Hips, _alas(col, esc, anchoh), pecho + Vector3(0, anchoh * 0.1, -anchoh * 0.35))
	if a.has("fx"):
		var f := _particulas(String(a.fx), esc, alto)
		t.vp.add_child(f); f.global_position = t.modelo.global_position + Vector3(0, alto * 0.5, 0)

# pega un nodo a un hueso conservando la posición en el mundo que tiene ahora
static func _pegar(t: MenuTitan, hueso: int, n: Node3D, mundo: Vector3) -> void:
	var ba := BoneAttachment3D.new(); ba.bone_idx = hueso; t.sk.add_child(ba)
	ba.add_child(n)
	var bw := t.sk.global_transform * t.sk.get_bone_global_pose(hueso)
	# orientación: la del modelo (de frente), escala del mundo; posición: la pedida
	var g := Transform3D(t.modelo.global_transform.basis.orthonormalized(), mundo)
	n.transform = bw.affine_inverse() * g
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var m3 := mi as MeshInstance3D
		var mt := m3.material_override
		if mt and not mt.next_pass and m3.get_meta("contorno", true):
			var o := ShaderMaterial.new(); o.shader = CONT; o.render_priority = -1; o.set_shader_parameter("grosor", t.grosor); mt.next_pass = o

static func _mat(c: Color, rough := 0.5, emi := 0.0, metal := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough
	if metal: m.roughness = 0.25; m.specular = 1.0; m.rim_enabled = true; m.rim = 0.6; m.rim_tint = 0.6
	if emi > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emi
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _mi(mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = pos; m.rotation = rot; m.scale = sc; return m

static func _cabeza(tp: String, c: Color, c2: Color, e: float, p: Dictionary) -> Node3D:
	var r := float(p.get("r", 0.2)) * e
	var n := Node3D.new()
	var oro := _mat(c, 0.3, 0.0, true)
	match tp:
		"corona", "tiara":
			var aro := CylinderMesh.new(); aro.top_radius = r; aro.bottom_radius = r * 0.94; aro.height = r * (0.42 if tp == "corona" else 0.22); aro.cap_top = false; aro.cap_bottom = false
			n.add_child(_mi(aro, oro))
			var k := 6 if tp == "corona" else 5
			for i in k:
				var ang := TAU * i / k
				var pico := CylinderMesh.new(); pico.top_radius = 0.0; pico.bottom_radius = r * 0.22; pico.height = r * (0.5 if tp == "corona" else (0.7 if i == 0 else 0.4))
				var pos := Vector3(sin(ang) * r * 0.95, aro.height * 0.5 + pico.height * 0.45, cos(ang) * r * 0.95)
				n.add_child(_mi(pico, oro, pos))
				if tp == "corona":
					var gm := SphereMesh.new(); gm.radius = r * 0.09; gm.height = r * 0.18
					n.add_child(_mi(gm, _mat(Color(p.get("gema", "e8243c")), 0.15, 0.4), Vector3(sin(ang) * r * 1.0, 0, cos(ang) * r * 1.0)))
			n.position.y = -r * 0.05
		"laurel", "cinta":
			var to := TorusMesh.new(); to.inner_radius = r * 0.92; to.outer_radius = r * (1.08 if tp == "cinta" else 1.06); to.rings = 48
			n.add_child(_mi(to, _mat(c, 0.4) if tp == "cinta" else oro, Vector3(0, -r * 0.55, 0), Vector3(deg_to_rad(-8), 0, 0)))
			if tp == "laurel":
				for i in 14:
					var ang := PI * 0.15 + (PI * 0.7) * (i % 7) / 6.0 + (PI if i >= 7 else 0.0)
					var hoja := SphereMesh.new(); hoja.radius = r * 0.12; hoja.height = r * 0.08
					n.add_child(_mi(hoja, oro, Vector3(sin(ang) * r * 1.05, -r * 0.5, cos(ang) * r * 1.05), Vector3(0.3, ang, 0.7), Vector3(1, 1, 1.8)))
		"aureola":
			var to2 := TorusMesh.new(); to2.inner_radius = r * 0.85; to2.outer_radius = r * 1.0; to2.rings = 48
			var mi2 := _mi(to2, _mat(c, 0.3, 2.2), Vector3(0, r * 0.55, 0), Vector3(deg_to_rad(12), 0, 0)); mi2.set_meta("contorno", false); n.add_child(mi2)
		"gorro", "gorrofiesta":
			var cono := CylinderMesh.new(); cono.top_radius = r * 0.04; cono.bottom_radius = r * 0.95; cono.height = r * (1.5 if tp == "gorro" else 1.3)
			var gm2 := _mat(c, 0.7)
			n.add_child(_mi(cono, gm2, Vector3(0, cono.height * 0.45, -r * 0.05), Vector3(deg_to_rad(-10 if tp == "gorro" else 0), 0, deg_to_rad(14 if tp == "gorro" else 0))))
			var band := TorusMesh.new(); band.inner_radius = r * 0.82; band.outer_radius = r * 1.08
			if tp == "gorro": n.add_child(_mi(band, _mat(c2, 0.9), Vector3(0, -r * 0.18, 0)))
			var pom := SphereMesh.new(); pom.radius = r * 0.2; pom.height = r * 0.4
			n.add_child(_mi(pom, _mat(c2, 0.9), Vector3(r * (0.35 if tp == "gorro" else 0.0), cono.height * 0.92, -r * 0.2)))
		"gorrotur":   # gorro alto de príncipe del desierto
			var tb := SphereMesh.new(); tb.radius = r * 1.08; tb.height = r * 1.4
			n.add_child(_mi(tb, _mat(c, 0.8), Vector3(0, r * 0.1, 0)))
			var jo := SphereMesh.new(); jo.radius = r * 0.16; jo.height = r * 0.32
			n.add_child(_mi(jo, _mat(c2, 0.15, 0.5, true), Vector3(0, r * 0.15, r * 1.02)))
		"penacho":
			var ca := SphereMesh.new(); ca.radius = r * 1.05; ca.height = r * 1.2; ca.is_hemisphere = true
			n.add_child(_mi(ca, _mat(Color("c9a24a"), 0.3, 0.0, true), Vector3(0, -r * 0.3, 0)))
			var pe := BoxMesh.new(); pe.size = Vector3(r * 0.25, r * 0.7, r * 1.8)
			n.add_child(_mi(pe, _mat(c, 0.9), Vector3(0, r * 0.55, -r * 0.1)))
		"tricornio":
			var ala := CylinderMesh.new(); ala.top_radius = r * 1.5; ala.bottom_radius = r * 1.5; ala.height = r * 0.12; ala.radial_segments = 3
			n.add_child(_mi(ala, _mat(c, 0.7), Vector3(0, -r * 0.1, 0), Vector3(0, PI, 0)))
			var cu := CylinderMesh.new(); cu.top_radius = r * 0.8; cu.bottom_radius = r * 0.95; cu.height = r * 0.6
			n.add_child(_mi(cu, _mat(c, 0.7), Vector3(0, r * 0.25, 0)))
			var bo := TorusMesh.new(); bo.inner_radius = r * 1.35; bo.outer_radius = r * 1.45; bo.ring_segments = 3; bo.rings = 3
			n.add_child(_mi(bo, _mat(c2, 0.3, 0.0, true), Vector3(0, -r * 0.05, 0), Vector3(0, PI, 0)))
		"tocado":   # tocado de faraón: rayado dorado y azul
			var tc := CylinderMesh.new(); tc.top_radius = r * 0.95; tc.bottom_radius = r * 1.35; tc.height = r * 1.4
			var tm := _mat(c, 0.3, 0.0, true); n.add_child(_mi(tc, tm, Vector3(0, -r * 0.35, -r * 0.1)))
			for i in 4:
				var fr := TorusMesh.new(); fr.inner_radius = r * (1.0 + i * 0.09); fr.outer_radius = r * (1.06 + i * 0.09)
				n.add_child(_mi(fr, _mat(c2, 0.4), Vector3(0, -r * (0.05 + i * 0.3), -r * 0.1)))
			var cobra := SphereMesh.new(); cobra.radius = r * 0.16; cobra.height = r * 0.5
			n.add_child(_mi(cobra, tm, Vector3(0, r * 0.25, r * 0.95)))
	return n

static func _capa(hi: Vector3, hd: Vector3, cad: Vector3, alto: float, c: Color, b: Color, p: Dictionary) -> Node3D:
	# malla de capa: arriba en los hombros, abajo ancha y separada de la espalda; ondea en el shader
	var n := Node3D.new()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NX := 14; var NY := 18
	var ancho := hi.distance_to(hd)
	var arriba := maxf(hi.y, hd.y) + alto * float(p.get("cuello", 0.0))
	var largo := alto * float(p.get("largo", 0.62))
	var cx := (hi.x + hd.x) * 0.5; var cz := (hi.z + hd.z) * 0.5
	for j in NY + 1:
		var v := float(j) / NY
		for i in NX + 1:
			var u := float(i) / NX
			var w := lerpf(ancho * 1.05, ancho * float(p.get("vuelo", 2.0)), pow(v, 0.8))
			var x := cx + (u - 0.5) * w
			var y := arriba - v * largo
			var z := cz - alto * (0.07 + 0.12 * pow(v, 1.3)) - alto * 0.05 * sin(u * PI) * v
			z -= alto * 0.04 * pow(absf(u - 0.5) * 2.0, 2.0) * (1.0 - v)   # se abraza a los hombros
			st.set_uv(Vector2(u, v)); st.add_vertex(Vector3(x, y, z) - Vector3(cx, arriba, cz))
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + NX + 1)
			st.add_index(a + 1); st.add_index(a + NX + 2); st.add_index(a + NX + 1)
	st.generate_normals()
	var mt := ShaderMaterial.new(); mt.shader = CAPA
	mt.set_shader_parameter("c1", c); mt.set_shader_parameter("c2", c.darkened(0.45)); mt.set_shader_parameter("borde", b)
	mt.set_shader_parameter("forro", Color(p.get("forro", c.darkened(0.6).to_html())))
	mt.set_shader_parameter("amp", alto * 0.025)
	var mi := _mi(st.commit(), mt)
	n.add_child(mi)
	n.set_meta("offset", Vector3(cx, arriba, cz))
	return n

static func _bufanda(c: Color, e: float, anchoh: float, cola: bool, p: Dictionary) -> Node3D:
	var n := Node3D.new()
	var to := TorusMesh.new(); to.inner_radius = anchoh * 0.24; to.outer_radius = anchoh * 0.5; to.rings = 40; to.ring_segments = 16
	var m := _mat(c, 0.95)
	n.add_child(_mi(to, m, Vector3(0, -anchoh * 0.04, 0), Vector3(deg_to_rad(14), 0, 0), Vector3(1, 0.62, 0.92)))
	if cola:
		# una sola punta que cuelga por la espalda y ondea hacia el lado
		var b := CapsuleMesh.new(); b.radius = anchoh * 0.09; b.height = anchoh * 0.75
		n.add_child(_mi(b, m, Vector3(anchoh * 0.32, -anchoh * 0.28, -anchoh * 0.22), Vector3(0.3, 0, deg_to_rad(38)), Vector3(1, 1, 0.4)))
	if p.has("franja"):
		var to2 := TorusMesh.new(); to2.inner_radius = anchoh * 0.49; to2.outer_radius = anchoh * 0.52
		n.add_child(_mi(to2, _mat(Color(p.franja), 0.9), Vector3(0, 0.0, 0), Vector3(deg_to_rad(12), 0, 0), Vector3(1, 0.7, 0.95)))
	return n

static func _collar(tp: String, c: Color, e: float, anchoh: float, p: Dictionary) -> Node3D:
	var n := Node3D.new()
	var R := anchoh * 0.4
	var k := 18 if tp != "flores" else 14
	for i in k:
		var ang := PI * 0.08 + PI * 0.84 * i / (k - 1)
		var s := SphereMesh.new(); s.radius = anchoh * (0.05 if tp == "cadena" else 0.065); s.height = s.radius * 2
		var col := c
		if tp == "flores": col = Color(["ff4f8b", "ffd23a", "ff8a1a", "ffffff", "b04dff"][i % 5]); s.radius = anchoh * 0.09; s.height = s.radius * 1.4
		n.add_child(_mi(s, _mat(col, 0.3, 0.0, tp != "flores"), Vector3(-cos(ang) * R, -sin(ang) * R * 0.75, sin(ang) * R * 0.55)))
	if tp == "collar" or tp == "cadena":
		var med := CylinderMesh.new(); med.top_radius = anchoh * 0.11; med.bottom_radius = anchoh * 0.11; med.height = anchoh * 0.03
		n.add_child(_mi(med, _mat(Color(p.get("c2", c.to_html())), 0.25, 0.0, true), Vector3(0, -R * 0.95, R * 0.62), Vector3(PI / 2, 0, 0)))
	return n

static func _hombrera(c: Color, e: float, p: Dictionary) -> Node3D:
	var n := Node3D.new()
	var s := SphereMesh.new(); s.radius = 0.15 * e; s.height = 0.15 * e; s.is_hemisphere = true
	var hielo: bool = p.get("hielo", false)
	var m := _mat(c, 0.15 if hielo else 0.3, 0.6 if hielo else 0.0, not hielo)
	n.add_child(_mi(s, m, Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 1.0, 1.1)))
	if hielo:
		for i in 3:
			var pico := CylinderMesh.new(); pico.top_radius = 0.0; pico.bottom_radius = 0.035 * e; pico.height = 0.14 * e
			n.add_child(_mi(pico, m, Vector3((i - 1) * 0.07 * e, 0.08 * e, 0), Vector3(0, 0, (i - 1) * -0.35)))
	return n

static func _cinturon(c: Color, c2: Color, ancho: float, e: float) -> Node3D:
	var n := Node3D.new()
	var to := TorusMesh.new(); to.inner_radius = ancho * 0.95; to.outer_radius = ancho * 1.08; to.rings = 40
	n.add_child(_mi(to, _mat(c, 0.7), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.6, 0.75)))
	var h := BoxMesh.new(); h.size = Vector3(ancho * 0.55, ancho * 0.36, ancho * 0.08)
	n.add_child(_mi(h, _mat(c2, 0.25, 0.0, true), Vector3(0, 0, ancho * 0.8)))
	return n

static func _alas(c: Color, e: float, anchoh: float) -> Node3D:
	var n := Node3D.new()
	for lado in [-1.0, 1.0]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := [Vector3(0, 0, 0), Vector3(0.55, 0.42, -0.05), Vector3(0.75, 0.2, -0.08), Vector3(0.62, -0.05, -0.06), Vector3(0.45, -0.25, -0.04), Vector3(0.22, -0.3, -0.02)]
		for i in range(1, pts.size() - 1):
			for q in [pts[0], pts[i], pts[i + 1]]:
				st.add_vertex((Vector3(q.x * lado, q.y, q.z) * anchoh * 2.4) + Vector3(lado * anchoh * 0.1, 0, 0))
		st.generate_normals()
		var m := _mat(c, 0.2, 2.5); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.75
		var mi := _mi(st.commit(), m); mi.set_meta("contorno", false); n.add_child(mi)
	return n

# ---------- partículas ----------
static func _particulas(tipo: String, e: float, alto: float) -> CPUParticles3D:
	var P := {   # colores, gravedad y, velocidad, tamaño, cantidad, vida, emisión (radio, alto), sube?
		"hielo": [["ffffff", "bfe8ff"], -0.25, 0.15, 0.05, 40, 4.0, 0.9, 1.0],
		"chispas": [["fff27a", "8fd8ff"], 0.0, 0.9, 0.035, 50, 0.6, 0.6, 0.8],
		"chispas_oro": [["ffe27a", "ffb800"], 0.25, 0.25, 0.04, 36, 1.8, 0.6, 0.8],
		"estrellas": [["ffffff", "ffe9a8", "c8b0ff"], 0.0, 0.08, 0.05, 36, 2.5, 0.8, 0.9],
		"fuego": [["ffd23a", "ff7a1a", "ff3a1a"], 0.9, 0.25, 0.09, 50, 1.0, 0.45, 0.6],
		"fuego_azul": [["bfefff", "3ab8ff", "2a5cff"], 0.9, 0.25, 0.09, 50, 1.0, 0.45, 0.6],
		"fuego_morado": [["f0b8ff", "b04dff", "6a1aff"], 0.9, 0.25, 0.09, 50, 1.0, 0.45, 0.6],
		"humo": [["4a4458", "2a2636"], 0.25, 0.1, 0.18, 22, 2.2, 0.5, 0.4],
		"humo_verde": [["7dff9a", "2a8a4a"], 0.3, 0.1, 0.16, 24, 2.0, 0.5, 0.5],
		"burbujas": [["bff8ff", "7de8ff"], 0.35, 0.1, 0.05, 26, 2.6, 0.7, 0.6],
		"petalos": [["ffb8d8", "ff8ac0", "fff0f6"], -0.2, 0.25, 0.05, 34, 3.5, 0.9, 1.0],
		"arena": [["e8c890", "c9a060"], 0.05, 0.6, 0.035, 70, 1.6, 0.7, 0.5],
		"monedas": [["ffd84a", "ffb800"], 0.15, 0.2, 0.06, 18, 2.2, 0.75, 0.8],
		"confeti": [["ff4f8b", "ffd23a", "3ab8ff", "7dff9a", "b04dff"], -0.3, 0.3, 0.045, 50, 3.0, 0.9, 1.0],
		"esporas": [["b8ff6a", "e0ff9a"], 0.12, 0.1, 0.04, 30, 3.0, 0.7, 0.8],
		"murcielagos": [["2a1030", "6a1030"], 0.0, 0.5, 0.08, 10, 2.0, 0.9, 0.5],
		"luz": [["fff8d0", "ffe27a"], 0.15, 0.05, 0.06, 26, 3.0, 0.6, 0.9],
		"arcoiris": [["ff4f4f", "ffb21a", "ffe94a", "4fd86a", "3ab8ff", "b04dff"], 0.05, 0.15, 0.05, 40, 2.0, 0.6, 0.8],
	}
	var d: Array = P.get(tipo, P.estrellas)
	var f := CPUParticles3D.new()
	f.amount = d[4]; f.lifetime = d[5]; f.preprocess = d[5]; f.explosiveness = 0.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(alto * 0.22 * d[6], alto * 0.5 * d[7], alto * 0.12)
	f.position = Vector3(0, alto * 0.5, 0)
	f.direction = Vector3(0, 1, 0); f.spread = 180.0
	f.initial_velocity_min = d[2] * e * 0.5; f.initial_velocity_max = d[2] * e
	f.gravity = Vector3(0, d[1] * e, 0)
	var kk := 2.6 if tipo in ["estrellas", "luz", "chispas_oro"] else 1.6
	f.scale_amount_min = d[3] * e * kk; f.scale_amount_max = d[3] * e * kk * 2.0
	var cols: Array = d[0]
	var gr := Gradient.new(); var offs := PackedFloat32Array(); var cc := PackedColorArray()
	for i in cols.size(): offs.append(float(i) / maxf(cols.size() - 1, 1)); cc.append(Color(cols[i]))
	if cols.size() == 1: offs.append(1.0); cc.append(Color(cols[0]))
	gr.offsets = offs; gr.colors = cc
	f.color_initial_ramp = gr
	var fade := Gradient.new(); fade.set_color(0, Color(1, 1, 1, 0)); fade.set_color(1, Color(1, 1, 1, 0)); fade.add_point(0.2, Color.WHITE); fade.add_point(0.75, Color.WHITE)
	f.color_ramp = fade
	var q := QuadMesh.new(); q.size = Vector2.ONE
	var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new(); gg.set_color(0, Color.WHITE); gg.set_color(1, Color(1, 1, 1, 0)); gg.add_point(0.35, Color(1, 1, 1, 0.9))
	gt.gradient = gg; gt.width = 64; gt.height = 64
	if tipo in ["estrellas", "luz", "chispas_oro"]:
		gt = null; m.albedo_texture = _estrella()
	else:
		m.albedo_texture = gt
	if tipo in ["humo", "murcielagos"]: m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	else: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if not tipo in ["confeti", "petalos", "monedas", "arena"] else BaseMaterial3D.BLEND_MODE_MIX
	q.material = m; f.mesh = q
	return f

static func _estrella() -> ImageTexture:
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var dx := absf(x - 31.5) / 32.0; var dy := absf(y - 31.5) / 32.0
			var v := clampf(1.0 - (sqrt(dx * dy) * 6.0 + (dx + dy) * 0.9), 0.0, 1.0)
			im.set_pixel(x, y, Color(1, 1, 1, v))
	return ImageTexture.create_from_image(im)
