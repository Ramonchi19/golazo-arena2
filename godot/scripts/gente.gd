class_name Gente extends Node3D
# Público estilo Strikers (de la web: assets/arenas/gente.js). Vikinguitos, gnomos, goblins y hongos en las gradas,
# animados con poses guardadas en textura (VAT), playera y short pintados del equipo al que apoyan, banderas que ondean.
# Datos convertidos de la web en arenas/gente/ (<especie>.vat = texturas A/B + malla; gente.json = clips, especies y lugares).

const MIX := {"vikingo": 1.0, "gnomo": 1.0, "hongoA": 1.1, "hongoR": 1.1, "esqueleto": .9, "goblin": 1.0}
const SIZE := {"gnomo": .86, "goblin": 1.18, "hongoR": 1.0, "hongoA": 1.06, "esqueleto": 1.40, "vikingo": 1.2}
const SC := 1.35
const COPIA := {"bosque": 16, "desierto": 45, "leyendas": 29, "mansion": 30, "playa": 33, "pueblo": 17, "tundra": 47, "volcan": 34}   # v373: textura del hongoA de cada arena (la siguiente es hongoR, luego esqueleto y goblin): gorros a tono con su bioma
static func textura(ar: Arena, s: Dictionary) -> Texture2D:
	if s.has("gorro"): return load(s.gorro)
	if COPIA.has(ar.arena_name) and s.name.begins_with("hongo"): return load("res://arenas/%s_%d.png" % [ar.arena_name, COPIA[ar.arena_name] + (0 if s.name == "hongoA" else 1)])
	return load("res://arenas/gente/%s" % s.tex)
var arena: Arena
var T := 0.0
var H: Array = []          # aficionados
var SP: Array = []         # especies: {mm, list}
var clip := {}
var dirty := true
var count := 0
var flag_mat: ShaderMaterial
static var DETALLE := 2   # qué malla usa el público
func detalle(n: int) -> void:
	DETALLE = n
	for sp in SP:
		if sp.mallas[n]: sp.mm.mesh = sp.mallas[n]
var mats: Array = []

const VAT := """
uniform sampler2D tA : filter_nearest; uniform sampler2D tB : filter_nearest;
uniform vec3 uMin; uniform vec3 uSc; uniform float uT; uniform float uFps;
vec3 gzPos(vec4 a, vec4 b){ return vec3(a.r * 65280.0 + a.g * 255.0, a.b * 65280.0 + a.a * 255.0, b.r * 65280.0 + b.g * 255.0) * uSc + uMin; }
vec3 gzNrm(vec4 b){ vec2 e = b.ba * 2.0 - 1.0; vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y)); if (n.z < 0.0) n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0); return normalize(n); }
"""
const PAINT := """
float gzShirt(vec3 c, float z){ float l = dot(c, vec3(.333)); float s = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); return (z > .5 && z < 1.5 && l > .55 && s < .22) ? 1.0 : 0.0; }
float gzShorts(vec3 c, float z){ float l = dot(c, vec3(.333)); return (z > .5 && l < .42 && gzShirt(c, z) < .5) ? 1.0 : 0.0; }
vec3 gzToy(vec3 c){ float l = dot(c, vec3(.299, .587, .114)); c = mix(vec3(l), c, 1.22); return clamp(c * 1.08, 0.0, .9); }
"""
const LIGHT := """
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform vec3 hs : source_color; uniform vec3 hg : source_color; uniform float hi; uniform vec3 sc : source_color; uniform float si;
uniform vec4 pl_pos[8]; uniform vec4 pl_col[8]; uniform int pl_n = 0;
void light(){ if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sc * si * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION); }
"""

func _shader_fan() -> Shader:
	var c := "shader_type spatial;\nrender_mode cull_disabled, specular_disabled, diffuse_lambert;\n" + VAT + PAINT + LIGHT
	c += "uniform sampler2D tex : source_color, filter_linear_mipmap;\nuniform float uJumpH = 0.32; uniform float gz_sat = 1.0; uniform vec3 gz_ton : source_color = vec3(1.0);\nuniform vec3 uJ0; uniform vec3 uJ1; uniform vec3 uSh0; uniform vec3 uSh1;\nvarying float vZone; varying float vTeam; varying vec3 wn;\n"
	c += """void vertex(){
	vec4 an = INSTANCE_CUSTOM; float f = mod((uT * an.z + an.w) * uFps, an.y); float f0 = floor(f);
	int vid = int(UV2.x + .5); int r0 = int(an.x + f0); int r1 = int(an.x + mod(f0 + 1.0, an.y));
	vec4 a0 = texelFetch(tA, ivec2(vid, r0), 0); vec4 b0 = texelFetch(tB, ivec2(vid, r0), 0);
	vec4 a1 = texelFetch(tA, ivec2(vid, r1), 0); vec4 b1 = texelFetch(tB, ivec2(vid, r1), 0);
	float t = f - f0; VERTEX = mix(gzPos(a0, b0), gzPos(a1, b1), t); NORMAL = normalize(mix(gzNrm(b0), gzNrm(b1), t));
	// v307: los que brincan, brincan de verdad (cada quien a su ritmo y a su altura)
	if (an.x > 23.5 && an.x < 45.5) { float hh = uJumpH * (0.6 + 0.8 * fract(an.w * 7.13)); float ph = (uT * an.z * (1.5 + 0.6 * fract(an.w * 3.71)) + an.w) * 3.14159; VERTEX.y += hh * pow(abs(sin(ph)), 0.7); }
	vZone = UV2.y; vTeam = COLOR.r; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment(){
	vec3 c = texture(tex, UV).rgb; vec3 cg = pow(max(c, vec3(0.0)), vec3(.4545));
	float l = dot(cg, vec3(.333)); vec3 tc = cg; bool t1 = vTeam > .5;
	if (gzShirt(cg, vZone) > .5) tc = (t1 ? uJ1 : uJ0) * clamp(l * 1.15, .55, 1.15);
	else if (gzShorts(cg, vZone) > .5) tc = (t1 ? uSh1 : uSh0) * clamp(.55 + l, .5, 1.0);
	tc = min(gzToy(tc), vec3(.9)); tc = pow(max(tc, vec3(0.0)), vec3(2.2));
	tc = mix(vec3(dot(tc, vec3(.3, .59, .11))), tc, gz_sat) * gz_ton;
	ALBEDO = tc; vec3 n = normalize(wn); if (!FRONT_FACING) n = -n;
	EMISSION = tc * mix(hg, hs, .5 * n.y + .5) * hi + tc * .1; v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
"""
	if DETALLE == 2:
		c = c.replace("uniform sampler2D tA : filter_nearest; uniform sampler2D tB : filter_nearest;", "uniform sampler2D tP : filter_nearest;\nvec3 gzN2(float e){ float x = floor(e / 45.0); vec2 q = vec2(x, e - x * 45.0) / 44.0 * 2.0 - 1.0; vec3 n = vec3(q, 1.0 - abs(q.x) - abs(q.y)); if (n.z < 0.0) n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0); return normalize(n); }")
		var v0 := c.find("	int vid = "); var v1 := c.find("	// v307: los que brincan"); c = c.left(v0) + "	int vid = int(UV2.x + .5); vec4 a0 = texelFetch(tP, ivec2(vid, int(an.x + f0)), 0); VERTEX = mix(a0.xyz, texelFetch(tP, ivec2(vid, int(an.x + mod(f0 + 1.0, an.y))), 0).xyz, f - f0); NORMAL = gzN2(a0.w);\n" + c.substr(v1)
	var sh := Shader.new(); sh.code = c; var d := c   # v400: gemelo barato: luz en los vértices y sin potencias por pixel
	d = d.replace("cull_disabled, specular_disabled, diffuse_lambert", "unshaded, fog_disabled, shadows_disabled, cull_disabled").replace("inc/una_pasada", "inc/ligero")
	d = d.left(d.find("void light()")) + d.substr(d.find("}", d.find("max(dot(NORMAL, LIGHT)")) + 1); var i0 := d.find("void fragment()"); d = d.left(d.rfind("}", i0)) + """	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 nn = normalize(wn); l_amb = mix(hg, hs, .5 * nn.y + .5) * hi + .1; l_w = vec4(w, 0.0); l_n = nn; l_vis = vis_px > 0.5 ? 1.0 : up_fija(w, l_n); l_sol = lig_s(w, nn, sc * si); l_nie = lig_n(length((VIEW_MATRIX * vec4(w, 1.0)).xyz));
}
void fragment(){
	vec3 cg = texture(tex, UV).rgb; cg = sqrt(cg) * (1.11 - .11 * cg); float l = dot(cg, vec3(.333)); vec3 tc = cg; bool t1 = vTeam > .5;
	if (gzShirt(cg, vZone) > .5) tc = (t1 ? uJ1 : uJ0) * clamp(l * 1.15, .55, 1.15);
	else if (gzShorts(cg, vZone) > .5) tc = (t1 ? uSh1 : uSh0) * clamp(.55 + l, .5, 1.0);
	tc = min(gzToy(tc), vec3(.9)); tc = tc * tc * (.78 + .22 * tc); tc = mix(vec3(dot(tc, vec3(.3, .59, .11))), tc, gz_sat) * gz_ton;
	ALBEDO = lig_sale(tc, vec3(0.0));
}
"""
	var s2 := Shader.new(); s2.code = d; sh.set_meta("lig", s2); return sh

func setup(ar: Arena, arena_n: int, kits: Array) -> void:
	arena = ar
	# la arena sacada de la web trae las banderas del público congeladas y sin color: se ocultan (aquí se dibujan las que ondean)
	for mi in ar.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and mi.mesh.get_surface_count() == 1 and mi.mesh.surface_get_array_len(0) == 131: mi.visible = false
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/gente/gente.json"))
	for cl in m.clips: clip[cl.name] = cl
	var lug: Array = m.lugares.get(str(arena_n), []).duplicate(true)
	if lug.is_empty(): return
	if ar.E.has("rehacer") or ar.E.has("club") or ar.E.has("costa") or ar.E.has("colinas") or ar.E.has("templo") or ar.E.has("claro") or ar.E.has("plaza") or ar.E.has("fortaleza") or ar.E.has("coliseo"): lug = ar.lugares_extra.duplicate()
	elif ar.E.has("estadio2") and OS.get_environment("SIN_E2") == "":
		lug = ar.lugares_extra.duplicate()

	elif ar.E.has("grada_nueva"):   # gradas nuevas de los costados: sus lugares reemplazan a los viejos
		lug = lug.filter(func(q): return not (absf(float(q[2])) > 17.0 and absf(float(q[2])) < 40.0 and absf(float(q[0])) < 33.0))
		lug.append_array(ar.lugares_extra)
	if ar.E.has("escalon"):   # fila nueva al frente, llena
		var D: Dictionary = ar.E.escalon; var zc: float = (float(D.z0) + float(D.z1)) * 0.5
		for s in [-1, 1]:
			var x := -Sim.L + 3.6
			while x < Sim.L - 3.6:
				lug.append([x, float(D.y), s * zc, 0.0 if s < 0 else PI]); x += 1.6
	var allowed: Array = m.species.filter(func(s): return not (ar.E.get("sin_hongos", false) and s.name.begins_with("hongo")) and (s.name != "esqueleto" or arena_n in [10, 11, 12, 14, 13]))
	if ar.E.has("gorro_extra"): var e2: Dictionary = allowed.filter(func(q): return q.name == "hongoR")[0].duplicate(); e2["gorro"] = ar.E.gorro_extra; e2["peso"] = .8; allowed.append(e2)   # tercer color de honguito
	# lugares: hasta 3 aficionados por escalón (1 de cada 5 queda libre)
	var pos := []
	for q in lug:
		var lx := cos(float(q[3])); var lz := -sin(float(q[3]))
		var offs := [0.0] if q.size() > 4 else ([-1.06, -.53, 0.0, .53, 1.06] if ar.E.get("gente_denso", false) else [-.53, 0.0, .53])
		for d in offs:
			if randf() < (.06 if q.size() > 4 else (.08 if ar.E.get("gente_denso", false) else .22)): continue
			var j := (randf() - .5) * .06
			pos.append({"x": q[0] + lx * (d + j), "y": q[1], "z": q[2] + lz * (d + j), "ry": q[3] + (randf() - .5) * .25})
	count = pos.size()
	var tot := 0.0; var cum := []
	for s in allowed: tot += float(s.get("peso", .8 if ar.E.has("gorro_extra") and s.name.begins_with("hongo") else MIX.get(s.name, 1.0))); cum.append(tot)
	var sh := _shader_fan(); var fps: float = m.fps; var LIG: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arenas/gente/ligeros.json"))
	for s in allowed:
		var bytes := FileAccess.get_file_as_bytes("res://arenas/gente/%s.vat" % s.name)
		var nv: int = s.nv; var nt: int = s.nt; var nf: int = m.nf; var o: Array = s.off
		var ia := Image.create_from_data(nv, nf, false, Image.FORMAT_RGBA8, bytes.slice(o[0], o[1]))
		var ib := Image.create_from_data(nv, nf, false, Image.FORMAT_RGBA8, bytes.slice(o[1], o[2]))
		var P0 := bytes.slice(o[2], o[3]).to_float32_array(); var UVf := bytes.slice(o[3], o[4]).to_float32_array()
		var IDX := bytes.slice(o[4], o[5]).to_int32_array(); var PART := bytes.slice(o[5], o[5] + nv * 4).to_float32_array()
		var V := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var N := PackedVector3Array()
		V.resize(nv); U.resize(nv); U2.resize(nv); N.resize(nv)
		for i in nv:
			V[i] = Vector3(P0[i * 3], P0[i * 3 + 1], P0[i * 3 + 2]); U[i] = Vector2(UVf[i * 2], UVf[i * 2 + 1]); U2[i] = Vector2(i, PART[i]); N[i] = Vector3.UP
		# three usa la cara al revés que Godot: se invierte el orden de cada triángulo
		for t in nt:
			var a := IDX[t * 3 + 1]; IDX[t * 3 + 1] = IDX[t * 3 + 2]; IDX[t * 3 + 2] = a
		# v397: tres mallas por especie. 0 = completa (~1900 triángulos), 1 = ligera (~480), 2 = mínima (~240). A la distancia de la cámara
		# la ligera se ve igual; con la completa el público solo eran 4.8 millones de triángulos por cuadro y la tablet iba a 3 por segundo
		var mallas := [null, null, null]
		for nv_ in 3:
			if nv_ == 0 and DETALLE != 0: continue
			var ID2: PackedInt32Array = IDX
			if nv_ > 0:
				ID2 = PackedInt32Array(LIG[s.name][nv_ - 1])
				for t in ID2.size() / 3:
					var a2 := ID2[t * 3 + 1]; ID2[t * 3 + 1] = ID2[t * 3 + 2]; ID2[t * 3 + 2] = a2
			var ma := {}; var v_ := PackedVector3Array(); var u_ := PackedVector2Array(); var w_ := PackedVector2Array(); var n_ := PackedVector3Array()
			for k in ID2.size():   # solo los vértices que usa
				var i0: int = ID2[k]
				if not ma.has(i0):
					ma[i0] = v_.size(); v_.append(V[i0]); u_.append(U[i0]); w_.append(Vector2(v_.size() - 1, U2[i0].y) if nv_ == 2 else U2[i0]); n_.append(N[i0])
				ID2[k] = ma[i0]
			var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v_; arr[Mesh.ARRAY_TEX_UV] = u_; arr[Mesh.ARRAY_TEX_UV2] = w_; arr[Mesh.ARRAY_NORMAL] = n_; arr[Mesh.ARRAY_INDEX] = ID2
			var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2)); mallas[nv_] = am
		var mt := ShaderMaterial.new(); mt.shader = sh
		if DETALLE == 2:   # v401: poses en una sola textura de medios flotantes (posición y normal juntas): la mitad de lecturas y sin decodificar
			var orden := PackedInt32Array(); var vis := {}; var L2 := PackedInt32Array(LIG[s.name][1])
			for t in L2.size() / 3: var a3 := L2[t * 3 + 1]; L2[t * 3 + 1] = L2[t * 3 + 2]; L2[t * 3 + 2] = a3
			for k in L2: if not vis.has(k): vis[k] = orden.size(); orden.append(k)
			var A8 := bytes.slice(o[0], o[1]); var B8 := bytes.slice(o[1], o[2]); var nw := orden.size(); var F := PackedFloat32Array(); F.resize(nw * nf * 4); var w := 0
			for f in nf:
				for q in nw:
					var b0: int = (f * nv + orden[q]) * 4
					F[w] = (A8[b0] * 256 + A8[b0 + 1]) * float(s.scale[0]) + float(s.min[0]); F[w + 1] = (A8[b0 + 2] * 256 + A8[b0 + 3]) * float(s.scale[1]) + float(s.min[1]); F[w + 2] = (B8[b0] * 256 + B8[b0 + 1]) * float(s.scale[2]) + float(s.min[2])
					F[w + 3] = (B8[b0 + 2] * 44 / 255) * 45 + B8[b0 + 3] * 44 / 255; w += 4
			var ip := Image.create_from_data(nw, nf, false, Image.FORMAT_RGBAF, F.to_byte_array()); ip.convert(Image.FORMAT_RGBAH); mt.set_shader_parameter("tP", ImageTexture.create_from_image(ip))
		if DETALLE != 2: mt.set_shader_parameter("tA", ImageTexture.create_from_image(ia)); mt.set_shader_parameter("tB", ImageTexture.create_from_image(ib))
		mt.set_shader_parameter("uMin", Vector3(s.min[0], s.min[1], s.min[2])); mt.set_shader_parameter("uSc", Vector3(s.scale[0], s.scale[1], s.scale[2]))
		mt.set_shader_parameter("uFps", fps); mt.set_shader_parameter("tex", textura(ar, s)); arena._light_params(mt); _penumbra(mt); mats.append(mt)
		for sec in 4: SP.append({"s": s, "mesh": mallas[DETALLE], "mallas": mallas, "mat": mt, "list": []})   # v377: por cuartos de estadio, así la cámara no dibuja la gente que no ve
	for p in pos:
		var r := randf() * tot; var si := 0
		while si < cum.size() - 1 and r >= cum[si]: si += 1
		si = si * 4 + (1 if p.x > 0 else 0) + (2 if p.z > 0 else 0)
		var sp: Dictionary = SP[si]; var rb := randf()
		var h := {"sp": si, "k": sp.list.size(), "x": p.x, "y": p.y, "z": p.z, "ry": p.ry, "team": 0 if p.x < 0 else 1,
			"base": "normal" if rb < .35 else ("manos" if rb < .65 else "brinquitos"), "cur": "", "until": 0.0,
			"rate": .85 + randf() * .3, "ph": randf() * 10, "sw": 6 + randf() * 14, "s": SC * SIZE.get(sp.s.name, 1.0) * (.98 + randf() * .04), "keep": false}
		sp.list.append(h); H.append(h)
	for sp in SP:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = sp.mesh
		mm.instance_count = maxi(1, sp.list.size())
		for h in sp.list:
			mm.set_instance_transform(h.k, Transform3D(Basis(Vector3.UP, h.ry).scaled(Vector3.ONE * h.s), Vector3(h.x, h.y, h.z)))
			mm.set_instance_color(h.k, Color(h.team, 0, 0, 1))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = sp.mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if arena.E.has("club") or ((arena.E.has("plaza") or arena.E.has("fortaleza") or arena.E.has("coliseo")) and SP.find(sp) / 4 % 2 == 1): mi.layers = 1 << 9   # v363: capa aparte para que el marcador no lo dibuje otra vez
		var caja: AABB = AABB(Vector3(sp.list[0].x, sp.list[0].y, sp.list[0].z), Vector3.ZERO) if sp.list.size() > 0 else AABB()
		for h in sp.list: caja = caja.expand(Vector3(h.x, h.y, h.z))
		mi.custom_aabb = caja.grow(4.0); mi.visible = sp.list.size() > 0; add_child(mi); sp.mm = mm
	_flags(); set_kits(kits)

func set_kits(kits: Array) -> void:
	var K: Dictionary = Titan.kits()
	var cols := []
	for k in kits:
		var e: Dictionary = K[k]; var j := Titan.hexc(e.j); var shc := Titan.hexc(e.get("sh", e.j))
		cols.append([j, shc])
	for mt in mats + ([flag_mat] if flag_mat else []):
		mt.set_shader_parameter("uJ0", Vector3(cols[0][0].r, cols[0][0].g, cols[0][0].b)); mt.set_shader_parameter("uJ1", Vector3(cols[1][0].r, cols[1][0].g, cols[1][0].b))
		mt.set_shader_parameter("uSh0", Vector3(cols[0][1].r, cols[0][1].g, cols[0][1].b)); mt.set_shader_parameter("uSh1", Vector3(cols[1][1].r, cols[1][1].g, cols[1][1].b))
	if flag_mat:
		for t in 2:
			var a: Color = cols[t][0]; var b: Color = cols[t][1]
			if absf(a.get_luminance() - b.get_luminance()) < .18: b = Color.WHITE
			flag_mat.set_shader_parameter("uFa%d" % t, Vector3(a.r, a.g, a.b)); flag_mat.set_shader_parameter("uFb%d" % t, Vector3(b.r, b.g, b.b))

# ---- banderas grandes: 10 por equipo, el que la lleva trae los brazos arriba ----
func _flags() -> void:
	var FW := 2.7; var FH := 1.75; var PL := 2.9; var fl := []
	for t in 2:
		var L := H.filter(func(h): return h.team == t); L.shuffle()
		var out := []
		for h in L:
			if out.size() >= 10: break
			if out.all(func(q): return Vector2(q.x - h.x, q.z - h.z).length() >= 5.5): out.append(h)
		fl.append_array(out)
	if fl.is_empty(): return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gx := 12; var gy := 6
	for j in gy:
		for i in gx:
			for q in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var u: float = float(q[0]) / gx; var v: float = float(q[1]) / gy
				st.set_normal(Vector3.BACK); st.add_vertex(Vector3(u * FW + .07, PL - FH + v * FH, 0))
	for k in 6:   # asta
		var a0 := k / 6.0 * TAU; var a1 := (k + 1) / 6.0 * TAU
		for q in [[a0, 0.0], [a1, 0.0], [a0, PL], [a0, PL], [a1, 0.0], [a1, PL]]:
			st.set_normal(Vector3(cos(q[0]), 0, sin(q[0]))); st.add_vertex(Vector3(cos(q[0]) * .035, q[1], sin(q[0]) * .035))
	var mesh := st.commit()
	var c := "shader_type spatial;\nrender_mode cull_disabled, specular_disabled, diffuse_lambert;\n" + LIGHT
	c += "uniform float uT; uniform vec3 uFa0; uniform vec3 uFb0; uniform vec3 uFa1; uniform vec3 uFb1;\nvarying vec2 vF; varying float vTm; varying float vPat; varying float vPole; varying vec3 wn;\n"
	c += "void vertex(){ vec4 fl = INSTANCE_CUSTOM; float A = sin(uT * 2.2 * fl.y + fl.x) * .75; mat2 R = mat2(vec2(cos(A), sin(A)), vec2(-sin(A), cos(A)));\n"
	c += "	vPole = VERTEX.x < .06 ? 1.0 : 0.0; float u = max(VERTEX.x - .07, 0.0) / %.2f;\n" % FW
	c += "	vec3 n = vPole > .5 ? NORMAL : normalize(vec3(-cos(u * 6.0 - uT * 7.0 * fl.y + fl.x) * .5 * u, 0.0, 1.0)); n.xy = R * n.xy; NORMAL = n;\n"
	c += "	vec3 p = VERTEX; p.z += sin(u * 6.0 - uT * 7.0 * fl.y + fl.x) * .32 * u; p.y -= u * u * .35 * (.6 + .4 * sin(uT * 3.0 + fl.x)); p.xy = R * p.xy; VERTEX = p;\n"
	c += "	vF = vec2(u, (VERTEX.y - %.2f) / %.2f); vTm = fl.z; vPat = fl.w; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }\n" % [PL - FH, FH]
	c += """void fragment(){ bool t1 = vTm > .5; vec3 a = t1 ? uFa1 : uFa0; vec3 b = t1 ? uFb1 : uFb0; float m;
	if (vPat < .5) m = step(.5, vF.x); else if (vPat < 1.5) m = step(.333, vF.y) * step(vF.y, .667); else m = step(.5, fract((vF.x + vF.y * .6) * 1.5));
	vec3 col = mix(a, b, m); if (vPole > .5) col = vec3(.55, .5, .45); col = pow(col, vec3(2.2));
	ALBEDO = col; vec3 n = normalize(wn); if (!FRONT_FACING) n = -n; EMISSION = col * mix(hg, hs, .5 * n.y + .5) * hi; v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)); }
"""
	var sh := Shader.new(); sh.code = c; flag_mat = ShaderMaterial.new(); flag_mat.shader = sh; arena._light_params(flag_mat); _penumbra(flag_mat)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = fl.size()
	for k in fl.size():
		var h = fl[k]; h.base = "manos"; h.keep = true
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, h.ry), Vector3(h.x, h.y + h.s * .95, h.z)))
		mm.set_instance_custom_data(k, Color(randf() * 6.28, .8 + randf() * .5, h.team, floorf(randf() * 3)))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = flag_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-80, -10, -60), Vector3(160, 50, 120)); add_child(mi)

# ---- reacciones: gol (su equipo brinca con las manos arriba, el otro agacha la cabeza) y atajadón ----
func react(ev: String, tm := 0) -> void:
	for h in H:
		var r := randf()
		if ev == "gol": h.cur = ("manos" if r < .5 else "brinquitos") if h.team == tm else ("cabeza" if r < .8 else "normal"); h.until = T + 6 + randf() * 2
		elif ev == "casi": h.cur = "cabeza" if r < .55 else h.base; h.until = T + 2.5 + randf() * 1.5
	dirty = true

func tick(dt: float) -> void:
	if SP.is_empty(): return
	T += dt
	for mt in mats: mt.set_shader_parameter("uT", T)
	if flag_mat: flag_mat.set_shader_parameter("uT", T)
	# v397: antes, cada vez que UNO cambiaba de gesto se reescribían los 2,500 (2.5 ms de procesador por cuadro). Ahora solo el que cambia, y se
	# revisa a una octava parte del público por cuadro
	if dirty:
		dirty = false
		for h in H: _gesto(h)
		return
	_tu = (_tu + 1) % 8; var i := _tu
	while i < H.size():
		var h: Dictionary = H[i]; i += 8; var ca := false
		if h.cur != "" and T > h.until: h.cur = ""; ca = true
		if T > h.sw and not h.keep:
			h.sw = T + 8 + randf() * 16; var r := randf(); h.base = "normal" if r < .35 else ("manos" if r < .65 else "brinquitos"); ca = true
		if ca: _gesto(h)
var _tu := 0
func _gesto(h: Dictionary) -> void:
	var c: Dictionary = clip.get(h.cur if h.cur != "" else h.base, clip.normal)
	SP[h.sp].mm.set_instance_custom_data(h.k, Color(c.start, c.n, h.rate, h.ph))

# público en penumbra (volcán): menos luz para que la cancha resalte
func _penumbra(mt: ShaderMaterial) -> void:
	var k: float = arena.E.get("gente_k", 1.0)
	if arena.E.has("gente_sat"): mt.set_shader_parameter("gz_sat", float(arena.E.gente_sat)); mt.set_shader_parameter("gz_ton", Color(arena.E.get("gente_tono", "#ffffff")))   # v363: público a tono con la arena
	if k == 1.0: return
	mt.set_shader_parameter("hi", float(arena.prof.get("hem_i", 0.4)) * k); mt.set_shader_parameter("si", float(arena.prof.get("sun_i", 0.95)) * k)
