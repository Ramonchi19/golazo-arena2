# Cómo corre el titán en el partido, estilo Strikers (solo visual; la simulación no cambia):
#  - el cuerpo se inclina hacia adentro en las curvas y hacia adelante al arrancar / atrás al frenar
#  - frenón fuerte a toda velocidad = derrape: se planta, se echa para atrás, levanta pasto y sale hacia el otro lado
#  - sin balón y cerca de la jugada, cuando se mueve hacia atrás o de lado, sigue mirando al balón y corre de espaldas,
#    de lado o en diagonal (jog_back, strafe_l/r, back_diag_l/r de la base)
#  - estela de humo del color del equipo en el arrancón y a toda velocidad
class_name Loco
const MIRA_MAX := 18.0          # a qué distancia del balón sigue mirando la jugada
const MIRA_ANG := 1.25          # ~72°: más que esto entre a dónde va y el balón = corre de lado/espaldas
const ROLL_K := 0.018           # inclinación por aceleración lateral (rad por m/s²)
const ROLL_MAX := 0.4
const PITCH_SPD := 0.13         # inclinación hacia adelante a toda velocidad
const PITCH_K := 0.008          # por aceleración hacia adelante/atrás
const SKID_A := -22.0           # desaceleración que cuenta como frenón
const SKID_V := 4.2             # velocidad mínima para derrapar
static var S := {}
static var D := {"n": 0, "mira": 0, "skid": 0, "humo": 0, "roll": 0.0, "pitch": 0.0, "amin": 0.0, "giro": 0, "quietos": 0, "campo": 0}   # números para revisar (LOCO_DBG)

static func limpiar() -> void: S.clear()

static func st(p) -> Dictionary:
	if not S.has(p):
		S[p] = {"yaw": float(p.face), "vx": 0.0, "vz": 0.0, "ax": 0.0, "az": 0.0, "roll": 0.0, "pitch": 0.0,
			"mira": false, "rel": 0.0, "skid": 0.0, "skid_yaw": 0.0, "skid_cd": 0.0, "humo": 0.0, "pasto": 0.0, "barre": false, "polvo": 0.0, "vio": false, "vioT": 0.0, "marco": false, "dir": "", "dirT": 0.0}
	return S[p]

static func angw(a: float) -> float: return fposmod(a + PI, TAU) - PI

# devuelve la rotación del titán (x: adelante/atrás, y: hacia dónde mira, z: de lado)
static func orientar(mv, p, t: Titan, dt: float) -> Vector3:
	var s := st(p); var b = mv.sim.ball
	dt = maxf(dt, 0.001)
	var vx: float = p.vx; var vz: float = p.vz; var sp := sqrt(vx * vx + vz * vz)
	# velocidad y aceleración suavizadas (sin temblores)
	var k := 1.0 - exp(-dt * 14.0)
	var nvx: float = lerpf(s.vx, vx, k); var nvz: float = lerpf(s.vz, vz, k)
	var ka := 1.0 - exp(-dt * 9.0)
	s.ax = lerpf(s.ax, (nvx - s.vx) / dt, ka); s.az = lerpf(s.az, (nvz - s.vz) / dt, ka)
	s.vx = nvx; s.vz = nvz
	var vs := sqrt(nvx * nvx + nvz * nvz)
	var ocupado: bool = p.gk or p.windK != null or p.remK != null or p.kickT > 0 or p.act != null or p.stun > 0 or p.flyY > 0 or p.flyVy > 0 \
		or p.slip > 0 or p.spinT > 0 or p.react is String or p.elecT > 0 or mv.T < t.lock_until
	var target: float = p.face
	s.mira = false; s.marca = false
	s.skid_cd = maxf(0.0, s.skid_cd - dt)
	# ---- derrape: frenón fuerte a buena velocidad ----
	var along := 0.0
	if vs > 0.3: along = (s.ax * nvx + s.az * nvz) / vs
	if vs > SKID_V: D.amin = minf(D.amin, along)
	# también cuenta como derrape un cambio de sentido de golpe (la velocidad real ya apunta muy distinto que la suavizada)
	var giro := vs > SKID_V and sp > 1.0 and absf(angw(atan2(vx, vz) - atan2(nvx, nvz))) > 1.9
	if giro: D.giro += 1
	if p.gk and not ocupado and s.skid <= 0.0 and s.skid_cd <= 0.0 and vs > SKID_V and (along < SKID_A or giro):   # v356: los de campo ya frenan y voltean con sus maniobras
		s.skid = 0.3; s.skid_cd = 0.9; s.skid_yaw = atan2(nvx, nvz); D.skid += 1
		mv.derrape(p, t, s.skid_yaw)
	if s.skid > 0.0:
		s.skid -= dt
		target = s.skid_yaw
		s.pasto -= dt
		if s.pasto <= 0.0 and sp > 1.5: s.pasto = 0.07; mv.pasto(p)
	elif not ocupado and b.owner != null and b.owner.team != p.team and not p.gk and Vector2(b.owner.x - p.x, b.owner.z - p.z).length() < (6.2 if s["marco"] else 4.6) and sp < Sim.RUN * (0.86 if s["marco"] else 0.70):
		# ---- v307: marcando de cerca al que lleva el balón: postura de defensa, lo mira de frente y se mueve de lado ----
		var oyaw := atan2(b.owner.x - p.x, b.owner.z - p.z); target = oyaw; s.mira = true; s.marca = true
		s.rel = angw(atan2(nvx, nvz) - oyaw) if sp > 0.7 else 0.0
	elif not ocupado and b.owner != p and sp > 0.7:
		# ---- sin balón: si trota hacia atrás o de lado respecto a la jugada, sigue mirando al balón; corriendo fuerte ve hacia donde corre ----
		var dbx: float = b.x - p.x; var dbz: float = b.z - p.z; var db := sqrt(dbx * dbx + dbz * dbz); var vyaw := atan2(nvx, nvz); var byaw := atan2(dbx, dbz); var an := absf(angw(vyaw - byaw))
		s.vioT += dt; var q: bool = s.vio   # v390: lo decide y lo sostiene (antes prendía y apagaba a cada instante)
		if s.vio: q = db < MIRA_MAX + 2.0 and db > 1.3 and an > 0.80 and sp < 5.9
		else: q = db < MIRA_MAX and db > 2.2 and an > MIRA_ANG + 0.12 and sp < 4.7
		if mv.sim.or0(p.rev) > 0.0: q = true   # v391: la IA decidió irse de reversa
		if q != s.vio and (s.vioT > 0.55 or sp > 6.6 or mv.sim.or0(p.rev) > 0.0): s.vio = q; s.vioT = 0.0
		if s.vio: target = byaw; s.mira = true; s.rel = angw(vyaw - byaw)
	if not s.mira: s.dir = ""
	s["marco"] = s.marca; s.dirT += dt
	# ---- hacia dónde mira, con peso (no gira en seco) ----
	if t.cur.begins_with("c/m_"): s.yaw = float(p.face); s.mira = false   # v356: la maniobra ya trae su giro
	elif ocupado:   # v307: aun ocupado gira rápido pero sin saltar de un cuadro a otro (la barrida sí sale en seco)
		if p.act != null: s.yaw = target
		else: s.yaw = s.yaw + angw(target - s.yaw) * (1.0 - exp(-dt * 22.0))
	else:
		var rate := 26.0 if s.skid > 0.0 else (12.0 if s.mira else 16.0)
		var dy := angw(target - s.yaw) * (1.0 - exp(-dt * rate))
		var mx := dt * (14.0 if s.skid > 0.0 else 9.0)   # v307: tope de giro (~500°/s): curva, nunca vuelta en seco
		s.yaw = s.yaw + clampf(dy, -mx, mx)
	s.yaw = angw(s.yaw)
	# ---- inclinación ----
	var rx := cos(s.yaw); var rz := -sin(s.yaw)          # derecha local del titán
	var fx := sin(s.yaw); var fz := cos(s.yaw)
	var alat: float = s.ax * rx + s.az * rz
	var alon: float = s.ax * fx + s.az * fz
	var roll_t := 0.0; var pitch_t := 0.0
	if not ocupado:
		var vel_k := clampf(vs / Sim.RUN, 0.0, 1.3)
		roll_t = clampf(-alat * ROLL_K * vel_k, -ROLL_MAX, ROLL_MAX)
		pitch_t = PITCH_SPD * vel_k * (0.4 if s.mira else 1.0) + clampf(alon * PITCH_K, -0.2, 0.16)
		if (p.burst > 0 or p.star > 0) and vs > 4.0: pitch_t += 0.12   # v307: en el arrancón se echa hacia adelante
		if s.skid > 0.0: pitch_t = -0.26; roll_t *= 0.5
	var kr := 1.0 - exp(-dt * (14.0 if s.skid > 0.0 else 9.0))
	s.roll = lerpf(s.roll, roll_t, kr); s.pitch = lerpf(s.pitch, pitch_t, kr)
	# ---- barrida tipo clavado: polvo y pasto mientras se desliza ----
	var barre: bool = p.act == "slide"
	if barre and not s.barre: mv.barrida(p, true)
	if barre:
		s.polvo -= dt
		if s.polvo <= 0.0 and sp > 1.0: s.polvo = 0.05; mv.barrida(p, false)
	s.barre = barre
	# ---- estela de humo en el arrancón y a toda velocidad ----
	var dash: bool = (p.burst > 0 and sp > 5.0) or (p.star > 0 and sp > 4.0)
	if dash and not p.gk:
		s.humo -= dt
		if s.humo <= 0.0: s.humo = 0.045; mv.humo(p, nvx, nvz); D.humo += 1
	D.n += 1
	if not p.gk and b.owner != p and p != mv.sim.user and not (mv.sim.pause > 0) and not (p.react is String):
		D.campo += 1
		if sp < 0.7: D.quietos += 1
	if s.mira: D.mira += 1
	D.roll = maxf(D.roll, absf(s.roll)); D.pitch = maxf(D.pitch, absf(s.pitch))
	return Vector3(s.pitch, s.yaw, s.roll)

# animación de correr cuando mira al balón: de espaldas, de lado o en diagonal hacia atrás
static func marcando(p) -> bool: return S.has(p) and S[p].get("marca", false)
static func anim_dir(p) -> String:
	var s := st(p)
	if not s.mira: return ""
	if s.get("marca", false) and absf(s.rel) < 0.8: return ""
	var r: float = s.rel; var a := absf(r); var h := 0.26   # v390: para cambiar de paso tiene que pasarse de la orilla y haber durado
	var act: String = s.dir; var n := "strafe" if a <= 1.96 else ("back_diag" if a <= 2.36 else "jog_back")
	if act != "":
		var fam := act.trim_suffix("_l").trim_suffix("_r")
		if s.dirT < 0.42 or (fam == "strafe" and a < 1.96 + h) or (fam == "back_diag" and a > 1.96 - h and a < 2.36 + h * .8) or (fam == "jog_back" and a > 2.36 - h): n = fam
	if n != "jog_back": n += "_l" if (r > 0 if s.dirT > 0.42 or act == "" or act == "jog_back" else act.ends_with("_l")) else "_r"
	if n != act: s.dir = n; s.dirT = 0.0
	return n
