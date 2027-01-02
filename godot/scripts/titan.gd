# Titán: modelo GLB + animaciones del grupo (mismo esqueleto). Igual que makeGLBChar/animLib de la web.
class_name Titan
extends Node3D

const CHAR_SCALE := 1.12
const CHAR_H := {"duende":2.1,"hongo":2.05,"goblin":2.1,"vikingo":2.15,"monje":2.15,"momia":2.2,
	"campeon":2.45,"turbo":2.4,"zurdito":2.4,"expreso":2.4,"ciclon":2.4,"malabares":2.4,"valkiria":2.5,"vampira":2.45,"princesa":2.4,"reina":2.5,"nebula":2.45,"zombi":2.45,"gato":2.4,"coletazo":2.45,
	"leon":2.8,"ruleta":2.75,"rey":2.8,"perro":2.85,
	"toro":3.0,"muralla":2.95,"sangre":2.9,"yeti":3.0,"cazador":2.9,"remiendo":2.95,"pausa":2.3,"gigante":2.8}
const GRPS := {"peq":["vikingo","goblin","duende","hongo","monje","momia"],
	"med":["campeon","turbo","zurdito","expreso","ciclon","malabares","valkiria","vampira","princesa","reina","nebula","zombi"],
	"gra":["toro","muralla","sangre","yeti","cazador","remiendo"],"atl":["leon","ruleta","rey","perro"]}

static var _libs := {}   # grupo -> AnimationLibrary (compartida)
static var _meshes := {}  # id -> ArrayMesh con la posición de reposo en CUSTOM0
static var _kitinfo := {}
static var _kits := {}
const TITAN_SHADER := preload("res://shaders/titan.gdshader")
const TITAN_PBR := preload("res://shaders/titan_pbr.gdshader")
static var PBR := true
static var DEDOS_QUIETOS := false
const DEDOS_K := 0.4   # v307: los dedos se doblan solo un 40% (las manos de una pieza se aplastaban al cerrarse del todo)   # v307: calidad alta = luz real; baja = el material de antes

static func kitinfo() -> Dictionary:
	if _kitinfo.is_empty(): _kitinfo = JSON.parse_string(FileAccess.get_file_as_string("res://kits/kitinfo.json"))
	return _kitinfo
static func kits() -> Dictionary:
	if _kits.is_empty(): _kits = JSON.parse_string(FileAccess.get_file_as_string("res://kits/kits.json"))
	return _kits
static func hexc(n) -> Color:
	var i := int(n); return Color8((i >> 16) & 255, (i >> 8) & 255, i & 255)

# v361: en varios titanes la playera y el short son dos cáscaras sueltas y al inclinarse se veía el pasto por la cintura. Se agrega por dentro
# una faja del color del short (calculada antes con tools/_forro.gd)
static func _forro(a: Array, cid: String) -> void:
	var F: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://models/%s_forro.bin" % cid)); var n0: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var m: int = F.p.size()
	if n0 != F.n0: return   # la malla cambió: hay que volver a calcular el forro
	for q in [[Mesh.ARRAY_VERTEX, "p"], [Mesh.ARRAY_NORMAL, "n"], [Mesh.ARRAY_TEX_UV, "uv"], [Mesh.ARRAY_BONES, "b"], [Mesh.ARRAY_WEIGHTS, "w"], [Mesh.ARRAY_CUSTOM0, "c"], [Mesh.ARRAY_COLOR, "col"]]:
		var x = a[q[0]]; x.append_array(F[q[1]]); a[q[0]] = x
	var cc: PackedColorArray = a[Mesh.ARRAY_COLOR]   # marca (alfa .5) la orilla del short bajo la playera: va lisa, traía pedazos del número
	for v in F.liso: cc[v].a = .5
	a[Mesh.ARRAY_COLOR] = cc
	if a[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for k in m: t.append_array(PackedFloat32Array([1, 0, 0, 1]))
		a[Mesh.ARRAY_TANGENT] = t
	if a[Mesh.ARRAY_TEX_UV2] != null: var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; u.resize(n0 + m); a[Mesh.ARRAY_TEX_UV2] = u
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in F.i: I.append(n0 + k)
	a[Mesh.ARRAY_INDEX] = I

# Copia la malla agregando la posición de reposo (xyz) y el lado (normal z) en CUSTOM0
static func rest_mesh(cid: String, src: Mesh, sk: Skin = null, esq: Skeleton3D = null) -> ArrayMesh:
	var lig: bool = LIGERO and FileAccess.file_exists("res://models/%s_lig.bin" % cid); var ck := cid + ("_lig" if lig else "")
	if _meshes.has(ck): return _meshes[ck]
	var am := ArrayMesh.new()
	var aof := "res://models/%s_ao.bin" % cid
	var aob: PackedByteArray = FileAccess.get_file_as_bytes(aof) if FileAccess.file_exists(aof) else PackedByteArray()
	var aoi := 0
	for i in src.get_surface_count():
		var a: Array = src.surface_get_arrays(i)
		var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		if cid == "perro" and sk and a[Mesh.ARRAY_BONES] != null:   # v357: 19 puntos de detrás de la rodilla seguían a la cadera y salían picos al correr
			var hu := {}
			for b in sk.get_bind_count(): hu[esq.get_bone_name(sk.get_bind_bone(b)) if sk.get_bind_bone(b) >= 0 else String(sk.get_bind_name(b))] = b
			var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var nb := B.size() / P.size()
			for v in P.size():
				if P[v].y > .28 or P[v].z < .02: continue
				for q in nb:
					if B[v * nb + q] == hu.get("Hips", -1): B[v * nb + q] = hu["LeftLeg" if P[v].x > 0 else "RightLeg"]
			a[Mesh.ARRAY_BONES] = B
		var c := PackedFloat32Array(); c.resize(P.size() * 4)
		for k in P.size():
			c[k*4] = P[k].x; c[k*4+1] = P[k].y; c[k*4+2] = P[k].z; c[k*4+3] = N[k].z
		a[Mesh.ARRAY_CUSTOM0] = c
		var col := PackedColorArray(); col.resize(P.size()); col.fill(Color.WHITE)
		if aoi + P.size() <= aob.size():
			for k in P.size(): var v := aob[aoi + k] / 255.0; col[k] = Color(v, v, v)
		aoi += P.size()
		a[Mesh.ARRAY_COLOR] = col
		if i == 0 and FileAccess.file_exists("res://models/%s_forro.bin" % cid): _forro(a, cid)
		var fl: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		if a[Mesh.ARRAY_BONES] != null and (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() > (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4: fl |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if lig and i == 0: a = _aligera(a, cid)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
		am.surface_set_material(i, src.surface_get_material(i))
	_meshes[ck] = am
	return am
# v398: en el partido (titanes chicos en pantalla) se usa una malla de ~8 mil triángulos hecha con sus MISMOS puntos; en los menús, la completa.
# Los índices se hornean con tools/claude/rend/horno_titanes.gd
static var LIGERO := false
static func _aligera(a: Array, cid: String) -> Array:
	var ix := FileAccess.get_file_as_bytes("res://models/%s_lig.bin" % cid).to_int32_array(); var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nu := PackedInt32Array(); nu.resize(nv); nu.fill(-1); var vi := PackedInt32Array()
	for k in ix.size():
		var q := ix[k]
		if nu[q] < 0: nu[q] = vi.size(); vi.append(q)
		ix[k] = nu[q]
	var r := a.duplicate()
	for t in Mesh.ARRAY_MAX:
		if t == Mesh.ARRAY_INDEX or a[t] == null: continue
		var o = a[t]; var w: int = o.size() / nv; var n = o.duplicate(); n.resize(vi.size() * w)
		for k in vi.size():
			for j in w: n[k * w + j] = o[vi[k] * w + j]
		r[t] = n
	r[Mesh.ARRAY_INDEX] = ix
	return r


var id := ""
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var hips := -1
var hips_rest := Vector3.ZERO
var cur := ""

static func group_of(cid: String) -> String:
	for g in GRPS:
		if cid in GRPS[g]: return g
	return "med"

# Librería de animaciones por grupo, como la web: base general (anims.glb) + la del grupo encima (NEWANIM) + extra (reposo y remates)
# + porteros (anims_gk.glb) + versiones zurdas en espejo (KICK_L). Las pistas sueltas "Hips" pasan a "Skeleton3D:Hips".
# v289: la animación de "cuclillas con los brazos en L" (versiones de grupo de correr de espaldas/de lado) se quitó del juego:
# de esas solo se usan las de la base (anims.glb), que corren normal
const QUITADAS := ["jog_back", "strafe_jl", "strafe_jr", "back_diag_l", "back_diag_r"]
const KICK_L := ["shoot_run", "chip", "penalty", "shoot_power", "shoot_quick", "r_volea", "r_volea_corr", "r_tijera"]
static var _meta := {}   # grupo -> {anim: meta}
static func meta_of(g: String) -> Dictionary:
	if _meta.has(g): return _meta[g]
	return _meta.get(g + "|" + g, {})
static func _mirror(a: Animation) -> Animation:
	var m := a.duplicate(true) as Animation
	for t in m.get_track_count():
		var p := String(m.track_get_path(t)); var sk := p.get_slice(":", 0); var bn := p.get_slice(":", 1)
		bn = bn.replace("Left", "#L#").replace("Right", "Left").replace("#L#", "Right")
		m.track_set_path(t, NodePath(sk + ":" + bn))
		for k in m.track_get_key_count(t):
			var v = m.track_get_key_value(t, k)
			if v is Quaternion: m.track_set_key_value(t, k, Quaternion(v.x, -v.y, -v.z, v.w))
			elif v is Vector3: m.track_set_key_value(t, k, Vector3(-v.x, v.y, v.z))
	return m
# v308: carrera rápida de Uthana pasada a nuestro esqueleto (tools/_retarget.gd). Zombi y Momia usan la del flaco elástico
const SPRINT_FLACO := ["zombi", "momia"]
static func sprint_de(cid: String) -> String: return "fla" if cid in SPRINT_FLACO else group_of(cid)
static func lib_for(g: String, skel_path: String, sg := "") -> AnimationLibrary:
	if sg == "": sg = g
	var key := g + "|" + sg + "|" + skel_path
	if _libs.has(key): return _libs[key]
	var lib := AnimationLibrary.new(); var meta := {}
	for src in [["res://anims/anims.glb", "res://anims/anims.json"], ["res://anims/anims_%s.glb" % g, "res://anims/anims_%s.json" % g], ["res://anims/anims_extra.glb", "res://anims/anims_extra.json"], ["res://anims/anims_gk.glb", ""]]:
		var sc: Node = load(src[0]).instantiate()
		var ap_: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
		var mj = JSON.parse_string(FileAccess.get_file_as_string(src[1])) if src[1] != "" and FileAccess.file_exists(src[1]) else {}
		var base: bool = src[0] == "res://anims/anims.glb"
		for n in ap_.get_animation_list():
			if String(n) in QUITADAS and not base: continue
			if String(n) in ["strafe_jl", "strafe_jr"]: continue
			var a: Animation = ap_.get_animation(n).duplicate(true)
			for t in range(a.get_track_count() - 1, -1, -1):
				var p := String(a.track_get_path(t))
				if DEDOS_QUIETOS:   # v307: las manos de los modelos son de una pieza; doblar los dedos las aplasta y deforma
					var hb := p.get_slice(":", 1)
					if hb.contains("HandIndex") or hb.contains("HandMiddle") or hb.contains("HandRing") or hb.contains("HandPinky") or hb.contains("HandThumb"): a.remove_track(t); continue
				a.track_set_path(t, NodePath(skel_path + ":" + p.get_slice(":", 0)))
			var nn := String(n)
			if lib.has_animation(nn): lib.remove_animation(nn)
			lib.add_animation(nn, a)
			if mj is Dictionary and mj.has(nn): meta[nn] = mj[nn]
			if nn == "reposo":   # v231: el reposo nuevo reemplaza al quieto
				if lib.has_animation("idle"): lib.remove_animation("idle")
				lib.add_animation("idle", a); if mj.has("reposo"): meta["idle"] = mj["reposo"].duplicate(); meta["idle"]["loop"] = 1
		sc.free()
	if lib.has_animation("strafe_l") and not lib.has_animation("strafe_r"): lib.add_animation("strafe_r", _mirror(lib.get_animation("strafe_l"))); if meta.has("strafe_l"): meta["strafe_r"] = meta["strafe_l"]
	for n in KICK_L:
		if lib.has_animation(n) and not lib.has_animation(n + "_L"): lib.add_animation(n + "_L", _mirror(lib.get_animation(n))); if meta.has(n): meta[n + "_L"] = meta[n]
	for n in lib.get_animation_list():
		var mt = meta.get(n, {})
		if (mt is Dictionary and mt.get("loop", 0)) or n in ["idle", "trot", "jog", "sprint", "turbo_run", "jog_back", "strafe_l", "strafe_r", "back_diag_r", "back_diag_l", "gk_base", "gk_idle", "gk_idle_low", "dribble", "idle_ball", "electro", "dizzy", "fallen", "gk_step_l", "gk_step_r", "gk_backpedal"]:
			lib.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var snom := OS.get_environment("SPRINT_NOM") if OS.get_environment("SPRINT_NOM") != "" else "sprint"   # pruebas: ver otra animación de Uthana como carrera
	if OS.get_environment("SPRINT_VIEJO") == "" and ResourceLoader.exists("res://anims/%s_%s.res" % [snom, sg]):
		var su: Animation = (load("res://anims/%s_%s.res" % [snom, sg]) as Animation).duplicate(true)
		for t in su.get_track_count(): su.track_set_path(t, NodePath(skel_path + ":" + String(su.track_get_path(t))))
		su.loop_mode = Animation.LOOP_LINEAR
		lib.remove_animation("sprint"); lib.add_animation("sprint", su)
		var sm = JSON.parse_string(FileAccess.get_file_as_string("res://anims/%s_%s.json" % [snom, sg])); sm["uth"] = 1; meta["sprint"] = sm
	_libs[key] = lib; _meta[g + "|" + sg] = meta
	return lib

var mats: Array[ShaderMaterial] = []

# número en la espalda (kitTextureCanvas de la web: mitad derecha de la textura, centrado en 384,124, letra Lilita One con borde del color de la playera)
const DEFNUM := {"coletazo": 1, "gigante": 12, "gato": 13, "expreso": 2, "vikingo": 3, "sangre": 4, "muralla": 5, "ciclon": 6, "rey": 7, "toro": 8, "cazador": 9, "zurdito": 10, "malabares": 11, "pausa": 14, "perro": 15, "turbo": 17, "leon": 19, "ruleta": 20}
static var _ktex := {}
static var _nf: Image; static var _ns: Image
static func _lum(c: String) -> float:
	var n := c.substr(1).hex_to_int(); return .299 * (n >> 16 & 255) + .587 * (n >> 8 & 255) + .114 * (n & 255)
static func kit_texture(kit_key: String, num: int) -> Texture2D:
	var key := "%s|%d" % [kit_key, num]
	if _ktex.has(key): return _ktex[key]
	var base: Image = (load("res://kits/tex/%s.png" % kit_key) as Texture2D).get_image()
	if base.is_compressed(): base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	if num >= 1 and num <= 99:
		if _nf == null:
			_nf = (load("res://kits/num_fill.png") as Texture2D).get_image(); _ns = (load("res://kits/num_stroke.png") as Texture2D).get_image()
			for im in [_nf, _ns]:
				if im.is_compressed(): im.decompress()
				im.convert(Image.FORMAT_RGBA8)
		var V: Dictionary = kits()[kit_key].get("V", {}); var bg: String = V.get("j", "#2f7bff")
		var fg := ""; var bd := -1.0
		for k in [V.get("c2"), V.get("col"), V.get("hom"), "#ffffff", "#111111"]:
			if k == null or k == "": continue
			var d := absf(_lum(k) - _lum(bg))
			if d > bd: bd = d; fg = k
		var r := Rect2i((num % 10) * 200, (num / 10) * 150, 200, 150); var at := Vector2i(256 + 128 - 100, 124 - 75)
		for pr in [[_ns, bg], [_nf, fg]]:
			var col := Image.create(200, 150, false, Image.FORMAT_RGBA8); col.fill(Color(pr[1]))
			var msk: Image = pr[0].get_region(r)
			base.blend_rect_mask(col, msk, Rect2i(0, 0, 200, 150), at)
	var t := ImageTexture.create_from_image(base); _ktex[key] = t; return t

func setup(cid: String, kit_key := "clasico_L", num := 10) -> void:
	id = cid
	model = load("res://models/%s.glb" % cid).instantiate()
	add_child(model)
	skel = model.find_child("Skeleton3D", true, false)
	hips = skel.find_bone("Hips")
	hips_rest = skel.get_bone_rest(hips).origin
	# medir altura en reposo (malla) como la web: escala = altura * CHAR_SCALE / alto
	var lo := 1e9; var hi := -1e9
	for m in skel.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = m.get_aabb()
		lo = min(lo, bb.position.y); hi = max(hi, bb.end.y)
	var s: float = CHAR_H.get(cid, 2.3) * CHAR_SCALE / max(hi - lo, 0.001)
	model.scale = Vector3.ONE * s
	model.position.y = -lo * s + 0.01
	# hacia dónde mira: la punta del pie debe ir hacia +Z
	var lf := skel.find_bone("LeftFoot"); var lt := skel.find_bone("LeftToeBase")
	if lf >= 0 and lt >= 0:
		var zf := skel.get_bone_global_rest(lf).origin.z; var zt := skel.get_bone_global_rest(lt).origin.z
		if zt < zf: model.rotation.y = PI
	# material de titán (igual que la web) + uniforme del equipo
	var ki: Dictionary = kitinfo().get(cid, {})
	var K: Dictionary = kits().get(kit_key, kits()["clasico_L"])
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = mi.mesh
		var albedo: Texture2D = null
		var m0 = src.surface_get_material(0)
		if m0 is BaseMaterial3D: albedo = m0.albedo_texture
		mi.mesh = rest_mesh(cid, src, mi.skin, skel)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for si in mi.mesh.get_surface_count():
			var sm := ShaderMaterial.new(); sm.shader = TITAN_PBR if PBR else TITAN_SHADER
			sm.set_shader_parameter("model_h", maxf(hi - lo, .001))
			sm.set_shader_parameter("tex", albedo)
			if not ki.is_empty():
				sm.set_shader_parameter("kit_on", 1.0)
				sm.set_shader_parameter("kit_mask", load("res://kits/%s_mask.png" % cid))
				sm.set_shader_parameter("kit_tex", kit_texture(kit_key if kits().has(kit_key) else "clasico_L", num))
				var b: Array = ki["box"]
				sm.set_shader_parameter("kit_box", Vector4(b[0], b[1], b[2], b[3]))
				sm.set_shader_parameter("kit_ref", ki["ref"]); sm.set_shader_parameter("kit_knee", ki["knee"])
				sm.set_shader_parameter("kit_short", hexc(K["sh"])); sm.set_shader_parameter("kit_sock", hexc(K["so"]))
				sm.set_shader_parameter("boot_col", hexc(K["b"])); sm.set_shader_parameter("boot_on", 1.0 if int(K["b"]) != 0x1a1a1a else 0.0)
			mi.set_surface_override_material(si, sm); mats.append(sm)
	ap = AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = NodePath("..")
	var sp := String(model.get_path_to(skel))
	ap.add_animation_library("", _lib_derecha(lib_for(group_of(cid), sp, sprint_de(cid))))
	var cl := _lib_caida(sp)
	if cl: ap.add_animation_library("c", cl)
	_carrera_propia()
	_mide_fases.call_deferred()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0

# v357: el Troll trae los huesos girados en reposo (los demás los traen derechos) y la espalda nombrada al revés: los movimientos
# generales lo doblaban de cabeza. Se convierte cada giro: rest_padre⁻¹ · giro · rest. Se hace una sola vez por titán.
static var _libg := {}
var girado := false
func _lib_derecha(lib: AnimationLibrary) -> AnimationLibrary:
	girado = absf(skel.get_bone_global_rest(skel.find_bone("LeftUpLeg")).basis.get_rotation_quaternion().w) < .9
	if not girado: return lib
	if _libg.has(id): return _libg[id]
	var nl := AnimationLibrary.new()
	for n in lib.get_animation_list():
		var a: Animation = lib.get_animation(n).duplicate(true)
		for t in a.get_track_count():
			var p := String(a.track_get_path(t)); var b := p.get_slice(":", 1); var nb: String = {"Spine": "Spine02", "Spine02": "Spine"}.get(b, b)
			if nb != b: a.track_set_path(t, NodePath(p.get_slice(":", 0) + ":" + nb))
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			var i := skel.find_bone(nb)
			if i < 0: continue
			var pa := skel.get_bone_parent(i); var R := skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
			var P := skel.get_bone_global_rest(pa).basis.get_rotation_quaternion().inverse() if pa >= 0 else Quaternion.IDENTITY
			for k in a.track_get_key_count(t): a.track_set_key_value(t, k, (P * (a.track_get_key_value(t, k) as Quaternion) * R).normalized())
		nl.add_animation(n, a)
	_libg[id] = nl; return nl

# v348: caída, levantada y embestida calculadas con la malla de cada titán (tools/claude/caida)
static var _libc := {}   # id -> biblioteca ya acomodada; cada caída se prepara la primera vez que sale
static var _libr := {}   # id -> biblioteca cruda del archivo
var _spc := ""
func _kcad() -> float: return hips_rest.y / 100.0 if hips_rest.y > .05 else .01   # hay esqueletos con la cadera en 0 (cuelga de otro hueso)
func _lib_caida(sp: String) -> AnimationLibrary:
	_spc = sp
	if _libc.has(id): return _libc[id]
	var f := "res://anims/caidas/%s.res" % id
	if not ResourceLoader.exists(f): return null
	_libr[id] = load(f); _libc[id] = AnimationLibrary.new()
	var fm := "res://anims/movs/%s.res" % id   # v356: arranca, frena, vuelta y corte (tools/claude/caida/movs.py)
	if ResourceLoader.exists(fm):
		var lm: AnimationLibrary = load(fm)
		for nm in lm.get_animation_list():
			if not (_libr[id] as AnimationLibrary).has_animation("m_" + nm): (_libr[id] as AnimationLibrary).add_animation("m_" + nm, lm.get_animation(nm))
	clip_caida("embiste", false); return _libc[id]
func clip_caida(n: String, espejo: bool) -> String:
	var lib: AnimationLibrary = _libc[id]; var nn := n + ("_e" if espejo else "")
	if lib.has_animation(nn): return "c/" + nn
	var a := (_libr[id] as AnimationLibrary).get_animation(n).duplicate(true) as Animation; var k := 1.0 / _kcad()
	for t in a.get_track_count():
		a.track_set_path(t, NodePath(_spc + ":" + String(a.track_get_path(t)).trim_prefix(":")))
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			for i in a.track_get_key_count(t): a.track_set_key_value(t, i, (a.track_get_key_value(t, i) as Vector3) * k)   # a cm, como las demás
	lib.add_animation(nn, _mirror(a) if espejo else a); return "c/" + nn
# ================== v358: trote y carrera propios de cada titán (tools/claude/caida/ciclo.py) ==================
# Entran con los nombres de siempre (jog, trot, sprint) para que todo lo demás (pies clavados, giros, balón) siga igual.
const LARGOS := ["turbo"]   # v360: flacos altos: al correr nunca bajan la cadera (no se encogen); si la pierna no alcanza, se estira
var prop := {}   # animación -> datos; vacío = usa las del grupo
static var _libp := {}
func _carrera_propia() -> void:
	if not _libr.has(id) or OS.get_environment("SINPROPIA") != "": return
	var R: AnimationLibrary = _libr[id]; var pares := []
	if R.has_animation("m_carrera"): pares += [["trot", "m_trote"], ["jog", "m_trote"], ["sprint", "m_carrera"], ["turbo_run", "m_carrera"]]
	if R.has_animation("m_reversa"): pares += [["jog_back", "m_reversat"], ["run_back", "m_reversa"]]   # v391: trote y carrera de reversa, propios de cada titán
	if pares.is_empty(): return
	var hh: float = hips_rest.y * model.scale.y; var nom := pares.map(func(q): return q[0])
	if not _libp.has(id):
		var base := ap.get_animation_library(""); var nl := AnimationLibrary.new()
		for n in base.get_animation_list():
			if not (String(n) in nom): nl.add_animation(n, base.get_animation(n))
		for q in pares: clip_caida(q[1], false); nl.add_animation(q[0], (_libc[id] as AnimationLibrary).get_animation(q[1]))
		_libp[id] = nl
	ap.remove_animation_library(""); ap.add_animation_library("", _libp[id])
	for q in nom:
		var a: Animation = ap.get_animation(q); prop[q] = {"dur": a.length, "root": [0.0, float(a.get_meta("v")) * a.length / hh], "loop": 1, "uth": 1, "prop": 1}
# ================== v357: estilo propio al correr (scripts/estilos.gd) ==================
var _es := {}; var _es_y := 0.0; var _es_ancho := 1.0; var _es_rod := 0.0; var _es_activo := false
# v362: ritmo de piernas (pasos por segundo a 7.3 m/s) según el cuerpo. Antes había un solo tope y todos movían las piernas casi igual.
# La mitad de cada aumento de velocidad se va al ritmo y la otra mitad a un paso más largo (lo alarga _pies_ik), así aguanta las mejoras de nivel
# sin que un pesado corra como chico. Kragor, Volt y Yeti traen su propio ritmo en su carrera.
const RITMO := {"peq": 5.7, "med": 4.1, "atl": 3.6, "gra": 2.8}
const RITMO_ID := {"momia": 4.0, "zombi": 4.0, "monje": 5.0}
const RITMO_TROTE := {"peq": 4.6, "med": 3.5, "atl": 3.2, "gra": 2.7}
const RITMO_TROTE_ID := {"momia": 3.4, "zombi": 3.4, "monje": 4.2}
func ritmo(n: String, V: float) -> float:   # velocidad de la animación para que dé esos pasos (cada clip de carrera trae 2 pasos)
	var g := group_of(id); var car := n == "sprint" or n == "turbo_run"
	var b: float = RITMO_ID.get(id, RITMO[g]) if car else RITMO_TROTE_ID.get(id, RITMO_TROTE[g])
	var pasos := b * clampf(sqrt(maxf(V, .1) / (7.3 if car else 4.2)), .72, 1.18)
	return pasos * ap.get_animation(n).length / 2.0
func cadencia() -> float: return float(Estilos.de(id).get("cad", 1.0))
func _es_ini() -> void:
	_es = {"d": Estilos.de(id), "w": 0.0, "wa": 0.0, "hx": hueso("Head"), "nk": hueso("Neck"), "sp": [hueso("Spine"), hueso("Spine1"), hueso("Spine2")], "br": []}
	var Rm := (global_transform.basis.orthonormalized().inverse() * skel.global_transform.basis.orthonormalized())
	for s in ["Left", "Right"]:
		var a := skel.find_bone(s + "Arm"); var b := skel.find_bone(s + "ForeArm"); var c := skel.find_bone(s + "Hand")
		if a < 0 or b < 0 or c < 0: _es.br = []; return
		var ga := skel.get_bone_global_rest(a); var gb := skel.get_bone_global_rest(b); var gc := skel.get_bone_global_rest(c)
		var da := (Rm * (gb.origin - ga.origin)).normalized(); var df := (Rm * (gc.origin - gb.origin)).normalized(); var ec := da.cross(Vector3(0, 0, 1)).normalized()
		_es.br.append({"a": a, "b": b, "da": da, "df": df, "ec": ec, "ra": (Rm * ga.basis.orthonormalized()), "rb": (Rm * gb.basis.orthonormalized()), "sg": 1.0 if s == "Left" else -1.0})
static func _mapa(d: Vector3, e: Vector3, d2: Vector3, e2: Vector3) -> Basis:
	e = (e - d * e.dot(d)).normalized(); return Basis(d2, e2, d2.cross(e2)) * Basis(d, e, d.cross(e)).transposed()
# el brazo como es: hombro (balanceo y abrir) y luego codo, que solo dobla hacia el frente. M = marco del cuerpo; g en grados
func _brazo_en(B: Dictionary, M: Basis, sw: float, ab: float, fl: float, w: float) -> void:
	sw = deg_to_rad(clampf(sw, -78, 95)); ab = deg_to_rad(ab); fl = deg_to_rad(clampf(fl, 4, 135))
	var u := M * Vector3(B.sg * sin(ab), -cos(ab) * cos(sw), cos(ab) * sin(sw)); var p := M * Vector3(-B.sg * .30, .05, 1.0); p = (p - u * p.dot(u)).normalized(); var h := u.cross(p); var f := u * cos(fl) + p * sin(fl)
	var Ri := (global_transform.basis.orthonormalized().inverse() * skel.global_transform.basis.orthonormalized()).inverse()
	for q in [[B.a, _mapa(B.da, B.ec, u, h) * B.ra], [B.b, _mapa(B.df, B.ec, f, h) * B.rb]]:
		var gb: Basis = Ri * q[1]
		if w < .999: gb = Basis(skel.get_bone_global_pose(q[0]).basis.get_rotation_quaternion().slerp(gb.orthonormalized().get_rotation_quaternion(), w))
		_set_global_rot(q[0], gb)
func _estilo(dt: float) -> void:
	if _es.is_empty(): _es_ini()
	var d: Dictionary = _es.d; _es_y = 0.0; _es_ancho = 1.0; _es_rod = 0.0; _es_activo = false
	if d.is_empty() or congelado: return
	var corre: bool = cur in ["sprint", "jog", "trot"] and absf(global_position.y) < .05; var man := cur.begins_with("c/m_")
	var vh := Vector2(_ik_vel.x, _ik_vel.z).length()
	_es.w = move_toward(_es.w, (1.0 if corre else (.45 if man else 0.0)) * clampf(vh / 4.0, 0.0, 1.0), dt * 6.0); _es.wa = move_toward(_es.wa, 1.0 if corre else (.25 if man else 0.0), dt * 7.0)
	var w: float = _es.w
	if w < .005 and _es.wa < .005: return
	_es_activo = true
	if corre and _fas.has(cur):   # en qué parte de la zancada va (0 = pie izquierdo al frente)
		if not _es.has("f0" + cur):
			var mj := -1e9; var ii := 0
			for i in 16:
				var z: float = _fas[cur][i][0].z - _fas[cur][i][1].z
				if z > mj: mj = z; ii = i
			_es["f0" + cur] = ii / 16.0
		var pn: float = TAU * (ap.current_animation_position / maxf(ap.current_animation_length, .01) - float(_es["f0" + cur])); _es.th = lerp_angle(float(_es.get("th", pn)), pn, minf(1.0, dt * 30.0))
	var th: float = _es.get("th", 0.0); var c1 := cos(th); var s1 := sin(th)
	var X := skel.global_transform; var Xi := X.affine_inverse(); var fw := global_transform.basis.z.normalized(); var iz := global_transform.basis.x.normalized(); var up := global_transform.basis.y.normalized()
	var ez := (Xi.basis * fw).normalized(); var ex := (Xi.basis * iz).normalized(); var ey := (Xi.basis * up).normalized(); var sp: Array = _es.sp; var alto: float = CHAR_H.get(id, 2.3) * CHAR_SCALE
	var cojo: float = float(d.get("cojo", 0.0)) * maxf(0.0, cos(th - .7)); var inc: float = float(d.get("inc", 0.0)); var jor: float = float(d.get("jor", 0.0)); var roll: float = -float(d.get("roll", 0.0)) * cos(th - .6) + float(d.get("rolf", 0.0)) + cojo * 2.2; var gi: float = float(d.get("giro", 0.0)) * c1
	if sp[0] >= 0: _rot_global(sp[0], ex, inc * .55 * w); _rot_global(sp[0], ez, roll * .5 * w)
	if sp[1] >= 0: _rot_global(sp[1], ex, (inc * .45 + jor * .4) * w); _rot_global(sp[1], ez, roll * .5 * w)
	if sp[2] >= 0: _rot_global(sp[2], ex, jor * .6 * w); _rot_global(sp[2], ey, gi * w)
	var cp: float = float(d.get("cab", 0.0)) - (inc + jor) * .55; var cy: float = float(d.get("cabo", 0.0)) * sin(th * .5 if d.get("cabo", 0.0) < .3 else Time.get_ticks_msec() * .0042) - gi * .8; var cr: float = float(d.get("cabr", 0.0)) + float(d.get("caro", 0.0)) * c1 - roll * .6
	for q in [[_es.nk, .4], [_es.hx, .6]]:
		if q[0] >= 0: _rot_global(q[0], ex, cp * q[1] * w); _rot_global(q[0], ey, cy * q[1] * w); _rot_global(q[0], ez, cr * q[1] * w)
	_es_y = (float(d.get("reb", 0.0)) * -cos(2.0 * th - 1.0) - float(d.get("baj", 0.0)) - cojo) * alto * w; _es_ancho = lerpf(1.0, float(d.get("ancho", 1.0)), w); _es_rod = float(d.get("rod", 0.0)) * w
	if d.has("L") and _es.br.size() == 2 and _es.wa > .005:
		var tr := global_transform.basis.orthonormalized().inverse() * skel.global_transform.basis * (skel.get_bone_global_pose(_es.nk).origin - skel.get_bone_global_pose(sp[0]).origin) if _es.nk >= 0 and sp[0] >= 0 else Vector3.UP
		var M := Basis(Vector3.RIGHT, clampf(atan2(tr.z, maxf(tr.y, .01)), -.3, 1.3) * .85) * Basis(Vector3.BACK, roll * .7) * Basis(Vector3.UP, gi * .6)
		for i in 2:
			var P: Array = d.L if i == 0 else d.R; var fz := clampf(vh / 7.0, .45, 1.1); var os := -c1 if i == 0 else c1; var oe := -s1 if i == 0 else s1
			_brazo_en(_es.br[i], M, float(P[0]) + float(P[1]) * os * fz, float(P[2]) + absf(os) * 4.0, float(P[3]) + float(P[1]) * .25 * os + oe * 6.0, float(d.w) * _es.wa)
func tiene_movs() -> bool: return _libr.has(id) and (_libr[id] as AnimationLibrary).has_animation("m_vuelta")
# v356: en qué parte de la zancada van los pies, para empatar la salida de una maniobra con la carrera
var corre := false; var corre_t := 0.0   # v358: marcha (trote o carrera), la decide el partido
var lead := 0.0          # cuánto falta para mirar hacia donde se quiere ir (lo pone el partido)
var _fas := {}
func _pies_rel() -> Array:
	var B := global_transform.basis.orthonormalized().inverse() * skel.global_transform.basis; var h := skel.get_bone_global_pose(hips).origin; var r := []
	for n in ["LeftFoot", "RightFoot"]: r.append(B * (skel.get_bone_global_pose(skel.find_bone(n)).origin - h))
	return r
func pie_delante() -> int:
	var r := _pies_rel(); return 0 if r[0].z > r[1].z else 1
func _mide_fases() -> void:
	if not is_inside_tree() or skel.find_bone("LeftFoot") < 0 or cur != "" and not (cur in IK_ANIMS): return
	var c0 := cur; var t0 := ap.current_animation_position if ap.current_animation != "" else 0.0
	for n in ["sprint", "jog", "trot"]:
		if not ap.has_animation(n): continue
		var L: float = ap.get_animation(n).length; var A := []; ap.play(n, 0.0)
		for i in 16: ap.seek(L * i / 16.0, true); A.append(_pies_rel())
		_fas[n] = A
	if c0 != "": ap.play(c0, 0.0); ap.seek(t0, true)
	else: ap.stop(true)
func fase_como(n: String) -> float:
	if not _fas.has(n): return 0.0
	var r := _pies_rel(); var mj := 1e9; var ii := 0
	for i in 16:
		var a: Array = _fas[n][i]; var d := 0.0
		for q in 2: d += (Vector2(a[q].z, a[q].y) - Vector2(r[q].z, r[q].y)).length_squared()
		if d < mj: mj = d; ii = i
	return ap.get_animation(n).length * ii / 16.0
var _cx := 0.0; var _cz := 0.0; var respira := false; var _rk := 0.0; var _rt := 0.0
func play(n: String, blend := 0.15, speed := 1.0) -> void:
	if congelado or not ap.has_animation(n): return
	if n == cur:
		ap.speed_scale = speed; return
	cur = n
	ap.speed_scale = speed
	ap.play(n, blend)
# una vez desde el principio (patadas, barridas): aunque ya esté sonando
func play_once(n: String, blend := 0.08, speed := 1.0, from := 0.0) -> void:
	if congelado or not ap.has_animation(n): return
	cur = n; ap.speed_scale = speed; ap.play(n, blend); ap.seek(from, true)
func has_anim(n: String) -> bool: return ap.has_animation(n)
func meta(n: String) -> Dictionary:
	if prop.has(n): return prop[n]
	var m = meta_of(group_of(id) + "|" + sprint_de(id)).get(n, {})
	return m if m is Dictionary else {}
# goA de la web: {fade, from, ts, lock, restart}
var lock_until := 0.0
func goA(n: String, o := {}, now := 0.0) -> bool:
	if congelado: return true
	if not ap.has_animation(n): return false
	if cur == n and not o.get("restart", false): return true
	var same := cur == n
	cur = n; ap.speed_scale = o.get("ts", 1.0)
	if not same: ap.play(n, o.get("fade", .15))
	if o.has("from") or same: ap.seek(o.get("from", 0.0), true)
	if o.has("lock"): lock_until = now + o["lock"]
	# v318: remate: después del golpe (key) la animación sigue más lenta para que se lea el remate
	_post_key = float(o.get("key", -1.0)); _post_k = float(o.get("post", 1.0)); _post_hecho = false
	return true
var _post_key := -1.0; var _post_k := 1.0; var _post_hecho := false
func _remate() -> void:
	if _post_key < 0 or _post_hecho or not ap.is_playing(): return
	if ap.current_animation_position >= _post_key:
		_post_hecho = true; ap.speed_scale *= _post_k
		if not _cu.is_empty():   # el cuerpo se va hacia el golpe y la cabeza rebota
			_cu.flex = clampf(_cu.flex + .22 * _cu.k, -.45, .45); _cu.hxv = _cu.get("hxv", 0.0) + 2.2; _cu.dipv -= .5

# v333: congelado: se queda en la pose exacta (no avanza la animación) y el cuerpo se vuelve de hielo;
# al soltarse sigue la animación desde ahí
var congelado := false; var _hk := 0.0
func hielo_upd(on: bool, dt: float) -> void:
	congelado = on
	var k := move_toward(_hk, 1.0 if on else 0.0, dt * (7.0 if on else 2.2))
	if absf(k - _hk) > .0001 or (k == 0.0 and _hk != 0.0):
		_hk = k
		for m in mats: m.set_shader_parameter("hielo", k)
func step(dt: float) -> void:
	if congelado: return
	ap.advance(dt)
	_remate()
	_dedos()
	_exagera()
	_rebote(dt)
	# altura de cadera adaptada a cada titán (las animaciones vienen en cm, cadera ~100)
	var p := skel.get_bone_pose_position(hips)
	var k := _kcad() if cur.begins_with("c/") else hips_rest.y / 100.0
	var suyo := cur.begins_with("c/") or prop.has(cur)
	_cx = p.x * k if suyo else move_toward(_cx, 0.0, dt * 1.5)
	_cz = p.z * k if suyo else move_toward(_cz, 0.0, dt * 1.5)
	skel.set_bone_pose_position(hips, Vector3(hips_rest.x + _cx, p.y * k, hips_rest.z + _cz))
	_rk = move_toward(_rk, 1.0 if respira else 0.0, dt * 3.0); respira = false
	if _rk > 0.0:   # tirado: la espalda sube y baja
		_rt += dt; var ej := (skel.global_transform.basis.inverse() * global_transform.basis.x).normalized(); var am := sin(_rt * 7.0) * .045 * _rk
		var a1 := hueso("Spine1"); var a2 := hueso("Spine2")
		if a1 >= 0 and a2 >= 0: _rot_global(a1, ej, -am); _rot_global(a2, ej, am)
	_enderezar()
	_cuerpo(dt)
	_estilo(dt)
	_suave(0, dt)
	_pies_ik(dt)
	_suave(1, dt)
	_munecas(dt)

# ================== v391: nada brinca ==================
# Si de un cuadro a otro un hueso se mueve mucho más de lo que venía (cambio de animación, pose pegada en seco, pie que despega),
# no salta: sigue con el impulso que traía y la diferencia se apaga sola en una o dos décimas. La cadera se mide en el mundo, así
# un giro de golpe del titán también queda suave. Grupo 0: cuerpo y brazos (antes de clavar los pies); grupo 1: piernas (después).
const SUA := [["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"], ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]]
static var SUAVE := OS.get_environment("SINSUAVE") == ""
var _su := []; var _su_cur := ["", ""]; var _su_n := [0, 0]; var _su_h := Vector3(); var _su_hv := Vector3(); var _su_ho := Vector3(); var _su_ht := 9.0; var _su_hT := .1; var _su_pos := Vector3()
func suave_gk(dt: float, clave: String, pasos := Callable()) -> void:   # el portero arma su pose aparte: se suaviza antes de llevar las manos al balón
	if _su.is_empty(): _suave_ini()
	if _su_gk != clave: _su_gk = clave; _su[0]["cam"] = .30; _su[1]["cam"] = .30
	cur = "gk2"; _suave(0, dt)
	if pasos.is_valid(): pasos.call()   # v392: pisadas del portero
	_suave(1, dt)
var _su_gk := ""
var _sb := {}
func suave_brazos(dt: float, clave: String, on: bool) -> void:
	if _sb.is_empty(): _sb = {"b": [], "o": [], "f": [], "t": 9.0, "k": ""}
	if (_sb.b as Array).is_empty():
		for h in ["Spine", "Spine1", "Spine2", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
			var b := hueso(h)
			if b >= 0: _sb.b.append(b); _sb.o.append(Quaternion()); _sb.f.append(Quaternion())
	var nace: bool = _sb.k != clave and _sb.k != ""; _sb.k = clave
	if nace and on: _sb.t = 0.0
	if not on: _sb.t = 9.0
	var x: float = clampf(_sb.t / .16, 0.0, 1.0); _sb.t += dt; var w := 1.0 - x * x * (3.0 - 2.0 * x)
	for i in _sb.b.size():
		var q := skel.get_bone_pose_rotation(_sb.b[i])
		if nace and on: _sb.f[i] = ((_sb.o[i] as Quaternion) * q.inverse()).normalized()
		if x < 1.0: q = (Quaternion().slerp(_sb.f[i], w) * q).normalized(); skel.set_bone_pose_rotation(_sb.b[i], q)
		_sb.o[i] = q
func _suave_ini() -> void:
	for g in 2:
		var ids := PackedInt32Array()
		for h in SUA[g]:
			var b := hueso(h)
			if b >= 0 and not (b in ids): ids.append(b)
		var z := []; z.resize(ids.size()); z.fill(Quaternion())
		var tt := PackedFloat32Array(); tt.resize(ids.size()); tt.fill(9.0)
		var w := PackedFloat32Array(); w.resize(ids.size()); w.fill(0.0)
		_su.append({"b": ids, "raw": z.duplicate(), "out": z.duplicate(), "off": z.duplicate(), "t": tt, "T": tt.duplicate(), "w": w})
func _suave(g: int, dt: float) -> void:
	if not SUAVE or dt <= 0.0: return
	if _su.is_empty(): _suave_ini()
	var S: Dictionary = _su[g]; var ids: PackedInt32Array = S.b; var raw: Array = S.raw; var out: Array = S.out; var off: Array = S.off; var t: PackedFloat32Array = S.t; var TT: PackedFloat32Array = S.T; var w: PackedFloat32Array = S.w
	if g == 0 and (global_position - _su_pos).length_squared() > 4.0: _su_n = [0, 0]   # lo cambiaron de lugar (saque): empieza de cero
	if g == 0: _su_pos = global_position
	if _su_cur[g] != cur: _su_cur[g] = cur; _su_n[g] = maxi(_su_n[g], 1); S["cam"] = .30
	var cam: float = S.get("cam", 0.0); S["cam"] = cam - dt
	var nuevo: bool = _su_n[g] == 0; _su_n[g] = 1
	var um: float = .070 if cam > 0.0 else .125   # medio ángulo (rad) que ya cuenta como brinco: 8° en un cambio, 14° dentro de la misma
	var piernas: bool = g == 0 or cam > 0.0 or cur in ["idle", "idle_ball", "ready"]   # en plena zancada las piernas van solas (ya no brincan: ver _dos_huesos)
	var golpe: bool = cur.begins_with("c/") and not cur.begins_with("c/m_") or cur in ["stumble", "fly_back"]
	var W := (global_transform.basis.orthonormalized() * (global_transform.basis.inverse() * skel.global_transform.basis).orthonormalized()).get_rotation_quaternion() if g == 0 else Quaternion()
	# raw = la pose de dos cuadros antes: el impulso solo se calcula cuando hace falta
	if not piernas and not S.get("act", false) and not nuevo:
		for i in ids.size(): raw[i] = out[i]; out[i] = skel.get_bone_pose_rotation(ids[i])
		return
	var act := false; var u2 := um * um * .45
	for i in ids.size():
		var b := ids[i]; var q := skel.get_bone_pose_rotation(b); var cad: bool = g == 0 and i == 0
		if cad: q = W * q
		if nuevo: raw[i] = q; out[i] = q; t[i] = 9.0; continue
		var sale: Quaternion = out[i]
		if t[i] >= TT[i]:   # casi siempre: se movió poquito, no hay nada que suavizar
			var c0: float = q.dot(sale)
			if 1.0 - c0 * c0 < u2 and w[i] < um * .67: w[i] = sqrt(maxf(0.0, 1.0 - c0 * c0)); raw[i] = sale; out[i] = q; continue
		var v0 := (sale * (raw[i] as Quaternion).inverse()).normalized()
		if v0.w < 0.0: v0 = -v0
		var r := q; var pr: Quaternion = Quaternion().slerp(v0, minf(.85, .24 / maxf(acos(minf(v0.w, 1.0)), 1e-4))) * sale   # pr = a dónde llegaría con el impulso que trae (tope ~27° por cuadro)
		if t[i] < TT[i]:
			t[i] += dt; var x: float = clampf(t[i] / TT[i], 0.0, 1.0)
			if x < 1.0: r = (Quaternion().slerp(off[i], 1.0 - x * x * (3.0 - 2.0 * x)) * q).normalized()
		var c: float = minf(absf(r.dot(pr)), 1.0); var w0 := 1.0 - v0.w * v0.w
		var u: float = um if not cad or cam > 0.0 else .2
		if 1.0 - c * c > u * u and 1.0 - c * c > 1.4 * w0 and piernas:
			var f := (pr * q.inverse()).normalized()
			if f.w < 0.0: f = -f
			off[i] = f; t[i] = 0.0; TT[i] = clampf(.09 + acos(minf(f.w, 1.0)) * .13, .10, .13 if golpe else .24); r = pr.normalized()
		if t[i] < TT[i]: skel.set_bone_pose_rotation(b, (W.inverse() * r) if cad else r); act = true
		w[i] = sqrt(maxf(0.0, 1.0 - minf(r.dot(sale) ** 2, 1.0))); raw[i] = sale; out[i] = r
	S["act"] = act
	S.t = t; S.T = TT; S.w = w
	if g == 0:   # altura y lugar de la cadera
		var h := skel.get_bone_pose_position(hips)
		if nuevo: _su_h = h; _su_hv = Vector3(); _su_ht = 9.0
		var esc: float = model.scale.y; var pre := _su_h + _su_hv - _su_ho_act
		if (h - pre).length() * esc > .035 + 2.0 * _su_hv.length() * esc and not nuevo: _su_ho = _su_h + _su_hv - h; _su_ht = 0.0; _su_hT = .12 if golpe else .18
		var hh := h; _su_ho_act = Vector3()
		if _su_ht < _su_hT:
			_su_ht += dt; var x2 := clampf(_su_ht / _su_hT, 0.0, 1.0); _su_ho_act = _su_ho * (1.0 - x2 * x2 * (3.0 - 2.0 * x2)); hh = h + _su_ho_act; skel.set_bone_pose_position(hips, hh)
		_su_hv = hh - _su_h; _su_h = hh
var _su_ho_act := Vector3()


# ================== v361: muñecas vivas y manos de corredor ==================
# Las carreras propias dejaban la mano pegada al antebrazo y abierta; en las demás colgaba. Ahora la mano sigue la línea del brazo,
# llega tantito tarde (latigazo), la palma mira al cuerpo y los dedos van a medio cerrar. Solo al correr: portero, tiros y poderes no cambian.
const MANO_CIERRA := {"zombi": 0.0, "momia": 0.0}   # estos dos llevan la mano suelta a propósito
const MANO_ANIMS := ["sprint", "turbo_run", "jog", "trot", "jog_back", "run_back"]
var _mn := []; var _mn_w := 0.0; var _mn_c := 0.0
func _munecas_ini() -> void:
	_mn = [null]; var r := []
	for s in ["Left", "Right"]:
		var b := skel.find_bone(s + "ForeArm"); var c := skel.find_bone(s + "Hand"); var m := skel.find_bone(s + "HandMiddle1"); var p := skel.find_bone(s + "HandThumb3")
		if b < 0 or c < 0 or m < 0 or p < 0: return
		var gb := skel.get_bone_global_rest(b); var gc := skel.get_bone_global_rest(c); var h := (skel.get_bone_global_rest(m).origin - gc.origin).normalized()
		var t := skel.get_bone_global_rest(p).origin - gc.origin; t = (t - h * t.dot(h)).normalized(); var sg := 1.0 if s == "Left" else -1.0; var pa := h.cross(t) * sg
		var bi := gb.basis.orthonormalized().inverse(); var dd := []
		for d in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
			for k in 3:
				var j := skel.find_bone(s + "Hand" + d + str(k + 1)); var j2 := skel.find_bone(s + "Hand" + d + str(k + 2))
				if j < 0: continue
				var gj := skel.get_bone_global_rest(j).basis.orthonormalized(); var gi := gj.inverse(); var giro := Quaternion.IDENTITY
				if d == "Thumb":   # el pulgar se acuesta junto al índice en vez de quedar salido
					if k == 0 and j2 >= 0: giro = Quaternion(gi * (skel.get_bone_global_rest(j2).origin - skel.get_bone_global_rest(j).origin).normalized(), gi * (h * .72 + pa * .55 + t * .30).normalized())
					elif k > 0: giro = Quaternion((gi * h.cross(pa)).normalized(), deg_to_rad(16.0))
				else:
					giro = Quaternion((gi * h.cross(pa)).normalized(), deg_to_rad([52.0, 62.0, 34.0][k]))
					if k == 0 and j2 >= 0:   # junta los dedos (en reposo vienen en abanico)
						var v := skel.get_bone_global_rest(j2).origin - skel.get_bone_global_rest(j).origin; v -= pa * v.dot(pa)
						giro = giro * Quaternion((gi * pa).normalized(), v.normalized().signed_angle_to(h, pa) * .85)
				var re := skel.get_bone_rest(j).basis.get_rotation_quaternion(); dd.append([j, re, (re * giro).normalized()])
		r.append({"b": b, "c": c, "rel": bi * gc.basis.orthonormalized(), "h": bi * h, "p": bi * pa, "f": (bi * (gc.origin - gb.origin)).normalized(), "dd": dd, "sg": sg, "d": Vector3.ZERO})
	_mn = r
func _munecas(dt: float) -> void:
	if _mn.is_empty(): _munecas_ini()
	if _mn[0] == null: return
	var man := cur.begins_with("c/m_"); var on: bool = cur in MANO_ANIMS or man
	_mn_w = move_toward(_mn_w, 1.0 if on else 0.0, dt * 8.0)
	_mn_c = move_toward(_mn_c, float(MANO_CIERRA.get(id, 1.0)) * (1.0 if cur in ["sprint", "turbo_run", "run_back"] or man else .6), dt * 5.0)
	if _mn_w <= .001:
		for H in _mn: H.d = Vector3.ZERO
		return
	var M := (global_transform.basis.orthonormalized().inverse() * skel.global_transform.basis.orthonormalized()).orthonormalized(); var Mi := M.inverse()
	for H in _mn:
		var G := skel.get_bone_global_pose(H.b).basis.orthonormalized(); var f: Vector3 = (M * (G * (H.f as Vector3))).normalized()
		if H.d == Vector3.ZERO: H.d = f
		# la mano persigue al antebrazo: se queda atrás cuando el brazo va rápido y lo alcanza al frenar
		var d: Vector3 = (H.d as Vector3).lerp(f, 1.0 - exp(-dt * 17.0)); d = f if d.length() < .01 else d.normalized()
		var an := f.angle_to(d); var tope := deg_to_rad(26.0)
		if an > tope: d = f.slerp(d, tope / an).normalized()
		H.d = d
		var hm := (Mi * d).normalized(); var h0 := (G * (H.h as Vector3)).normalized(); var q := Quaternion(h0, hm)
		var pal := (q * (G * (H.p as Vector3))).normalized(); var pd := Mi * Vector3(-H.sg, 0, 0); pd -= hm * pd.dot(hm); var l := pd.length()
		if l > .2:
			var gi := clampf(pal.signed_angle_to(pd / l, hm) * .7, -.9, .9) * smoothstep(.2, .6, l); q = Quaternion(hm, gi) * q
		var Q := (Basis(q) * G * (H.rel as Basis)).orthonormalized().get_rotation_quaternion()
		var loc := (G.get_rotation_quaternion().inverse() * Q).normalized()
		skel.set_bone_pose_rotation(H.c, skel.get_bone_pose_rotation(H.c).slerp(loc, _mn_w))
		if _mn_w >= 1.0:   # v401
			if H.get("cu", -1.0) != _mn_c: H["cu"] = _mn_c; H["qq"] = H.dd.map(func(x): return (x[1] as Quaternion).slerp(x[2], _mn_c))
			var qq: Array = H.qq
			for j in H.dd.size(): skel.set_bone_pose_rotation(H.dd[j][0], qq[j])
			continue
		for x in H.dd:
			skel.set_bone_pose_rotation(x[0], skel.get_bone_pose_rotation(x[0]).slerp((x[1] as Quaternion).slerp(x[2], _mn_c), _mn_w))

# v316: los esqueletos usan Spine01/Spine02/neck; antes se buscaban Spine1/Spine2/Neck y no se encontraban
const ALIAS_HUESO := {"Spine1": ["Spine01", "Spine1"], "Spine2": ["Spine02", "Spine2"], "Neck": ["neck", "Neck"]}
func hueso(n: String) -> int:
	if girado and n in ["Spine", "Spine2"]: return skel.find_bone("Spine02" if n == "Spine" else "Spine")
	for a in ALIAS_HUESO.get(n, [n]):
		var i := skel.find_bone(a)
		if i >= 0: return i
	return skel.find_bone(n)

# ---- v317: enderezar la carrera ----
# La carrera de Uthana gira mucho la cadera y el pecho de lado a lado (hasta ~40°) y los pies cruzan la línea del centro,
# por eso de frente una pierna se veía chueca. Se recorta el giro de cadera/pecho y el IK separa los pies a su lado.
const ENDEREZA_CADERA := 0.6   # cuánto giro de cadera se quita
const ENDEREZA_PECHO := 0.45   # cuánto giro de pecho se quita
func _enderezar() -> void:
	if not (cur in IK_ANIMS) or not ap.has_animation(cur) or not meta(cur).has("uth") or prop.has(cur): return
	var X := skel.global_transform; var Xi := X.affine_inverse()
	var up_s := (Xi.basis * Vector3.UP).normalized()
	var fwd_w := global_transform.basis.z; fwd_w.y = 0; fwd_w = fwd_w.normalized()
	# giro de la cadera: hacia dónde apunta su eje lateral comparado con el del titán
	var hb := skel.get_bone_global_pose(hips).basis
	var lat_s: Vector3 = (skel.get_bone_global_pose(hueso("LeftUpLeg")).origin - skel.get_bone_global_pose(hueso("RightUpLeg")).origin)
	var lat_w := X.basis * lat_s; lat_w.y = 0
	if lat_w.length() < 1e-4: return
	var lat_ref := Vector3.UP.cross(fwd_w)   # izquierda del titán
	var ang := lat_ref.signed_angle_to(lat_w.normalized(), Vector3.UP)
	if absf(ang) > 1e-3: _rot_global(hips, up_s, -ang * ENDEREZA_CADERA)
	# pecho
	var ls := hueso("LeftShoulder"); var rs := hueso("RightShoulder"); var s2 := hueso("Spine2")
	if ls >= 0 and rs >= 0 and s2 >= 0:
		var pl := X.basis * (skel.get_bone_global_pose(ls).origin - skel.get_bone_global_pose(rs).origin); pl.y = 0
		if pl.length() > 1e-4:
			var a2 := lat_ref.signed_angle_to(pl.normalized(), Vector3.UP)
			if absf(a2) > 1e-3: _rot_global(s2, up_s, -a2 * ENDEREZA_PECHO)

# ---- v315: el cuerpo actúa arranques, frenadas y giros (encima de la animación) ----
#  - giro: la cadera se adelanta hacia la curva, los hombros se quedan un instante atrás y la cabeza ya mira hacia donde va
#  - arranque: la espalda se dobla hacia adelante; frenada: hacia atrás
#  - cada pisada hunde un poco la cadera (con resorte): da peso. Los grandes pesan más, los pequeños rebotan más rápido
static var CUERPO_ON := true
const PESO := {"peq": [0.7, 1.35], "med": [1.0, 1.0], "gra": [1.45, 0.75], "atl": [1.15, 0.95]}   # [cuánto, qué tan rápido]
var _cu := {}
func _cuerpo(dt: float) -> void:
	if not CUERPO_ON or dt <= 1e-4 or OS.get_environment("CUERPO_OFF") != "": return
	if _cu.is_empty():
		var g := group_of(id); var pw: Array = PESO.get(g, [1.0, 1.0])
		_cu = {"yaw": global_rotation.y, "w": 0.0, "acc": 0.0, "vf": 0.0, "dip": 0.0, "dipv": 0.0, "k": pw[0], "r": pw[1],
			"sp": [hueso("Spine"), hueso("Spine1"), hueso("Spine2")], "nk": hueso("Neck"), "hd": hueso("Head"), "giro": 0.0, "flex": 0.0}
	var c := _cu
	var activo: bool = cur in IK_ANIMS and absf(global_position.y) < .05
	# velocidad de giro y aceleración hacia adelante (suavizadas)
	var yaw := global_rotation.y
	var w := wrapf(yaw - c.yaw, -PI, PI) / dt; c.yaw = yaw
	if absf(w) > 30.0: w = 0.0
	c.w = lerpf(c.w, w, minf(1.0, dt * 10.0 * c.r))
	var fwd := global_transform.basis.z; fwd.y = 0; fwd = fwd.normalized()
	var vf: float = _ik_vel.dot(fwd)
	var acc: float = (vf - c.vf) / dt; c.vf = vf
	if absf(acc) > 80.0: acc = 0.0
	c.acc = lerpf(c.acc, acc, minf(1.0, dt * 7.0 * c.r))
	var on := 1.0 if activo else 0.0
	var giro_t: float = clampf(c.w * .085, -.55, .55) * on * c.k
	var flex_t: float = clampf(c.acc * .024, -.45, .38) * on * c.k
	c.giro = lerpf(c.giro, giro_t, minf(1.0, dt * 12.0 * c.r)); c.flex = lerpf(c.flex, flex_t, minf(1.0, dt * 10.0 * c.r))
	# resorte de la cadera (las pisadas lo empujan hacia abajo desde _pies_ik)
	var kk: float = 140.0 * c.r * c.r; var amort: float = 2.0 * sqrt(kk) * .55
	c.dipv += (-kk * c.dip - amort * c.dipv) * dt; c.dip += c.dipv * dt
	c.dip = clampf(c.dip, -.09, .05)
	var X := skel.global_transform; var Xi := X.affine_inverse()
	var up_s := (Xi.basis * Vector3.UP).normalized(); var der_s := (Xi.basis * Vector3.UP.cross(fwd)).normalized()
	var esc: float = X.basis.get_scale().y
	if absf(c.giro) > .003:
		_acu(hips, up_s, c.giro)
		var sp: Array = c.sp
		if sp[0] >= 0: _acu(sp[0], up_s, -c.giro * .45)
		if sp[2] >= 0: _acu(sp[2], up_s, -c.giro * .55)
		if c.hd >= 0: _acu(c.hd, up_s, c.giro * .7)
	if absf(c.flex) > .003:
		for i in 2:
			var b: int = c.sp[i]
			if b >= 0: _acu(b, der_s, c.flex * .5)
		if c.hd >= 0: _acu(c.hd, der_s, -c.flex * .6)   # la cabeza se queda mirando al frente
	# v356: corre echado hacia adelante, la cabeza y los hombros voltean primero y el brazo de afuera se abre en la curva
	if not c.has("ld"):
		c.ld = 0.0; c.inc = 0.0; c.br = 0.0; c.la = hueso("LeftArm"); c.ra = hueso("RightArm"); c.im = .07 if id in SPRINT_FLACO else float({"peq": .17, "med": .16, "atl": .13, "gra": .12}[group_of(id)])
	var corr: float = clampf(vf / 7.3, 0.0, 1.15) * on * (.35 if prop.has(cur) else 1.0)   # v358: la carrera propia ya viene inclinada
	c.inc = lerpf(c.inc, c.im * corr, minf(1.0, dt * 9.0)); c.ld = lerpf(c.ld, clampf(lead, -1.3, 1.3) * on * (1.0 - .6 * _mira_w), minf(1.0, dt * 20.0)); c.br = lerpf(c.br, clampf(c.w * vf / 34.0, -1.0, 1.0) * on, minf(1.0, dt * 9.0))
	if absf(c.inc) > .003:
		for i in 2:
			var b2: int = c.sp[i]
			if b2 >= 0: _acu(b2, der_s, c.inc * .5)
		if c.nk >= 0: _acu(c.nk, der_s, -c.inc * .3)
		if c.hd >= 0: _acu(c.hd, der_s, -c.inc * .5)
		for b3 in [c.la, c.ra]:
			if b3 >= 0: _acu(b3, der_s, -c.inc * .9)   # v357: el brazo baja lo que el torso se agacha
	if absf(c.ld) > .01:
		var sp3: Array = c.sp
		if sp3[1] >= 0: _acu(sp3[1], up_s, c.ld * .14)
		if sp3[2] >= 0: _acu(sp3[2], up_s, c.ld * .16)
		if c.nk >= 0: _acu(c.nk, up_s, c.ld * .16)
		if c.hd >= 0: _acu(c.hd, up_s, c.ld * .26)
	if absf(c.br) > .02:
		var fs := (Xi.basis * fwd).normalized()
		if c.la >= 0: _acu(c.la, fs, maxf(-c.br, 0.0) * .75 + maxf(c.br, 0.0) * .18)
		if c.ra >= 0: _acu(c.ra, fs, -maxf(c.br, 0.0) * .75 - maxf(-c.br, 0.0) * .18)
	# v316: movimiento secundario (resortes): cabeza y hombros llegan tarde y rebotan
	if not c.has("hx"):
		c.hx = 0.0; c.hxv = 0.0; c.hz = 0.0; c.hzv = 0.0; c.sh = 0.0; c.shv = 0.0
		c.lsh = hueso("LeftShoulder"); c.rsh = hueso("RightShoulder")
	var kr: float = 90.0 * c.r * c.r; var dmp: float = 2.0 * sqrt(kr) * .35   # poco amortiguado: rebota una vez
	var lat: float = c.w * vf   # aceleración lateral aproximada
	var tx: float = clampf(-c.acc * .006, -.18, .18) * on - c.dipv * .5 * on
	var tz: float = clampf(lat * .004, -.15, .15) * on
	c.hxv += (kr * (tx - c.hx) - dmp * c.hxv) * dt; c.hx += c.hxv * dt
	c.hzv += (kr * (tz - c.hz) - dmp * c.hzv) * dt; c.hz += c.hzv * dt
	var ts_: float = -c.dipv * 1.4 * on * c.k
	c.shv += (kr * (ts_ - c.sh) - dmp * c.shv) * dt; c.sh += c.shv * dt
	c.hx = clampf(c.hx, -.3, .3); c.hz = clampf(c.hz, -.25, .25); c.sh = clampf(c.sh, -.35, .35)
	var fwd_s := (Xi.basis * fwd).normalized()
	if c.nk >= 0 and (absf(c.hx) > .002 or absf(c.hz) > .002):
		_acu(c.nk, der_s, c.hx * .5); _acu(c.nk, fwd_s, c.hz * .5)
		if c.hd >= 0: _acu(c.hd, der_s, c.hx * .5); _acu(c.hd, fwd_s, c.hz * .5)
	if absf(c.sh) > .002:
		if c.lsh >= 0: _acu(c.lsh, fwd_s, c.sh * .35)
		if c.rsh >= 0: _acu(c.rsh, fwd_s, -c.sh * .35)
	_aplica()
	if absf(c.dip) > .0005 and not cur.begins_with("c/"):
		var hp := skel.get_bone_pose_position(hips)
		skel.set_bone_pose_position(hips, hp + Vector3(0, c.dip * CHAR_H.get(id, 2.3) / esc, 0))
# v320: al caer al suelo el cuerpo se aplasta y rebota (resorte de la cadera y cabeza que cabecea)
func aterriza(fuerza := 1.0) -> void:
	if _cu.is_empty(): return
	_cu.dipv -= 2.2 * fuerza * _cu.k
	if _cu.has("hxv"): _cu.hxv += 3.0 * fuerza
func _pisada_peso(rapidez: float) -> void:
	if _cu.is_empty(): return
	_cu.dipv -= clampf(rapidez / 8.0, .15, 1.0) * .8 * _cu.k * (.25 if id in LARGOS else 1.0)
# v401: los giros del cuerpo se juntan y cada hueso se escribe UNA vez (antes la espalda y la cabeza se reescribían hasta 5 veces por cuadro)
var _ac := {}
func _acu(bi: int, eje_s: Vector3, ang: float) -> void:
	_ac[bi] = Quaternion(eje_s, ang) * _ac[bi] if _ac.has(bi) else Quaternion(eje_s, ang)
func _aplica() -> void:
	if _ac.is_empty(): return
	var k := _ac.keys(); k.sort()   # los padres llevan número menor que sus hijos
	for b in k: _set_global_rot(b, Basis(_ac[b] as Quaternion) * skel.get_bone_global_pose(b).basis)
	_ac.clear()
func _rot_global(bi: int, eje_s: Vector3, ang: float) -> void:
	var g := skel.get_bone_global_pose(bi)
	_set_global_rot(bi, Basis(eje_s, ang) * g.basis)

# ---- v314: pies clavados (IK de dos huesos) ----
# Cuando un pie de la animación toca el suelo, se queda fijo en ese punto del mundo hasta que despega.
# La pierna (muslo y espinilla) se acomoda sola para alcanzarlo, así el pie nunca patina aunque el cuerpo
# avance más o menos de lo que da la zancada. Se suelta al despegar o cuando la pierna ya no alcanza.
static var IK_PIES := true
static var IK_ADEL := 0.0
const IK_PIE_PLANO := 0.35   # 0 = el pie sigue a la espinilla, 1 = conserva la orientación de la animación   # adelanto de la pisada (0 = donde la pone la animación)
const IK_ANIMS := ["idle", "idle_ball", "trot", "jog", "sprint", "turbo_run", "jog_back", "run_back", "strafe_l", "strafe_r", "back_diag_l", "back_diag_r", "brake", "gk_base", "marca", "walk"]
var _ik := []
var _ik_prev := Vector3(); var _ik_vel := Vector3(); var _ik_tc := .12
var _ik_vpie := 3.0; var _ik_k := 1.0; var _ik_bajar := 0.0
const IK_ZANCADA_MAX := 1.9
func _ik_init() -> void:
	for lado in ["Left", "Right"]:
		var u := skel.find_bone(lado + "UpLeg"); var l := skel.find_bone(lado + "Leg"); var f := skel.find_bone(lado + "Foot")
		if u < 0 or l < 0 or f < 0: _ik = [null]; return
		var a := skel.get_bone_global_rest(l).origin.distance_to(skel.get_bone_global_rest(u).origin)
		var b := skel.get_bone_global_rest(f).origin.distance_to(skel.get_bone_global_rest(l).origin)
		_ik.append({"u": u, "l": l, "f": f, "a": a, "b": b, "lock": Vector3(), "on": false, "w": 0.0, "hmin": 9.0})
var _ik_lado := 0.0; var _ik_dt := .016
func _pies_ik(dt: float) -> void:
	if not IK_PIES: return
	if _ik.is_empty(): _ik_init()
	if _ik[0] == null: return
	_ik_dt = dt
	var enmov: bool = cur.begins_with("c/m_")   # v356: arrancar, frenar y dar la vuelta sí clavan los pies
	if cur.begins_with("c/") and not enmov:   # v353: en caídas y levantadas no se tocan las piernas (jalar el pie "a su lado" quebraba la rodilla)
		for L in _ik: L.on = false; L.w = 0.0
		_ik_lado = 0.0; _ik_bajar = 0.0; _ik_prev = global_position; _ik_vel = Vector3(); return
	var activo: bool = (cur in IK_ANIMS or enmov) and absf(global_position.y) < .05
	_ik_lado = move_toward(_ik_lado, 1.0 if activo and not enmov else 0.0, dt * 6.0)
	if dt > 1e-4:
		var vv := (global_position - _ik_prev) / dt; vv.y = 0
		if vv.length() > 25.0: vv = Vector3()   # teletransporte (saque, reinicio)
		_ik_vel = _ik_vel.lerp(vv, minf(1.0, dt * 12.0))
	_ik_prev = global_position
	var X := skel.global_transform; var Xi := X.affine_inverse()
	var esc: float = X.basis.get_scale().y   # metros por unidad de esqueleto
	var alto: float = CHAR_H.get(id, 2.3) * CHAR_SCALE
	var hip_w: Vector3 = X * skel.get_bone_global_pose(hips).origin
	var vel_h := Vector2(_ik_vel.x, _ik_vel.z).length()
	# 1) cuánto avanza el pie apoyado en la animación (relativo a la cadera)
	for L in _ik:
		var aw: Vector3 = X * skel.get_bone_global_pose(L.f).origin
		var rel: Vector3 = aw - hip_w
		var h0: float = aw.y - global_position.y
		if h0 > -.3: L.hmin = minf(L.hmin, h0)
		if L.has("rel_prev") and h0 < L.hmin + .035 * alto and dt > 1e-4 and vel_h > .5:
			var dir := Vector3(_ik_vel.x, 0, _ik_vel.z) / vel_h
			var vp: float = -((rel - L.rel_prev) / dt).dot(dir)
			if vp > .2: _ik_vpie = lerpf(_ik_vpie, vp, minf(1.0, dt * 8.0))
		L.rel_prev = rel
	# 2) estirar la zancada (stride warping): si el cuerpo va más rápido que lo que barre el pie, el paso se alarga
	var k: float = clampf(vel_h / maxf(_ik_vpie, .5), .55, IK_ZANCADA_MAX) if activo and vel_h > 1.0 and not enmov else 1.0
	_ik_k = lerpf(_ik_k, k, minf(1.0, dt * 6.0))
	var dirw := Vector3(_ik_vel.x, 0, _ik_vel.z) / maxf(vel_h, 1e-3)
	var objetivos := []
	var bajar := 0.0; var corrige := false
	for L in _ik:
		var fg := skel.get_bone_global_pose(L.f)
		var anim_w: Vector3 = X * fg.origin
		var h: float = anim_w.y - global_position.y
		var abajo: bool = h < L.hmin + .035 * alto
		var arriba: bool = h > L.hmin + .075 * alto
		# pie de la animación con la zancada estirada a lo largo de la dirección de carrera
		var rel: Vector3 = anim_w - hip_w; var adelante: float = rel.dot(dirw)
		var warp_w: Vector3 = anim_w + dirw * adelante * (_ik_k - 1.0)
		# v317: cada pie de su lado (no cruzar la línea del centro)
		var fr := Vector3(global_transform.basis.z.x, 0, global_transform.basis.z.z).normalized()
		var izq := Vector3.UP.cross(fr.lerp(dirw, smoothstep(.55, .92, dirw.dot(fr)) * smoothstep(.4, 1.4, vel_h)).normalized())   # v391: de reversa o de lado manda el cuerpo, no el rumbo (al revés cruzaba las piernas)
		var lado_s: float = 1.0 if L.u == _ik[0].u else -1.0
		var minimo: float = .07 * alto * _es_ancho
		var lado_act: float = (warp_w - hip_w).dot(izq) * lado_s
		if lado_act < minimo and _ik_lado > .01: warp_w += izq * lado_s * (minimo - lado_act) * _ik_lado; corrige = true   # v353: solo corriendo o parado
		var alcance: float = (L.a + L.b) * esc
		if activo and abajo and not L.on:
			L.on = true; L.lock = Vector3(warp_w.x, global_position.y + L.hmin, warp_w.z)
			_pisada_peso(vel_h)
		if L.on and (arriba or not activo or Vector2(hip_w.x - L.lock.x, hip_w.z - L.lock.z).length() > alcance * .95):
			L.on = false
		L.w = move_toward(L.w, 1.0 if L.on else 0.0, dt * (22.0 if L.on else 14.0))
		var obj: Vector3 = warp_w.lerp(L.lock, L.w * L.w * (3.0 - 2.0 * L.w)) if L.w > .001 else warp_w

		# v391: aquí el pie saltaba a la altura de la animación en cuanto despegaba (9 % de la estatura en un cuadro); ahora la mezcla de arriba lo sube
		if _es_rod > 0.0 and not L.on: obj.y += maxf(0.0, h - L.hmin) * _es_rod
		objetivos.append(obj)
		# si la pierna no alcanza el objetivo, bajar la cadera lo necesario (más agachado, como caricatura)
		var u_w: Vector3 = X * skel.get_bone_global_pose(L.u).origin
		var falta: float = u_w.distance_to(obj) - alcance * .97
		if falta > 0: bajar = maxf(bajar, falta)
	bajar = minf(bajar, (.12 if not (id in LARGOS and (prop.has(cur) or enmov)) else .015) * alto)
	_ik_bajar = lerpf(_ik_bajar, bajar, minf(1.0, dt * 14.0))
	if _ik_bajar > .002:
		var hp := skel.get_bone_pose_position(hips)
		skel.set_bone_pose_position(hips, hp - Vector3(0, _ik_bajar / esc, 0))
	if absf(_es_y) > .001:   # v357: rebote, agachado y cojera del estilo: la cadera se mueve y los pies se quedan en su lugar
		skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips) + Vector3(0, _es_y / esc, 0)); corrige = true
	if absf(_ik_k - 1.0) < .01 and _ik[0].w <= .001 and _ik[1].w <= .001 and not corrige: return
	for i in 2:
		var L = _ik[i]
		_dos_huesos(L, Xi * (objetivos[i] - Vector3(0, 0, 0)), skel.get_bone_global_pose(L.f).basis)
func _dos_huesos(L: Dictionary, T: Vector3, pie_basis: Basis) -> void:
	var u: int = L.u; var l: int = L.l; var f: int = L.f
	var ug := skel.get_bone_global_pose(u); var lg := skel.get_bone_global_pose(l); var fg := skel.get_bone_global_pose(f)
	var A := ug.origin; var B := lg.origin; var C := fg.origin
	var a: float = A.distance_to(B); var b: float = B.distance_to(C)
	# v391: cerca de estirarse la rodilla se cerraba de golpe; ahora los últimos centímetros se dan suaves
	var dt_: float = A.distance_to(T); var bl: float = (a + b) * .05; var da: float = (a + b) * .999 - bl
	if dt_ > da: dt_ = da + bl * (1.0 - exp(-(dt_ - da) / bl))
	var d: float = clampf(dt_, absf(a - b) + 1e-3, (a + b) * .999)
	var eje := (T - A).normalized()
	# plano de la rodilla. v391: con la pierna casi recta el de la animación no dice nada (saltaba de un lado a otro): ahí manda el frente
	# del titán, y siempre cambia poco a poco
	var rec := (C - A).normalized(); var pa := (B - A) - rec * (B - A).dot(rec); var dob: float = pa.length() / maxf(a, 1e-4)
	pa -= eje * pa.dot(eje)
	var fr: Vector3 = (skel.global_transform.basis.inverse() * global_transform.basis.z).normalized(); var af: Vector3 = (skel.global_transform.basis.inverse() * global_transform.basis.x).normalized() * (1.0 if L.u == _ik[0].u else -1.0)
	fr += af * .20; var ref := fr - eje * fr.dot(eje); var rl := ref.length()   # la rodilla mira al frente y tantito hacia afuera: nunca hacia adentro
	var k: float = smoothstep(.08, .32, dob) * smoothstep(-.35, .05, pa.normalized().dot(af) if pa.length() > 1e-5 else 1.0)
	var polo := (pa.normalized() * k if pa.length() > 1e-5 else Vector3()) + (ref / maxf(rl, 1e-4)) * (1.0 - k) * smoothstep(.05, .3, rl)
	if L.has("polo"):
		var ant: Vector3 = L.polo; ant -= eje * ant.dot(eje)
		if ant.length() > .05: polo = polo.normalized().lerp(ant.normalized(), exp(-_ik_dt * 22.0)) if polo.length() > 1e-3 else ant
	if polo.length() < 1e-4: polo = ref if rl > 1e-4 else Vector3.RIGHT
	polo = polo.normalized(); L["polo"] = polo
	var x := (a * a - b * b + d * d) / (2.0 * d); var y := sqrt(maxf(a * a - x * x, 0.0))
	var B2 := A + eje * x + polo * y
	# muslo: girar para que apunte a la rodilla nueva
	var q1 := Quaternion((B - A).normalized(), (B2 - A).normalized())
	var ug2 := Transform3D(Basis(q1) * ug.basis, A)
	_set_global_rot(u, ug2.basis)
	# espinilla: con el muslo nuevo, girar para que apunte al objetivo
	var lg_now := skel.get_bone_global_pose(l); var fg_now := skel.get_bone_global_pose(f)
	var q2 := Quaternion((fg_now.origin - lg_now.origin).normalized(), (T - lg_now.origin).normalized())
	_set_global_rot(l, Basis(q2) * lg_now.basis)
	# pie (v316): el tobillo conserva el ángulo de la animación respecto a la espinilla (no se tuerce);
	# solo se mezcla un poco con la orientación original para que el pie apoyado no se clave en el pasto
	var sigue := skel.get_bone_global_pose(f).basis.get_rotation_quaternion()
	var orig := pie_basis.get_rotation_quaternion()
	_set_global_rot(f, Basis(sigue.slerp(orig, IK_PIE_PLANO * L.w)))
func _set_global_rot(bi: int, gb: Basis) -> void:
	var p := skel.get_bone_parent(bi)
	var pb: Basis = skel.get_bone_global_pose(p).basis if p >= 0 else Basis()
	var loc: Basis = pb.inverse() * gb
	skel.set_bone_pose_rotation(bi, loc.get_rotation_quaternion())

# ---- mirar al balón (encima de la animación): columna, cuello y cabeza giran hacia el punto, con tope ----
const MIRA_HUESOS := [["Spine2", 0.22], ["Neck", 0.3], ["Head", 0.48]]
var _mira_w := 0.0
var _mira_yaw := 0.0
var _mira_pitch := 0.0
var _mh := []
func mirar(dt: float, punto: Vector3, on: bool) -> void:
	if congelado: return   # v333: congelado: no mira (se acumulaba encima de la pose congelada y lo torcía)
	_mira_w = move_toward(_mira_w, 1.0 if on else 0.0, dt * 3.5)
	if _mira_w <= 0.001: return
	if _mh.is_empty():
		for h in MIRA_HUESOS:
			var i := hueso(String(h[0]))
			if i < 0:
				for j in skel.get_bone_count():
					if skel.get_bone_name(j).ends_with(String(h[0])): i = j; break
			_mh.append(i)
	var loc := to_local(punto)
	var yaw := clampf(atan2(loc.x, loc.z), -1.25, 1.25)
	var pitch := clampf(atan2(loc.y - 1.6, Vector2(loc.x, loc.z).length()), -0.45, 0.3)
	var k := 1.0 - exp(-dt * 10.0)
	_mira_yaw = lerpf(_mira_yaw, yaw, k); _mira_pitch = lerpf(_mira_pitch, pitch, k)
	skel.force_update_all_bone_transforms()
	var inv := skel.global_transform.basis.orthonormalized().inverse()
	var arriba := (inv * global_transform.basis.y).normalized()
	var lado := (inv * global_transform.basis.x).normalized()
	for n in _mh.size():
		var b: int = _mh[n]
		if b < 0: continue
		var w: float = MIRA_HUESOS[n][1] * _mira_w
		var gp := skel.get_bone_global_pose(b)
		var rot := Basis(arriba, _mira_yaw * w) * Basis(lado, -_mira_pitch * w)
		var ng := rot * gp.basis
		var pa := skel.get_bone_parent(b)
		var pb := skel.get_bone_global_pose(pa).basis if pa >= 0 else Basis()
		skel.set_bone_pose_rotation(b, (pb.orthonormalized().inverse() * ng.orthonormalized()).get_rotation_quaternion())
		skel.force_update_bone_child_transform(b)


# ---- caída con rebote (v306): al tocar el piso tras un golpe, el cuerpo rebota una vez, flojo, antes de quedarse ----
var _reb_arm := -1.0
var _reb_t := -1.0
var _model_y0 = null
func tendido() -> bool: return skel.get_bone_pose_position(hips).y < hips_rest.y * .5   # v343: ya está acostado
func rebote_armar() -> void: _reb_arm = 2.2; _reb_t = -1.0
func _rebote(dt: float) -> void:
	if _model_y0 == null: _model_y0 = model.position.y
	if _reb_arm > 0:
		_reb_arm -= dt
		var hy := skel.get_bone_pose_position(hips).y; var hr := 100.0   # cadera cruda de la animación (cm, ~90 de pie)
		if hr > 0 and hy / hr < .42: _reb_arm = -1.0; _reb_t = 0.0
	if _reb_t >= 0:
		_reb_t += dt; var y := 0.0
		if _reb_t < .24: y = .17 * sin(_reb_t / .24 * PI)
		elif _reb_t < .42: y = .055 * sin((_reb_t - .24) / .18 * PI)
		else: _reb_t = -1.0
		model.position.y = _model_y0 + y

# ---- pedir el balón (v306): levanta el brazo derecho encima de la animación ----
var _brazo_w := 0.0
var _bh := []
func brazo(dt: float, on: bool) -> void:
	_brazo_w = move_toward(_brazo_w, 1.0 if on else 0.0, dt * (6.0 if on else 4.0))
	if _brazo_w <= 0.001: return
	if _bh.is_empty():
		for n in ["RightArm", "RightForeArm", "RightHand"]:
			var i := -1
			for j in skel.get_bone_count():
				if skel.get_bone_name(j).ends_with(n): i = j; break
			_bh.append(i)
	if _bh.has(-1): return
	skel.force_update_all_bone_transforms()
	var inv := skel.global_transform.basis.orthonormalized().inverse()
	var arriba := (inv * global_transform.basis.y).normalized()
	var w := sin(_brazo_w * PI * .5)
	for k in 2:
		var b: int = _bh[k]; var ch: int = _bh[k + 1]
		var gp := skel.get_bone_global_pose(b); var cp := skel.get_bone_global_pose(ch)
		var dir := (cp.origin - gp.origin).normalized()
		if dir.length() < .5: continue
		var q := Quaternion(dir, arriba)
		var ng := Basis(Quaternion.IDENTITY.slerp(q, w)) * gp.basis
		var pa := skel.get_bone_parent(b)
		var pb := skel.get_bone_global_pose(pa).basis if pa >= 0 else Basis()
		skel.set_bone_pose_rotation(b, (pb.orthonormalized().inverse() * ng.orthonormalized()).get_rotation_quaternion())
		skel.force_update_bone_child_transform(b)


var _dd := []
func _dedos() -> void:
	if _dd.is_empty():
		for j in skel.get_bone_count():
			var n := skel.get_bone_name(j)
			if n.contains("HandIndex") or n.contains("HandMiddle") or n.contains("HandRing") or n.contains("HandPinky") or n.contains("HandThumb"):
				_dd.append([j, skel.get_bone_rest(j).basis.get_rotation_quaternion()])
		if _dd.is_empty(): _dd.append(null)
	if _dd[0] == null: return
	if _mn_w >= 1.0 and not _mn.is_empty() and _mn[0] != null and (cur in MANO_ANIMS or cur.begins_with("c/m_")): return   # v401: la mano los va a poner completos (ver _munecas)
	for d in _dd: skel.set_bone_pose_rotation(d[0], (d[1] as Quaternion).slerp(skel.get_bone_pose_rotation(d[0]), DEDOS_K))


# ---- exagerar (v307): las animaciones vienen de personas reales; en un juego caricatura el torso gira más y los brazos se abren más ----
const EXAG := {"jog": 1.0, "sprint": 1.0, "trot": 1.0, "shoot_power": 1.0, "shoot_run": 1.0, "pass_r": 1.0, "pass_l": 1.0, "chip": 1.0, "tackle1": 1.0, "tackle2": 1.0, "volley": 1.0, "header": 1.0, "brake": 1.0, "turn180": 1.0}
const EXAG_TORSO := 1.3
const EXAG_BRAZO := 1.25
var _ex := []          # [hueso, rotación de referencia, factor]
var _ex_ref := false
func _exagera() -> void:
	if _ex.is_empty():
		for n in ["Spine", "Spine1", "Spine2"]:
			var j := hueso(n)
			if j >= 0: _ex.append([j, skel.get_bone_rest(j).basis.get_rotation_quaternion(), EXAG_TORSO])
		if _ex.is_empty(): _ex.append(null)
	if _ex[0] == null: return
	# referencia de los brazos: la pose de reposo de pie (idle), no la T del esqueleto
	if not _ex_ref and cur == "idle" and ap.current_animation_position > .05:
		_ex_ref = true
		for n in ["LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]:
			var j := skel.find_bone(n)
			if j >= 0: _ex.append([j, skel.get_bone_pose_rotation(j), EXAG_BRAZO])
	if not EXAG.has(cur) or prop.has(cur): return
	for e in _ex:
		var q: Quaternion = skel.get_bone_pose_rotation(e[0]); var r: Quaternion = e[1]
		var d := r.inverse() * q
		if d.w < 0: d = -d
		var ang := 2.0 * acos(clampf(d.w, -1, 1))
		if ang < 1e-4: continue
		var ax := Vector3(d.x, d.y, d.z).normalized()
		skel.set_bone_pose_rotation(e[0], r * Quaternion(ax, minf(ang * e[2], PI * .9)))
