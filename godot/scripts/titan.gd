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

# Copia la malla agregando la posición de reposo (xyz) y el lado (normal z) en CUSTOM0
static func rest_mesh(cid: String, src: Mesh) -> ArrayMesh:
	if _meshes.has(cid): return _meshes[cid]
	var am := ArrayMesh.new()
	var aof := "res://models/%s_ao.bin" % cid
	var aob: PackedByteArray = FileAccess.get_file_as_bytes(aof) if FileAccess.file_exists(aof) else PackedByteArray()
	var aoi := 0
	for i in src.get_surface_count():
		var a: Array = src.surface_get_arrays(i)
		var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c := PackedFloat32Array(); c.resize(P.size() * 4)
		for k in P.size():
			c[k*4] = P[k].x; c[k*4+1] = P[k].y; c[k*4+2] = P[k].z; c[k*4+3] = N[k].z
		a[Mesh.ARRAY_CUSTOM0] = c
		var col := PackedColorArray(); col.resize(P.size()); col.fill(Color.WHITE)
		if aoi + P.size() <= aob.size():
			for k in P.size(): var v := aob[aoi + k] / 255.0; col[k] = Color(v, v, v)
		aoi += P.size()
		a[Mesh.ARRAY_COLOR] = col
		var fl: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		if a[Mesh.ARRAY_BONES] != null and (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() > P.size() * 4: fl |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
		am.surface_set_material(i, src.surface_get_material(i))
	_meshes[cid] = am
	return am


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
		mi.mesh = rest_mesh(cid, src)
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
	ap.add_animation_library("", lib_for(group_of(cid), sp, sprint_de(cid)))
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0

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
	var k := hips_rest.y / 100.0
	skel.set_bone_pose_position(hips, Vector3(hips_rest.x, p.y * k, hips_rest.z))
	_enderezar()
	_cuerpo(dt)
	_pies_ik(dt)


# v316: los esqueletos usan Spine01/Spine02/neck; antes se buscaban Spine1/Spine2/Neck y no se encontraban
const ALIAS_HUESO := {"Spine1": ["Spine01", "Spine1"], "Spine2": ["Spine02", "Spine2"], "Neck": ["neck", "Neck"]}
func hueso(n: String) -> int:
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
	if not (cur in IK_ANIMS) or not ap.has_animation(cur) or not meta(cur).has("uth"): return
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
		_rot_global(hips, up_s, c.giro)
		var sp: Array = c.sp
		if sp[0] >= 0: _rot_global(sp[0], up_s, -c.giro * .45)
		if sp[2] >= 0: _rot_global(sp[2], up_s, -c.giro * .55)
		if c.hd >= 0: _rot_global(c.hd, up_s, c.giro * .7)
	if absf(c.flex) > .003:
		for i in 2:
			var b: int = c.sp[i]
			if b >= 0: _rot_global(b, der_s, c.flex * .5)
		if c.hd >= 0: _rot_global(c.hd, der_s, -c.flex * .6)   # la cabeza se queda mirando al frente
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
		_rot_global(c.nk, der_s, c.hx * .5); _rot_global(c.nk, fwd_s, c.hz * .5)
		if c.hd >= 0: _rot_global(c.hd, der_s, c.hx * .5); _rot_global(c.hd, fwd_s, c.hz * .5)
	if absf(c.sh) > .002:
		if c.lsh >= 0: _rot_global(c.lsh, fwd_s, c.sh * .35)
		if c.rsh >= 0: _rot_global(c.rsh, fwd_s, -c.sh * .35)
	if absf(c.dip) > .0005:
		var hp := skel.get_bone_pose_position(hips)
		skel.set_bone_pose_position(hips, hp + Vector3(0, c.dip * CHAR_H.get(id, 2.3) / esc, 0))
# v320: al caer al suelo el cuerpo se aplasta y rebota (resorte de la cadera y cabeza que cabecea)
func aterriza(fuerza := 1.0) -> void:
	if _cu.is_empty(): return
	_cu.dipv -= 2.2 * fuerza * _cu.k
	if _cu.has("hxv"): _cu.hxv += 3.0 * fuerza
func _pisada_peso(rapidez: float) -> void:
	if _cu.is_empty(): return
	_cu.dipv -= clampf(rapidez / 8.0, .15, 1.0) * .8 * _cu.k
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
const IK_ANIMS := ["idle", "idle_ball", "trot", "jog", "sprint", "turbo_run", "jog_back", "strafe_l", "strafe_r", "back_diag_l", "back_diag_r", "brake", "gk_base", "marca", "walk"]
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
func _pies_ik(dt: float) -> void:
	if not IK_PIES: return
	if _ik.is_empty(): _ik_init()
	if _ik[0] == null: return
	var activo: bool = cur in IK_ANIMS and absf(global_position.y) < .05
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
	var k: float = clampf(vel_h / maxf(_ik_vpie, .5), 1.0, IK_ZANCADA_MAX) if activo and vel_h > 1.0 else 1.0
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
		var izq := Vector3.UP.cross(dirw if vel_h > .5 else Vector3(global_transform.basis.z.x, 0, global_transform.basis.z.z).normalized())
		var lado_s: float = 1.0 if L.u == _ik[0].u else -1.0
		var minimo: float = .07 * alto
		var lado_act: float = (warp_w - hip_w).dot(izq) * lado_s
		if lado_act < minimo: warp_w += izq * lado_s * (minimo - lado_act); corrige = true
		var alcance: float = (L.a + L.b) * esc
		if activo and abajo and not L.on:
			L.on = true; L.lock = Vector3(warp_w.x, global_position.y + L.hmin, warp_w.z)
			_pisada_peso(vel_h)
		if L.on and (arriba or not activo or Vector2(hip_w.x - L.lock.x, hip_w.z - L.lock.z).length() > alcance * .95):
			L.on = false
		L.w = move_toward(L.w, 1.0 if L.on else 0.0, dt * (22.0 if L.on else 14.0))
		var obj: Vector3 = warp_w.lerp(L.lock, L.w) if L.w > .001 else warp_w

		if not L.on: obj.y = maxf(obj.y, anim_w.y)
		objetivos.append(obj)
		# si la pierna no alcanza el objetivo, bajar la cadera lo necesario (más agachado, como caricatura)
		var u_w: Vector3 = X * skel.get_bone_global_pose(L.u).origin
		var falta: float = u_w.distance_to(obj) - alcance * .97
		if falta > 0: bajar = maxf(bajar, falta)
	bajar = minf(bajar, .12 * alto)
	_ik_bajar = lerpf(_ik_bajar, bajar, minf(1.0, dt * 14.0))
	if _ik_bajar > .002:
		var hp := skel.get_bone_pose_position(hips)
		skel.set_bone_pose_position(hips, hp - Vector3(0, _ik_bajar / esc, 0))
	if absf(_ik_k - 1.0) < .01 and _ik[0].w <= .001 and _ik[1].w <= .001 and not corrige: return
	for i in 2:
		var L = _ik[i]
		_dos_huesos(L, Xi * (objetivos[i] - Vector3(0, 0, 0)), skel.get_bone_global_pose(L.f).basis)
func _dos_huesos(L: Dictionary, T: Vector3, pie_basis: Basis) -> void:
	var u: int = L.u; var l: int = L.l; var f: int = L.f
	var ug := skel.get_bone_global_pose(u); var lg := skel.get_bone_global_pose(l); var fg := skel.get_bone_global_pose(f)
	var A := ug.origin; var B := lg.origin; var C := fg.origin
	var a: float = A.distance_to(B); var b: float = B.distance_to(C)
	var d: float = clampf(A.distance_to(T), absf(a - b) + 1e-3, (a + b) * .999)
	var eje := (T - A).normalized()
	# plano de la rodilla: el que tiene ahora la animación (la rodilla dobla hacia donde ya doblaba)
	var polo := (B - A) - eje * (B - A).dot(eje)
	if polo.length() < 1e-4: polo = (C - A).cross(eje).cross(eje) * -1.0
	polo = polo.normalized()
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
	if not EXAG.has(cur): return
	for e in _ex:
		var q: Quaternion = skel.get_bone_pose_rotation(e[0]); var r: Quaternion = e[1]
		var d := r.inverse() * q
		if d.w < 0: d = -d
		var ang := 2.0 * acos(clampf(d.w, -1, 1))
		if ang < 1e-4: continue
		var ax := Vector3(d.x, d.y, d.z).normalized()
		skel.set_bone_pose_rotation(e[0], r * Quaternion(ax, minf(ang * e[2], PI * .9)))
