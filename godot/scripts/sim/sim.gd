# =====================================================================================
# Titan Crashers · simulación del partido (port fiel de assets/sim/ball.js + data.js + match.js de la web)
# Sin gráficos: lo visual se pide al objeto 'fx' (match_view.gd) con sfx(), burst(), pop_text()...
# Regla del port: misma lógica y mismos números que la web. Si se cambia algo aquí, se cambia allá.
# =====================================================================================
class_name Sim
extends RefCounted

# ---------- medidas (ball.js SIM.C) ----------
const L := 32.0; const HW := 16.0; const GW := 4.8; const GH := 3.3; const BR := 0.40; const GRAV := 24.0; const RUN := 7.3; const CR := 7.0
const PI_ := PI

# ---------- data.js ----------
const CARDS := {
	"bomba": {"name": "Bomba", "cost": 3, "target": true, "r": 4.5},
	"cascara": {"name": "Cáscara", "cost": 1, "target": true, "r": 1.0},
	"rayo": {"name": "Rayo", "cost": 4, "target": true, "r": 5.5},
	"hielo": {"name": "Hielo", "cost": 3, "target": true, "r": 4.2},
	"turbo": {"name": "Turbo", "cost": 4, "target": false},
	"escudo": {"name": "Escudo", "cost": 4, "target": false},
	"superbalon": {"name": "Súper balón", "cost": 3, "target": false},
	"punetazo": {"name": "Puñetazo", "cost": 2, "target": true, "r": 3.5},
	"tornado": {"name": "Tornado", "cost": 4, "target": true, "r": 3.2},
	"meteorito": {"name": "Meteorito", "cost": 6, "target": true, "r": 6.5},
	"lodo": {"name": "Lodo", "cost": 2, "target": true, "r": 4.2},
	"enredadera": {"name": "Enredadera", "cost": 2, "target": true, "r": 3.4},
	"rafaga": {"name": "Ráfaga", "cost": 3, "target": true, "r": 3.2, "dir": true},
	"iman": {"name": "Imán", "cost": 4, "target": false},
	"bolapicos": {"name": "Bola de picos", "cost": 5, "target": true, "r": 1.75, "dir": true},
}
const DIFF := {"easy": {"ai": .75, "keep": .85, "think": 1.5, "tack": .6}, "normal": {"ai": 1.0, "keep": 1.0, "think": 1.0, "tack": 1.0}, "hard": {"ai": 1.25, "keep": 1.1, "think": .65, "tack": 1.35}}
const HITS := ["¡PUM!", "¡ZAS!", "¡CRACK!", "¡BAM!", "¡TRAS!"]
const SUPER_COST := 3
const MATCH_T := 120.0; const OT_T := 45.0; const SIM_STEP := 1.0 / 60.0

# ---------- estado del partido (las variables globales de index.html que usa match.js) ----------
var players: Array = []
var ball: SObj
var user = null
var score := [0, 0]
var energy := [5.0, 5.0]
var time := MATCH_T
var overtime := false
var pause := 0.0
var pause_cb = null
var state := "play"
var D: Dictionary = DIFF["normal"]
var T := 0.0
var hitstop := 0.0
var shakeAmt := 0.0
var superNext := [false, false]
var shield := [0.0, 0.0]
var pressT := 0.0
var aiT := 2.0
var effects: Array = []
var traps: Array = []
var zones: Array = []
var walls: Array = []
var lastKickPow := 0.0
var joy := {"id": null, "x": 0.0, "y": 0.0}
var cine = null
var fx: Object = null   # quien dibuja: sfx, burst, pop_text, dust, ring_fx, ...

# ---------- utilidades (data.js) ----------
func rand(a: float, b: float) -> float: return a + randf() * (b - a)
static func clampf_(v: float, a: float, b: float) -> float: return a if v < a else (b if v > b else v)
func d2(a, b) -> float: return sqrt((a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z))
static func dirOf(t) -> int: return 1 if t == 0 else -1
static func hypot(a: float, b: float) -> float: return sqrt(a * a + b * b)
static func sgn(v: float) -> float: return 1.0 if v > 0 else (-1.0 if v < 0 else 0.0)
static func find(arr: Array, f: Callable):
	for e in arr:
		if f.call(e): return e
	return null
static func some(arr: Array, f: Callable) -> bool:
	for e in arr:
		if f.call(e): return true
	return false
static func sort_by(arr: Array, key: Callable) -> Array:   # orden ascendente por key (como sort((a,b)=>key(a)-key(b)))
	var a = arr.duplicate(); a.sort_custom(func(p, q): return key.call(p) < key.call(q)); return a
static func or0(v): return v if v else 0

# ---------- efectos (en la web: funciones del juego; en el servidor, vacías) ----------
func _fx(n: String, args := []) -> void:
	if fx and fx.has_method(n): fx.callv(n, args)
func sfx(n, v = null) -> void: _fx("sfx", [n, v])
func psfx(n) -> void: _fx("psfx", [n])
func burst(x, y, z, col, n = 6, s = 3.0) -> void: _fx("burst", [x, y, z, col, n, s])
func popText(t, x, y, z, col = "#fff", size = 18) -> void: _fx("pop_text", [t, x, y, z, col, size])
func dust(x, z) -> void: _fx("dust", [x, z])
func ringFx(x, z, r, col, d) -> void: _fx("ring_fx", [x, z, r, col, d])
func fb(p, kind, a = null, b = null) -> void: _fx("fb", [p, kind, a, b])
func vib(ms) -> void: _fx("vib", [ms])
func vfx(n, a = null, b = null, c = null, d_ = null) -> void: _fx("vfx", [n, a, b, c, d_])
func shotScar(x, z, dx, dz, sup) -> void: _fx("shot_scar", [x, z, dx, dz, sup])
func kickFx(x, z, dx, dz, sup, pw) -> void: _fx("kick_fx", [x, z, dx, dz, sup, pw])
func skyFlash(a = null) -> void: _fx("sky_flash", [a])
func targetFx(x, z, r, col, d) -> void: _fx("target_fx", [x, z, r, col, d])
func bigSave(a = null, b = null) -> void: _fx("big_save", [a, b])

# =====================================================================================
# ball.js
# =====================================================================================
# esquinas redondeadas tipo hockey: regresa el objeto y devuelve {nx,nz,vn} o null
func corner(o, rad: float, e = null):
	var cx = L - CR; var cz = HW - CR; var ax = absf(o.x); var az = absf(o.z)
	if ax <= cx or az <= cz: return null
	var dx = ax - cx; var dz = az - cz; var d = hypot(dx, dz); var lim = CR - rad
	if d <= lim: return null
	var nx = dx / d * sgn(o.x); var nz = dz / d * sgn(o.z)
	o.x -= nx * (d - lim); o.z -= nz * (d - lim)
	var vn: float = or0(o.vx) * nx + or0(o.vz) * nz
	if vn > 0 and e != null:
		o.vx -= (1 + e) * vn * nx; o.vz -= (1 + e) * vn * nz
	return {"nx": nx, "nz": nz, "vn": vn}

func newBall() -> SObj:
	return SObj.new({"x": 0.0, "y": BR, "z": 0.0, "vx": 0.0, "vy": 0.0, "vz": 0.0, "owner": null, "gk": null, "super": false, "lastTeam": -1, "passTo": null, "cross": false, "tried": [false, false], "over": null, "heavy": false, "isShot": false, "cv": null, "und": false, "sale": 0.0, "sid": ""})

func resetBall(b) -> void:
	b.x = 0.0; b.y = BR; b.z = 0.0; b.vx = 0.0; b.vy = 0.0; b.vz = 0.0; b.owner = null; b.gk = null; b.super = false
	b.passTo = null; b.cross = false; b.tried = [false, false]; b.lastTeam = -1

# dónde cae el balón a la altura h (por defecto la cabeza, 1.2)
func landing_(b = null, h = null) -> Dictionary:
	if b == null: b = ball
	var a = GRAV / 2; var bb: float = b.vy; var c: float = b.y - (1.2 if h == null else h); var disc = bb * bb + 4 * a * c
	if disc < 0: return {"x": b.x, "z": b.z, "t": 0.0}
	var t = (bb + sqrt(disc)) / (2 * a)
	return {"x": b.x + b.vx * t, "z": b.z + b.vz * t, "t": t}
func landing() -> Dictionary: return landing_(ball)
func landT(b) -> float:
	var a = GRAV / 2; var bb: float = b.vy; var c: float = b.y - BR; var d = bb * bb + 4 * a * c
	return 0.0 if d < 0 else (bb + sqrt(d)) / (2 * a)

# balón pegado al pie del que lo conduce
func ballCarried(dt: float) -> void:
	ball.cv = null
	var p = ball.owner; var sp = hypot(p.vx, p.vz); var fx_ = sin(p.face); var fz = cos(p.face)
	var fr = maxf(0, 1 - 1.25 * dt); ball.vx *= fr; ball.vz *= fr
	p.touchT = or0(p.touchT) - dt
	if p.mov or (p.arrT and T - float(p.arrT) < .32 and p.intent):   # v356: en la media vuelta y el corte el balón gira con el pie
		var kb := 1.0 - exp(-dt * 16.0); ball.x = lerpf(ball.x, p.x + fx_ * .62, kb); ball.z = lerpf(ball.z, p.z + fz * .62, kb); ball.vx = p.vx; ball.vz = p.vz; ball.y = BR; ball.vy = 0.0; p.touchT = .06
		ball.x = clampf(ball.x, -L + BR, L - BR); ball.z = clampf(ball.z, -HW + BR, HW - BR); return
	var footX: float = p.x + fx_ * .45; var footZ: float = p.z + fz * .45; var dfoot = hypot(ball.x - footX, ball.z - footZ)
	if dfoot < .5 and p.touchT <= 0:
		var I = p.intent
		if I:
			var fdot: float = fx_ * I.x + fz * I.z
			var tgt: float = minf(p.intentSp if p.intentSp else RUN, RUN * 1.4) * p.spdMul * (1.35 if p.star > 0 else 1.0)
			if fdot > .35:
				var ei := clampf(wrapf(atan2(I.x, I.z) - p.face, -PI, PI), -.7, .7); I = {"x": sin(p.face + ei), "z": cos(p.face + ei)}   # v356: lo va llevando en curva
				var along: float = p.vx * I.x + p.vz * I.z
				var v: float = minf(tgt, maxf(0, along) + 3.6) * (1.1 + .02 * maxf(0, along)) * (1.95 - (p.dribMul if p.dribMul else 1.0))
				ball.vx = I.x * maxf(2, v); ball.vz = I.z * maxf(2, v); p.touchT = clampf_(.4 - sp * .025, .2, .4)
			else:
				ball.vx = I.x * 2.6; ball.vz = I.z * 2.6; p.touchT = .3; p.noCol = .35; p.touchVis = .22
		else:
			ball.vx = p.vx * .55; ball.vz = p.vz * .55; p.touchT = .1
	# el balón no atraviesa al jugador: rebota en su cuerpo
	p.noCol = or0(p.noCol) - dt; var bx: float = ball.x - p.x; var bz: float = ball.z - p.z; var bd = hypot(bx, bz)
	if p.noCol <= 0 and bd < .38 and bd > .001:
		var nx = bx / bd; var nz = bz / bd; var vn: float = (ball.vx - p.vx) * nx + (ball.vz - p.vz) * nz
		ball.x = p.x + nx * .38; ball.z = p.z + nz * .38
		if vn < 0: ball.vx -= vn * nx * 1.05; ball.vz -= vn * nz * 1.05
	ball.x += ball.vx * dt; ball.z += ball.vz * dt; ball.y = BR; ball.vy = 0.0
	if absf(ball.z) > HW - BR: ball.z = sgn(ball.z) * (HW - BR); ball.vz *= -.5
	if absf(ball.x) > L - BR: ball.x = sgn(ball.x) * (L - BR); ball.vx *= -.5
	corner(ball, BR, .5)
	if hypot(ball.x - p.x, ball.z - p.z) > 3.2:
		ball.owner = null; ball.lastTeam = p.team; ball.passTo = null; ball.tried = [false, false]; p.pcd = .3

# balón suelto: gravedad, rebotes, fricción, bandas, postes y goles
func ballFree(dt: float) -> void:
	var g = GRAV * .15 if ball.super else GRAV
	ball.vy -= g * dt; ball.x += ball.vx * dt; ball.y += ball.vy * dt; ball.z += ball.vz * dt
	if ball.y < BR:
		ball.y = BR
		if ball.vy < -2.5:
			var iv: float = -ball.vy; _fx("squash", [minf(.12, iv * .009)]); ball.vy = -ball.vy * .55
			if iv > 7: _fx("land", [ball.x, ball.z, iv])
			elif ball.vy > 3: _fx("bounce", [ball.x, ball.z])
		else: ball.vy = 0.0
	# curva del tiro: desvío lateral que crece y regresa a cero al llegar a donde se apuntó
	if ball.cv:
		var c: Dictionary = ball.cv; var px: float = ball.x - c.x0; var pz: float = ball.z - c.z0; var sd: float = px * c.ux + pz * c.uz; var k: float = sd / c.l
		if k < 0 or k >= 1: ball.cv = null
		else:
			var want: float = 4 * c.off * k * (1 - k)
			if c.has("f"): want = c.off * (16 * k * k * (1 - k) * (1 - k) if c.f == "arco" else sin(TAU * k) * sin(PI * k) / .77)   # v399: sale y llega derecho, sin quiebre
			var cur: float = px * -c.uz + pz * c.ux; var dlt = want - cur
			ball.x += -c.uz * dlt; ball.z += c.ux * dlt
	var onG: bool = ball.y <= BR + .01; var hs = hypot(ball.vx, ball.vz)
	var fr = 1.05 if onG else .1
	if onG:
		for zn in zones:
			if zn.kind == "lodo" and hypot(ball.x - zn.x, ball.z - zn.z) < zn.r: fr = 4.5; break
	ball.vx *= maxf(0, 1 - fr * dt); ball.vz *= maxf(0, 1 - fr * dt)
	if onG:
		ball.cross = false
		if hs < 8: ball.super = false
	if ball.und and (not ball.super or (ball.x - ball.sale) * sgn(ball.vx) >= 0): ball.und = false
	if ball.super:
		_fx("super_trail", [ball])
		for u in players:
			if u.gk or u.team == ball.lastTeam or u.stun > 0 or u.star > 0: continue
			if ball.und:   # v399: la Momia lo trae enterrado: al que le pase por debajo lo avienta para arriba
				if hypot(u.x - ball.x, u.z - ball.z) > 1.1 or u.flyY > .6: continue
				var lu: float = hs if hs else 1.0; var ux: float = ball.vx / lu; var uz: float = ball.vz / lu; var ld: float = sgn((u.z - ball.z) * ux - (u.x - ball.x) * uz)
				if ld == 0: ld = 1.0
				knock(u, ux, uz, 4, 1.1); explotado(u, ux * .55 - uz * ld, uz * .55 + ux * ld, .35, 1.1); hitstop = maxf(hitstop, .06); _fx("lanzado", [u]); continue
			if hypot(u.x - ball.x, u.z - ball.z) < .8 and ball.y < 2.1:
				var l = hs if hs else 1.0; knock(u, ball.vx / l, ball.vz / l, 11, 1.1); volado(u, ball.vx, ball.vz, "trompo" if ball.sid == "vampira" else ("aplasta" if ball.sid == "yeti" else "panza"), 1.0)
				if ball.sid == "vampira": _fx("envuelto", [u])
				elif ball.sid == "yeti": _fx("enterrado", [u])
				elif ball.sid == "sangre": _fx("reventado", [u])
				_fx("run_over", [u]); ball.vx *= .85; ball.vz *= .85
	if ball.z > HW - BR:
		ball.z = HW - BR; ball.cv = null; ball.vz = -absf(ball.vz) * .75
		if hs > 10: _fx("zap", [ball.x, ball.y, HW])
	if ball.z < -HW + BR:
		ball.z = -HW + BR; ball.cv = null; ball.vz = absf(ball.vz) * .75
		if hs > 10: _fx("zap", [ball.x, ball.y, -HW])
	var kc = corner(ball, BR, .75)
	if kc: ball.cv = null
	if kc and kc.vn > 10: _fx("zap", [ball.x, ball.y, ball.z])
	for s in [1, -1]:
		var xs: float = ball.x * s
		if xs > L - BR:
			var inMouth: bool = absf(ball.z) < GW - BR and ball.y < GH - BR
			if xs > L + .05 and inMouth or xs > L + .3 and absf(ball.z) < GW and ball.y < GH:
				if xs > L + .7: onGoal(0 if s == 1 else 1)
				if absf(ball.z) > GW - BR: ball.z = sgn(ball.z) * (GW - BR); ball.vz *= -.3
				if ball.y > GH - BR: ball.y = GH - BR; ball.vy = -absf(ball.vy) * .3
			elif xs < L + .3 and not inMouth:
				var nearPost: bool = absf(absf(ball.z) - GW) < .5 and ball.y < GH + .3
				var nearBar: bool = absf(ball.z) < GW + .3 and absf(ball.y - GH) < .5
				ball.cv = null; ball.x = s * (L - BR); var hv = absf(ball.vx); ball.vx = -ball.vx * (.7 if nearPost or nearBar else .6)
				if nearPost or nearBar: _fx("post", [ball, nearBar]); ball.tried = [false, false]
				elif hv > 10: _fx("zap", [ball.x, ball.y, ball.z])
				elif hs > 10: _fx("wide", [s * L, ball])

# muros (poder "Muro"): el balón rebota en ellos
func ballWalls() -> void:
	for w in walls:
		if w.up < .6 or ball.y > w.h + BR or ball.und: continue
		var hx: float = w.th / 2 + BR; var hz: float = w.len / 2 + BR
		if absf(ball.x - w.x) < hx and absf(ball.z - w.z) < hz:
			var s = sgn(ball.x - w.x - ball.vx * .02); if s == 0: s = 1
			ball.x = w.x + s * hx
			if ball.vx * s < 0: ball.vx = -ball.vx * .55
			if absf(ball.vx) > 4: sfx("bounce")
			if ball.owner:
				var o = ball.owner; ball.owner = null; ball.lastTeam = o.team; o.pcd = .3

# marcador
func scoreGoal(team: int) -> void:
	score[team] += 1
	for p in players: p.stun = 0.0; p.slip = 0; p.spinT = 0; p.elecT = 0
	energy[1 - team] = minf(10, energy[1 - team] + 2)
	ball.vx *= .92; ball.vz *= .92; ball.super = false

# =====================================================================================
# match.js (parte 1: control, saque, patadas)
# =====================================================================================
var H1 := false; var user1 = null; var pressT1 := 0.0; var joy1 := {"id": null, "x": 0.0, "y": 0.0}
var AI0 := false
var NOCARDS := false
const KTURN := {"min": PI / 2, "t90": .08, "t120": .15, "t180": .22, "slow": .85}
const KPREP := {"pase": .15, "centro": .24, "tiro": .24, "super": .44, "frena": .7}
const LEFTY := {"zurdito": 1}
const KPASS := {"cone": 1.05, "tie": .26, "min": 2.5, "max": 34.0, "dMin": 6.0, "dMax": 28.0, "mid": 14.0, "zonaDespeje": .45, "coneDespeje": 2.1,
	"nada": 1.5, "fuerte": 1.25, "limpio": .75, "corto": .5, "malControl": 1.8, "cMin": 8.0, "cMax": 32.0, "overCtrl": 8.0}
const KBALL := {"pick": 1.15, "pickH": 1.3, "ctrlMax": 32.0, "dead": 4.0, "shotCtrl": 12.0, "body": .55, "bodyH": 1.9, "rebote": .35}
const FNMAP := {"pass": "pass_ball", "centro": "centro", "centroSpot": "centroSpot", "shoot": "shoot", "passAim": "passAim", "crossAim": "crossAim"}
func ctrlOf(t): return user if t == 0 else (user1 if H1 else null)
func setCtrl(t, p) -> void:
	if t == 0:
		if not AI0: user = p
	elif H1: user1 = p
func isCtrl(p) -> bool: return p != null and (p == user or (H1 and p == user1))
func joyFor(t) -> Dictionary: return joy if t == 0 else joy1
var CTRL_LOCK := [false, false]
var STICK := {}
func stickyPick(key, cands: Array, dist: Callable, margin: float):
	if cands.is_empty(): return null
	var best = cands[0]; var prev = STICK.get(key)
	if prev and prev != best and cands.has(prev) and dist.call(prev) <= dist.call(best) + margin: return prev
	STICK[key] = best; return best
func shuffle(a: Array) -> Array: a.shuffle(); return a
func fieldOf(t) -> Array: return players.filter(func(p): return p.team == t and not p.gk)
func keeperOf(t): return find(players, func(p): return p.team == t and p.gk)

const HOMES := [{"x": -13.0, "z": 0.0}, {"x": -5.0, "z": -7.0}, {"x": -5.0, "z": 7.0}]
func kickoff(team: int) -> void:
	for p in players:
		var d = dirOf(p.team)
		if p.gk: p.x = -d * (L - 1); p.z = 0.0
		else:
			var h = p.slot if p.slot else {"x": -8.0, "z": 0.0}
			p.homeX = h.x * d; p.homeZ = h.z; p.x = p.homeX; p.z = p.homeZ
		p.vx = 0.0; p.vz = 0.0; p.stun = 0.0; p.act = null; p.recover = 0; p.charging = false; p.charge = 0; p.slip = 0; p.celebrate = 0; p.react = null; p.contraT = 0.0; p.dive = 0; p.down = 0; p.plan = null; p.hitT = 0; p.prepT = 0; p.tapT = 0; p.clearT = 0; p.suelo = 0; p.gest = null; p.flyY = 0; p.flyVy = 0; p.spinT = 0; p.elecT = 0; p.getUp = 0; p.tumb = 0; p._landed = false
		p.face = PI / 2 if d > 0 else -PI / 2
		dust(p.x, p.z)
	var fwd = func(t): return sort_by(fieldOf(t), func(a): return -(a.slot.x if a.slot else 0.0))[0]
	var k = fwd.call(team); k.x = -dirOf(team) * .9; k.z = 0.0
	resetBall(ball)
	take(k, true)
	user = k if team == 0 else fwd.call(0)
	if H1: user1 = k if team == 1 else fwd.call(1)
	pause = .7; pause_cb = null

# ---------- balón ----------
func take(p, silent := false) -> void:
	p.remK = null; ball.heavy = false; ball.over = null; p.protect = .5; p.queue = null; p.turnK = null; p.windK = null; p._turnFrom = null
	ball.owner = p; ball.gk = null; ball.passTo = null; ball.cross = false; ball.super = false; ball.lastTeam = p.team; p.hold = 0; setCtrl(p.team, p)
	if not silent: sfx("touch")
func release(p) -> void:
	p.kickFace0 = p.face; ball.heavy = false; ball.over = null; ball.owner = null; ball.gk = null; ball.lastTeam = p.team; ball.tried = [false, false]; p.pcd = .35; p.kickT = .28; p.charging = false; p.charge = 0
func faceTo(p, dx: float, dz: float) -> void:
	if absf(dx) + absf(dz) > .01: p.face = atan2(dx, dz)
func loseBall(p, dx = 0.0, dz = 0.0) -> void:
	if ball.owner == p:
		ball.owner = null; ball.vx = (dx if dx else rand(-1, 1)) * 6 + rand(-2, 2); ball.vz = (dz if dz else rand(-1, 1)) * 6 + rand(-2, 2); ball.vy = 3.5
		ball.lastTeam = p.team; ball.passTo = null; ball.cross = false; ball.tried = [false, false]
	p.pcd = maxf(p.pcd, .8); p.charging = false; p.charge = 0
func pass_ball(p, m, mult = null) -> void:
	if cine and cine.p == p: return
	if qKick(p, "pass", [p, m, mult]): return
	release(p); var t = d2(p, m) / 16; var tx: float = m.x + m.vx * t * .8; var tz: float = m.z + m.vz * t * .8
	var dx: float = tx - ball.x; var dz: float = tz - ball.z; var l = hypot(dx, dz); if l == 0: l = 1
	var sp = clampf_(clampf_(l * 1.45 + 13, 16, 30) * (mult if mult else 1.0), 11, 36) * 1.12
	var ea: float = rand(-1, 1) * p.passErr; var ca = cos(ea); var sa = sin(ea)
	ball.vx = (dx * ca - dz * sa) / l * sp; ball.vz = (dx * sa + dz * ca) / l * sp; ball.vy = 1.2; ball.passTo = m; ball.cross = false; ball.super = false
	faceTo(p, dx, dz); p.kickPow = .55; sfx("pass"); lastKickPow = .5; ball.isShot = false;
	setCtrl(p.team, m)
func crossY() -> float:
	var r = randf(); return 1.85 if r < .55 else (2.35 if r < .8 else 1.0)
func centro(p, m) -> void:
	if cine and cine.p == p: return
	if qKick(p, "centro", [p, m]): return
	release(p); var d = dirOf(p.team); var lx: float = m.x + m.vx * .7 + d * 1.5; var lz: float = m.z + m.vz * .7
	lx = clampf_(lx, -L + 2, L - 2); lz = clampf_(lz, -HW + 2, HW - 2)
	var dx: float = lx - ball.x; var dz: float = lz - ball.z; var l = hypot(dx, dz); var t = clampf_(l / 18, .7, 1.3)
	var Y = crossY(); ball.vx = dx / t; ball.vz = dz / t; ball.vy = (Y - ball.y) / t + .5 * GRAV * t; ball.passTo = m; ball.cross = true; ball.super = false; m.crossSpot = {"x": lx, "z": lz}
	p.kickPow = .7
	faceTo(p, dx, dz); sfx("cross"); sfx("kick"); lastKickPow = .6; ball.isShot = false; popText("¡Centro!", p.x, 2.4, p.z, "#bff")
	setCtrl(p.team, m)
func centroSpot(p) -> void:
	if qKick(p, "centroSpot", [p]): return
	var d = dirOf(p.team); var lx = d * (L - 6); var lz = rand(-4, 4)
	release(p); var dx: float = lx - ball.x; var dz: float = lz - ball.z; var l = hypot(dx, dz); var t = clampf_(l / 15, .8, 1.6)
	ball.vx = dx / t; ball.vz = dz / t; ball.vy = (1.3 - ball.y) / t + .5 * GRAV * t; ball.cross = true; ball.passTo = null; faceTo(p, dx, dz); p.kickPow = .7; sfx("cross")
func shoot(p, power = 0.0, kind = null, aim = null) -> void:
	if cine and cine.p == p and not p._cineGo: return
	if not kind and qKick(p, "shoot", [p, power, kind, aim]): return
	var team: int = p.team; var d = dirOf(team)
	if power == null: power = 0.0
	var sup = false
	if p._cineGo: sup = true; p._cineGo = false
	else:
		sup = p.star > 0 or superNext[team]
		if superNext[team]: superNext[team] = false
		var zn = aim.get("zone") if aim else null
		if zn:
			if zn == "g" and energy[team] >= SUPER_COST: energy[team] -= SUPER_COST; sup = true
			elif zn == "y": power = 1.0
			elif randf() < .5: power = .55
			else: power = .9; aim.az += (-1 if randf() < .5 else 1) * rand(GW - 1, GW + 2.5)
		elif not sup and not kind and not aim and power >= .97 and energy[team] >= SUPER_COST:
			var r = randf()
			if r < BOT_ARC: energy[team] -= SUPER_COST; sup = true
			elif r < BOT_ARC + (1 - BOT_ARC) * .45: power = 1.0
			elif randf() < .5: power = .55
			else: p._wild = true
	var perfect: bool = not sup and not kind and ((power >= .79 and power < .91) if aim else (power >= .85 and randf() < .22))
	release(p); ball.isShot = true; ball.slowDone = false
	var kp = keeperOf(1 - p.team)
	var az: float = (-sgn(kp.z) if kp and absf(kp.z) > .3 else (1.0 if randf() < .5 else -1.0)) * rand(1.2, GW - .7)
	if isCtrl(p) and hypot(joyFor(p.team).x, joyFor(p.team).y) > .3: az = clampf_(joyFor(p.team).x, -1, 1) * (GW - .6) + rand(-.4, .4)
	var _po = nearestOpp(p); var press: bool = _po != null and d2(_po, p) < 1.6
	var _sdx: float = d * (L + 1) - ball.x; var _sdz: float = az - ball.z
	var _tf: bool = absf(fposmod((atan2(_sdx, _sdz) - (p._turnFrom if p._turnFrom is float else p.face)) + PI * 3, PI * 2) - PI) > 1.1
	var qErr = (1.5 if press else 1.0) * (1.35 if _tf else 1.0); var qSp = (.94 if press else 1.0) * (.96 if _tf else 1.0)
	az += rand(-1, 1) * p.shotErr * (.3 if sup else (.2 if perfect else 1.0)) * qErr
	if p._wild: p._wild = false; az += (-1 if randf() < .5 else 1) * rand(GW - 1, GW + 2.5)
	if aim:
		az = aim.az; var zf = .15 if perfect else (.5 if power < .6 else (1.0 if power < .85 else 1.6))
		az += rand(-1, 1) * (p.shotErr * zf * (.3 if sup else 1.0) * qErr + (.7 if power >= .85 and not sup and not perfect else 0.0))
	var ay: float = rand(.5, 1.3) if sup else clampf_(.3 + power * 1.6 + rand(-.2, .4), .25, GH + (.5 if power > .95 else -.2))
	if kind: ay = rand(.4, 2.2)
	if aim and not sup and not perfect and power >= .85: ay += randf() * (power - .8) * 6
	if aim and power < .6: ay = minf(ay, 1.2)
	var tx = d * (L + 1); var dx: float = tx - ball.x; var dz: float = az - ball.z; var l = hypot(dx, dz)
	var head: bool = kind == "¡Cabezazo!"
	var sp: float = ((44 - clampf_(l - 18, 0, 26) * .7) if sup else ((21.0 if head else 26.0) if kind else 19 + power * 18)) * p.shotMul * (1.12 if perfect else 1.0) * (1.0 if sup else qSp) * 1.1
	var t = l / sp; var g = GRAV * (.15 + clampf_(l - 18, 0, 26) * .02) if sup else GRAV
	ball.vx = dx / t; ball.vz = dz / t; ball.vy = (ay - ball.y) / t + .5 * g * t
	var H = 4.2 if kind else (3.0 if sup else 3.6); var vmax = sqrt(2 * g * maxf(.25, H - ball.y))
	if ball.vy > vmax: ball.vy = vmax
	ball.cv = null; var lado := 0.0   # v400: la curva se abre hacia donde el jugador empuja la palanca; si no la mueve, a cualquier lado
	if isCtrl(p): lado = joyFor(p.team).x if absf(joyFor(p.team).x) > .3 else (aim.az if aim and absf(aim.az) > .6 else 0.0)
	var sgo: float = sgn(lado) * sgn(dx) if lado != 0.0 else (-1.0 if randf() < .5 else 1.0)
	if not kind and l > 6:
		var st: float = p.card.st.tir if p.card and p.card.has("st") and p.card.st.has("tir") else 60.0
		var off = minf(1.6, l * (.022 + st * .00035)) * rand(.45, 1) * (.6 if sup else 1.0) * sgo
		ball.cv = {"x0": ball.x, "z0": ball.z, "ux": dx / l, "uz": dz / l, "l": l, "off": off}
	ball.und = false; ball.sid = p.card.id if sup and p.card else ""
	if sup and p.card and p.card.id == "momia":   # v399: va por debajo del pasto haciendo curva hasta cerca del área; ahí brota y sigue derecho a donde apuntó
		ball.und = true; ball.sale = d * (L - 7.2)
		if (ball.sale - ball.x) * d < 4.0: ball.sale = ball.x + d * 4.0
		var ls: float = l * (ball.sale - ball.x) / dx; var of: float = minf(3.0, ls * .17) * rand(.7, 1.0) * sgo; var fo := "ese" if ls > 13 and randf() < .4 else "arco"
		if fo == "arco":   # si de ese lado se sale de la cancha, curva para el otro
			if absf(ball.z + dz * ls / l * .5 + dx / l * of) > HW - 2.0: of = -of
		else: of *= .62
		ball.cv = {"x0": ball.x, "z0": ball.z, "ux": dx / l, "uz": dz / l, "l": ls, "off": of, "f": fo}
	if l > 24 and not sup:
		var e = (l - 24) * .09; ball.vz += rand(-e, e) * sp / l * 4
	ball.super = sup; ball.shotInfo = {"team": team, "dist": l, "press": press, "turned": _tf, "perfect": perfect, "sup": sup}; ball.passTo = null; ball.cross = false; faceTo(p, dx, dz); p.kickPow = 1.15 if sup else 1.0
	if not kind and (sup or power >= .85): shotScar(ball.x, ball.z, dx, dz, sup); kickFx(ball.x, ball.z, dx, dz, sup, power)
	if sup:
		popText("¡SÚPER TIRO!", p.x, 2.6, p.z, "#ffcc33", 22); hitstop = .20; shakeAmt = 1.1; psfx("superbalon"); sfx("super"); sfx("kickHard"); vib(60)
	elif perfect:
		popText("¡PERFECTO!", p.x, 2.9, p.z, "#ffd23a", 28); hitstop = .07; shakeAmt = maxf(shakeAmt, .55); ringFx(ball.x, ball.z, 2.4, 0xffd23a, .3); sfx("perfect"); sfx("kickHard"); vib(40)
	else:
		if kind: popText(kind, p.x, 2.6, p.z, "#fff")
		var pw: float = power if power else (.8 if kind else 0.0)
		if pw >= .6:
			hitstop = maxf(hitstop, .03 + pw * .025); shakeAmt = maxf(shakeAmt, .18 + pw * .3); ringFx(ball.x, ball.z, 1.2 + pw, 0xffffff, .22); sfx("kickHard")
			if pw >= .85: vib(25)
		else: sfx("kick")
	lastKickPow = 1.2 if sup else (1.0 if perfect else (.9 if kind else float(power)))

# hacia dónde va a salir el balón según el tipo de patada; null = no se sabe
func kickDir(p, fn: String, a: Array):
	var d = dirOf(p.team); var tx = 0.0; var tz = 0.0
	if fn == "pass" or fn == "centro":
		var m = a[1]
		if not m: return null
		tx = m.x; tz = m.z
	elif fn == "centroSpot": tx = d * (L - 6); tz = 0.0
	elif fn == "shoot":
		var ai = a[3]; tx = d * L; tz = ai.az if ai and ai.get("az") != null else 0.0
	elif fn == "passAim" or fn == "crossAim":
		var v = a[2]
		if not v: return null
		var m = pickMate(p, v, a[1]) if fn == "passAim" else pickMate(p, v, a[1], null, null if a[1] == null else crossDist(a[1]))
		if not m and a[1] == null and inClearZone(p): m = clearMate(p, v)
		return atan2(m.x - p.x, m.z - p.z) if m else atan2(v.x, v.z)
	else: return null
	return atan2(tx - p.x, tz - p.z)
func angD(a: float, b: float) -> float:
	var d = a - b
	while d > PI: d -= PI * 2
	while d < -PI: d += PI * 2
	return d
func turnTime(a: float) -> float:
	return KTURN.t90 + (a - 1.571) / .524 * (KTURN.t120 - KTURN.t90) if a <= 2.094 else KTURN.t120 + (a - 2.094) / 1.047 * (KTURN.t180 - KTURN.t120)
func kickKind(p, fn: String, a: Array) -> String:
	if fn == "pass" or fn == "passAim": return "pase"
	if fn == "shoot": return "super" if (p.star > 0 or superNext[p.team] or (a[3] and a[3].get("zone") == "g")) else "tiro"
	return "centro"
func qKick(p, fn: String, args: Array) -> bool:
	if ball.owner != p or p._fromQ: return false
	var w = kickDir(p, fn, args); p.kickF0 = p.aimFace0 if p.aimFace0 is float else p.face; p.aimFace0 = null
	p.queue = {"fn": fn, "args": args}; p.queueT = .55; p.windK = null; p.turnK = null; p.charging = false
	if w != null:
		var df = angD(w, p.face)
		if absf(df) > KTURN.min:
			var dur = turnTime(absf(df))
			p.turnK = {"a0": p.face, "df": df, "t": 0.0, "dur": dur}; p._turnFrom = p.face; p.queueT = dur + .55; dust(p.x, p.z)
	return true
func startWind(p) -> void:
	var q = p.queue; var kind = kickKind(p, q.fn, q.args); var w = kickDir(p, q.fn, q.args)
	if w == null: w = p.face
	var ux = sin(w); var uz = cos(w); var f0: float = p.kickF0 if p.kickF0 is float else p.face; var latR = -cos(f0) * ux + sin(f0) * uz
	var pref = "l" if LEFTY.has(p.card.id if p.card else "") else "r"
	var foot = pref if (kind == "super" or p._turnFrom is float) else ("l" if latR < -.34 else ("r" if latR > .34 else pref))
	p.windK = {"t": 0.0, "dur": KPREP[kind], "kind": kind, "foot": foot, "face": w, "latR": latR}; p.face = w; p.kickFoot = foot
	if kind == "super": p.protect = maxf(or0(p.protect), .22)   # v395: la carga es .12 s más larga que antes; al principio no se la quitan con solo acercarse
func runQueue(p, dt: float) -> void:
	var clear = func(): p.queue = null; p.turnK = null; p.windK = null; p._turnFrom = null
	if p.queue and not FNMAP.has(p.queue.fn): clear.call(); return
	if not p.queue: p.turnK = null; p.windK = null; return
	if ball.owner != p or p.stun > 0: clear.call(); return
	if p.turnK:
		var K: Dictionary = p.turnK; K.t += dt; var u = minf(1, K.t / K.dur); var e = u * u * (3 - 2 * u); p.face = K.a0 + K.df * e
		var fx_: float = p.x + sin(p.face) * .5; var fz: float = p.z + cos(p.face) * .5; var k = minf(1, dt * 20)
		ball.x += (fx_ - ball.x) * k; ball.z += (fz - ball.z) * k; ball.vx = 0.0; ball.vz = 0.0; p.touchT = maxf(or0(p.touchT), .05)
		if u < 1: return
		p.turnK = null
	if not p.windK:
		p.queueT -= dt
		if hypot(ball.x - p.x, ball.z - p.z) > 1.05 and p.queueT > 0: return
		startWind(p)
	var K2: Dictionary = p.windK; K2.t += dt; p.face = K2.face
	var fx2 = sin(K2.face); var fz2 = cos(K2.face); var sd = 1.0 if K2.foot == "l" else -1.0
	var tx: float = p.x + fx2 * .5 + cos(K2.face) * sd * .18; var tz: float = p.z + fz2 * .5 - sin(K2.face) * sd * .18; var k2 = minf(1, dt * 18)
	ball.x += (tx - ball.x) * k2; ball.z += (tz - ball.z) * k2; ball.vx = 0.0; ball.vz = 0.0; p.touchT = maxf(or0(p.touchT), .05)
	if K2.t < K2.dur: return
	var q = p.queue; p.queue = null; p.windK = null; p._fromQ = true; callv(FNMAP[q.fn], q.args); p._fromQ = false; p._turnFrom = null
func contestBall(dt: float) -> void:
	var c = ball.owner
	if not c or c.gk: return
	if c.protect > 0: c.protect -= dt; return
	if c.regT > 0: return   # v343: a medio regate no se la quitan
	if bodyBlock(c): return
	var db = hypot(ball.x - c.x, ball.z - c.z); var e = clampf_((db - .55) / .8, 0, 1)
	for o in players:
		if o.team == c.team or o.gk or o.stun > 0 or o.act or o.recover > 0: continue
		var dob = hypot(ball.x - o.x, ball.z - o.z); var doc = d2(o, c); var rate = 0.0
		if dob < .8 * (o.defReach if o.defReach else 1.0): rate += (.5 + 2.8 * e) * (o.defMul if o.defMul else 1.0)
		if doc < 1.15:
			o.pressT2 = or0(o.pressT2) + dt
			if o.pressT2 > .7: rate += .35 * (o.defMul if o.defMul else 1.0)
		else: o.pressT2 = 0
		rate *= (1 - or0(c.dodge))
		if rate > 0 and randf() < rate * dt:
			take(o); c.stun = maxf(c.stun, .25); c.vx *= .4; c.vz *= .4; c.charging = false
			popText("¡Robo!" if randf() < .5 else "¡Se la quitó!", o.x, 2.5, o.z, "#bff"); sfx("steal"); return

# v343: el cuerpo del rival tapa: si llevas el balón contra él, rebota en su cuerpo y queda suelto (antes lo atravesaba)
var bloqueos := 0; var choques := 0
func bodyBlock(c) -> bool:
	if c.blkCD > 0 or c.star > 0: return false
	for o in players:
		if o.team == c.team or o.gk or o.stun > 0 or o.act or o.flyY > .05: continue
		var dx: float = o.x - ball.x; var dz: float = o.z - ball.z; var d = hypot(dx, dz)
		if d > .62 or d < .001: continue
		var nx = dx / d; var nz = dz / d
		if (o.x - c.x) * nx + (o.z - c.z) * nz < .3: continue
		var vn: float = (ball.vx - o.vx) * nx + (ball.vz - o.vz) * nz
		if vn < 2.5: continue
		var tx = -nz; var tz = nx; var lado: float = sgn(ball.vx * tx + ball.vz * tz); if lado == 0: lado = 1.0 if randf() < .5 else -1.0
		ball.owner = null; ball.lastTeam = c.team; ball.passTo = null; ball.cross = false; ball.isShot = false; ball.tried = [false, false]
		var r = rand(2.0, 3.6); var lt = lado * rand(1.5, 4.0)
		ball.vx = -nx * r + tx * lt + o.vx * .4; ball.vz = -nz * r + tz * lt + o.vz * .4; ball.vy = rand(1.0, 2.4)
		c.pcd = maxf(c.pcd, .28); o.pcd = maxf(o.pcd, .18); c.blkCD = .6; c.charging = false; c.charge = 0
		bloqueos += 1; sfx("touch"); fb("impacto", Vector3(ball.x, .5, ball.z), .9)
		return true
	return false

# v343: regates con botón. Según el joystick respecto a hacia dónde corre: de lado = corte, hacia atrás = jala el balón, de frente = ruleta
const REG_CD := 1.2
const REG_T := {"corte": .30, "jalar": .36, "ruleta": .48}
func regate(u, dir = null) -> bool:
	if ball.owner != u or u.gk or u.regCD > 0 or u.stun > 0 or u.act or u.windK or u.charging or u.aim: return false
	var fx_ = sin(u.face); var fz = cos(u.face); var k = "jalar"; var dx = -fx_; var dz = -fz
	if dir:
		dx = dir.x; dz = dir.z; var a = absf(angD(u.face, atan2(dx, dz)))
		k = "ruleta" if a < .8 else ("corte" if a < 2.2 else "jalar")
	u.regK = k; u.regT = REG_T[k]; u.regT0 = REG_T[k]; u.regDir = {"x": dx, "z": dz}; u.regCD = REG_CD; u.noCol = .45; u.touchT = REG_T[k]
	var v0 = hypot(u.vx, u.vz); var vb = {"corte": 8.2, "jalar": 5.5, "ruleta": 7.6}[k]; var vp = {"corte": maxf(5.8, v0 * .85), "jalar": 3.2, "ruleta": maxf(5.4, v0 * .9)}[k]
	ball.vx = dx * vb; ball.vz = dz * vb; u.vx = dx * vp; u.vz = dz * vp
	psfx("regate"); _fx("regate_fx", [u]); return true
func aimDefault(p, type: String) -> Dictionary:
	var d = dirOf(p.team); var tx = 0.0; var tz = 0.0
	if type == "shot":
		tx = d * L; var kp = keeperOf(1 - p.team)
		tz = (-sgn(kp.z) if kp and absf(kp.z) > .3 else (-1.0 if p.z > 0 else 1.0)) * (GW - 1.3)
	else:
		var m = bestPassTarget(p, null) if type == "pass" else bestCrossTarget(p, null)
		if m: tx = m.x; tz = m.z
		else: tx = p.x + d * 10; tz = p.z * .5
	var dx: float = tx - p.x; var dz: float = tz - p.z; var l = hypot(dx, dz); if l == 0: l = 1
	return {"x": dx / l, "z": dz / l}
func coneMate(p, dir, maxAng: float):
	var best = null; var bs = 1e9
	for m in fieldOf(p.team):
		if m == p: continue
		var dx: float = m.x - p.x; var dz: float = m.z - p.z; var l = hypot(dx, dz)
		if l < 3 or l > 32: continue
		var ang = acos(clampf_((dx * dir.x + dz * dir.z) / l, -1, 1))
		if ang > maxAng: continue
		var s = ang * 10 + l * .05
		if s < bs: bs = s; best = m
	return best
func nearestMateTo(p, x: float, z: float, maxD: float):
	var best = null; var bd = maxD
	for m in fieldOf(p.team):
		if m == p: continue
		var dd = hypot(m.x - x, m.z - z)
		if dd < bd: bd = dd; best = m
	return best
func passDist(pw: float) -> float: return KPASS.dMin + (KPASS.dMax - KPASS.dMin) * pw
func crossDist(pw: float) -> float: return KPASS.cMin + (KPASS.cMax - KPASS.cMin) * pw

func passOutcome(l: float, want: float) -> String:
	var r = want / maxf(.1, l)
	return "nada" if r > KPASS.nada else ("fuerte" if r > KPASS.fuerte else ("limpio" if r >= KPASS.limpio else ("debil" if r >= KPASS.corto else "corto")))
func heavyTouch(p) -> void:
	var hs = hypot(ball.vx, ball.vz); if hs == 0: hs = 1
	var s: float = KPASS.malControl; ball.vx = ball.vx / hs * s; ball.vz = ball.vz / hs * s; ball.vy = maxf(ball.vy, 1.2); ball.heavy = false; ball.passTo = null
	p.pcd = maxf(p.pcd, .3); burst(ball.x, ball.y, ball.z, 0xffffff, 5, 3); sfx("touch"); popText("¡Mal control!", p.x, 2.4, p.z, "#ffe08a")
func pickMate(p, dir, pw, cone = null, wantD = null):
	var dl = hypot(dir.x, dir.z); if dl == 0: dl = 1
	var ux: float = dir.x / dl; var uz: float = dir.z / dl; var C = []
	for m in fieldOf(p.team):
		if m == p or m.stun > 0: continue
		var dx: float = m.x - p.x; var dz: float = m.z - p.z; var l = hypot(dx, dz)
		if l < KPASS.min or l > KPASS.max: continue
		var ang = acos(clampf_((dx * ux + dz * uz) / l, -1, 1))
		if ang <= (cone if cone else KPASS.cone): C.append({"m": m, "ang": ang, "l": l})
	if C.is_empty(): return null
	var a0 = 1e9
	for c in C: a0 = minf(a0, c.ang)
	var G = C.filter(func(c): return c.ang <= a0 + KPASS.tie)
	var want = null if pw == null else (wantD if wantD != null else passDist(pw))
	G.sort_custom(func(a, b): return a.l < b.l if want == null else absf(a.l - want) < absf(b.l - want))
	return G[0].m
func inClearZone(p) -> bool: return p.x * dirOf(p.team) < -L * KPASS.zonaDespeje
func clearMate(p, dir):
	var m = pickMate(p, dir, null, KPASS.coneDespeje)
	if m: return m
	var d = dirOf(p.team); var best = null; var bx = -1e9
	for o in fieldOf(p.team):
		if o == p or o.stun > 0: continue
		if o.x * d > bx: bx = o.x * d; best = o
	return best
func passAim(p, pw, dir) -> void:
	if qKick(p, "passAim", [p, pw, dir]): return
	var m = pickMate(p, dir, pw); var nada = false
	if not m and pw == null and inClearZone(p): m = clearMate(p, dir)
	if m and pw == null: pass_ball(p, m, 1.0); return
	if m:
		var l = d2(p, m); var want = passDist(pw); var res = passOutcome(l, want)
		if res == "limpio": pass_ball(p, m, 1.0); return
		if res == "fuerte": pass_ball(p, m, want / l); ball.heavy = true; return
		if res == "nada": nada = true
		else:
			pass_ball(p, m, 1.0); var hs = hypot(ball.vx, ball.vz); if hs == 0: hs = 1
			var s = 1.05 * want; ball.vx *= s / hs; ball.vz *= s / hs
			if res == "corto": ball.passTo = null
			return
	var dist: float = KPASS.mid if pw == null else passDist(pw)
	var tx = clampf_(p.x + dir.x * dist, -L + 1, L - 1); var tz = clampf_(p.z + dir.z * dist, -HW + 1, HW - 1)
	release(p); var dx: float = tx - ball.x; var dz: float = tz - ball.z; var l2 = hypot(dx, dz); if l2 == 0: l2 = 1
	var sp = clampf_(l2 * 1.25 + 8, 11, 28) * 1.12
	ball.vx = dx / l2 * sp; ball.vz = dz / l2 * sp; ball.vy = 1.0; ball.cross = false; ball.super = false; faceTo(p, dx, dz); p.kickPow = .55; sfx("pass"); lastKickPow = .5; ball.isShot = false;
	var r = null if nada else nearestMateTo(p, tx, tz, 9)
	ball.passTo = r
	if r: setCtrl(p.team, r)
	if nada: ball.over = p.team
func crossAim(p, pw, dir) -> void:
	if qKick(p, "crossAim", [p, pw, dir]): return
	if pw == null and inClearZone(p):
		var cm = clearMate(p, dir)
		if cm: centro(p, cm); return
	var want = null if pw == null else crossDist(pw)
	var m = pickMate(p, dir, pw, null, want)
	var lx = 0.0; var lz = 0.0; var recv = null; var over = false
	if m and pw == null: centro(p, m); return
	if m:
		var l = d2(p, m); var res = passOutcome(l, want)
		if res == "limpio": centro(p, m); return
		var ux: float = (m.x - p.x) / l; var uz: float = (m.z - p.z) / l; lx = p.x + ux * want; lz = p.z + uz * want; recv = m if res == "debil" else null
		if want > l: over = true
	else:
		var dist: float = KPASS.cMin + .55 * (KPASS.cMax - KPASS.cMin) if pw == null else want
		lx = p.x + dir.x * dist; lz = p.z + dir.z * dist
	lx = clampf_(lx, -L + 2, L - 2); lz = clampf_(lz, -HW + 2, HW - 2)
	release(p); var dx: float = lx - ball.x; var dz: float = lz - ball.z; var l3 = hypot(dx, dz); var t = clampf_(l3 / 15, .8, 1.6)
	var Y = crossY(); ball.vx = dx / t; ball.vz = dz / t; ball.vy = (Y - ball.y) / t + .5 * GRAV * t; ball.cross = true; ball.super = false; faceTo(p, dx, dz); p.kickPow = .7; sfx("cross")
	var r = recv if m else nearestMateTo(p, lx, lz, 7)
	ball.passTo = r
	if r: r.crossSpot = {"x": lx, "z": lz}; setCtrl(p.team, r)
	if over: ball.over = p.team
	popText("¡Centro!", p.x, 2.4, p.z, "#bff")

# ¿hay un rival en la línea del pase? 0 libre … 1 tapado
func laneRisk(p, m) -> float:
	var dx: float = m.x - p.x; var dz: float = m.z - p.z; var l = hypot(dx, dz); if l == 0: l = 1
	var ux = dx / l; var uz = dz / l; var r = 0.0
	for o in players:
		if o.team == p.team or o.stun > 0 or o.flyY > .05: continue
		var ax: float = o.x - p.x; var az: float = o.z - p.z; var t = ax * ux + az * uz
		if t < .8 or t > l - .6: continue
		var side = absf(ax * uz - az * ux); var reach: float = KBALL.pick + .35 + t * .04
		if side < reach: r = maxf(r, 1 - side / reach)
	return r
func bestPassTarget(p, dv):
	var d = dirOf(p.team); var best = null; var bs = -1e9
	for m in fieldOf(p.team):
		if m == p or m.stun > 0: continue
		var dist = d2(p, m)
		if dist < 3 or dist > 28: continue
		var dx: float = (m.x - p.x) / dist; var dz: float = (m.z - p.z) / dist; var s = 0.0
		if dv and hypot(dv.x, dv.z) > .2:
			var l = hypot(dv.x, dv.z); s += (dx * dv.x / l + dz * dv.z / l) * 3
		var o = nearestOpp(m); s += minf(6, d2(m, o) if o else 6.0) / 3; s += (m.x - p.x) * d * .04 - dist * .03
		s -= laneRisk(p, m) * 5
		if s > bs: bs = s; best = m
	return best
func bestCrossTarget(p, dv):
	var d = dirOf(p.team); var best = null; var bs = -1e9
	for m in fieldOf(p.team):
		if m == p or m.stun > 0: continue
		var dist = d2(p, m)
		if dist < 5 or dist > 32: continue
		var s: float = (m.x * d) * .12 - absf(m.z) * .05
		if dv and hypot(dv.x, dv.z) > .2:
			var l = hypot(dv.x, dv.z); s += ((m.x - p.x) / dist * dv.x / l + (m.z - p.z) / dist * dv.z / l) * 2
		if s > bs: bs = s; best = m
	return best

func updateBall(dt: float) -> void:
	_updateBall(dt); _fx("danger_check", [])
	if not walls.is_empty(): ballWalls()
	_fx("net_collide", [dt])
func _updateBall(dt: float) -> void:
	if ball.gk:
		ball.cv = null; var k = ball.gk
		if gkSequence(k, dt): return
		if ballToHands(k, "mid"):
			if not (or0(k.sueloT) > .12): k.hold -= dt   # el tiempo corre desde que está de pie
			if k.hold <= 0: keeperDistribute(k)
			return
		ball.x = k.x + sin(k.face) * .55; ball.z = k.z + cos(k.face) * .55; ball.y = 1.05; ball.vx = 0.0; ball.vy = 0.0; ball.vz = 0.0
		if not (or0(k.sueloT) > .12): k.hold -= dt
		if k.hold <= 0: keeperDistribute(k)
		return
	if ball.owner: ballCarried(dt); return
	ballFree(dt)

# ================== PORTEROS ==================
func kStat(k, s: String) -> float:
	var c = k.card
	return minf(99, c.st[s] + ((k.lvl if k.lvl else 1) - 1) * 3) if c and c.has("st") and c.st.get(s) else 66.0
func screened(k) -> bool:
	for o in players:
		if o == k or o.gk: continue
		var ax: float = k.x - ball.x; var az: float = k.z - ball.z; var l2 = ax * ax + az * az; if l2 == 0: l2 = 1
		var t: float = ((o.x - ball.x) * ax + (o.z - ball.z) * az) / l2
		if t < .1 or t > .9: continue
		var px: float = ball.x + ax * t; var pz: float = ball.z + az * t
		if hypot(o.x - px, o.z - pz) < .8: return true
	return false
# portero: todo sale de sus estadísticas (reflejos, alcance, salida)
func gkP(k) -> Dictionary:
	var REF = kStat(k, "ref"); var ALC = kStat(k, "alc"); var SAL = kStat(k, "sal"); var dif: float = D.keep if k.team == 1 else 1.0
	return {"REF": REF, "ALC": ALC, "SAL": SAL, "dif": dif, "react": (.22 - REF * .0014) / dif, "shuffle": (4.6 + ALC * .02) * dif, "diveV": (6.5 + ALC * .04) * dif, "diveMax": (.45 + ALC * .009) * sqrt(dif),   # v383: lo que avanza el cuerpo; las manos llegan "mano" más allá
		"arm": .70 + ALC * .003, "mano": 1.95 + ALC * .003, "top": 2.75 + ALC * .004, "diveTop": 2.55 + ALC * .006, "catchV": 36 + REF * .1, "superZ": GK_SUPER + ALC * .008, "body": .5}
# v383: el balón y las manos se encuentran en un plano un poco delante del cuerpo; el dibujo lleva las manos a ese punto exacto
const GK_UNA := 33.0   # v385: desde esta rapidez la para a una mano (el golpe le lleva el brazo)
const GK_CONTRA := .6
const GK_FR := .75
const GK_SUPER := .95   # hasta qué distancia aguanta un súper tiro sin que se le doblen las manos (más ALC * .008)
func gkFr(k) -> float: return k.frP if k.plan == "paso" and k.frP > 0 else GK_FR   # puño y manotazo: más adelante, con el brazo estirado
func _gkHit(k, c, d: float) -> void: k.hitX = k.x + d * gkFr(k); k.hitY = c.y; k.hitZ = c.z; k.hitT = maxf(c.t, .001)
# termina el lance en el piso (sin "noquearlo": así la caída y la levantada no se cortan)
# v388: qué tan lejos le queda el balón decide el movimiento: paso (un paso y el brazo), corto (cae de cadera), vuelo (a la esquina); desde el piso: hinca (al cuerpo) o piso (se empuja y sale)
const GK_CAE := {"paso": .42, "hinca": .60, "corto": 1.02, "piso": 1.0, "vuelo": 1.18}   # cuánto tarda en volver a estar listo si no la atrapó
const GK_SUELO := {"paso": .55, "hinca": .80, "corto": 1.45, "piso": 1.4, "vuelo": 1.55}   # y si la atrapó, cuánto antes de poder sacar
func gkLance(an: float, suelo: bool) -> String:
	if suelo: return "hinca" if an <= .8 else "piso"
	return "paso" if an <= 1.45 else ("corto" if an <= 2.2 else "vuelo")
func _gkCae(k, empuja: float) -> void: k.volado = false; k.downE = 0.0; k.suelo = 0; k.down = maxf(or0(k.down), GK_CAE.get(k.lance, 1.18)); k.vx = -dirOf(k.team) * empuja; k.vz = 0.0
# v394: el súper tiro lo tumba. Qué caída sale depende de cómo le pegó: en una mano o en las dos, alto o bajo, de pie o ya en el aire (dibujos: tools/claude/caida/golpazo.py)
const GK_TUMBA := .42   # un súper tiro que le queda más lejos que esto (parte de lo que aguanta) ya no lo para en seco: lo tumba
const GK_GOLPAZO := {"espalda": 1.55, "maroma": 1.50, "trompo": 1.65, "senton": 1.25, "rollo": 1.62, "tronco": 1.35, "plancha": 1.60}   # cuánto tarda en estar listo
func _gkGolpazo(k, aire: bool, dz: float, y: float) -> void:
	var L: Array
	if aire: L = ["tronco", "plancha"] if y < .9 else (["plancha", "rollo"] if y < 1.9 else ["rollo", "plancha"])
	elif dz > .6: L = ["trompo", "espalda"]
	elif y < .9: L = ["senton", "espalda"]
	elif y < 1.6: L = ["espalda", "senton", "maroma"]
	else: L = ["maroma", "espalda"]
	var q: String = L[0] if L[0] != str(k.golpazo) else L[1]   # no repite la misma dos veces seguidas
	k.golpazo = q; k.volado = true; k.golpN = int(or0(k.golpN)) + 1; k.dive = 0.0; k.plan = null; k.suelo = 0; k.downE = -.35; k.down = GK_GOLPAZO[q]; k.vx = 0.0; k.vz = 0.0
# dónde y cuándo cruza el balón el plano x=px (considera un bote)
func crossAt(px: float):
	var vx: float = ball.vx
	if absf(vx) < .5: return null
	var t: float = (px - ball.x) / vx
	if t <= 0 or t > 3: return null
	var g = GRAV * .15 if ball.super else GRAV; var y: float = ball.y + ball.vy * t - .5 * g * t * t
	if y < BR:
		var a = .5 * g; var b: float = -ball.vy; var c: float = BR - ball.y; var disc = b * b - 4 * a * c
		var t0 = minf(t, (-b + sqrt(disc)) / (2 * a) if disc > 0 else t); var vyb: float = -(ball.vy - g * t0) * .55; var t1 = t - t0
		y = maxf(BR, BR + vyb * t1 - .5 * g * t1 * t1)
	return {"t": t, "z": ball.z + ball.vz * t, "y": y}
func gkTrajChanged(k) -> bool:
	var h = atan2(ball.vz, ball.vx); var s = hypot(ball.vx, ball.vz); var ch = false
	if k._th is float:
		var dh: float = h - k._th
		while dh > PI: dh -= 2 * PI
		while dh < -PI: dh += 2 * PI
		if absf(dh) > .22 or absf(s - k._ts) > maxf(3, k._ts * .3): ch = true
	k._th = h; k._ts = s; return ch
const GK_SWD := {"gato": [.5, .5], "gigante": [.55, .5], "muralla": [.55, .5], "coletazo": [.5, .5], "_": [.52, .5]}
func gkSwipeHit(k, G_: Dictionary) -> void:
	var c = k.swipeTgt; var d = dirOf(k.team); k.swipeTgt = null
	if not c or k.stun > 0 or k.frozen > 0: return
	var big: bool = k.card and (k.card.id == "muralla" or k.card.id == "gigante"); var reach = 2.4 if big else 2.1
	if ball.owner != c or d2(k, c) > reach: popText("¡Lo esquivó!", c.x, 2.6, c.z, "#bff", 16); return
	var pr = clampf_(.5 + (G_.REF - 60) * .01 - or0(c.dodge), .25, .88) * G_.dif
	if randf() < pr:
		release(c); c.kickT = 0; ball.vx = d * rand(5, 8); var sz = sgn(c.z - k.z); if sz == 0: sz = -1.0 if randf() < .5 else 1.0
		ball.vz = sz * rand(3, 6); ball.vy = 2.6; ball.lastTeam = k.team; ball.super = false
		c.charging = false; c.charge = 0
		if knock(c, d, sgn(c.z - k.z) * .4, 9 if big else 7, .6) and big: launch(c, 3.6)
		hitstop = .08; shakeAmt = maxf(shakeAmt, .8 if big else .5); popText("¡Manotazo!", k.x, 2.6, k.z, "#fff", 20); sfx("hit")
	else: popText("¡Lo esquivó!", c.x, 2.6, c.z, "#bff", 16)
func humanTeam(t) -> bool: return not AI0 if t == 0 else H1

func updateKeeper(k, dt: float) -> void:
	var d = dirOf(k.team); var gx = -d * L; var G_ = gkP(k)
	if k.swipeHit > 0:
		k.swipeHit -= dt
		if k.swipeTgt: faceTo(k, k.swipeTgt.x - k.x, k.swipeTgt.z - k.z)
		if k.swipeHit <= 0: gkSwipeHit(k, G_)
	for f in ["dive", "smother", "highT", "blockT", "saveT", "backT", "prepT", "swipeT"]:
		if k.get(f) > 0: k.set(f, k.get(f) - dt)
	k.swipeCD = or0(k.swipeCD) - dt; k.corre = maxf(0.0, or0(k.corre) - dt)
	if k.setPos and k.vx == 0 and k.vz == 0 and ball.gk != k and not (k.clearT > 0) and not (k.tapT > 0): k.face = atan2(ball.x - k.x, ball.z - k.z)
	if k.frozen > 0 or k.rooted > 0:
		if k.frozen > 0: k.frozen -= dt
		if k.rooted > 0: k.rooted -= dt
		k.vx = 0.0; k.vz = 0.0
		if ball.gk == k: ball.gk = null; ball.vy = 3.0; ball.vx = rand(-3, 3); ball.vz = rand(-3, 3)
		return
	if k.stun > 0: k.stun -= dt; k.vx *= .9; k.vz *= .9; movePlayer(k, dt); k.clearT = 0; k.clearing = false; return
	if k.clearT > 0:
		k.clearT -= dt; var ca: float = k.clearA; var tc := maxf(k.clearT, .04)   # v386: se planta detrás del balón, volteado a donde lo va a mandar
		var qx: float = ball.x + ball.vx * k.clearT - sin(ca) * 1.0 + cos(ca) * -.12; var qz: float = ball.z + ball.vz * k.clearT - cos(ca) * 1.0 - sin(ca) * -.12
		k.vx = clampf_((qx - k.x) / tc, -8.5, 8.5); k.vz = clampf_((qz - k.z) / tc, -8.5, 8.5); movePlayer(k, dt); k.face = rotate_toward(k.face, ca, dt * 15.0)
		k.hitX = ball.x + ball.vx * k.clearT; k.hitY = maxf(BR, ball.y); k.hitZ = ball.z + ball.vz * k.clearT; k.hitT = maxf(k.clearT, 0.0)
		if k.clearT <= 0:
			k.clearing = false; k.vx = 0.0; k.vz = 0.0
			if not ball.owner and not ball.gk and d2(k, ball) < 2.2 and ball.y < 1.6: gkClear(k)
		return
	if ball.gk == k:   # v383: el lance sigue de largo al atrapar y voltea poco a poco (antes frenaba y giraba de golpe)
		k.down = 0; k.hitT = 0; k.prisaT = 0.0; k.sueloT = maxf(0, or0(k.sueloT) - dt)
		if k.distrib or k.sueloT > .12:   # v383: el lance sigue de largo al atrapar; al sacar se planta
			k.vx *= .84; k.vz *= .84
			if absf(k.vx) + absf(k.vz) > .05: movePlayer(k, dt)
		else: gkManeja(k, dt)
		return
	var hs = hypot(ball.vx, ball.vz); var free: bool = not ball.owner and not ball.gk
	if free and gkTrajChanged(k):
		k.alert = false; k.plan = null; k._prepd = 0
		if not (k.down > 0): ball.tried[k.team] = false
	elif not free: k._th = null
	if k.tapT > 0: _gkTapando(k, dt); return
	k.tapCD = or0(k.tapCD) - dt
	if k.down > 0 and free:   # v386: tirado también juega: si rematan otra vez se vuelve a lanzar desde el piso, y si quedó suelta cerca se avienta a taparla
		k.downE = or0(k.downE) + dt
		if k.downE > (.22 if str(k.lance) in ["paso", "hinca"] else .40):
			var c1 = crossAt(gx); var c2 = crossAt(k.x + d * GK_FR)
			if ball.vx * -d > 6 and c1 and c2 and c1.t < 1.3 and absf(c1.z) < GW + .2 and c1.y < GH and c2.t > .10 and (c2.t < .42 or k.down < .1): k.down = 0; k.suelo = 0 if str(k.lance) == "paso" else 1; k.alert = true; k.reactT = .03; k.plan = null; k._prepd = 0; ball.tried[k.team] = false
			elif hs < 13 and absf(ball.x - gx) < 9 and absf(ball.z) < GW + 4.5 and ball.y < 1.3 and d2(k, ball) < 4.4:
				var o1 = nearestOpp(SObj.new({"x": ball.x, "z": ball.z, "team": k.team}))
				if o1 and hypot(o1.x - ball.x, o1.z - ball.z) < 8.0: k.suelo = 1; _gkTapa(k); return
	if or0(k.contraT) > 0:   # contrapié: se venció para el otro lado; se queda viendo pasar el balón
		k.contraT -= dt; k.vx = 0.0; k.vz = 0.0
		if free and ball.vx * -d > 2 and not ball.tried[k.team] and (ball.x - k.x) * d < gkFr(k): ball.tried[k.team] = true; k.saveKind = "fallo"; k.saveT = 0.0
		if absf(ball.x - gx) > 9 and k.contraT < 1.0: ball.tried[k.team] = false; k.contraT = 0.0
		return
	if k.down > 0:
		k.down -= dt; k.vx *= .8; k.vz *= .8; movePlayer(k, dt)
		k.prisaT = .9
		if k.down < (.10 if k.volado else .26) and absf(ball.x - gx) < 20 and not (free and ball.vx * -d > 6): k.down = 0; return   # v388: hay peligro: sale corriendo a tapar su ángulo en cuanto tiene los pies puestos
		if free and ball.vx * -d > 2:
			var front: float = (ball.x - k.x) * d
			if front < .6 and front > -1.3 and not ball.tried[k.team]: ball.tried[k.team] = true; resolveSave(k, G_)
		if absf(ball.x - gx) > 9: ball.tried[k.team] = false
		return
	if free and ball.vx * -d > 2 and not ball.tried[k.team]:   # v383: se resuelve justo cuando el balón llega al plano de las manos
		var fr: float = (ball.x - k.x) * d
		if fr + ball.vx * d * dt < gkFr(k) and fr > -1.3:
			ball.tried[k.team] = true; resolveSave(k, G_); k.hitT = 0
			if ball.gk == k: return
	var pred = null
	if free and ball.vx * -d > 3 and not ball.tried[k.team]:
		var atLine = crossAt(gx); var atK = crossAt(k.x + d * gkFr(k))
		if atLine and atK and atLine.t < 2.4 and absf(atLine.z) < GW + 1.2 and atLine.y < GH + 1.2: pred = {"line": atLine, "k": atK}
	if pred:
		if not k.alert:
			k.alert = true; k.plan = null
			if ball.super and ball.lastTeam != k.team:
				if humanTeam(k.team): gkArcStart(k)
				else:
					var r = randf(); var ok = BOT_ARC * .4; k.qteRes = "ok" if r < ok else ("half" if r < ok + .25 else null)
			k.reactT = G_.react * rand(.94, 1.06) + (.08 if screened(k) else 0.0)
		k.reactT -= dt; k.vx = 0.0; k.vz = 0.0
		if k.reactT <= 0:
			var lob: bool = pred.k.y > G_.diveTop + .1 and pred.line.y < GH - BR and absf(pred.line.z) < GW
			if lob:
				var tx = gx + d * .5; var dx: float = tx - k.x; var dz: float = pred.line.z - k.z; var l = hypot(dx, dz); var sp: float = G_.shuffle * .66
				if l > .1: k.vx = dx / l * minf(sp, l * 8); k.vz = dz / l * minf(sp, l * 8)
				k.backT = .25; k.plan = "atras"; movePlayer(k, dt)
				if not (k.highT > 0) and pred.line.t < .4 and absf(k.x - gx) < 1.6: k.highT = .5; k.diveH = pred.line.y
			else:
				var need: float = pred.k.z - k.z; var an = absf(need)
				var dm: float = G_.diveMax * (.75 if k.suelo else 1.0) + (1.1 if k.qteRes == "ok" else 0.0); var meta := minf(dm, maxf(0, an - 1.6)); var dv: float = G_.diveV * (1.5 if k.qteRes == "ok" else 1.0)
				if not k.suelo and (not k.plan or k.plan == "atras") and an > G_.arm * .75 and pred.k.t > maxf(.36, meta / dv + .05):   # v383: si hay tiempo se acomoda con pasos de lado y se lanza hasta el momento justo
					k.vz = sgn(need) * minf(G_.shuffle, an * 8); movePlayer(k, dt)
				elif not k.plan or k.plan == "atras":
					var gana: bool = an > minf(dm, dv * pred.k.t) + G_.mano + .10 if not ball.super else (not k.qteRes and not humanTeam(k.team) and an > G_.superZ + .05)
					if not k.suelo and gana and k.contraT != -9.0 and pred.k.t > .07 and pred.k.t < .75 and absf(pred.line.z) < GW - .1 and pred.line.y < GH - .1:   # ese tiro ya era gol: a veces lo agarran a contrapié
						if randf() < GK_CONTRA: k.contraT = 2.65; k.diveDir = -sgn(need); k.plan = null; k.alert = false; return
						k.contraT = -9.0
					if not k.suelo and an <= (.30 if pred.k.y >= .9 and pred.k.y < 1.75 else -1.0): k.plan = "paso"   # v388: de pie solo si va derechito al pecho o a la cabeza; rasa siempre baja la rodilla
					else:
						k.plan = "estirada"; k.lance = gkLance(an, k.suelo == 1); k.dive = pred.k.t + .4; k.diveArrive = pred.k.t; var sn = sgn(need); k.diveDir = sn if sn else 1.0; k.diveH = pred.k.y
						k.diveGoal = meta; k.diveDone = 0.0; k.needT = an
				_gkHit(k, pred.k, d)
				if k.plan == "paso":
					k.vz = sgn(need) * minf(G_.shuffle, an * 10); movePlayer(k, dt)
					if not k._prepd:
						var bs = Vector3(ball.vx, ball.vy, ball.vz).length()
						k._prepd = 1; k.prepT = pred.k.t; k.prepY = pred.k.y; k.prepZ = need; k.prepSlap = bs >= G_.catchV; k.prepKind = gkKind(pred.k.y, bs, G_); k.frP = GK_FR if ball.super else (1.5 if k.prepKind == "puno" else (1.1 if k.prepKind == "slap" else GK_FR))
				elif k.plan == "estirada" and k.diveDone < k.diveGoal:
					var st2 = minf(k.diveGoal - k.diveDone, dv * dt); k.z += k.diveDir * st2; k.diveDone += st2
				k.z = clampf_(k.z, -GW - 1.4, GW + 1.4)
	else:
		if k.plan != "estirada" or not (k.dive > 0): k.alert = false; k.plan = null; k.suelo = 0; k.contraT = 0.0
		k._prepd = 0
		var c0 = ball.owner
		k.setPos = (c0 and c0.team != k.team and absf(c0.x - gx) < 24) or (free and ball.vx * -d > 2 and absf(ball.x - gx) < 20)
		# colocación: bisectriz del ángulo balón-palos
		var bx: float = ball.x; var bz: float = ball.z; var dist = hypot(bx - gx, bz)
		var u1x = gx - bx; var u1z = -GW - bz; var u2x = gx - bx; var u2z = GW - bz; var l1 = hypot(u1x, u1z); if l1 == 0: l1 = 1
		var l2 = hypot(u2x, u2z); if l2 == 0: l2 = 1
		var vx = u1x / l1 + u2x / l2; var vz = u1z / l1 + u2z / l2; var vl = hypot(vx, vz); if vl == 0: vl = 1
		vx /= vl; vz /= vl
		var out = clampf_(1.2 + (dist - 6) * .16, 1.2, 2.6 + G_.SAL * .012)   # v383: espera adelantado (antes casi pegado a la línea)
		if dist < 6: out = minf(out, maxf(.6, dist * .3))
		var tx = 0.0; var tz = 0.0
		# v306: se para sobre un arco frente a su portería (no en una línea recta): punto de la bisectriz a distancia "out" del centro del arco
		var ax: float = bx - gx; var az: float = bz; var B: float = ax * vx + az * vz; var C: float = ax * ax + az * az - out * out; var disc: float = B * B - C
		if disc >= 0 and C > 0:
			var tB: float = -B - sqrt(disc); tx = bx + vx * tB; tz = bz + vz * tB
			if (tx - gx) * d < .4: tx = gx + d * .4
		elif absf(vx) > .15:
			var tB2 = ((gx + d * out) - bx) / vx; tx = bx + vx * tB2; tz = bz + vz * tB2
		else: tx = gx + d * out; tz = bz * .5
		tz = clampf_(tz, -GW + .25, GW - .25)
		k.claim = false; k.clearing = false
		if free and absf(ball.x - gx) < 11 and absf(ball.z) < 12.5 and ball.y < 1.7 and hs < 15:
			var o = nearestOpp(SObj.new({"x": ball.x, "z": ball.z, "team": k.team})); var od: float = hypot(o.x - ball.x, o.z - ball.z) if o else 99.0
			var inA: bool = absf(ball.x - gx) < 8 and absf(ball.z) < GW + 4
			if od > d2(k, ball) - (3.2 if inA else 1.5):
				tx = ball.x + ball.vx * .25; tz = ball.z + ball.vz * .25; k.claim = true
				if inA and _gkSuelto(k, od): return
		var c = ball.owner; k.rushCD = or0(k.rushCD) - dt
		# manotazo: el rival tiene el balón pegado en el área chica y no tira
		if c and c.team != k.team and absf(c.x - gx) < 5.5 and absf(c.z) < GW + 1.5 and d2(k, c) < 1.45 and not (k.dive > 0): k._closeT = or0(k._closeT) + dt
		else: k._closeT = 0
		if k._closeT > .45 and k.swipeCD <= 0:
			var S: Array = GK_SWD.get(k.card.id if k.card else "_", GK_SWD["_"])
			k.swipeCD = 1.6 + S[0]; k._closeT = 0; k.swipeT = S[0]; k.swipeHit = S[0] * S[1]; k.swipeTgt = c; k.smother = 0; faceTo(k, c.x - k.x, c.z - k.z)
		var winding: bool = c and c.team != k.team and (c.charging or (c.aim and c.aim.get("type") == "shot")) and absf(c.x - gx) < 32
		if c and c.team != k.team and absf(c.x - gx) < 9 + G_.SAL * .04 and absf(c.z) < 8 and k.rushCD <= 0:
			var cover = false
			for m in fieldOf(k.team):
				if absf(m.x - gx) < absf(c.x - gx) - .3 and d2(m, c) < 3.2: cover = true; break
			if not cover:
				tx = ball.x; tz = ball.z; k.rushing = true
				if d2(k, ball) < 1.25:
					k.rushCD = 1.4; var ex = clampf_((hypot(ball.x - c.x, ball.z - c.z) - .5) / .8, 0, 1)
					var pr = clampf_(.32 + (G_.SAL - 60) * .012 + ex * .3 - or0(c.dodge), .1, .85) * G_.dif
					if randf() < minf(.93, pr + (.22 if absf(c.x - gx) < 6 else 0.0)): catchBall(k); popText("¡Salida perfecta!", k.x, 2.6, k.z, "#fff", 18); bigSave()
					else:
						k.stun = .7; k.dive = .55; var s2 = sgn(c.z - k.z); k.diveDir = s2 if s2 else 1.0; c.protect = maxf(or0(c.protect), .4); popText("¡Lo esquivó!", c.x, 2.6, c.z, "#bff", 18)
		else: k.rushing = false
		k.prisaT = maxf(0, or0(k.prisaT) - dt)
		var sp: float = (4.5 + G_.SAL * .025) * G_.dif * (1.45 if k.rushing or k.claim else ((1.6 if (k.x - gx) * d > 3.5 else 1.25) if k.prisaT > 0 else (.8 if k.setPos else 1.0)))
		var dx2 = tx - k.x; var dz2 = tz - k.z; var ll = hypot(dx2, dz2)
		if winding and not k.rushing and ll < .6: sp = 0
		# v392: de regreso al arco. Lejos y con prisa se voltea y corre (corre > 0, lo usa el dibujo); cerca se va de reversa sin perder el balón de vista, y de reversa no corre más que de frente
		if not k.rushing and not k.claim and ll > .1 and (dx2 * sin(k.face) + dz2 * cos(k.face)) / ll < -.35:
			var yc: bool = or0(k.corre) > 0.0
			if k.prisaT > 0 and ll > (1.8 if yc else 8.5) and not winding: k.corre = .10
			elif not yc: sp = minf(sp, 6.2)
		if k.rushing and d2(k, ball) < 2.4 and or0(k.smother) <= 0:
			k.smother = .6; var s3 = sgn(ball.z - k.z); k.smDir = s3 if s3 else 1.0
		var vq: Vector2 = Vector2(dx2, dz2) / float(ll) * minf(sp, ll * 6) if ll > .1 and sp > 0 else Vector2()
		var va: Vector2 = Vector2(k.vx, k.vz).move_toward(vq, dt * 46.0)   # v392: arranca y frena en una décima (antes pasaba de 0 a 6 m/s en un cuadro)
		k.vx = va.x; k.vz = va.y
		movePlayer(k, dt)
	if not k.distrib and not (k.dive > 0) and not (k.smother > 0) and not (k.backT > 0):
		var want = atan2(ball.x - k.x, ball.z - k.z); var df: float = want - k.face
		while df > PI: df -= PI * 2
		while df < -PI: df += PI * 2
		k.face += df * minf(1, dt * 10)
	if k.pcd <= 0 and free and not pred and not k.clearing and not (k.clearT > 0) and d2(k, ball) < 1.15 and ball.y < 1.9 and hs < 14 and not ball.super: catchBall(k); return
	if absf(ball.x - gx) > 9: ball.tried[k.team] = false
func gkKind(y: float, s: float, G_: Dictionary) -> String:
	var c: bool = s < G_.catchV and not ball.super   # v383: los tiros normales los atrapa; puño, pie o manotazo solo en los fuertes
	if y < .6: return "recoge" if c else "pie"
	if y < 1.9: return "pecho" if c else "puno"
	return "alta" if c else "slap"
const GK_REB := {"puno": {"e": .32, "push": 7.0, "up": .45, "lat": .25, "fw": 1.0}, "pie": {"e": .22, "push": 2.2, "up": .12, "lat": .7, "fw": 1.0}, "slap": {"e": .3, "push": 4.5, "up": 1.1, "lat": .35, "fw": .45},
	"desvio": {"e": .38, "push": 3.2, "up": .3, "lat": 1.0, "fw": .35}, "punta": {"e": .3, "push": 2.5, "up": .25, "lat": 1.1, "fw": .2}, "cuerpo": {"e": .28, "push": 1.8, "up": .2, "lat": .35, "fw": 1.0}, "travesano": {"e": .3, "push": 4.5, "up": 1.4, "lat": .2, "fw": .15}, "rechazo": {"e": .18, "push": 1.0, "up": .3, "lat": .3, "fw": 1.0}}
func gkRebound(k, kind: String, cz = null) -> void:
	var d = dirOf(k.team); var P: Dictionary = GK_REB.get(kind, GK_REB["desvio"])
	var side = sgn((cz if cz != null else ball.z) - k.z); if side == 0: side = sgn(ball.z)
	if side == 0: side = 1.0
	var out = sgn(ball.z); if out == 0: out = side
	var lat = out if (kind == "desvio" or kind == "punta" or kind == "travesano") else side
	var n = Vector3(d * P.fw, P.up, lat * P.lat).normalized()
	var v = Vector3(ball.vx, ball.vy, ball.vz); var r = v - 2 * v.dot(n) * n
	r = r * P.e + n * P.push
	if r.x * d < 1.2: r.x = d * maxf(1.2, absf(r.x) * .5)
	r.y = maxf(r.y, .6 if kind == "pie" or kind == "cuerpo" else 1.2)
	var sp = r.length(); var mx = 20.0 if kind == "puno" else 16.0
	if sp > mx: r *= mx / sp
	ball.vx = r.x; ball.vy = r.y; ball.vz = r.z
func resolveSave(k, G_: Dictionary) -> void:
	var d = dirOf(k.team); var gx = -d * L
	var line = crossAt(gx)
	if line and (absf(line.z) > GW + .25 or line.y > GH + .2):
		if k.plan == "estirada" or k.dive > 0: _gkCae(k, 0.0)
		return
	var px: float = k.x + d * gkFr(k); var cx = crossAt(px); var cz: float = cx.z if cx and cx.t < .12 else ball.z; var cy: float = cx.y if cx and cx.t < .12 else ball.y
	var toca := func():   # v383: el balón queda justo en el punto donde están las manos
		ball.x = px; ball.y = maxf(BR, cy); ball.z = cz; k.hitX = px; k.hitY = ball.y; k.hitZ = cz; k.hitV = Vector3(ball.vx, ball.vy, ball.vz).length(); hitstop = maxf(hitstop, .09 if k.hitV >= GK_UNA else .05); shakeAmt = maxf(shakeAmt, .35 if k.hitV >= GK_UNA else 0.0)
	var dz = absf(cz - k.z); var y = cy; var s = Vector3(ball.vx, ball.vy, ball.vz).length()
	var diving: bool = k.plan == "estirada" or k.dive > 0; var down: bool = k.down > 0; var volando: bool = down or (diving and k.lance in ["vuelo", "corto", "piso"])
	var una := func() -> bool:   # súper tiro parado en seco con una mano y se la queda
		if not diving or down or y < .9 or shield[k.team] > 0: return false
		toca.call(); k.saveKind = "una"; k.saveT = .8; fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.4); ball.super = false; ball.lastTeam = k.team; catchBall(k); popText("¡ATAJADÓN!", k.x, 2.8, k.z, "#ffcc33", 26); bigSave(); return true
	var lat = 0.0; var body = false
	if down: lat = .55; body = dz < .55 and y < .7
	else:
		var top: float = G_.diveTop if diving else (G_.top + .25 if k.highT > 0 else G_.top)
		lat = G_.mano if diving else G_.arm
		if y > top: lat -= (y - top) * 2.5
		if y > 1.9 and not diving: lat -= (y - 1.9) * .4
		if y < .45 and not diving and dz > .7: lat -= .25
		body = dz < G_.body and y < 1.95 and y > .15
		if k.smother > 0 and y < 1.1: body = body or dz < 1.25
	if shield[k.team] > 0:
		lat = 99; body = true
		if not (k._shs > Time.get_ticks_msec()): k._shs = Time.get_ticks_msec() + 700; psfx("escudo_bloquea"); vx("shield_hit", [k.team, ball.z, maxf(.4, ball.y)])
	var margin = lat - dz   # v383: sin suerte: si la mano llega, la ataja
	var out = sgn(ball.z); if out == 0: out = -1.0 if randf() < .5 else 1.0
	var sz = sgn(ball.z - k.z); var sz1 = sz if sz else 1.0
	var settle = func():
		if diving and not down: _gkCae(k, 0.0)
	if ball.super and (k.qteRes == "ok" or k.qteRes == "half") and shield[k.team] <= 0:
		var r = k.qteRes; k.qteRes = null
		if r == "ok" and margin > -2.5:
			if una.call(): return
			toca.call()
			if not diving and not down and dz > .7: k.dive = .55; k.diveDir = sz1
			_gkGolpazo(k, volando, dz, y)
			ball.vx = -ball.vx * .25; ball.vz = sz1 * rand(6, 10); ball.vy = rand(3, 6); ball.super = false; ball.lastTeam = k.team; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6; k.saveKind = "desvio"; k.saveT = .7
			fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.4); popText("¡ATAJADÓN!", k.x, 2.8, k.z, "#ffcc33", 26); sfx("catch"); bigSave(); return
		if r == "half" and margin > -1.2:
			if not diving and not down and dz > .7: k.dive = .55; k.diveDir = sz if sz else out; k.diveH = y
			toca.call()
			_gkGolpazo(k, volando, dz, y)
			ball.vx = -ball.vx * rand(.15, .25); ball.vz = out * rand(5, 9); ball.vy = rand(2, 5); ball.super = false
			ball.lastTeam = k.team; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6; k.saveKind = "desvio"; k.saveT = .7; fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.4); popText("¡La desvió!", k.x, 2.7, k.z, "#fff", 20); sfx("punch"); bigSave(); return
	if not body and margin < 0:
		if margin > -.3: popText("¡Por poquito!", k.x, 2.6, k.z, "#ffd6a0")
		k.saveKind = "fallo"; k.saveT = .7; k.saveY = y; k.saveZ = cz - k.z
		if not diving and not down and not (k.stun > 0) and not (k.frozen > 0) and not (k.rooted > 0):
			k.dive = .6; var s4 = sgn(cz - k.z); k.diveDir = s4 if s4 else out; k.diveH = y; k.pcd = maxf(or0(k.pcd), 1); k.hitX = px; k.hitY = maxf(BR, y); k.hitZ = cz; _gkCae(k, 0.0)
		settle.call(); return
	if ball.super and k.qteRes == "ok":
		k.qteRes = null; toca.call()
		_gkGolpazo(k, volando, dz, y)
		k.saveKind = "desvio"; k.saveT = .7
		ball.vx = -ball.vx * .25; ball.vz = sz1 * rand(6, 10); ball.vy = rand(3, 6); ball.super = false; ball.lastTeam = k.team; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6
		fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.4); popText("¡ATAJADÓN!", k.x, 2.8, k.z, "#ffcc33", 26); sfx("catch"); bigSave(); return
	if ball.super and shield[k.team] <= 0:
		toca.call()   # v383: ya no lo "noquea" (eso le cortaba la animación): lo empuja y cae completo
		if diving or down: _gkCae(k, 5.0)
		else: k.vx = -d * 6.0
		if not body and (margin < 0 or (diving and or0(k.needT) > G_.superZ)):
			_gkGolpazo(k, volando, dz, y); k.saveKind = "vencido"; k.saveT = .7; popText("¡Lo atravesó!", k.x, 2.7, k.z, "#ffcc33"); fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.2); ball.vx *= .85; return
		if or0(k.needT) <= G_.superZ * GK_TUMBA and una.call(): return   # v394: antes .85
		_gkGolpazo(k, volando, dz, y)
		ball.vx = -ball.vx * rand(.2, .3); ball.vz = out * rand(5, 9); ball.vy = rand(3, 6); ball.super = false
		ball.lastTeam = k.team; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6; k.saveKind = "desvio"; k.saveT = .7
		fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.4); popText("¡ATAJADÓN!", k.x, 2.8, k.z, "#ffcc33", 26); sfx("catch"); sfx("hit"); bigSave(); return
	var big: bool = margin < .25 or s > 27
	if not diving and not down:
		var pk: String = k.prepKind if (k._prepd and k.prepKind) else gkKind(y, s, G_)
		if pk == "puno" or pk == "pie" or pk == "slap":
			toca.call()
			gkRebound(k, pk, cz); k.saveKind = pk; k.saveT = .7; k.saveY = y; k.saveZ = cz - k.z; k.blockT = maxf(or0(k.blockT), .45); k.catchY = y
			popText("¡De puño!" if pk == "puno" else ("¡Con el pie!" if pk == "pie" else "¡Manotazo!"), k.x, 2.7, k.z, "#fff", 20 if big else 17)
			ball.lastTeam = k.team; ball.super = false; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6; sfx("catch" if pk == "pie" else "punch")
			fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.2 if big else 2.0)
			if big: bigSave()
			return
	if s < G_.catchV + (5 if body else 0) and not down:   # v383: si llega, la abraza
		toca.call(); fb("impacto", Vector3(ball.x, ball.y, ball.z), 2.2 if big else (1.5 if s > 22.0 else 1.0))
		k.saveKind = "alta" if y > 1.65 else ("baja" if y < .75 else ("pecho" if dz < .6 else "lado")); k.saveT = .8
		catchBall(k); popText("¡ATAJADÓN!" if big else ("¡Atajada!" if randf() < .5 else "¡A las manos!"), k.x, 2.7, k.z, "#fff", 22 if big else 16)
		if big: bigSave()
		return
	toca.call()
	if y > GH - .7 and margin < .3: gkRebound(k, "travesano", cz); k.saveKind = "travesano"; popText("¡Por arriba del travesaño!", k.x, 2.8, k.z, "#fff", 18)
	elif y < .5 and not diving and dz < .9: gkRebound(k, "pie", cz); k.saveKind = "pie"; popText("¡Con el pie!", k.x, 2.6, k.z, "#fff", 17)
	elif down or (body and not diving): gkRebound(k, "cuerpo", cz); k.saveKind = "cuerpo"; popText("¡Achique!" if k.smother > 0 else "¡Con el cuerpo!", k.x, 2.6, k.z, "#fff", 18)
	elif margin < .14: gkRebound(k, "punta", cz); k.saveKind = "punta"; popText("¡Con la punta!", k.x, 2.7, k.z, "#fff", 20)
	else: gkRebound(k, "desvio", cz); k.saveKind = "desvio"; popText("¡ATAJADÓN!" if big else "¡Qué mano!", k.x, 2.7, k.z, "#fff", 20 if big else 16)
	k.saveT = .7; k.saveY = y; k.saveZ = cz - k.z
	if not diving and not down: k.blockT = maxf(or0(k.blockT), .45); k.catchY = y
	ball.lastTeam = k.team; ball.super = false; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .6; settle.call()
	sfx("punch" if k.saveKind == "travesano" or k.saveKind == "punta" or k.saveKind == "desvio" else "catch"); fb("impacto", Vector3(ball.x, ball.y, ball.z), 3.2 if big else 2.0)
	if big: bigSave()
# v386: hacia dónde despejar: el hueco más libre de rivales, hacia afuera y si se puede donde hay un compañero
func _gkRumbo(k) -> float:
	var d = dirOf(k.team); var f0: float = PI / 2 if d > 0 else -PI / 2; var best := f0; var bs := -1e9
	for i in range(-5, 6):
		var a := f0 + i * .22; var dx := sin(a); var dz := cos(a); var sc := 0.0; var libre := 1.2
		for o in players:
			if o.gk: continue
			var ox: float = o.x - ball.x; var oz: float = o.z - ball.z; var l := hypot(ox, oz)
			if l > 18 or l < .1: continue
			var an := absf(wrapf(atan2(ox, oz) - a, -PI, PI))
			if o.team != k.team: libre = minf(libre, an + l * .02)
			elif an < .35: sc += .35
		sc += libre * 1.6 - absf(i) * .06 + (.25 if dz * ball.z > 0 else 0.0) - absf(wrapf(a - k.face, -PI, PI)) * .18
		if sc > bs: bs = sc; best = a
	return best
# balón suelto en su área: si el rival ya casi llega y lo tiene de frente, lo despeja; si no, se avienta y lo tapa
func _gkSuelto(k, od: float) -> bool:
	if ball.y > 1.25 or k.tapCD > 0 or k.clearT > 0 or k.tapT > 0: return false
	var dist: float = d2(k, ball); var A := _gkRumbo(k); var chueco := absf(wrapf(atan2(ball.x - k.x, ball.z - k.z) - A, -PI, PI))
	if od < 2.8 and dist < 2.4 and chueco < 1.65: k.clearT = .38; k.clearA = A; k.clearing = true; k.tapCD = .8; return true
	if od < 5.0 and dist < 4.2 and dist > .7: _gkTapa(k); return true
	return false
func _gkTapa(k) -> void:
	var tt := clampf_((d2(k, ball) - 1.3) / 8.5, .24, .5); k.tapT = tt; k.tapCD = 1.4; k.dive = tt + .35; k.plan = "tapa"; k.down = 0; k.hitX = ball.x + ball.vx * tt; k.hitY = BR; k.hitZ = ball.z + ball.vz * tt; k.hitT = tt; k.clearing = false; k.alert = false
func _gkTapando(k, dt: float) -> void:
	k.tapT -= dt; var px: float = ball.x + ball.vx * maxf(k.tapT, 0.0) * .9; var pz: float = ball.z + ball.vz * maxf(k.tapT, 0.0) * .9; var dx: float = px - k.x; var dz: float = pz - k.z; var l := maxf(hypot(dx, dz), .01)
	if k.tapT > .06: k.face = atan2(dx, dz)
	k.hitX = px; k.hitY = maxf(BR, minf(ball.y, .8)); k.hitZ = pz; k.hitT = maxf(k.tapT, 0.0); var v := clampf_((l - 1.25) / maxf(k.tapT, .04), 0.0, 10.0); k.vx = dx / l * v; k.vz = dz / l * v; movePlayer(k, dt)
	if k.tapT > 0: return
	k.vx = 0.0; k.vz = 0.0; k.tapT = 0; k.saveT = .8; var o = ball.owner
	if not ball.gk and d2(k, ball) < 2.3 and ball.y < 1.4 and (not o or o.team != k.team) and not (o and o.star > 0):
		if o: release(o); o.kickT = 0
		k.saveKind = "tapa"; ball.super = false; ball.lastTeam = k.team; k.hitX = ball.x; k.hitY = maxf(BR, ball.y); k.hitZ = ball.z; hitstop = maxf(hitstop, .05); catchBall(k); popText("¡La tapó!", k.x, 2.6, k.z, "#fff", 18)
	else: k.saveKind = "fallo"; k.down = 1.1; k.downE = 0.0
	k.plan = null; k.suelo = 0
func gkClear(k) -> void:
	var ca: float = k.clearA; var sp = rand(20, 24)
	ball.vx = sin(ca) * sp; ball.vz = cos(ca) * sp; ball.vy = rand(7.0, 9.0); ball.y = maxf(ball.y, .5); ball.owner = null; ball.gk = null; ball.passTo = null; ball.cross = false; ball.super = false; k.hitX = ball.x; k.hitY = ball.y; k.hitZ = ball.z; hitstop = maxf(hitstop, .05)
	ball.lastTeam = k.team; ball.tried = [false, false]; ball.tried[k.team] = true; k.pcd = .8; k.saveKind = "despeje"; k.saveT = .5; popText("¡Despeje!", k.x, 2.7, k.z, "#fff", 18); sfx("kick")
	fb("impacto", Vector3(ball.x, ball.y, ball.z), 2.2)
# v389: con el balón en las manos el portero camina o trota dentro de su área: lo lleva la palanca (o la CPU, a donde tenga mejor saque)
const GK_AREA := Vector2(8.3, 7.9)   # hasta la línea del área grande, sin pisarla
const GK_PASEO := 6.0   # segundos que puede traerla antes de sacar solo
func gkManejando(t) -> bool: return ball.gk != null and ball.gk.team == t and humanTeam(t)
func gkManeja(k, dt: float) -> void:
	var d: float = dirOf(k.team); var gx: float = -d * L; var q := Vector2.ZERO
	if humanTeam(k.team):
		var J := joyFor(k.team); var m := minf(1.0, hypot(J.x, J.y))
		if m > .2: q = Vector2(-J.y, J.x).normalized() * lerpf(1.8, 4.9, smoothstep(.2, .95, m))
	else:
		if not (k.paseo is Vector2):
			var tg = gkTargets(k, null); var o = nearestOpp(k); var z0: float = clampf_((tg.z if tg else 0.0) * .55, -6.0, 6.0)
			if o and hypot(o.x - k.x, o.z - z0) < 6.0: z0 = clampf_(k.z - sgn(o.z - k.z) * 3.5, -6.0, 6.0)
			k.paseo = Vector2(gx + d * rand(4.5, 7.0), z0)
		var e: Vector2 = k.paseo - Vector2(k.x, k.z); q = e.normalized() * minf(4.4, e.length() * 3.0) if e.length() > .25 else Vector2.ZERO
	# en la orilla del área frena y se desliza por la línea, no se atora
	var ade: float = (k.x - gx) * d; var vade: float = q.x * d
	if vade > 0: vade *= clampf_((GK_AREA.x - ade) / .7, 0, 1)
	elif vade < 0: vade *= clampf_((ade - 1.0) / .7, 0, 1)
	if ade > GK_AREA.x + .3: vade = -3.0   # la atrapó afuera: se regresa a su área
	q.x = vade * d
	if q.y * k.z > 0: q.y *= clampf_((GK_AREA.y - absf(k.z)) / .7, 0, 1)
	var v := Vector2(k.vx, k.vz).move_toward(q, dt * (15.0 if q.length() > .1 else 19.0)); k.vx = v.x; k.vz = v.y; movePlayer(k, dt)
	if v.length() > .7: k.face = rotate_toward(k.face, atan2(v.x, v.y), dt * 9.0)
	else:
		k.miraT = or0(k.miraT) - dt
		if k.miraT <= 0: k.miraT = .35; k.target = gkTargets(k, null)
		var tm = k.target; _gkVoltea(k, atan2(tm.x - k.x, tm.z - k.z) if tm else (PI / 2 if d > 0 else -PI / 2), dt * 5.0, 1.2)
# por abajo si el camino está limpio y queda cerca; por arriba si hay un rival enmedio o está lejos
func gkLibre(k):   # el compañero que mejor le queda: primero al que le puede llegar por abajo
	var best = null; var bs := -1e9
	for m in fieldOf(k.team):
		if m.stun > 0: continue
		var o = nearestOpp(m); var sc: float = (-4.0 if d2(k, m) < 5.0 else 0.0) + minf(7.0, d2(m, o) if o else 7.0) - d2(k, m) * .10 + (3.0 if gkComo(k, m) == "corto" else 0.0)
		if sc > bs: bs = sc; best = m
	return best
func gkComo(k, tg) -> String:
	if not tg: return "mano"
	var a := Vector2(k.x, k.z); var b := Vector2(tg.x, tg.z); var l := a.distance_to(b)
	if l > 15.0: return "mano"
	var vel := clampf_(l * 1.2 + 8, 10, 22)
	for e in players:   # ¿algún rival alcanza a meterse antes de que pase el balón?
		if e.team == k.team or e.gk or e.stun > 0: continue
		var c := Vector2(e.x, e.z); var u: float = clampf_((c - a).dot(b - a) / maxf(l * l, .01), 0, 1)
		if u > .06 and c.distance_to(a + (b - a) * u) < 1.4 + u * l / vel * 6.6: return "mano"
	return "corto"
# mientras el portero la trae: los suyos se abren a pedirla (dos por las bandas, uno al centro, uno arriba) y los rivales los marcan sin meterse al área
func gkApoyo(p) -> Vector2:
	var k = ball.gk; var d: float = dirOf(k.team); var gx: float = -d * L; var F: Array = sort_by(fieldOf(k.team), func(m): return m.z)
	var ka: float = (k.x - gx) * d; var x1 := maxf(12.5, ka + 7.0); var x2 := maxf(17.5, ka + 11.0)   # guardan distancia si el portero sale a la orilla
	var lug := func(i: int) -> Vector2:
		if i == 0: return Vector2(x1, -9.0)
		if i == F.size() - 1: return Vector2(x1, 9.0)
		return Vector2(x2, clampf_(k.z * .5, -3.0, 3.0)) if i == 1 else Vector2(25.0, -clampf_(k.z * .5, -4.0, 4.0))
	if p.team == k.team:
		var q: Vector2 = lug.call(maxi(0, F.find(p))); var o = nearestOpp(p)
		if o and d2(p, o) < 3.4: q += Vector2((p.x - o.x) * d, p.z - o.z).normalized() * 2.2   # se le quita de encima al que lo marca
		return Vector2(gx + d * clampf_(q.x, maxf(10.8, ka + 5.5), 30.0), clampf_(q.y, -HW + 2.5, HW - 2.5))
	var R: Array = sort_by(fieldOf(p.team), func(m): return m.z); var i2 := clampi(R.find(p), 0, F.size() - 1); var m2 = F[i2]
	return Vector2(gx + d * maxf((m2.x - gx) * d + 3.2, 13.0), m2.z * .86)
func catchBall(k) -> void:
	k.catchY = ball.y
	if ball.y > 1.75 and k.dive <= 0: k.highT = .45
	elif k.dive <= 0: k.blockT = .5
	ball.gk = k; ball.owner = null; ball.deGk = 0; k.paseo = null; k.hold = GK_PASEO if humanTeam(k.team) else rand(.9, 1.6)
	if not (k.dive > 0) and k.plan != "estirada" and k.hitV > 22: k.vx = -dirOf(k.team) * minf(k.hitV, 50) * .1; k.hitV = 0   # v385: de pie, el golpe lo recorre para atrás
	if k.dive > 0 or k.plan == "estirada": k.sueloT = GK_SUELO.get(k.lance, 1.55) if k.plan == "estirada" else 1.55
	k.distrib = null; ball.super = false; ball.passTo = null; ball.cross = false; ball.vx = 0.0; ball.vy = 0.0; ball.vz = 0.0; sfx("catch")
func gkTargets(k, dir):
	var mates = fieldOf(k.team).filter(func(m): return m.stun <= 0); var best = null; var bs = -1e9
	for m in mates:
		var o = nearestOpp(m); var fr: float = minf(9, d2(m, o)) if o else 9.0; var dist = d2(k, m); var s = fr - dist * .06
		if dir:
			var dx: float = m.x - k.x; var dz: float = m.z - k.z; var l = hypot(dx, dz); if l == 0: l = 1
			s += (dx * dir.x + dz * dir.z) / l * 6
		if k.gk and dist < 5.0: s -= 4.0
		if s > bs: bs = s; best = m
	return best
func keeperDistribute(k, type = null, dir = null) -> void:
	if k.distrib or k.sueloT > 0: return   # v384: primero se levanta
	var d = dirOf(k.team)
	if not type:
		var t = gkLibre(k); dir = {"x": (t.x - k.x) / maxf(d2(k, t), .1), "z": (t.z - k.z) / maxf(d2(k, t), .1)} if t and not dir else dir; type = gkComo(k, t) if t and d2(k, t) < 24 else "largo"
	var lejos: bool = type == "largo"   # v385: siempre saca con la mano (regla del juego); el largo busca al más adelantado
	if lejos: type = "mano"
	var tq = null if lejos else gkTargets(k, dir)
	if type == "auto": type = gkComo(k, tq)
	k.distrib = {"type": type, "t": 0.0, "dir": dir, "target": tq, "alto": type == "mano" and tq != null and d2(k, tq) < 15.0}
	if not k.distrib.target:
		var far = null; var fx_ = -1e9
		for m in fieldOf(k.team):
			var v: float = m.x * d
			if v > fx_: fx_ = v; far = m
		k.distrib.target = far

# la posición de la mano la da el dibujo (huesos); sin dibujo se usa la posición aproximada
func handPos(k, which: String):
	if fx and fx.has_method("hand_pos"): return fx.hand_pos(k, which)
	return null
func ballToHands(k, which: String) -> bool:
	var h = handPos(k, which)
	if not h: return false
	ball.x = h.x; ball.y = maxf(BR, h.y); ball.z = h.z; ball.vx = 0.0; ball.vy = 0.0; ball.vz = 0.0; return true
# v386: a dónde queda el compañero cuando le llegue el balón; el cuerpo voltea hacia allá mientras se acomoda y el balón sale justo por ahí
func _gkMeta(k, s) -> Vector2:
	var tg = s.target
	if not tg: return Vector2(k.x + dirOf(k.team) * 12.0, k.z)
	var tt: float = clampf_(d2(k, tg) / 15.0, .80, 1.05) if s.get("alto") else clampf_(d2(k, tg) / 19.0, .35, .9); var ex := 0.0; var ez := 0.0
	if s.get("alto"):   # la bombeada cae al lado contrario del que lo marca
		var o = nearestOpp(tg)
		if o and d2(tg, o) < 6.0: var w := maxf(d2(tg, o), .3); ex = (tg.x - o.x) / w * 1.7; ez = (tg.z - o.z) / w * 1.7
	return Vector2(clampf_(tg.x + tg.vx * tt * .8 + ex, -L + 1.0, L - 1.0), clampf_(tg.z + tg.vz * tt * .8 + ez, -HW + 1.0, HW - 1.0))
func _gkVoltea(k, want: float, vel: float, tope: float) -> void:
	var f0: float = PI / 2 if dirOf(k.team) > 0 else -PI / 2; k.face = rotate_toward(k.face, f0 + clampf_(wrapf(want - f0, -PI, PI), -tope, tope), vel)
func gkSequence(k, dt: float) -> bool:
	var s = k.distrib
	if not s: return false
	s.t += dt; var d = dirOf(k.team); var gm := _gkMeta(k, s); _gkVoltea(k, atan2(gm.x - k.x, gm.y - k.z), dt * 11.0, 1.9); var hx = sin(k.face); var hz = cos(k.face); var tg = s.target
	if s.type == "mano":
		k.throwT = s.t
		if not ballToHands(k, "r"): ball.x = k.x - hx * .2; ball.z = k.z - hz * .2; ball.y = 1.05 + minf(1, s.t / .35) * 1.3
		if s.t >= .54:
			var tx: float = gm.x; var tz: float = gm.y
			release(k); k.kickT = 0; var dx: float = tx - ball.x; var dz: float = tz - ball.z; var l = hypot(dx, dz); if l == 0: l = 1
			var ft = clampf_(l / 15, .80, 1.05) if s.get("alto") else clampf_(l / 19, .35, .9)   # con un rival enmedio la bombea por encima
			ball.vx = dx / ft; ball.vz = dz / ft; ball.vy = (1 - ball.y) / ft + .5 * GRAV * ft; ball.passTo = tg
			if tg: setCtrl(k.team, tg)
			sfx("pass"); k.distrib = null; k.throwT = -1; ball.deGk = T; k.prisaT = 2.2; ball.tried[k.team] = true; k.pcd = 1.2
		return true
	if s.type == "largo":
		if s.t < .45:
			if not ballToHands(k, "mid"): ball.x = k.x + hx * .6; ball.z = k.z + hz * .6; ball.y = 1.05 + sin(s.t / .45 * PI) * .5
			return true
		var tx2: float = tg.x + d * 4 if tg else k.x + d * 30; var tz2: float = tg.z if tg else rand(-6, 6)
		release(k); k.kickPow = 1; ball.y = .7; var dx2: float = tx2 - ball.x; var dz2: float = tz2 - ball.z; var l2 = hypot(dx2, dz2); if l2 == 0: l2 = 1
		var ft2 = clampf_(l2 / 24, .9, 1.4)
		ball.vx = dx2 / ft2; ball.vz = dz2 / ft2; ball.vy = (1 - ball.y) / ft2 + .5 * GRAV * ft2; ball.passTo = null; ball.cross = false; sfx("kick"); fb("impacto", Vector3(ball.x, .8, ball.z), 1.6)
		if tg: setCtrl(k.team, tg)
		k.distrib = null; ball.tried[k.team] = true; k.pcd = 1.2; return true
	if s.type == "corto":
		k.crouchT = s.t / .3 if s.t < .3 else maxf(0, 1 - (s.t - .3) / .3)
		if not (s.t < .46 and ballToHands(k, "r")): ball.x = k.x + hx * .75; ball.z = k.z + hz * .75; ball.y = maxf(BR, 1.05 - s.t / .3 * (1.05 - BR))
		if s.t >= .46:
			var tx3: float = gm.x; var tz3: float = gm.y
			release(k); ball.y = BR; var dx3: float = tx3 - ball.x; var dz3: float = tz3 - ball.z; var l3 = hypot(dx3, dz3); if l3 == 0: l3 = 1
			var sp = clampf_(l3 * 1.2 + 8, 10, 22)
			ball.vx = dx3 / l3 * sp; ball.vz = dz3 / l3 * sp; ball.vy = .6; ball.passTo = tg
			if tg: setCtrl(k.team, tg)
			sfx("pass"); k.distrib = null; k.crouchT = 0; ball.deGk = T; k.prisaT = 2.2; ball.tried[k.team] = true; k.pcd = 1.2
		return true
	return false

# ================== JUGADORES ==================
func nearestOpp(p):
	var b = null; var bd = 1e9
	for e in players:
		if e.team == p.team or e.gk: continue
		var d = d2(p, e)
		if d < bd: bd = d; b = e
	return b
const CHAR_SCALE := 1.12
func knock(o, dx: float, dz: float, power: float, stun: float) -> bool:
	if o.star > 0: return false
	o.velB = hypot(o.vx, o.vz); o.velBx = o.vx; o.velBz = o.vz; o.tumb = 0; power *= o.knockRes if o.knockRes else 1.0; o.vx = dx * power; o.vz = dz * power; o.stun = maxf(o.stun, stun); o.act = null; o.recover = 0
	if ball.gk == o: ball.gk = null; ball.vx = rand(-5, 5); ball.vz = rand(-5, 5); ball.vy = 4.0; ball.tried = [true, true]
	loseBall(o, dx, dz); return true
# v348: embestida: sale recto y rasante, cae de frente, se arrastra frenando poco a poco y se queda rendido antes de pararse
# v349: el avance de cada caída sale de la física (anims/caidas/avance.json); el juego solo lo sigue, así el cuerpo no patina
static var _avance := {}
static func avance_de(id: String, tipo: String) -> Array:
	if _avance.is_empty(): _avance = JSON.parse_string(FileAccess.get_file_as_string("res://anims/caidas/avance.json"))
	var A: Dictionary = _avance.get(id, _avance["campeon"]); return A.get(tipo, A["frente"])
static func _todas(id: String) -> Dictionary: avance_de(id, "frente"); return _avance.get(id, _avance["campeon"])
const TUM_LEV := 1.0   # v353: cada levantada ya trae su propio tiempo (chicos rápido, grandes lento)
func _tumbo_mueve(p, dt: float) -> void:
	var C: Dictionary = p.tumC; var Z: Array = C.z; var t0: float = p.tumT; p.tumT += dt; var a := [0.0, 0.0]; var i := 0
	for t in [t0, p.tumT]:
		var u := minf(t * 30.0, Z.size() - 1.001); a[i] = lerpf(Z[int(u)], Z[int(u) + 1], u - int(u)); i += 1
	var v: float = (a[1] - a[0]) / maxf(dt, .0001) * p.tumK; p.vx = sin(p.tumF) * v; p.vz = cos(p.tumF) * v
	if not (p.tumL > 0) and p.stun <= float(C.lev) / TUM_LEV:   # empieza a levantarse: el frente del titán pasa a ser hacia donde quedó
		p.tumL = .0001; p.face += float(C.giro) * (-1.0 if p.tumM == 1 else 1.0)
	elif not (p.tumL > 0): p.face = rotate_toward(p.face, p.tumA, dt * 26.0)
	if p.tumL > 0:   # v353: da el paso de verdad mientras se para (el pie plantado no patina)
		var u0: float = p.tumL / float(C.lev); p.tumL += dt; var u1: float = p.tumL / float(C.lev); var av: float = (smoothstep(.40, .92, u1) - smoothstep(.40, .92, u0)) * float(C.get("dz", 0.0)) / maxf(dt, .0001)
		p.vx = sin(p.face) * av; p.vz = cos(p.face) * av
	p.flyY = maxf(0.0, or0(p.tumH) * (1.0 - pow(minf(1.0, p.tumT / maxf(.05, float(C.ta))), 2.0)))   # venía de más alto: baja hasta el vuelo de la animación
	if String(p.tumQ).begins_with("muro") or p.tumQ == "trapo" or p.tumQ == "tabla" or String(p.tumQ).begins_with("alto") or p.tumQ == "aplasta" or p.tumT > float(C.ta) * .78: return   # si ya va acostado, solo se desliza hasta el muro
	# v350: si va volando y topa con el muro, se estampa
	var lx := L - .45; var lz := HW - .5; var dx := sin(p.tumF); var dz := cos(p.tumF)
	var al_muro: bool = absf(dz) * v > 4.0 and (lz - absf(p.z)) < .95 and dz * p.z > 0
	var al_fondo: bool = absf(dx) * v > 4.0 and (lx - absf(p.x)) < .95 and dx * p.x > 0 and absf(p.z) > GW + .6
	if not al_muro and not al_fondo: return
	var n := Vector2(0, sgn(p.z)) if al_muro else Vector2(sgn(p.x), 0); var haM := atan2(n.x, n.y)
	_tumba(p, haM, "muro" if cos(p.face - haM) > 0 else "muroe", float(p.tumb) - 1.0)
	hitstop = maxf(hitstop, .05); shakeAmt = maxf(shakeAmt, .55); _fx("estampa", [n.x * (L if al_fondo else 0.0) + (p.x if al_muro else 0.0), n.y * HW + (p.z if al_fondo else 0.0), n.x, n.y])
	sfx("hit")
var tumbos := 0
var tipos_c := {}   # cuántas de cada una (para revisar)
# hacia dónde sale (ang) y qué caída es; acomoda al titán para que la animación salga en esa dirección
func _tumba(o, ang: float, tipo: String, pw: float) -> void:
	var de_el: Dictionary = {} if not o.card else _todas(o.card.id); if not de_el.has(tipo): tipo = "frente"   # si a un titán le falta esa caída
	var A := avance_de(o.card.id if o.card else "", tipo); tumbos += 1; tipos_c[tipo] = int(tipos_c.get(tipo, 0)) + 1
	var alto: float = or0(o.flyY)   # v351: si le pegan en el aire (atropellado) o lo suelta el tornado, sigue desde esa altura
	if or0(o.tumb) > 0 and o.tumT > .1 and o.tumT < float(o.tumC.ta): alto += 1.3 if o.tumQ in ["bomba", "bombae", "alto", "altoe"] else .7
	o.tumH = maxf(0.0, alto - (5.4 if tipo == "trapo" else 0.0)); o.spinT = 0.0; o.slip = 0.0
	o.tumQ = tipo; o.tumV = randi() % A.size(); o.tumM = randi() % 2; o.tumC = A[o.tumV]; o.tumT = 0.0; o.tumL = 0; o.tumb = 1.0 + pw; o.tumN = or0(o.tumN) + 1; o.tumF = ang; o.aireLibre = 0
	if tipo == "lado":
		o.tumM = 0 if sin(ang - o.face) > 0 else 1; o.tumA = ang - (PI / 2 if o.tumM == 0 else -PI / 2)   # base: sale hacia su izquierda
	elif tipo in ["espalda", "senton", "muroe", "bombae", "puno", "panza", "rebotee", "rueda", "altoe"]: o.tumA = ang + PI
	else: o.tumA = ang
	o.flyVy = 0.0; o.flyY = o.tumH; o.flyTier = 1 if pw > .75 else 0
	if tipo in ["rebote", "rebotee", "alto", "altoe"]:   # v354: vuelos largos: si no caben antes del muro, salen más cortos (el rasante muy pegado sí se estampa)
		var q0 := _al_muro(o, ang); var zf: float = absf(o.tumC.z[o.tumC.z.size() - 1])
		o.tumK = minf(o.tumK, 9.6 / maxf(zf, .5))
		if q0 < zf * o.tumK and not (tipo.begins_with("rebote") and q0 < 2.6): o.tumK = maxf(.25, q0 / maxf(zf, .5))
	if tipo in ["frente", "espalda", "lado", "trompo", "puno", "panza"]:   # muro cerca: sale con más vuelo para alcanzar a estamparse
		var q := _al_muro(o, ang)
		if q < 4.2: var Z: Array = o.tumC.z; var zz: float = Z[int(float(o.tumC.ta) * .62 * 30.0)]; o.tumK = clampf(maxf(0, q - .9) / maxf(zz, .3), o.tumK, 2.1)
	var base: float = {"senton": 1.15, "rodillas": 1.5}.get(tipo, 2.4 if pw > .75 else 1.85); o.stun = maxf(base, float(o.tumC.fin) + .12 + float(o.tumC.lev) / TUM_LEV)
# v351: tumbado por un poder. K = qué tanto lo avienta (1 = como en la física)
const RAYO_TUMBA := true   # v354: se electrocuta de pie todo el tiempo y al terminar cae tieso como tabla
# cuánto hay de aquí al muro en esa dirección (99 = lejos)
func _al_muro(o, ang: float) -> float:
	var dx := sin(ang); var dz := cos(ang); var q := 99.0
	if dz * o.z > 0 and absf(dz) > .35: q = (HW - .5 - absf(o.z)) / absf(dz)
	if dx * o.x > 0 and absf(dx) > .35 and absf(o.z) > GW + .6: q = minf(q, (L - .45 - absf(o.x)) / absf(dx))
	return maxf(0.0, q)
# v354: hacia dónde sale = el golpe + lo que ya traía corriendo (un golpe de lado a uno que corre lo manda en diagonal)
func _rumbo(o, dx: float, dz: float, fuerza: float, inercia: float) -> Vector2:
	var l := hypot(dx, dz); if l < .05: dx = sin(o.face); dz = cos(o.face); l = 1.0
	return Vector2(dx / l * fuerza + or0(o.velBx) * inercia, dz / l * fuerza + or0(o.velBz) * inercia)
# v354: explosión: cerca del centro sale muy alto; en la orilla sale de lado
func explotado(o, dx: float, dz: float, cerca: float, K: float) -> void:
	var V := _rumbo(o, dx, dz, 13.0, .4); var rel := absf(wrapf(atan2(V.x, V.y) - o.face, -PI, PI))
	var kp: float = clampf(pow(1.0 / masaDe(o), .3), .85, 1.12)
	if cerca < .6: volado(o, V.x, V.y, "altoe" if rel > PI / 2 else "alto", K * kp * (.75 + .5 * cerca))
	else: volado(o, V.x, V.y, "bomba", K * kp * 1.2)
func volado(o, dx: float, dz: float, tipo: String, K := 1.0) -> void:
	var ang := atan2(dx, dz); var rel := absf(wrapf(ang - o.face, -PI, PI))
	if tipo == "bomba" and rel > PI / 2: tipo = "bombae"
	elif tipo == "panza" and rel < 1.1: tipo = "frente"
	elif tipo == "soplo": tipo = "trompo" if randf() < .4 else ("espalda" if rel > 2.2 else ("lado" if rel > .9 else "frente"))
	o.act = null; o.vx = 0.0; o.vz = 0.0; o.tumK = clampf(K, .7, 1.5); _tumba(o, ang, tipo, .8 if tipo != "resbalon" else .3); sfx("knock")
# v354: tres salidas según el golpe (al ras con rebote, girando, aplastado ahí mismo); dirección y distancia salen de las dos velocidades y los dos pesos
func embestido(o, dx: float, dz: float, pw: float, golpe := "hombro", quien = null) -> void:
	var ma: float = masaDe(quien) * (float(quien.fisMul) if quien.fisMul else 1.0) if quien != null else 1.0; var R: float = ma / masaDe(o)   # R > 1: pega uno más pesado
	var F: float = (6.0 if golpe == "barrida" else 10.5) * (1.0 + .2 * pw); var V := _rumbo(o, dx, dz, F, .95 if golpe == "barrida" else .85)
	var ang := atan2(V.x, V.y); var rel := absf(wrapf(ang - o.face, -PI, PI)); var tipo := "frente"
	o.tumK = clampf(V.length() / 12.5 * pow(R, .38) * (hypot(o.vx, o.vz) / 9.0 if golpe == "choque" else 1.0), .55, 1.4)
	if golpe == "barrida":   # le quitan los pies: se va hacia donde iba corriendo
		var hv: float = or0(o.velB); tipo = "maroma" if pw > .7 and randf() < .75 else "barrida"
		if rel > 1.75: tipo = "espalda" if R > .8 else "rueda"
		o.tumK = clampf((.75 + hv * .045) * pow(R, .2), .7, 1.25)
	elif R < .8:   # le pegan a uno más pesado: apenas sale
		if rel > 1.4: tipo = "rueda" if randf() < .65 else "senton"
		else: tipo = "rodillas" if randf() < .5 else ("lado" if rel > .7 else "frente")
		if tipo in ["rodillas", "senton", "rueda"]: o.tumK = clampf(o.tumK * 1.3, .8, 1.15)   # ya son cortas de por sí
	elif golpe == "choque" and pw < .3 and R < 1.5: tipo = ("senton" if randf() < .55 else "espalda") if rel > 1.75 else ("rodillas" if rel < .9 else "lado"); o.tumK = 1.0 if tipo in ["senton", "rodillas"] else .75
	elif R >= 1.4 and rel < 1.8 and randf() < .45: tipo = "aplasta"; o.tumK = 1.0   # un grandote lo azota ahí mismo
	elif masaDe(o) > 1.3 and randf() < .5: tipo = "rueda" if rel > 1.4 else "lado"   # los muy pesados no rebotan: ruedan
	elif masaDe(o) < 1.3 and randf() < (.8 if R >= 1.5 else (.6 if R > 1.15 else (.5 if pw > .75 else .25))): tipo = "rebotee" if rel > 1.75 else "rebote"
	elif rel > 2.2: tipo = "espalda" if randf() < .7 else "frente"   # a veces el golpe lo voltea y cae de pecho
	elif rel > .9: tipo = "lado" if randf() < .75 else "trompo"
	elif randf() < (.4 if pw > .75 else .15): tipo = "trompo"
	if golpe != "choque" and tipo in ["frente", "espalda", "lado", "trompo"]: o.tumK = maxf(o.tumK, .8)
	_tumba(o, ang, tipo, pw); sfx("knock")
# v306: empujón de hombro: el rival trastabilla (no cae) y a veces suelta el balón
func shove(p, c) -> void:
	var l = hypot(c.x - p.x, c.z - p.z); if l == 0: l = 1
	var ux: float = (c.x - p.x) / l; var uz: float = (c.z - p.z) / l
	p.tcd = .9; c.vx += ux * 3.5; c.vz += uz * 3.5; c.slip = maxf(or0(c.slip), .7); p.shoveT = .35
	sfx("hit"); burst((p.x + c.x) / 2, 1.1, (p.z + c.z) / 2, 0xfff6a0, 8, 4)
	if ball.owner == c and randf() < clampf_(.45 * p.defMul - or0(c.dodge), .15, .7):
		loseBall(c, ux, uz); ball.vx = ux * 4 + c.vx * .5; ball.vz = uz * 4 + c.vz * .5
func zapPlayer(p) -> void:
	fb("chispas", Vector3(p.x, 1.3, p.z), 3.2); p.zapcd = .8; p.stun = maxf(p.stun, 1.1); p.elecT = maxf(or0(p.elecT), p.stun); p.vx *= .2; p.vz *= .2; _fx("zap_player", [p])
	shakeAmt = maxf(shakeAmt, .5); popText("¡ZAP!", p.x, 2.5, p.z, "#8ff4ff", 20); sfx("zap"); loseBall(p, 0, 0)
func movePlayer(p, dt: float) -> void:
	var px0: float = p.x; p.x += p.vx * dt; p.z += p.vz * dt; var hit = false
	for w in walls:
		if w.up < .6: continue
		var hx: float = w.th / 2 + .45; var hz: float = w.len / 2 + .3
		if absf(p.x - w.x) < hx and absf(p.z - w.z) < hz:
			var s = sgn(px0 - w.x); if s == 0: s = 1
			p.x = w.x + s * hx; p.vx = 0.0
	if p.z > HW - .5:
		p.z = HW - .5
		if p.vz > 7: hit = true
		p.vz = -absf(p.vz) * .4
	if p.z < -HW + .5:
		p.z = -HW + .5
		if p.vz < -7: hit = true
		p.vz = absf(p.vz) * .4
	var lim = L - .45
	if p.x > lim:
		p.x = lim
		if p.vx > 7 and absf(p.z) > GW: hit = true
		p.vx = -absf(p.vx) * .4
	if p.x < -lim:
		p.x = -lim
		if p.vx < -7 and absf(p.z) > GW: hit = true
		p.vx = absf(p.vx) * .4
	var k = corner(p, .5, .4)
	if k and k.vn > 7: hit = true
	if hit and not p.gk and p.zapcd <= 0 and p.star <= 0 and (p.stun > 0 or p.act):
		zapPlayer(p)
		if p.flyY > .05: p.flyVy = maxf(or0(p.flyVy), 3.5)
		p.wallHit = .3
const TACKLE_HIT := ["toro", "vikingo", "rey", "sangre", "perro", "leon", "ciclon", "pausa", "martillo"]
const HEAVY := ["toro", "vikingo", "rey", "sangre", "gigante", "muralla", "martillo"]
func tackleVy(p, o, kind: String) -> float:
	var pw: float = or0(p.actPw); var base = 3.2 + 1.2 * pw if kind == "slide" else 4.2 + 1.4 * pw
	var eff = base * (o.knockRes if o.knockRes else 1.0) * (1.12 if p.card and HEAVY.has(p.card.id) else 1.0)
	if kind == "body" and pw > .8 and eff >= 5.6: return 8.5
	if eff >= 4.9: return 6.0
	return minf(eff, 5.2)
# v396: tras una entrada el balón sale del montón hacia alguien que lo puede jugar, no a tierra de nadie
func _sano(m) -> bool: return m.stun <= 0 and not m.act and or0(m.recover) <= .12 and or0(m.frozen) <= 0 and or0(m.rooted) <= 0
func _cruce(m) -> Vector3:   # dónde y en cuánto tiempo alcanza m al balón que va rodando
	var k := 1.05; var v: float = RUN * (m.spdMul if m.spdMul else 1.0)
	for i in 16:
		var t := i * .15; var f := (1.0 - exp(-k * t)) / k; var x: float = clampf_(ball.x + ball.vx * f, -L + .6, L - .6); var z: float = clampf_(ball.z + ball.vz * f, -HW + .6, HW - .6)
		if hypot(m.x - x, m.z - z) <= v * t + .6: return Vector3(x, z, t)
	var fx_ := 1.0 / k; return Vector3(clampf_(ball.x + ball.vx * fx_, -L + .6, L - .6), clampf_(ball.z + ball.vz * fx_, -HW + .6, HW - .6), 9.0)
func _fuga(dx: float, dz: float, quien = null, caido = null) -> void:
	var a0 := atan2(dx, dz); var mj = null; var bv := -1e9
	for m in players:   # sale hacia un titán sano y libre; casi siempre del que hizo la entrada
		if m.gk or m == quien or m == caido or not _sano(m): continue
		var mx: float = m.x + m.vx * .5 - ball.x; var mz: float = m.z + m.vz * .5 - ball.z; var l := hypot(mx, mz); var da := absf(angD(a0, atan2(mx, mz)))
		if l < 4.5 or l > 17.0 or da > 1.9: continue
		var o = nearestOpp(m); var v: float = (3.0 if quien and m.team == quien.team else 0.0) - da * 1.6 - absf(l - 9.0) * .22 + minf(d2(m, o) if o else 6.0, 6.0) * .5 + rand(0, 2.0)
		if v > bv: bv = v; mj = [mx, mz, l]
	var a := a0 + rand(-.5, .5); var sp := 12.5
	if mj: a = atan2(mj[0], mj[1]) + rand(-.16, .16); sp = clampf_(4.0 + 1.05 * mj[2], 9.0, 19.0)
	ball.vx = sin(a) * sp; ball.vz = cos(a) * sp; ball.vy = 2.6
func tackleStyle(p) -> String: return "body" if p.card and TACKLE_HIT.has(p.card.id) else "slide"
func startAct(p, type: String, dx: float, dz: float, pw = 0.0) -> void:
	var l = hypot(dx, dz); if l == 0: l = 1
	dx /= l; dz /= l; pw = clampf_(or0(pw), 0, 1)
	p.act = type; p.actPw = pw; p.actDir = {"x": dx, "z": dz}; p.hitSet = []; faceTo(p, dx, dz); p.tcd = 1.2 + .3 * pw if type == "slide" else .8 + .4 * pw
	if type == "slide":
		p.actT = .45 + .2 * pw; var v = 15 + 3 * pw; p.vx = dx * v; p.vz = dz * v; sfx("slide"); _fx("raya", [p])
	else:
		p.actT = .24 + .12 * pw; var v2 = 13.5 + 3.5 * pw; p.vx = dx * v2; p.vz = dz * v2
	if pw > .5: burst(p.x, 1, p.z, 0x7fd4ff if p.team == 0 else 0xff8a7f, 10, 5)
func tackleChargeTick(p, dt: float) -> void:
	if not (p.tChg > 0): return
	p.tChg += dt
	if p.stun > 0 or p.act or p.flyY > .05 or p.frozen > 0: p.tChg = 0; return
	p.vx *= .9; p.vz *= .9
	p._tcFx = or0(p._tcFx) - dt
	if p._tcFx <= 0: p._tcFx = .12; ringFx(p.x, p.z, .8 + 1.2 * minf(1, p.tChg / .55), 0x7fd4ff if p.team == 0 else 0xff8a7f, .18)
	if p.tChg >= .6: tackleRelease(p)
func tackleRelease(p) -> void:
	if not (p.tChg > 0): return
	var pw = clampf_((p.tChg - .14) / .42, 0, 1); p.tChg = 0; var d = simDir(p.team); startAct(p, tackleStyle(p), d.x, d.z, pw)
func simDir(t) -> Dictionary:
	var u = ctrlOf(t); var J = joyFor(t); var m = hypot(J.x, J.y)
	if m > .2: return {"x": -J.y, "z": J.x}
	return {"x": sin(u.face), "z": cos(u.face)}
func updateAct(p, dt: float) -> void:
	p.actT -= dt; var f = maxf(0, 1 - 2.2 * dt) if p.act == "slide" else 1.0; p.vx *= f; p.vz *= f
	if p.act == "slide" and randf() < .5: dust(p.x, p.z)
	for o in players:
		if o.team == p.team or p.hitSet.has(o): continue
		var aire: bool = or0(o.tumb) > 0 and o.tumT > .12 and o.tumT < float(o.tumC.ta) and not String(o.tumQ).begins_with("muro") and p.act != "slide" and not (o.tumQ in ["trapo", "bomba", "bombae", "puno", "alto", "altoe"])   # v351: atropellado: le vuelven a pegar volando
		if o.stun > 0 and not aire: continue
		var d = d2(p, o); var reach: float = (1.05 + .25 * or0(p.actPw) if p.act == "slide" else 1.15 + .2 * or0(p.actPw)) * p.defReach * CHAR_SCALE
		if d > reach: continue
		if o.gk and p.act == "slide": continue
		p.hitSet.append(o)
		if o.star > 0: knock(p, -p.actDir.x, -p.actDir.z, 8, .6); popText("¡REBOTE!", p.x, 2.4, p.z, "#fff"); sfx("hit"); continue
		var had: bool = ball.owner == o
		if had and (o.regT > 0 or o.star > 0): continue   # v343: el regate lo deja pasar de largo
		if had and randf() > clampf_(.62 * p.defMul - o.dodge, .3, .9):
			popText("¡Lo esquivó!", o.x, 2.4, o.z, "#bff"); o.vx += p.actDir.z * 3; o.vz -= p.actDir.x * 3; continue
		var apw: float = or0(p.actPw)
		if p.act == "slide":
			if knock(o, p.actDir.x, p.actDir.z, 7.5 * p.fisMul * (1 + .4 * apw), .75 + .2 * apw) and not o.gk: embestido(o, p.actDir.x, p.actDir.z, apw, "barrida", p)
			if had:
				_fuga(p.actDir.x, p.actDir.z, p, o)
		else:
			if knock(o, p.actDir.x, p.actDir.z, (5.0 if o.gk else 12.0) * p.fisMul * (1 + .4 * apw), (.5 if o.gk else .6) + .2 * apw) and not o.gk: embestido(o, p.actDir.x, p.actDir.z, apw, "hombro", p); p.vx *= .4; p.vz *= .4; p.actT = minf(p.actT, .1); p.recover = 0
			if had and not p.stun: take(p)
		# v320: el impacto pesa según la fuerza de la entrada y el tamaño del que pega
		var fz: float = clampf((1 + .6 * apw) * p.fisMul, .7, 1.8)
		hitstop = .08 + .04 * fz if apw > .75 else .05 + .03 * fz; shakeAmt = maxf(shakeAmt, .3 + .22 * fz); var cae: bool = or0(o.tumb) > 0
		var niv := 3 if apw > .75 else (2 if apw > .2 or p.act != "slide" else 1)   # v355: 3 niveles de destello; si pega uno mucho más pesado, sube uno
		if masaDe(p) / masaDe(o) >= 1.4: niv = mini(niv + 1, 3)
		_fx("golpe", [(p.x + o.x) / 2, (p.z + o.z) / 2, sin(o.tumF) if cae else p.actDir.x, cos(o.tumF) if cae else p.actDir.z, fz, niv, .7 if p.act == "slide" else 1.15])
		popText(HITS[randi() % HITS.size()], (p.x + o.x) / 2, 2.4, (p.z + o.z) / 2, "#fff"); sfx("hit")
	if p.act == "slide" and not ball.owner and not ball.gk and ball.y < .8 and hypot(ball.x - p.x, ball.z - p.z) < 1:
		ball.vx = p.actDir.x * 9; ball.vz = p.actDir.z * 9; ball.vy = 1.5; ball.lastTeam = p.team; p._tocoB = true
	if p.actT <= 0: p.recover = (.35 if p.act == "slide" else .18) + .28 * or0(p.actPw) + (.3 if p.hitSet.is_empty() and not p._tocoB else 0.0); p.act = null; p._tocoB = false
func tryPick(p) -> void:
	if ball.owner or ball.gk: return
	var d = hypot(ball.x - p.x, ball.z - p.z)
	if d > KBALL.pick + .8: return
	var hs = hypot(ball.vx, ball.vz)
	if p.pcd > 0 or p.stun > 0 or p.frozen > 0 or p.rooted > 0: return
	if p.remK or ball.und: return
	if p.act or p.recover > 0 or d > KBALL.pick:
		if not ball.super: bodyBounce(p, d, hs)
		return
	if some(effects, func(e): return e.type == "magnet" and not e.done and e.team != p.team): return
	if ball.super and ball.lastTeam != p.team and p.star <= 0: return
	var can = false
	if ball.passTo == p:
		if ball.heavy and not ball.cross: heavyTouch(p); return
		can = true
	elif ball.isShot: can = hs < KBALL.shotCtrl
	elif not ball.passTo: can = not (_over_is(p.team) and hs > KPASS.overCtrl)
	elif ball.passTo.team == p.team: can = hs < KBALL.dead
	else: can = hs <= KBALL.ctrlMax
	if can and ball.y <= KBALL.pickH: take(p); return
	bodyBounce(p, d, hs)
func _over_is(t) -> bool: return ball.over != null and ball.over is int and ball.over == t
# el balón no atraviesa a los jugadores: si no lo pudo controlar, le pega en el cuerpo y rebota
func bodyBounce(p, d: float, hs: float) -> void:
	if p.gk or p.flyY > .05 or or0(p._rebT) > T or ball.y > KBALL.bodyH or hs < 1: return
	if ball.passTo and ball.passTo.team == p.team and not ball.isShot: return
	if _over_is(p.team) and not ball.isShot: return
	var sx: float = ball.vx / 60; var sz: float = ball.vz / 60; var ax: float = ball.x - sx; var az: float = ball.z - sz; var ss = sx * sx + sz * sz; if ss == 0: ss = 1
	var u = clampf_(((p.x - ax) * sx + (p.z - az) * sz) / ss, 0, 1); var cx = ax + sx * u; var cz = az + sz * u; var dc = hypot(cx - p.x, cz - p.z)
	if dc > KBALL.body: return
	ball.x = cx; ball.z = cz; d = dc
	var dd = d if d else 1.0
	var nx: float = (ball.x - p.x) / dd; var nz: float = (ball.z - p.z) / dd; var vn: float = ball.vx * nx + ball.vz * nz
	if vn >= 0: return
	ball.vx -= (1 + KBALL.rebote) * vn * nx; ball.vz -= (1 + KBALL.rebote) * vn * nz; ball.vx *= .7; ball.vz *= .7; ball.vy = maxf(ball.vy, 1.5)
	ball.passTo = null; ball.cross = false; ball.x = p.x + nx * (KBALL.body + .02); ball.z = p.z + nz * (KBALL.body + .02); p._rebT = T + .25
	burst(ball.x, ball.y, ball.z, 0xffffff, 5, 3); sfx("touch")

var swLock0 := 0.0; var swLock1 := 0.0
func updateControl(dt: float) -> void:
	remQ[0] = maxf(0, remQ[0] - dt); remQ[1] = maxf(0, remQ[1] - dt); swLock0 -= dt; swLock1 -= dt
	if AI0: user = null
	elif not CTRL_LOCK[0]: updateControlT(0)
	if H1 and not CTRL_LOCK[1]: updateControlT(1)
func switchMate(t) -> void:
	var u = ctrlOf(t); var tgt = landing() if ball.cross else ball; var best = null; var bd = 1e9
	for p in fieldOf(t):
		if p == u or p.stun > 0: continue
		var d = hypot(p.x - tgt.x, p.z - tgt.z)
		if d < bd: bd = d; best = p
	if best:
		if u: u.tChg = 0
		setCtrl(t, best)
		if t == 0: swLock0 = .9
		else: swLock1 = .9
		popText("¡Cambio!", best.x, 2.6, best.z, "#bff", 14); sfx("touch")
func updateControlT(t) -> void:
	if (swLock0 if t == 0 else swLock1) > 0 and not (ball.owner and ball.owner.team == t) and not (ball.passTo and ball.passTo.team == t): return
	var c = ball.owner
	if c and c.team == t: setCtrl(t, c); return
	if ball.passTo and ball.passTo.team == t: setCtrl(t, ball.passTo); return
	var u = ctrlOf(t)
	if u and (u.act or u.recover > 0): return
	var tgt = landing() if ball.cross else ball
	var best = u; var bd: float = hypot(u.x - tgt.x, u.z - tgt.z) if u else 1e9
	for p in fieldOf(t):
		var d = hypot(p.x - tgt.x, p.z - tgt.z)
		if d < bd - 1.8: bd = d; best = p
	setCtrl(t, best)
func attackMode(t = 0) -> bool:
	if ball.owner: return ball.owner.team == t
	if ball.gk: return ball.gk.team == t
	if ball.passTo: return ball.passTo.team == t
	return ball.lastTeam == t and ball.y > .6
var ultC = null; var ultT := -9.0
func _chaser(t: int, mates: Array) -> Array:
	var tgt = landing() if ball.cross else {"x": ball.x + ball.vx * .3, "z": ball.z + ball.vz * .3}
	if true:   # v396: va el primero que SÍ puede (ni tirado ni a media barrida) y corre a donde va a estar el balón, no a donde está
		var sanos := mates.filter(_sano); if sanos.size(): mates = sanos
		if not ball.cross and ball.y < 1.6:
			var mj = null; var mt := 1e9
			for m in mates:
				var q := _cruce(m)
				if q.z < mt: mt = q.z; mj = q
			if mj != null: tgt = {"x": mj.x, "z": mj.y}
	var dist = func(m): return hypot(m.x - tgt.x, m.z - tgt.z)
	var ch = stickyPick("ch%d" % t, sort_by(mates, dist), dist, 1.5)
	return [null if ch and ch == ctrlOf(t) else ch, tgt]
func aiTarget(p, dt: float) -> Dictionary:
	var d = dirOf(p.team); var c = ball.owner; var gx = -d * L; var s = p.slot if p.slot else {"x": -9.0, "z": 0.0, "r": "MED"}
	var homeX: float = s.x * d; var homeZ: float = s.z; var bx = clampf_(ball.x, -L + 6, L - 6)
	var tx = homeX; var tz = homeZ; var spd = RUN * .92
	if ball.passTo == p:
		if ball.cross and p.crossSpot: tx = p.crossSpot.x; tz = p.crossSpot.z
		else:
			var hs = hypot(ball.vx, ball.vz); if hs == 0: hs = 1
			var ux: float = ball.vx / hs; var uz: float = ball.vz / hs; var sp: float = (p.x - ball.x) * ux + (p.z - ball.z) * uz
			var stop = hs / 1.05 if ball.y <= .6 else 1e9
			if sp > stop - .4:
				var r = maxf(0, stop * .85); tx = ball.x + ux * r; tz = ball.z + uz * r; return {"tx": tx, "tz": tz, "spd": RUN}
			if sp > .6 and hs > 2:
				tx = ball.x + ux * sp; tz = ball.z + uz * sp; var dd = hypot(tx - p.x, tz - p.z); return {"tx": tx, "tz": tz, "spd": minf(RUN, dd * 3)}
			tx = ball.x + ball.vx * .25; tz = ball.z + ball.vz * .25
		return {"tx": tx, "tz": tz, "spd": RUN}
	var mates = fieldOf(p.team)
	var urge := false
	# v390: con el balón en el aire la jugada sigue viva: el más cercano va por él y los demás leen a quién va, no regresan a su lugar
	if c: ultC = c; ultT = T
	elif not ball.gk:
		var ch = _chaser(p.team, mates)
		if ch[0] == p: return {"tx": clampf_(ch[1].x, -L + 1, L - 1), "tz": clampf_(ch[1].z, -HW + 1, HW - 1), "spd": RUN, "urge": true}
		c = ball.passTo if ball.passTo else (ultC if ultC and T - ultT < 1.1 else null)
	var quieto := true   # v290: si llega a su lugar, sigue moviéndose (no se queda parado)
	if c and c.team == p.team:
		# v290 (estilo Strikers): desmarques. Cada tanto cada uno elige una carrera nueva hacia el espacio libre
		p._dsT = or0(p._dsT) - dt
		if p._dsT <= 0:
			p._dsT = rand(1.6, 3.0)
			var oo = nearestOpp(p)
			var lado: float = (1.0 if (oo == null or p.z >= oo.z) else -1.0) if randf() < .7 else (1.0 if randf() < .5 else -1.0)
			p._dsZ = lado * rand(3.0, 6.5); p._dsX = rand(2.0, 6.0); p._dsW = 1 if randf() < .5 else 0
		if s.r == "DEL":
			spd = RUN; tx = clampf_(c.x + d * (7 + or0(p._dsX)), -L + 3, L - 3)
			if tx * d > L - 8: tx = d * (L - 6.5)
			tz = (homeZ * .7 if homeZ != 0 else (-5.0 if c.z > 0 else 5.0)) + or0(p._dsZ)
			if p._dsW:   # v306: carrera en diagonal hacia la banda y hacia adelante (abre línea de pase)
				var banda: float = signf(homeZ) if homeZ != 0 else (-1.0 if c.z > 0 else 1.0)
				tz = banda * (HW - 3.5 - absf(or0(p._dsZ)) * .25); tx = clampf_(c.x + d * (9 + or0(p._dsX)), -L + 3, L - 6.5)
			quieto = false
		elif s.r == "MED":
			# da línea de pase: a un lado del que lleva el balón, un poco adelante o atrás, y se mueve si hay un rival en medio
			var ladoM: float = signf(homeZ) if homeZ != 0 else (-1.0 if c.z > 0 else 1.0)
			tx = c.x + d * (or0(p._dsX) - 3.5); tz = c.z + ladoM * (6.0 + absf(or0(p._dsZ)) * .5)
			if laneRisk(c, SObj.new({"x": tx, "z": tz, "team": p.team})) > .3: tz += ladoM * 3.0; tx += d * 2.0
			spd = RUN * .95; quieto = false
		else:
			var lim = -2.0 if d > 0 else 2.0; tx = c.x - d * 13; tx = minf(tx, lim) if d > 0 else maxf(tx, lim); tz = homeZ * .8 + c.z * .2 + or0(p._dsZ) * .3
		# v306: llegada al área: el más adelantado entra al segundo palo y el siguiente espera en la media luna
		if c.x * d > L - 15 and s.r != "DEF":
			var cu0 = ctrlOf(p.team)
			var ataq = sort_by(mates.filter(func(m): return m != c and m != cu0 and m.slot and m.slot.r != "DEF"), func(m): return -m.x * d)
			var ia = ataq.find(p)
			if ia == 0: tx = d * (L - 3.2); tz = (-sgn(c.z) if absf(c.z) > 1 else 1.0) * 3.4; spd = RUN; quieto = false
			elif ia == 1: tx = d * (L - 10.5); tz = c.z * .25; spd = RUN * .9; quieto = false
		var o = nearestOpp(SObj.new({"x": tx, "z": tz, "team": p.team}))
		if o and hypot(o.x - tx, o.z - tz) < 2.5: tz += 2.5 if tz > o.z else -2.5
		# v306: pide el balón (levanta el brazo) cuando está libre y adelante del que lo lleva
		p.pideCD = or0(p.pideCD) - dt
		if p.pideCD <= 0 and (p.x - c.x) * d > 1.5:
			var on = nearestOpp(p)
			if on == null or d2(p, on) > 5.0: p.pide = .9; p.pideCD = rand(2.5, 4.5)
	elif c and c.team != p.team:
		var fl = sort_by(mates, func(m): return d2(m, c))
		var cu = ctrlOf(p.team)
		var flp = fl.filter(func(m): return m != cu)
		var pk = func(): return stickyPick("pr%d" % p.team, flp, func(m): return d2(m, c), 1.2)
		var presser = (pk.call() if not H1 or pressT1 > 0 else null) if p.team == 1 else (pk.call() if AI0 or pressT > 0 else null)   # v396: cada equipo con su propio botón
		if ball.owner != c: presser = null   # v390: con el pase en el aire ya va uno por el balón; los demás tapan opciones
		if p == presser:
			quieto = false; urge = true
			tx = c.x + c.vx * .16; tz = c.z + c.vz * .16; spd = RUN   # v390: persigue al hombre, no a cada toquecito del balón
			var dc = d2(p, c); var gl = hypot(gx - c.x, c.z); if gl == 0: gl = 1
			var ux: float = (gx - c.x) / gl; var uz: float = -c.z / gl
			if dc > 1.7 and dc < 4.2 and (p.x - c.x) * ux + (p.z - c.z) * uz > .4 and c.vx * ux + c.vz * uz > .5: tx = c.x + ux * 1.5; tz = c.z + uz * 1.5; spd = RUN * .62
			p.react = or0(p.react) - dt
			var tk: float = D.tack if p.team == 1 else 1.0
			if some(mates, func(m): return m != p and (m.act or (m == cu and d2(m, c) < 3.2))): p.react = maxf(p.react, .25)   # v396: uno a la vez: si un compañero ya va o ya está encima, él cubre
			if p.react <= 0 and p.tcd <= 0 and d2(p, c) < 1.9 and ball.owner == c:
				p.react = rand(.5, 1.1) * D.think / tk
				var lado2: float = absf(sin(p.face) * c.vx + cos(p.face) * c.vz) / maxf(.5, hypot(c.vx, c.vz))
				if d2(p, c) < 1.3 and lado2 > .8 and hypot(c.vx, c.vz) > 4 and randf() < .35 * p.defMul * tk: shove(p, c)   # v306: hombro con hombro corriendo a la par
				elif randf() < .5 * p.defMul * tk:
					var ts = tackleStyle(p); var dd = d2(p, c)
					var pw = rand(.4, 1) if dd > (1.5 if ts == "slide" else 1.25) else (rand(.3, .8) if randf() < .25 else 0.0)
					if ts == "slide" or dd < 1.35 + .3 * pw: startAct(p, ts, c.x - p.x, c.z - p.z, pw)
			# v306: barrida desde 2-3 m en vez de perseguirlo (apunta a donde va a estar)
			elif p.react <= 0 and p.tcd <= 0 and tackleStyle(p) == "slide" and d2(p, c) < 3.0 and ball.owner == c:
				p.react = rand(.6, 1.2) * D.think / tk
				if randf() < .3 * p.defMul * tk: startAct(p, "slide", c.x + c.vx * .2 - p.x, c.z + c.vz * .2 - p.z, rand(.6, 1))
		elif p == stickyPick("cb%d" % p.team, flp.filter(func(m): return m != presser), func(m): return d2(m, c), 1.5) and d2(p, c) < 16:
			# v306: presión en pareja: el segundo más cercano se pone en la línea de pase al rival más peligroso
			var ops = fieldOf(1 - p.team).filter(func(o2): return o2 != c)
			var rv = null; var best := 1e9
			for o2 in ops:
				var sc2: float = absf(o2.x - gx) + hypot(o2.x - c.x, o2.z - c.z) * .3
				if sc2 < best: best = sc2; rv = o2
			if rv:
				tx = c.x + (rv.x - c.x) * .45; tz = c.z + (rv.z - c.z) * .45; spd = RUN * .95; quieto = false
				if true:   # v396: entre el balón y su portería, a 6 m o más; no se mete a la pelea
					tx += sgn(gx - c.x) * 1.5; var qx: float = tx - c.x; var qz: float = tz - c.z; var ql := hypot(qx, qz)
					if ql < 6.0: 
						if ql < .5: qx = sgn(gx - c.x); qz = 0.0; ql = 1.0
						tx = c.x + qx / ql * 6.0; tz = c.z + qz / ql * 6.0
			else: tx = c.x + (gx - c.x) * .35; tz = c.z * .5
		elif s.r == "DEF":
			var defs = sort_by(mates.filter(func(m): return m.slot and m.slot.r == "DEF" and m != presser and m != cu), func(m): return m.idx)
			var opps = sort_by(fieldOf(1 - p.team).filter(func(o): return o != c), func(o): return absf(o.x - gx))
			var di = defs.find(p); var want = opps[di] if di >= 0 and di < opps.size() else null
			if not p._mark or not opps.has(p._mark) or some(defs, func(m): return m != p and m._mark == p._mark) or (want and want != p._mark and absf(want.x - gx) < absf(p._mark.x - gx) - 2): p._mark = want
			var o = p._mark
			if o and absf(o.x - gx) < L * 1.1: tx = o.x + (gx - o.x) * .15; tz = o.z * .9
			else: tx = c.x + (gx - c.x) * .45; tz = c.z * .5 + homeZ * .3
		elif s.r == "MED": tx = c.x + (gx - c.x) * .35; tz = c.z * .5 + homeZ * .4
		else: tx = bx * .5 - d * 2; tz = homeZ * .7 + c.z * .2
	elif ball.gk:
		var q_ := gkApoyo(p); tx = q_.x; tz = q_.y; spd = RUN * (.82 if ball.gk.team == p.team else .7)
	else:
		var tgt = landing() if ball.cross else {"x": ball.x + ball.vx * .3, "z": ball.z + ball.vz * .3}
		var dist = func(m): return hypot(m.x - tgt.x, m.z - tgt.z)
		var fl2 = sort_by(mates.filter(_sano) if mates.any(_sano) else mates, dist)
		var chaser = stickyPick("ch%d" % p.team, fl2, dist, 1.5)
		if chaser and chaser == ctrlOf(p.team): chaser = null
		if chaser == p: tx = tgt.x; tz = tgt.z; spd = RUN; quieto = false; urge = true
		else: tx = clampf_(homeX + bx * .55, -L + 3, L - 3); tz = clampf_(homeZ * .85 + ball.z * .3, -HW + 2, HW - 2)
	if c and c.team == p.team:   # v343: no se amontonan: 5 m entre compañeros y más lejos del que lleva el balón
		for m in mates:
			if m == p: continue
			var ex: float = tx - m.x; var ez: float = tz - m.z; var el = hypot(ex, ez); var mn := 6.0 if m == c else 5.0
			if el < mn: 
				if el < .1: ex = 0.0; ez = 1.0 if p.idx % 2 == 0 else -1.0; el = 1.0
				tx += ex / el * (mn - minf(el, mn)) * .7; tz += ez / el * (mn - minf(el, mn)) * .7
	elif not urge and not ball.gk:   # v396: también defendiendo o con el balón suelto; solo uno por equipo va, los demás se abren
		for m in mates:
			if m == p: continue
			var ex2: float = tx - m.x; var ez2: float = tz - m.z; var e2 := hypot(ex2, ez2)
			if e2 < 5.0:
				if e2 < .1: ex2 = 0.0; ez2 = 1.0 if p.idx % 2 == 0 else -1.0; e2 = 1.0
				tx += ex2 / e2 * (5.0 - minf(e2, 5.0)) * .7; tz += ez2 / e2 * (5.0 - minf(e2, 5.0)) * .7
		if not ball.owner and not ball.passTo:
			var bx2: float = tx - ball.x; var bz2: float = tz - ball.z; var b2 := hypot(bx2, bz2)
			if b2 < 6.0:
				if b2 < .1: bx2 = -d; b2 = 1.0
				tx = ball.x + bx2 / b2 * 6.0; tz = ball.z + bz2 / b2 * 6.0
	if not urge and not ball.cross: var fa := _fuera_area(p, tx, tz, mates); tx = fa.x; tz = fa.y
	return {"tx": clampf_(tx, -L + 1, L - 1), "tz": clampf_(tz, -HW + 1, HW - 1), "spd": spd, "urge": urge}
# v396: el área chica es del portero; en la grande cabe uno por equipo sin balón y los demás esperan en la orilla. Con centro en el aire sí entran
const AR_G := Vector2(8.9, 8.4); const AR_C := Vector2(4.2, 6.2)
func _fuera_area(p, tx: float, tz: float, mates: Array) -> Vector2:
	var sx := sgn(tx); var a := L - absf(tx)
	if a > AR_G.x or absf(tz) > AR_G.y: return Vector2(tx, tz)
	for m in mates:
		if m != p and m != ball.owner and m.x * sx > L - AR_G.x and absf(m.z) < AR_G.y and m.idx < p.idx: return Vector2(sx * (L - AR_G.x - 1.2), tz)
	if a < AR_C.x + .8 and absf(tz) < AR_C.y + .6: return Vector2(sx * (L - AR_C.x - 1.2), tz)
	return Vector2(tx, tz)
func _salida(p):
	var d = dirOf(p.team); var mj = null; var bv := 0.0
	for m in players:
		if m == p or m.team != p.team or m.gk or not _sano(m): continue
		var l := d2(p, m)
		if l < 7.5 or l > 26.0: continue
		var o = nearestOpp(m); var v: float = 2.5 + minf(d2(m, o) if o else 8.0, 8.0) * .5 + (m.x - p.x) * d * .07 + minf(l, 16.0) * .08 - laneRisk(p, m) * 4.0
		if v > bv: bv = v; mj = m
	return mj
func aiCarrier(p, dt: float) -> Dictionary:
	var d = dirOf(p.team); var gx = d * L; var distGoal = hypot(gx - p.x, p.z)
	if p.charging:
		p.charge = minf(1, p.charge + dt * 1.1 * p.chargeMul)
		if p.charge >= p.chargeTarget: shoot(p, p.charge)
		return {"tx": p.x, "tz": p.z, "spd": 0.0}
	var tx = gx; var tz: float = p.z * .5 + sin(T * .7 + p.idx) * 2.5; var o = nearestOpp(p); var od: float = d2(p, o) if o else 99.0
	p.esqT = or0(p.esqT) - dt
	if o and od < 4.5 and (o.x - p.x) * d > -.5:   # v390: escoge por dónde rodearlo y lo sostiene (antes cambiaba de lado a cada instante)
		if p.esqT <= 0: p.esqL = 1 if o.z < p.z else -1; p.esqT = .75
		if absf(p.z) > HW - 3.0: p.esqL = -sgn(p.z)
	if p.esqT > 0 and p.esqL: tz = p.z + p.esqL * 4; tx = p.x + d * 5
	# v306: regate lateral: si un rival le sale de frente, amaga y da un paso rápido al costado
	p._dribCD = or0(p._dribCD) - dt
	if o and od < 2.8 and (o.x - p.x) * d > .3 and p._dribCD <= 0 and randf() < .5:   # v343: usa los mismos regates que el jugador
		p._dribCD = rand(1.6, 2.8); var lz = (1.0 if o.z < p.z else -1.0) if absf(o.z - p.z) > .3 else (1.0 if randf() < .5 else -1.0)
		if absf(p.z + lz * 2) > HW - 2: lz = -lz
		var q = randf(); var rx = d * (.25 if q < .6 else (.8 if q < .85 else -.9)); var rz = lz * (1.0 if q < .6 else .45); var rl = hypot(rx, rz)
		regate(p, {"x": rx / rl, "z": rz / rl})
	# v306: pase de primera: acaba de recibir con un rival encima y la suelta sin controlar
	if p.hold < .12 and o and od < 3.2 and randf() < .4:
		var m1 = bestPassTarget(p, null)
		if m1: p.hold = .2; pass_ball(p, m1); return {"tx": tx, "tz": tz, "spd": 0.0}
	p.hold += dt; p.think = or0(p.think) - dt
	if p.hold > .14 and p.hold < 2.5 and distGoal > 15 and not p.windK and not p.queue and p.regT <= 0:   # v396: rodeado, la saca larga a un compañero libre y la jugada se muda
		var enc := 0
		for r0 in players:
			if r0.team != p.team and not r0.gk and r0.stun <= 0 and d2(r0, p) < 5.5: enc += 1
		if enc >= 2 and randf() < 7.0 * dt:
			var ms = _salida(p)
			if ms: pass_ball(p, ms, 1.1); return {"tx": tx, "tz": tz, "spd": 0.0}
	if p.think <= 0:
		p.think = (.25 + rand(0, .3)) * D.think
		if distGoal < 22 and randf() < .75:
			if randf() < .24 or superNext[p.team]: p.charging = true; p.charge = 0; p.chargeTarget = 1
			else: shoot(p, rand(.5, .92))
			return {"tx": tx, "tz": tz, "spd": 0.0}
		if absf(p.z) > 8 and p.x * d > L - 15 and randf() < .45:
			var m = bestCrossTarget(p, null)
			if m: centro(p, m); return {"tx": tx, "tz": tz, "spd": 0.0}
		if (od < 2.3 and randf() < .6) or (p.hold > 4 and randf() < .3):
			var m2 = bestPassTarget(p, null)
			if m2: pass_ball(p, m2); return {"tx": tx, "tz": tz, "spd": 0.0}
	return {"tx": tx, "tz": tz, "spd": RUN * .88}
# joystick con tres zonas: poquito = trote, medio = correr, al tope = a toda velocidad
func stickZone(p, m: float) -> float:
	var z: int = or0(p._zn); var n = 0 if m < (.55 if z == 0 else .48) else (1 if m < (.9 if z == 2 else .97) else 2); p._zn = n
	return .525 if n == 0 else (.815 if n == 1 else 1.0)
func _magnet_vs(t) -> bool: return some(effects, func(e): return e.type == "magnet" and not e.done and e.team != t)
func tryVolley(p) -> bool:
	if ball.owner or ball.gk or p.stun > 0 or p.frozen > 0 or p.rooted > 0 or p.act: return false
	if _magnet_vs(p.team): return false
	if ball.y < .45 or ball.y > 2.7 or hypot(ball.x - p.x, ball.z - p.z) > (2.3 if p.aereo else 1.7): return false
	shoot(p, .85, "¡Cabezazo!" if ball.y > 1.5 else "¡Volea!"); p.volleyQ = 0; return true

# ---------- remate de primera y en el aire ----------
var remQ := [0.0, 0.0]
const KREM := {"lead": .38, "win": 1.8, "prim": .85, "vol": 1.7, "maxY": 4.6, "run": 1.3, "ok": 1.25, "keep": .35}
const REM_TXT := {"primera": "¡De primera!", "volea": "¡Volea!", "tijera": "¡Tijera!", "cabezazo": "¡Cabezazo!", "chilena": "¡Chilena!"}
const REMOFF := {"primera": [0.0, .6], "volea": [.1, .85], "tijera": [-.75, .8], "cabezazo": [0.0, .18], "chilena": [0.0, -.05]}
func remPath() -> Array:
	var P = []; var x: float = ball.x; var y: float = ball.y; var z: float = ball.z; var vx: float = ball.vx; var vy: float = ball.vy; var vz: float = ball.vz
	var g = GRAV * .15 if ball.super else GRAV; var h = 1.0 / 60
	for i in range(1, int(KREM.win * 60) + 1):
		vy -= g * h; x += vx * h; y += vy * h; z += vz * h
		if y < BR: y = BR; vy = -vy * .55 if vy < -2.5 else 0.0
		var f = maxf(0, 1 - (1.05 if y <= BR + .01 else .1) * h); vx *= f; vz *= f
		P.append({"t": i * h, "x": x, "y": y, "z": z, "vx": vx, "vz": vz})
	return P
func remShape(p, b: Dictionary) -> Dictionary:
	var d = dirOf(p.team); var gx: float = d * (L + 1) - b.x; var gz: float = -b.z; var gl = hypot(gx, gz); if gl == 0: gl = 1
	var a = atan2(gx / gl, gz / gl); var hl = hypot(b.vx, b.vz)
	var ca: float = (b.vx * gx + b.vz * gz) / (hl * gl) if hl > 1 else 1.0; var o: float = atan2(-b.vx, -b.vz) if hl > 1 else a + PI; var s = angD(o, a)
	var kind = ""
	if b.y < KREM.prim: kind = "primera"
	elif b.y < KREM.vol: kind = "chilena" if (ca < -.55 and b.y > 1.25) else ("tijera" if (ca > -.55 and ca < .35 and b.y > 1.15) else "volea")
	else: kind = "chilena" if ca < -.55 else "cabezazo"
	var pref = "l" if LEFTY.has(p.card.id if p.card else "") else "r"; var foot = ("r" if s < 0 else "l") if absf(s) > .5 else pref; var face = a
	if kind == "tijera": foot = "r" if s < 0 else "l"; face = a + (-1.1 if foot == "r" else 1.1)
	elif kind == "chilena": face = a + PI
	var off: Array = REMOFF[kind]; var ox: float = -off[0] if foot == "l" else off[0]; var fx_ = sin(face); var fz = cos(face)
	return {"kind": kind, "foot": foot, "face": face, "sx": b.x - fz * ox - fx_ * off[1], "sz": b.z + fx_ * ox - fz * off[1]}
func remPlan(p, want = null):
	if ball.owner or ball.gk: return null
	var sp: float = RUN * p.spdMul * KREM.run * (1.35 if p.star > 0 else 1.0); var P = remPath(); var top: float = KREM.maxY * (1.1 if p.aereo else 1.0)
	var first = null
	for b in P:
		if absf(b.x) > L + .5 or absf(b.z) > HW: break
		if b.y > top: continue
		if b.y < KREM.prim and hypot(b.vx, b.vz) < 4: break
		var S = remShape(p, b); var dd = hypot(S.sx - p.x, S.sz - p.z)
		if dd <= sp * b.t + .35:
			var r = S.duplicate(); r.t = b.t; r.y = b.y; r.bx = b.x; r.bz = b.z
			if b.t >= (want - .03 if want != null else KREM.lead): return r
			if not first: first = r
	return first
func armRemate(p) -> bool:
	if ball.owner or ball.gk or p.stun > 0 or p.act or p.frozen > 0 or p.rooted > 0 or p.recover > 0: return false
	if _magnet_vs(p.team): return false
	var hs = hypot(ball.vx, ball.vz)
	if ball.passTo != p and hs < 3 and ball.y < .6: return false
	var pl = remPlan(p)
	if not pl: return false
	p.remK = {"t": 0.0, "dur": pl.t, "kind": pl.kind, "foot": pl.foot, "face": pl.face, "y": pl.y, "sx": pl.sx, "sz": pl.sz}; p.kickFoot = pl.foot; p.volleyQ = 0; return true
func remTick(p, dt: float) -> void:
	var K = p.remK
	if not K: return
	if ball.owner or ball.gk or p.stun > 0 or p.act or p.frozen > 0: p.remK = null; return
	K.t += dt; var left: float = K.dur - K.t
	if left > .07:
		var pl = remPlan(p, left)
		if not pl:
			K.miss = K.get("miss", 0.0) + dt
			if K.miss > .2: p.remK = null
			return
		K.miss = 0.0
		if left > KREM.keep or pl.kind == K.kind: K.kind = pl.kind; K.foot = pl.foot; K.face = pl.face
		K.y = pl.y; K.sx = pl.sx; K.sz = pl.sz
		if absf(pl.t - left) > .04: K.dur = K.t + pl.t
		return
	var off: Array = REMOFF[K.kind]; var ox: float = -off[0] if K.foot == "l" else off[0]; var fx_ = sin(p.face); var fz = cos(p.face)
	var cx: float = p.x + fz * ox + fx_ * off[1]; var cz: float = p.z - fx_ * ox + fz * off[1]
	var dist = Vector3(ball.x - cx, ball.z - cz, ball.y - K.y).length()
	if left <= 0 and dist < KREM.ok:
		var k: String = K.kind; p.remK = null; ball.passTo = null; ball.cross = false; ball.x += (cx - ball.x) * .5; ball.z += (cz - ball.z) * .5; p.kickFoot = K.foot
		shoot(p, .92 if k == "primera" else .85, REM_TXT[k])
		if k != "primera" and k != "volea": shakeAmt = maxf(shakeAmt, .25)
		return
	if left < -.15: p.remK = null
func _turn_to(p, target: float, rate: float) -> void:
	var df: float = target - p.face
	while df > PI: df -= PI * 2
	while df < -PI: df += PI * 2
	p.face += df * minf(1, rate)
# ================== v356: moverse con peso ==================
# La velocidad ya no se mezcla de golpe hacia donde se quiere ir: el titán tiene rumbo y rapidez. El rumbo gira con tope (curva más abierta entre más rápido
# y más pesado), en la curva pierde algo de rapidez, y arrancar, frenar, cortar y dar media vuelta son maniobras con su animación (anims/movs).
# A = arranque m/s2, F = frenado, lat = agarre en la curva, y cuánto dura cada maniobra (igual que en movs.py)
const GM := {"peq": {"A": 34.0, "F": 34.0, "lat": 58.0, "arranca": .40, "frena": .40, "vuelta": .40, "corte": .28}, "med": {"A": 27.0, "F": 30.0, "lat": 47.0, "arranca": .48, "frena": .48, "vuelta": .48, "corte": .32},
	"atl": {"A": 24.0, "F": 28.0, "lat": 42.0, "arranca": .52, "frena": .52, "vuelta": .52, "corte": .34}, "gra": {"A": 18.0, "F": 23.0, "lat": 33.0, "arranca": .64, "frena": .62, "vuelta": .62, "corte": .40}}
func gm(p) -> Dictionary: return GM[Titan.group_of(p.card.id) if p.card else "med"]
func _maniobra(p, k: String, e: float, s: float) -> void:
	p.mov = {"k": k, "t": 0.0, "dur": gm(p)[k] * (.92 if isCtrl(p) else 1.0), "d0": atan2(p.vx, p.vz), "e": e, "s0": s}; p.movN = or0(p.movN) + 1; p.movCD = p.mov.dur + (.12 if isCtrl(p) else .55); manio[k] = int(manio.get(k, 0)) + 1
var manio := {}
# v390: los que no llevan el balón se mueven con intención: escogen a dónde ir y con qué paso (parado, camina, trota, corre) y lo sostienen;
# solo cambian de idea si ya llegaron, si la jugada cambió de dueño (cada quien reacciona a su tiempo) o si el lugar de verdad se movió
const MARCHA := [0.0, 1.75, 3.9, 7.0]
const SOSTEN := [.9, 1.2, 1.25, 1.1]   # lo mínimo que dura cada paso
func _natural(p, r: Dictionary, dt: float) -> Dictionary:
	var cerca := hypot(ball.x - p.x, ball.z - p.z); var c = ball.owner if ball.owner else ball.gk; var due: int = c.team if c else -1
	var rev0: bool = or0(p.rev) > 0.0; p.rev = 0.0; p.revD = maxf(0.0, or0(p.revD) - dt)
	if r.get("urge", false):   # va por el balón: reacciona de inmediato, pero con el paso parejo
		p.inT = 0.0; p.inX = r.tx; p.inZ = r.tz; p.inM = 3; p.inD = due
		p.inV = move_toward(float(or0(p.inV)), r.spd, dt * 9.0) if or0(p.inV) > 2.0 else r.spd
		return {"tx": r.tx, "tz": r.tz, "spd": p.inV}
	var nuevo: bool = not p.inX is float or T - float(or0(p.inU)) > .3; p.inU = T
	p.inT = or0(p.inT) - dt; p.inE = or0(p.inE) + dt
	if nuevo: p.inX = float(p.x); p.inZ = float(p.z); p.inM = 0; p.inT = 0.0; p.inE = 0.0; p.inD = due; p.inOx = 0.0; p.inOz = 0.0; p.inV = hypot(p.vx, p.vz)
	if due != p.inD and due >= 0:   # cambió de dueño: se da cuenta un instante después
		p.inD = due; p.inT = minf(p.inT, .10 + .28 * absf(sin(float(p.idx) * 2.7 + floorf(T))))
	var gx: float = r.tx + p.inOx; var gz: float = r.tz + p.inOz
	var falta := hypot(p.inX - p.x, p.inZ - p.z); var movio := hypot(gx - p.inX, gz - p.inZ); var lejos := hypot(gx - p.x, gz - p.z)
	var llego: bool = falta < (.55 if p.inM < 3 else 1.1)
	var decide: bool = p.inT <= 0 and (llego or movio > 2.4 or p.inM == 0)
	if not decide and p.inE > .45 and movio > 6.5: decide = true   # la jugada se fue para otro lado
	if decide:
		if llego and movio < 2.4 and p.inM > 0:   # llegó: descansa y luego busca otro huequito
			p.inM = 0; p.inT = rand(.8, 1.9); p.inE = 0.0
			var an := randf() * TAU; var rr := rand(1.6, 3.0); p.inOx = cos(an) * rr; p.inOz = sin(an) * rr
		else:
			var m := 0
			if lejos > 7.0 or (r.spd > RUN * .97 and lejos > 3.4): m = 3
			elif lejos > 3.2: m = 2
			elif lejos > 1.0: m = 1
			if due >= 0 and due != p.team and (p.x - ball.x) * dirOf(p.team) > 1.0 and lejos > 4.0: m = 3   # lo rebasaron: regresa a todo
			var hv := hypot(p.vx, p.vz)
			if hv > 2.5 and lejos < 6.0 and ((gx - p.x) * p.vx + (gz - p.z) * p.vz) / (hv * maxf(lejos, .01)) < -.2: m = 0   # le quedó atrás y cerca: afloja y se acomoda, no da media vuelta a toda
			if m != p.inM or movio > 2.4 or p.inM == 0:
				if m != p.inM: p.inE = 0.0
				p.inM = m; p.inT = float(SOSTEN[m]) * rand(.9, 1.45); p.inX = gx; p.inZ = gz
	elif p.inM > 0: var kk := 1.0 - exp(-dt * (2.2 if p.inM == 3 else 1.3)); p.inX = lerpf(p.inX, gx, kk); p.inZ = lerpf(p.inZ, gz, kk)   # sigue a la jugada sin brincos
	if p.inM >= 2:   # lo que buscaba ya le quedó atrás y cerca: afloja en vez de dar media vuelta a toda
		var hq := hypot(p.vx, p.vz); var ax: float = p.inX - p.x; var az: float = p.inZ - p.z; var al := hypot(ax, az)
		if hq > 3.0 and al < 6.5 and (ax * p.vx + az * p.vz) / (hq * maxf(al, .01)) < -.15: p.inM = 0; p.inT = .45; p.inE = 0.0
	if p.inM == 0:   # se va parando por donde iba, no clava los pies de golpe
		var hs := hypot(p.vx, p.vz); p.inV = maxf(0.0, minf(or0(p.inV), hs + .3) - dt * 7.5)
		if p.inV < .5 or hs < .4: p.inV = 0.0; return {"tx": p.x, "tz": p.z, "spd": 0.0}
		return {"tx": clampf(p.x + p.vx / hs * 3.0, -L + 1, L - 1), "tz": clampf(p.z + p.vz / hs * 3.0, -HW + 1, HW - 1), "spd": p.inV}
	var dx: float = p.inX - p.x; var dz: float = p.inZ - p.z; var l: float = maxf(hypot(dx, dz), .01); var tx: float = p.inX; var tz: float = p.inZ
	if l > 5.0 and cerca > 4.0:   # se abre un poco y va cerrando al llegar
		var o := minf(2.2, (l - 5.0) * .26) * (1.0 if int(p.idx) % 2 == 0 else -1.0); tx -= dz / l * o; tz += dx / l * o
	var v: float = MARCHA[p.inM]
	if p.inM == 3: v = maxf(6.4, minf(float(r.spd), RUN) if r.spd > 6.4 else 6.6)
	v = minf(v, sqrt(2.0 * 6.0 * l) + .6)   # al ir llegando afloja: carrera, trote, y se acomoda
	# v391: tramo corto hacia atrás con la jugada enfrente: se va de reversa sin perderla de vista. Si se alarga (más de ~1.3 s) o ya lo
	# rebasaron, se voltea y corre
	var qb := hypot(ball.x - p.x, ball.z - p.z); var co: float = (dx * (ball.x - p.x) + dz * (ball.z - p.z)) / (l * maxf(qb, .01)); var hs2 := hypot(p.vx, p.vz)
	var ya: float = (p.vx * dx + p.vz * dz) / (l * maxf(hs2, .01)) if hs2 > 2.2 else 1.0
	var rebasado: bool = due >= 0 and due != p.team and (p.x - ball.x) * dirOf(p.team) > .6
	if or0(p.revD) <= 0.0 and not rebasado and qb > 2.4 and qb < 17.0 and l < (8.5 if rev0 else 6.5) and l > (.5 if rev0 else 1.2) and co < (-.45 if rev0 else -.62) and (rev0 or hs2 < 2.8 or ya > .5 and hs2 < 4.6):
		p.rev = 1.0; p.revT = (or0(p.revT) if rev0 else 0.0) + dt; v = minf(v, 5.2 if p.inM == 3 or l > 3.6 else 2.9)
		if p.revT > 1.35 and l > 2.6: p.rev = 0.0; p.revD = 1.2
	p.inV = move_toward(float(or0(p.inV)), v, dt * 11.0)
	return {"tx": clampf(tx, -L + 1, L - 1), "tz": clampf(tz, -HW + 1, HW - 1), "spd": p.inV}
func _mueve(p, dvx: float, dvz: float, dt: float, mov0) -> void:
	var G := gm(p); var ctrl: bool = isCtrl(p); var con: bool = ball.owner == p; var ds := hypot(dvx, dvz); var s := hypot(p.vx, p.vz)
	var h: float = atan2(p.vx, p.vz) if s > .2 else float(p.face); var hd := atan2(dvx, dvz) if ds > .3 else h; var e := wrapf(hd - h, -PI, PI); p.lead = e; p.movCD = or0(p.movCD) - dt
	if mov0:   # ---- a media maniobra
		var M: Dictionary = mov0; var u0: float = M.t / M.dur; M.t += dt; var u: float = minf(1.0, M.t / M.dur); var ed := wrapf(hd - float(M.d0), -PI, PI)
		if M.k == "frena":
			if ds < 2.0 or u0 < .08:
				s = float(M.s0) * pow(1.0 - u, 1.6); p.vx = sin(M.d0) * s; p.vz = cos(M.d0) * s; p.face = M.d0
				if u < 1.0: p.mov = M
				return
		elif M.k == "vuelta":
			if ds > 2.0 and absf(ed) < 1.0 and u0 < .40: pass   # se arrepintió: sigue de frente
			else:
				if ds > 1.0 and absf(ed) > 1.4: M.e = lerpf(M.e, ed if signf(ed) == signf(M.e) else ed + TAU * signf(M.e), minf(1.0, dt * 14.0))
				var va: float = float(M.s0) * pow(maxf(0.0, 1.0 - u / .42), 1.3); var vb: float = .9 * (ds if ds > 1.0 else 0.0) * smoothstep(.40, 1.0, u); var d1: float = M.d0 + M.e
				p.vx = sin(M.d0) * va + sin(d1) * vb; p.vz = cos(M.d0) * va + cos(d1) * vb; p.face = M.d0 + M.e * smoothstep(.06, .66, u)
				if u < 1.0: p.mov = M
				else: p.wT = 0.0
				return
		else:   # corte
			if ds > 1.0 and absf(ed) < 2.3 and signf(ed) == signf(M.e): M.e = lerpf(M.e, ed, minf(1.0, dt * 12.0))
			if ds > 1.0:
				var hh: float = M.d0 + M.e * smoothstep(.05, .80, u); s = lerpf(M.s0, ds, u) * (1.0 - .42 * pow(sin(PI * minf(1.0, u / .9)), 1.2)); p.vx = sin(hh) * s; p.vz = cos(hh) * s; p.face = hh
				if u < 1.0: p.mov = M
				else: p.wT = 0.0
				return
	var ae := absf(e)
	if or0(p.rev) > 0.0 and not con:   # v391: de reversa: primero se frena por donde venía y luego empuja hacia atrás, sin maniobra
		p.arrT = 0.0
		if s > 1.0 and ae > 1.3: s = maxf(0.0, s - float(G.F) * .8 * dt); p.vx = sin(h) * s; p.vz = cos(h) * s; return
		if s <= 1.0: h = hd
		else: h += clampf(e * 8.0, -3.4, 3.4) * dt
		s = minf(ds, s + float(G.A) * .62 * (1.0 - .5 * s / maxf(ds, 2.0)) * dt) if ds > s else maxf(ds, s - float(G.F) * dt)
		p.vx = sin(h) * s; p.vz = cos(h) * s; return
	if p.movCD <= 0 and not p.charging and (not con or hypot(ball.x - p.x, ball.z - p.z) < 1.35):
		if s > 4.4 and ds > 3.0 and ae > 2.05: _maniobra(p, "vuelta", e, s); return
		if s > 5.0 and ds > 4.0 and ae > 1.0: _maniobra(p, "corte", e, s); return
		if s > 4.0 and ds < 2.0 and ds < s * .35 and not con: _maniobra(p, "frena", 0.0, s); return
		if s < 1.5 and ds > 4.0: p.arrN = or0(p.arrN) + 1; p.arrT = T + .0001; p.movCD = .5; manio["arranca"] = int(manio.get("arranca", 0)) + 1
	# ---- rumbo con tope de giro
	var ag := (1.0 if ctrl else .82) * (1.45 if con or ball.passTo == p else 1.0) * (1.25 if p.burst > 0 else 1.0)
	if s < 1.2: h = hd; p.wT = 0.0
	else:
		var wm: float = float(G.lat) * ag / maxf(s, 2.4); var wq := clampf(e * 10.0, -wm, wm); p.wT = lerpf(or0(p.wT), wq, minf(1.0, dt * (22.0 if ctrl else 15.0))); h += float(p.wT) * dt
	# ---- rapidez: en la curva afloja un poco; arrancar cuesta
	var dsv := ds * (1.0 - .36 * clampf(ae / 1.5, 0.0, 1.0)) if s > 1.2 else ds
	if dsv > s: s = minf(dsv, s + float(G.A) * (1.0 - .6 * s / maxf(ds, 2.0)) * dt)
	else: s = maxf(dsv, s - float(G.F) * dt)
	p.vx = sin(h) * s; p.vz = cos(h) * s
func updatePlayer(p, dt: float) -> void:
	var mov0 = p.mov; p.mov = null   # v356: la maniobra solo sigue si el jugador llega hasta _mueve
	if cine and cine.p == p: p.vx *= .5; p.vz *= .5; return
	tackleChargeTick(p, dt); p.tcd -= dt; p.pcd -= dt; p.zapcd -= dt
	if p.star > 0:
		p.star -= dt
		if p.star <= 0: psfx("turbo_fin")
	for f in ["kickT", "touchVis", "slip", "volleyQ", "pide", "_sideT", "regT", "regCD", "blkCD", "chqCD", "tropT"]:
		if p.get(f) > 0: p.set(f, p.get(f) - dt)
	if p.gk: updateKeeper(p, dt); return
	if p.charging and ball.owner != p: p.charging = false; p.charge = 0
	if p.frozen > 0 or p.rooted > 0:
		if p.frozen > 0:
			p.frozen -= dt
			if p.frozen <= 0: psfx("hielo_rompe")
		if p.rooted > 0: p.rooted -= dt
		p.vx = 0.0; p.vz = 0.0; p.act = null; p.charging = false
		if ball.owner == p: loseBall(p, 0, 0)
		return
	if p.stun > 0:
		if RAYO_TUMBA and p.rayoT > 0 and not p.gk and p.stun <= dt * 1.5 and not (or0(p.tumb) > 0): p.rayoT = 0; volado(p, sin(p.face), cos(p.face), "tabla")
		p.stun -= dt; var f = maxf(0, 1 - 3 * dt)
		if or0(p.tumb) > 0:   # v348: en el aire no frena; en el pasto raspa parejo hasta parar
			_tumbo_mueve(p, dt); f = 1.0
			if p.stun <= 0: p.tumb = 0; p.stun = 0.0; p.rayoT = 0
		if or0(p.aireLibre) > 0:   # v331: sale volando del tornado: sin fricción mientras va en el aire
			if p.flyY > .3: f = 1.0
			else: p.aireLibre = 0
		p.vx *= f; p.vz *= f; movePlayer(p, dt); return
	if p.recover > 0: p.recover -= dt; p.vx *= .85; p.vz *= .85; movePlayer(p, dt); return
	if p.act: updateAct(p, dt); movePlayer(p, dt); return
	for z in zones:
		if z.kind == "enred" and z.team != p.team and z.caught < z.max and not (p.star > 0) and not (p.rooted > 0) and hypot(p.x - z.x, p.z - z.z) < z.r: z.caught += 1; rootP(p, 2.6 * z.S)
	var slow = 1.0
	for z in zones:
		if z.kind == "hielo" or z.kind == "enred": continue
		if z.team != p.team and hypot(p.x - z.x, p.z - z.z) < z.r:
			slow = minf(slow, .36 if z.kind == "lodo" else .45)
			if z.kind == "lodo" and hypot(p.vx, p.vz) > 2 and not (p.mudS > 0): p.mudS = 1.4; psfx("lodo_pisa")
			if p.mudS > 0: p.mudS -= dt
	var dvx = 0.0; var dvz = 0.0
	if isCtrl(p) and not gkManejando(p.team):
		var J = joyFor(p.team); var jx: float = -J.y; var jz: float = J.x; var m = hypot(jx, jz)
		var sp: float = RUN * p.spdMul * (p.dribMul if ball.owner == p else 1.0) * (.45 if p.charging else 1.0) * (1.35 if p.star > 0 else 1.0) * slow
		p.burstCd = or0(p.burstCd) - dt; p.burst = or0(p.burst) - dt
		if m > .55 and p.burstCd <= 0 and not p.charging:
			var cv = hypot(p.vx, p.vz); var dot: float = (p.vx * jx + p.vz * jz) / (cv * m) if cv > .1 else -1.0
			if cv < 1.6 or dot < -.25: p.burst = .22; p.burstCd = .7; dust(p.x, p.z)
		if p.burst > 0: sp *= 1.0 + .32 * clampf_((.22 - p.burst) / .1, .3, 1)   # v307: el arrancón sube en una décima, no en seco
		if (pressT if p.team == 0 else pressT1) > 0 and m < .2 and ball.owner and ball.owner.team != p.team:
			var dx: float = ball.x - p.x; var dz: float = ball.z - p.z; var l = hypot(dx, dz); if l == 0: l = 1
			dvx = dx / l * sp; dvz = dz / l * sp
		elif ball.deGk is float and ball.passTo == p and not ball.owner and not ball.gk and (m < .2 or T - ball.deGk < .45):   # v389: saque del portero: va solo por el balón mientras no toques la palanca
			var ra = aiTarget(p, dt)
			if ra:
				var ax: float = ra.tx - p.x; var az: float = ra.tz - p.z; var al := hypot(ax, az)
				if al > .3: var ak: float = minf(1, al / 1.2) * maxf(ra.spd, RUN) * p.spdMul * slow; dvx = ax / al * ak; dvz = az / al * ak
		elif m > .12:
			var k = stickZone(p, m); dvx = jx / m * k * sp; dvz = jz / m * k * sp
		if p.charging: p.charge = minf(1, p.charge + dt * 1.1 * p.chargeMul)
		if ball.owner == p: p.hold += dt
		if p.volleyQ > 0 and not p.remK and not armRemate(p): tryVolley(p)
		if remQ[p.team] > 0 and ball.owner != p and not p.remK and not ball.owner and armRemate(p): remQ[p.team] = 0.0
	else:
		var r = aiCarrier(p, dt) if ball.owner == p else aiTarget(p, dt); p._r = r
		if ball.owner != p and ball.passTo == p and ball.cross and ball.vy < 0:
			var near: bool = hypot(ball.x - p.x, ball.z - p.z) < 1.6 and ball.y < 2.6 and ball.y > .5
			if near and p.x * dirOf(p.team) > L - 20 and randf() < .6 * dt * 20: tryVolley(p)
		if not p.remK and ball.passTo == p and not ball.owner and p.x * dirOf(p.team) > L - (20.0 if ball.cross else 13.0) and randf() < (3.0 if ball.cross else .9) * dt: armRemate(p)
		if not r: r = {"tx": p.x, "tz": p.z, "spd": 0.0}
		if ball.owner != p and ball.passTo != p: r = _natural(p, r, dt)
		var dx2: float = r.tx - p.x; var dz2: float = r.tz - p.z; var l2 = hypot(dx2, dz2)
		var sp2: float = r.spd * p.spdMul * (p.dribMul if ball.owner == p else 1.0) * (1.35 if p.star > 0 else 1.0) * slow
		if l2 > .3:
			var k2 = minf(1, l2 / 1.5); dvx = dx2 / l2 * sp2 * k2; dvz = dz2 / l2 * sp2 * k2
		var vl0 = hypot(dvx, dvz)
		if vl0 > 1.0 and ball.owner != p:   # v343: rodea al compañero que tiene enfrente en vez de empujarlo
			for m in players:
				if m == p or m.team != p.team or m.gk: continue
				var mx0: float = m.x - p.x; var mz0: float = m.z - p.z; var ml = hypot(mx0, mz0)
				if ml > 2.4 or ml < .01 or (mx0 * dvx + mz0 * dvz) / (ml * vl0) < .5: continue
				var ld: float = -sgn(dvx * mz0 - dvz * mx0); if ld == 0: ld = 1.0
				var fu = (2.4 - ml) / 2.4 * vl0 * .8; var ax0 = -dvz / vl0 * ld * fu; var az0 = dvx / vl0 * ld * fu; dvx += ax0; dvz += az0
	# pidió remate pero todavía no lo alcanza a leer: corre a donde va a bajar el balón
	if not p.remK and isCtrl(p) and (p.volleyQ > 0 or remQ[p.team] > 0) and not ball.owner and not ball.gk and ball.lastTeam == p.team:
		var lp = landing_(ball, 1.2) if ball.y > 1.1 or ball.vy > 0 else {"x": ball.x + ball.vx * .35, "z": ball.z + ball.vz * .35}
		var dx3: float = lp.x - p.x; var dz3: float = lp.z - p.z; var l3 = hypot(dx3, dz3); var mx: float = RUN * p.spdMul * KREM.run * slow
		if l3 > .3: dvx = dx3 / l3 * mx; dvz = dz3 / l3 * mx
	if p.remK:
		remTick(p, dt); var K = p.remK
		if K:
			var left = maxf(.06, K.dur - K.t); var dx4: float = K.sx - p.x; var dz4: float = K.sz - p.z; var l4 = hypot(dx4, dz4)
			var mx2: float = RUN * p.spdMul * KREM.run * (1.35 if p.star > 0 else 1.0) * slow; var v = minf(mx2, l4 / left * 1.2)
			dvx = dx4 / l4 * v if l4 > .04 else 0.0; dvz = dz4 / l4 * v if l4 > .04 else 0.0
	p.wantFace = null
	if ball.owner == p:
		var I = null; var want = RUN
		if isCtrl(p):
			var J2 = joyFor(p.team); var mj = hypot(J2.x, J2.y)
			if mj > .15 and not p.aim: I = {"x": -J2.y / mj, "z": J2.x / mj}; want = RUN * stickZone(p, mj)
		else:
			var r2 = p._r
			if r2 and r2.spd > 0:
				var ix: float = r2.tx - ball.x; var iz: float = r2.tz - ball.z; var il = hypot(ix, iz)
				if il > .6: I = {"x": ix / il, "z": iz / il}; want = r2.spd
		if p.regT > 0 and p.regDir: I = p.regDir; want = RUN * {"corte": 1.12, "jalar": .75, "ruleta": 1.0}[p.regK]   # v343
		p.intent = I; p.intentSp = want
		var fd = I if I else (p.aim.dir if p.aim else {"x": sin(p.face), "z": cos(p.face)})
		var px: float = ball.x + ball.vx * .1 - fd.x * .5; var pz: float = ball.z + ball.vz * .1 - fd.z * .5
		var maxS: float = maxf(2.5, want) * p.spdMul * p.dribMul * (1.35 if p.star > 0 else 1.0) * slow * (.5 if p.charging else 1.0)
		var vx = 0.0; var vz = 0.0; var cap = maxS
		if I: vx = (px - p.x) * 6 + ball.vx; vz = (pz - p.z) * 6 + ball.vz
		else: vx = (px - p.x) * 3 + ball.vx * .5; vz = (pz - p.z) * 3 + ball.vz * .5; cap = minf(maxS, maxf(1.5, hypot(ball.vx, ball.vz)))
		var vl = hypot(vx, vz)
		if vl > cap: vx *= cap / vl; vz *= cap / vl
		dvx = vx; dvz = vz
		if I and hypot(ball.x - p.x, ball.z - p.z) < 1.35:   # v356: con el balón cerca manda la palanca; el balón lo va siguiendo
			var ade: float = (ball.x - p.x) * I.x + (ball.z - p.z) * I.z; var sv: float = cap * (1.0 if ade > .15 else .8); dvx = I.x * sv; dvz = I.z * sv
		if hypot(px - p.x, pz - p.z) < .8: p.wantFace = fd
	if p.turnK: dvx *= 1 - KTURN.slow; dvz *= 1 - KTURN.slow
	elif p.windK: dvx *= 1 - KPREP.frena; dvz *= 1 - KPREP.frena
	if p.remK or p.windK or p.turnK or p.regT > 0 or slow < 1:   # remates, regates y lodo: como antes (llegan justo a tiempo)
		var acc = minf(1, (2.5 if slow < 1 else ((22.0 if p.burst > 0 else 14.0) if isCtrl(p) else (12.0 if ball.owner == p else 10.5))) * dt)   # v311: giros con más peso
		# v307: inercia: al cambiar de sentido con velocidad, frena y derrapa antes de arrancar al otro lado (no gira en seco)
		var vsp := hypot(p.vx, p.vz)
		if vsp > 3.5 and slow >= 1:
			var dl := hypot(dvx, dvz)
			if dl > .5:
				var cosd: float = (p.vx * dvx + p.vz * dvz) / (vsp * dl)
				if cosd < .3: acc *= lerpf(.55, .8, clampf_((cosd + 1) / 1.3, 0, 1)) if not isCtrl(p) else lerpf(.7, .9, clampf_((cosd + 1) / 1.3, 0, 1))
		p.vx += (dvx - p.vx) * acc; p.vz += (dvz - p.vz) * acc
	else: _mueve(p, dvx, dvz, dt, mov0)
	var spd = hypot(p.vx, p.vz)
	if p.remK: _turn_to(p, p.remK.face, 14 * dt)
	elif p.turnK or p.windK or p.kickT > 0 or p.mov: pass
	elif p.wantFace: _turn_to(p, atan2(p.wantFace.x, p.wantFace.z), 20 * dt)
	elif ball.passTo == p and not ball.owner and not ball.gk and hypot(ball.x - p.x, ball.z - p.z) < 14:
		var tb = atan2(ball.x - p.x, ball.z - p.z); var tg = atan2(dirOf(p.team), 0); var dg = angD(tg, tb)
		_turn_to(p, tb + clampf_(dg, -.5, .5) * .5, 12 * dt)
	elif spd > .6: _turn_to(p, atan2(p.vx, p.vz), (22.0 if isCtrl(p) else 15.0) * dt)
	elif ball.owner != p:
		var lk = p.gestAt if (p.gest and p.gestAt) else ball
		_turn_to(p, atan2(lk.x - p.x, lk.z - p.z), 6 * dt)
	movePlayer(p, dt); tryPick(p)
# v343: choque entre rivales que corren: pesa el tamaño y la velocidad. Leve = tropieza, fuerte = al piso. El que lleva el balón lo puede soltar
const PEQ := ["vikingo", "goblin", "duende", "hongo", "monje", "momia"]
func masaDe(p) -> float:
	if not p.card: return 1.0
	return .75 if PEQ.has(p.card.id) else (1.6 if HEAVY.has(p.card.id) else 1.0)
func radioDe(p) -> float:   # medio cuerpo: los grandes ocupan más
	if p._rad > 0: return p._rad
	var m = masaDe(p); p._rad = .69 if m > 1.2 else (.53 if m < .9 else .59); return p._rad
func bump(a, b, nx: float, nz: float) -> void:
	for p in [a, b]:
		if p.gk or p.act or p.stun > 0 or p.flyY > .05 or p.chqCD > 0 or p.star > 0 or p.regT > 0 or p.frozen > 0 or p.rooted > 0 or p.remK: return
	var vn: float = (a.vx - b.vx) * nx + (a.vz - b.vz) * nz
	if vn < 3.0: return
	var ma = masaDe(a); var mb = masaDe(b); choques += 1; var piso := false
	var cx: float = (a.x + b.x) / 2; var cz: float = (a.z + b.z) / 2
	for par in [[a, mb, -1.0], [b, ma, 1.0]]:
		var p = par[0]; var imp: float = vn * 1.15 * par[1] / (ma + mb); var ux: float = nx * par[2]; var uz: float = nz * par[2]
		p.chqCD = .8; var llevaba: bool = ball.owner == p
		if imp > 4.6:
			piso = true; knock(p, ux, uz, imp * .8, .7); embestido(p, ux, uz, .0 if imp < 7.0 else .5, "choque", b if p == a else a); var fr := clampf(imp / 9.0, .5, 1.0); p.vx *= fr; p.vz *= fr
		else:
			p.vx += ux * imp; p.vz += uz * imp
			if imp > 2.6:
				p.tropT = .35
				if llevaba and randf() < .5: loseBall(p, ux, uz); ball.vx *= .5; ball.vz *= .5; ball.vy = 1.8
	sfx("hit"); _fx("golpe", [cx, cz, nx, nz, .8 if piso else .4, 2 if vn > 9.0 else 1])
	if piso: hitstop = maxf(hitstop, .05); shakeAmt = maxf(shakeAmt, .3);
func separate() -> void:
	for i in players.size():
		var a = players[i]
		for j in range(i + 1, players.size()):
			var b = players[j]
			var dx: float = b.x - a.x; var dz: float = b.z - a.z; var d = hypot(dx, dz); var m = radioDe(a) + radioDe(b)
			if a.team != b.team and d < m + .12 and d > .001: bump(a, b, dx / d, dz / d)
			if d < m and d > .001:
				var o = (m - d) / 2; var nx = dx / d; var nz = dz / d; var wa := 1.0; var wb := 1.0
				if a.gk != b.gk: wa = 0.0 if a.gk else 2.0; wb = 0.0 if b.gk else 2.0   # v396: al portero nadie lo mueve
				a.x -= nx * o * wa; a.z -= nz * o * wa; b.x += nx * o * wb; b.z += nz * o * wb

# jugador sin malla (la vista le pone su titán)
func newPlayerState(team: int, gk: bool, idx: int, card, lvl := 1, slot = null) -> SObj:
	var p = SObj.new({"team": team, "gk": gk, "idx": idx, "card": card, "slot": slot, "oop": (not gk) and card != null and slot != null and card.get("pos") != slot.r, "lvl": lvl,
		"x": 0.0, "z": 0.0, "vx": 0.0, "vz": 0.0, "face": PI / 2 if team == 0 else -PI / 2, "stun": 0.0, "slip": 0.0, "star": 0.0, "act": null, "actT": 0.0, "actDir": {"x": 1.0, "z": 0.0}, "hitSet": [],
		"recover": 0.0, "tcd": 0.0, "pcd": 0.0, "react": 0.0, "charge": 0.0, "charging": false, "chargeTarget": 1.0, "kickT": 0.0, "anim": randf() * 6, "think": 0.0, "hold": 0.0, "dive": 0.0, "diveDir": 1.0,
		"zapcd": 0.0, "volleyQ": 0.0, "celebrate": 0.0, "homeX": 0.0, "homeZ": 0.0, "_turnFrom": null, "aimFace0": null, "kickF0": null, "_th": null, "remK": null, "queue": null, "turnK": null, "windK": null,
		"intent": null, "aim": null, "distrib": null, "plan": null, "qteRes": null, "contraT": 0.0, "_mark": null, "_r": null, "gest": null, "wantFace": null, "swipeTgt": null, "crossSpot": null})
	applyStats(p); return p
func applyStats(p) -> void:
	var c = p.card; var b: float = (p.lvl - 1) * 3
	var S = func(k): return maxf(20, minf(99, c.st.get(k, 50) + b - (6 if p.oop else 0))) if c else 55.0
	if p.gk:
		p.spdMul = .8 + S.call("vel") * .004; p.keepMul = .7 + S.call("ref") * .006; p.reachMul = .8 + S.call("alc") * .004; p.salMul = .8 + S.call("sal") * .004; p.passErr = maxf(0, (90 - S.call("pas")) * .004)
		p.knockRes = 1.3 - S.call("fis") * .006; p.shotMul = 1.0; p.shotErr = 0.0; p.chargeMul = 1.0; p.dribMul = 1.0; p.dodge = 0.0; p.defReach = 1.0; p.defMul = 1.0; p.fisMul = 1.0; return
	p.spdMul = .78 + S.call("vel") * .0045; p.dribMul = .8 + S.call("reg") * .0022; p.dodge = maxf(0, (S.call("reg") - 55) / 180)
	p.shotMul = .8 + S.call("tir") * .004; p.shotErr = maxf(0, (85 - S.call("tir")) * .035); p.chargeMul = (.8 + S.call("tir") * .004) * (1.4 if c and c.get("trait") == "carga" else 1.0)
	p.passErr = maxf(0, (90 - S.call("pas")) * .004); p.defReach = .85 + S.call("def") * .003; p.defMul = .6 + S.call("def") * .008
	p.fisMul = .7 + S.call("fis") * .006; p.knockRes = 1.3 - S.call("fis") * .006; p.aereo = c != null and c.get("trait") == "aereo"; p.keepMul = 1.0; p.reachMul = 1.0; p.salMul = 1.0
# 3 niveles de vuelo (normal / fuerte / brutal)
func launch(p, vy: float) -> void:
	if vy >= 3 and not (p.flyY > .05): sfx("knock")
	var tier = 2 if vy >= 8 else (1 if vy >= 5.5 else 0)
	if not p.gk:
		p.flyTier = tier; p.stun = maxf(or0(p.stun), 2.1 if tier == 2 else (1.75 if tier == 1 else minf(1.5, .9 + vy * .1)))
		if tier: var k = 1.45 if tier == 2 else 1.2; p.vx *= k; p.vz *= k
		if tier == 2: hitstop = maxf(hitstop, .1); shakeAmt = maxf(shakeAmt, .75); popText("¡KO!", p.x, 3, p.z, "#ffd23a", 30)
		elif tier == 1: hitstop = maxf(hitstop, .07); shakeAmt = maxf(shakeAmt, .5)
	p.flyVy = vy; p.flyY = maxf(or0(p.flyY), .01); p.flySpin = rand(7, 12) * (1 if randf() < .5 else -1); p.flyRot = 0.0

# ================== CICLO DEL PARTIDO ==================
const X2T := 45.0
var x2said := false
var otTime := OT_T
var hands := [[], []]; var queues := [[], []]; var plvl := [{}, {}]
func deal(deck0: Array, deck1: Array) -> void:
	var a := deck0.duplicate(); a.shuffle(); hands[0] = a.slice(0, 4); queues[0] = a.slice(4)
	var b := deck1.duplicate(); b.shuffle(); hands[1] = b.slice(0, 4); queues[1] = b.slice(4)
func update(dt: float) -> void:
	if hitstop > 0: hitstop -= dt; return
	if pause > 0:
		pause -= dt; _fx("ball_in_net", [dt])
		for p in players:
			if p.celebrate > 0: p.celebrate -= dt
		_fx("react_update", [dt])
		if pause <= 0 and pause_cb:
			var cb: Callable = pause_cb; pause_cb = null; cb.call()
		return
	if not overtime:
		time -= dt
		if time <= X2T and not x2said: x2said = true; _fx("show_big", ["¡Energía x2!", "#e08bff"]); sfx("power")
		if time <= 0:
			time = 0.0
			if score[0] == score[1]:
				overtime = true; otTime = OT_T; _fx("show_big", ["¡Gol de oro!", "#fff"]); sfx("whistle"); pause = 1.8; pause_cb = func(): kickoff(0 if randf() < .5 else 1)
				return
			endGame(); return
	else:
		otTime -= dt
		if otTime <= 0: endGame(); return
	var rate = (2.0 if time <= X2T or overtime else 1.0) / 2.8
	energy[0] = minf(10, energy[0] + rate * dt); energy[1] = minf(10, energy[1] + rate * dt * D.ai)
	pressT -= dt; pressT1 -= dt
	for t in [0, 1]:
		if shield[t] > 0 and shield[t] - dt <= 0: psfx("escudo_fin")
	shield[0] -= dt; shield[1] -= dt
	if not H1 and not NOCARDS:
		aiCards(dt, 1)
		if AI0: aiCards(dt, 0)
	updateControl(dt); updateAim(dt)
	for p in players: updatePlayer(p, dt); runQueue(p, dt)
	contestBall(dt); separate(); updateBall(dt)
	for t in traps:
		t.life -= dt
		for p in players:
			if p.team == t.team or p.gk or p.stun > 0 or p.star > 0: continue
			if hypot(p.x - t.x, p.z - t.z) < 1.7:   # v332: cáscara más grande
				p.act = null; loseBall(p, 0, 0); t.life = 0; var hp := hypot(p.vx, p.vz); var px: float = p.vx * 1.4; var pz: float = p.vz * 1.4
				if hp < .5: px = sin(p.face); pz = cos(p.face)
				p.face = atan2(px, pz); volado(p, px, pz, "resbalon", .8 + hp * .06)
				_fx("peel_fly", [t.mesh, px, pz]); t.mesh = null; popText("¡Resbalón!", p.x, 2.4, p.z, "#ffe14d"); psfx("cascara"); sfx("slip"); break
	for t in traps:
		if t.life <= 0 and t.mesh: vxRemove(t.mesh)
	traps = traps.filter(func(t): return t.life > 0)
	for z in zones:
		z.life -= dt; _fx("vx_zone", [z])
		if z.life <= 0: vxRemove(z.get("mesh"))
	zones = zones.filter(func(z): return z.life > 0)
	updatePowers(dt); updatePowers2(dt); updateObstacles(dt)
	effects = effects.filter(func(e): return not e.done)
func endGame() -> void:
	state = "end"; _fx("end_game", [score[0], score[1]])

# goles (index.html onGoal): marcador, festejo y saque del que recibió
var goal_lock := false
func onGoal(team: int) -> void:
	if goal_lock or state != "play" or pause > 0: return
	goal_lock = true
	var scorer = ball.lastTeam
	scoreGoal(team)
	for p in players:
		if p.team == team and not p.gk: p.celebrate = 2.6
		p.react = ["saltos", "avion", "rodillas", "puno"][randi() % 4] if p.team == team else ["cabeza", "arrodillado", "sentado", "enojado"][randi() % 4]
	_fx("goal", [team, scorer])
	ball.vx *= .3; ball.vz *= .3
	pause = 2.6
	pause_cb = func():
		goal_lock = false
		if overtime: endGame()
		else: kickoff(1 - team)

# ================== CONTROLES (botones y apuntado) ==================
var SIMSLOW := 1.0; var ARC_GRACE := 0.0; var BOT_ARC := .4
const ARC_DUR := 1.05; const ARC_Y := .16
func gkArcStart(k) -> void:
	if k.gkArc: return
	var st: float = k.card.st.get("ref", 70) if k.card and k.card.has("st") else 70.0
	k.gkArc = {"t": 0.0, "g": clampf_(.055 + (st - 50) * .0008, .05, .09)}; k.qteRes = null; _fx("start_qte", [k])
func simGkTap(t, zn = null) -> void:
	var k = keeperOf(t)
	if not k or not k.gkArc: return
	if not zn or not "gyr".contains(zn): zn = arcZone(minf(1, k.gkArc.t / ARC_DUR), k.gkArc.g)
	k.gkArc = null; k.qteRes = "ok" if zn == "g" else ("half" if zn == "y" else "fail"); _fx("gk_arc_fx", [k, zn])
func arcTick(rdt: float) -> void:
	for t in [0, 1]:
		var k = keeperOf(t)
		if not k or not k.gkArc: continue
		k.gkArc.t += rdt
		if not ball.super or ball.owner or ball.gk or state != "play": k.gkArc = null; _fx("gk_arc_fx", [k, null]); continue
		if k.gkArc.t >= ARC_DUR + ARC_GRACE: simGkTap(t, "r")
func arcZone(n: float, g: float) -> String:
	var c = absf(n - .5); return "g" if c <= g else ("y" if c <= g + ARC_Y else "r")
func arcEnd(u) -> void:
	if u and u._arc: u._arc = false; _fx("arc_fx", [u, 0])
func simStartAim(t, type: String, key: String) -> void:
	var u = ctrlOf(t); u.aimFace0 = u.face; u.aim = {"type": type, "key": key, "power": 0.0, "t": 0.0, "dir": aimDefault(u, type), "arc": null}
	if type == "shot": u.charging = true; u.charge = 0
func simUpdateAim(t, dt: float) -> void:
	var u = ctrlOf(t); var J = joyFor(t); var a = u.aim if u else null
	if not a: return
	if ball.owner != u or u.stun > 0: u.aim = null; u.charging = false; arcEnd(u); return
	if a.arc:
		a.arc.t += dt / SIMSLOW; u.vx = 0.0; u.vz = 0.0
		if a.arc.t >= ARC_DUR + ARC_GRACE: simReleaseAim(t, "r"); return
	a.t += dt; a.power = minf(1, a.power + dt / 1.1 * (u.chargeMul if a.type == "shot" and u.chargeMul else 1.0))
	if a.type == "shot": u.charge = a.power
	if a.type == "shot" and not a.arc and a.power >= 1 and energy[t] >= SUPER_COST and not (u.star > 0) and not superNext[t] and state == "play":
		var st: float = u.card.st.get("tir", 60) if u.card and u.card.has("st") else 60.0
		a.arc = {"t": 0.0, "g": clampf_(.055 + (st - 50) * .0008, .05, .09)}; u._arc = true; _fx("arc_fx", [u, 1])
	var m = hypot(J.x, J.y); a.dir = {"x": -J.y / m, "z": J.x / m} if m > .25 else aimDefault(u, a.type)
func updateAim(dt: float) -> void:
	simUpdateAim(0, dt)
	if H1: simUpdateAim(1, dt)
func simReleaseAim(t, zf = null) -> void:
	var u = ctrlOf(t); var a = u.aim if u else null
	if not a: return
	u.aim = null; u.charging = false; arcEnd(u)
	if ball.owner != u: return
	var tap: bool = a.t < .13; var pw = null if tap else a.power
	if a.type == "shot":
		var d = dirOf(u.team); var gx = d * L; var fwd: float = a.dir.x * d; var az = 0.0
		if fwd > .15: az = u.z + a.dir.z / a.dir.x * (gx - u.x)
		else: az = clampf_(a.dir.z * 6, -GW, GW)
		az = clampf_(az, -(GW + 2.5), GW + 2.5)
		var aim = {"az": az}
		if a.arc: aim["zone"] = zf if zf and "gyr".contains(zf) else arcZone(minf(1, a.arc.t / ARC_DUR), a.arc.g)
		shoot(u, .55 if tap else pw, null, aim); u.charge = 0
	elif a.type == "pass": passAim(u, pw, a.dir)
	else: crossAim(u, pw, a.dir)
# botones: a = Tiro / Entrada, b = Pase / Cambiar, c = Centro / Presionar
func simBtnDown(t, k: String) -> void:
	var J = joyFor(t)
	if ball.gk and ball.gk.team == t and not ball.gk.distrib and state == "play":
		if k == "r": return
		var mj = hypot(J.x, J.y); var dir = {"x": -J.y / mj, "z": J.x / mj} if mj > .25 else null
		keeperDistribute(ball.gk, "largo" if k == "a" else ("auto" if k == "b" else "mano"), dir); return
	var u = ctrlOf(t)
	if state != "play" or pause > 0 or not u: return
	if u.stun > 0 or u.act or u.recover > 0: return
	var atk = attackMode(t); var has: bool = ball.owner == u
	if k == "a":
		if atk:
			if has and u.queue and (u.queue.fn in ["pass", "centro", "centroSpot", "passAim", "crossAim"]): remQ[t] = 1.2; return
			if has: simStartAim(t, "shot", "a")
			elif not u.remK and not armRemate(u): u.volleyQ = 1.1; tryVolley(u)
		elif u.tcd <= 0: u.tChg = 1e-4
	if k == "r":
		if has:
			var mr = hypot(J.x, J.y); regate(u, {"x": -J.y / mr, "z": J.x / mr} if mr > .25 else null)
		return
	if k == "b":
		if atk:
			if has: simStartAim(t, "pass", "b")
		else: switchMate(t)
	if k == "c":
		if atk:
			if has: simStartAim(t, "cross", "c")
		else:
			if t == 0: pressT = 2.5
			else: pressT1 = 2.5
			popText("¡Presión!", u.x, 2.6, u.z, "#ffb3e6")
func simBtnUp(t, k: String, zn = null) -> void:
	var u = ctrlOf(t)
	if u and k == "a" and u.tChg > 0: tackleRelease(u); return
	if u and u.aim and u.aim.key == k: simReleaseAim(t, zn)

# ================== ARMAR UN PARTIDO ==================
# equipo: {gk: carta, f: [cartas], form: nombre de formación}; carta: {id, pos, st:{vel,reg,tir,pas,def,fis,ref,alc,sal}, trait}
const FORMS := {
	"diamante": [{"x": -16.0, "z": 0.0, "r": "DEF"}, {"x": -9.0, "z": -8.0, "r": "MED"}, {"x": -9.0, "z": 8.0, "r": "MED"}, {"x": -3.0, "z": 0.0, "r": "DEL"}],
	"cuadrado": [{"x": -15.0, "z": -6.0, "r": "DEF"}, {"x": -15.0, "z": 6.0, "r": "DEF"}, {"x": -4.0, "z": -6.0, "r": "DEL"}, {"x": -4.0, "z": 6.0, "r": "DEL"}],
	"ataque": [{"x": -15.0, "z": 0.0, "r": "DEF"}, {"x": -9.0, "z": 0.0, "r": "MED"}, {"x": -3.0, "z": -7.0, "r": "DEL"}, {"x": -3.0, "z": 7.0, "r": "DEL"}],
}
func new_match(sq0: Dictionary, sq1: Dictionary, diff := "normal", deck0 := [], deck1 := [], lv0 := {}, lv1 := {}) -> void:
	plvl = [lv0.duplicate(), lv1.duplicate()]
	deal(deck0, deck1); effects = []; traps = []; zones = []; walls = []
	D = DIFF[diff]; players = []; ball = newBall(); score = [0, 0]; energy = [5.0, 5.0]; time = MATCH_T; overtime = false; state = "play"; x2said = false
	var i = 0
	for t in [0, 1]:
		var sq: Dictionary = sq0 if t == 0 else sq1
		var form: Array = FORMS.get(sq.get("form", "diamante"), FORMS["diamante"])
		players.append(newPlayerState(t, true, i, sq.gk, sq.get("lvl", 1))); i += 1
		for n in sq.f.size():
			players.append(newPlayerState(t, false, i, sq.f[n], sq.get("lvl", 1), form[n % form.size()])); i += 1
	kickoff(0)

# un paso de simulación (60 por segundo, como la web)
var _acc := 0.0
func step(rdt: float) -> int:
	if state != "play": return 0
	_acc += minf(rdt, .25); var n = 0
	while _acc >= SIM_STEP and n < 8:
		update(SIM_STEP); _acc -= SIM_STEP; n += 1
		T += SIM_STEP
	arcTick(rdt)
	return n

# ================== PODERES (match.js: playCard, castSpell, updatePowers...) ==================
# Lo visual lo dibuja la vista con vx(nombre, args) (devuelve un nodo o null) y vxRemove(nodo).
func vx(n: String, args := []):
	if fx and fx.has_method("vx"): return fx.vx(n, args)
	return null
func vxRemove(m) -> void:
	if m and fx and fx.has_method("vx_remove"): fx.vx_remove(m)
func spellLvl(team, k) -> int: return int(plvl[team].get(k, 1))
# v326: nivel de los poderes (1 a NIV_MAX). Cada poder sube distinto:
#  S  = fuerza y duración (aturdido, congelado, empujón, vida del efecto): +5 % por nivel  -> nivel máximo 1.5x
#  RS = alcance (radio): +3 % por nivel -> nivel máximo 1.3x
#  y lo propio de cada uno: el rayo alcanza más jugadores (2 -> 4), la enredadera atrapa más (2 -> 4),
#  la bola de picos rebota más y va más rápido, el meteorito y la bomba empujan más fuerte.
const NIV_MAX := 11
func nivS(team, k) -> float: return 1.0 + (clampi(spellLvl(team, k), 1, NIV_MAX) - 1) * .05
func nivR(team, k) -> float: return 1.0 + (clampi(spellLvl(team, k), 1, NIV_MAX) - 1) * .03
func nivT(team, k) -> float: return (clampi(spellLvl(team, k), 1, NIV_MAX) - 1) / float(NIV_MAX - 1)   # 0 en nivel 1, 1 en el máximo
func playCard(team: int, i: int, x: float, z: float) -> bool:
	if i < 0 or i >= hands[team].size(): return false
	var k: String = hands[team][i]; var c: Dictionary = CARDS[k]
	if energy[team] < c.cost: return false
	energy[team] -= c.cost; castSpell(k, team, clampf_(x, -L, L), clampf_(z, -HW, HW))
	queues[team].append(k); hands[team][i] = queues[team].pop_front(); _fx("cards_changed", [team]); return true
func casterOf(t):
	var u = ctrlOf(t)
	if u and not u.gk: return u
	var best = null; var bd := 1e9
	for p in fieldOf(t):
		var d := hypot(p.x - ball.x, p.z - ball.z)
		if d < bd: bd = d; best = p
	return best
func rootP(p, dur: float) -> void:
	p.rooted = maxf(or0(p.rooted), dur); p.vx = 0.0; p.vz = 0.0; p.act = null; p.charging = false
	if ball.owner == p: loseBall(p, 0, 0)
	if ball.gk == p: ball.gk = null; ball.vy = 3.0
	vx("wrap", [p, dur]); popText("¡Atrapado!", p.x, 2.6, p.z, "#8fe36a", 18); psfx("enredadera")
func castSpell(k: String, team: int, x: float, z: float) -> void:
	var opp := players.filter(func(p): return p.team != team); var S := nivS(team, k); var RS := nivR(team, k); var NT := nivT(team, k)
	if k == "bomba":
		var r: float = CARDS.bomba.r * RS; var d := dirOf(team); var E := {"x": x, "z": z, "team": team, "S": S, "RS": RS}
		vx("bomb", [x, z, r, d, x - d * 9]); effects.append(SObj.new({"type": "bombT", "t": 0.0, "E": E})); psfx("bomba_cae"); psfx("bomba_mecha")
	elif k == "cascara":
		traps.append(SObj.new({"x": x, "z": z, "team": team, "life": 25 * S, "mesh": vx("peel", [x, z])})); sfx("touch")
	elif k == "rayo":
		var r2: float = CARDS.rayo.r * RS; vx("storm", [x, z, r2]); ringFx(x, z, r2, 0x7fe8ff, .4); psfx("rayo_carga")
		var vic := sort_by(opp.filter(func(p): return hypot(p.x - x, p.z - z) < r2), func(p): return hypot(p.x - x, p.z - z)).slice(0, 2 + int(round(NT * 2)))   # nivel: 2 -> 4 jugadores
		if vic.is_empty(): effects.append(SObj.new({"type": "strike", "t": .38, "x": x, "z": z, "team": team, "S": S, "p": null}))
		for n in vic.size(): effects.append(SObj.new({"type": "strike", "t": .4 + n * .22, "p": vic[n], "team": team, "S": S}))
		shakeAmt = maxf(shakeAmt, .4)
	elif k == "hielo":
		var r3: float = CARDS.hielo.r * RS; sfx("slip"); zones.append(SObj.new({"x": x, "z": z, "r": r3, "team": team, "life": 2.8 * S, "mesh": vx("ice_zone", [x, z, r3]), "kind": "hielo"}))
		var n2 := 0
		for p in opp:
			if p.star > 0 or hypot(p.x - x, p.z - z) > r3: continue
			p.frozen = maxf(or0(p.frozen), (1.8 if p.gk else 2.8) * S); p.stun = 0.0; p.act = null; p.charging = false; p.vx = 0.0; p.vz = 0.0
			if ball.owner == p: loseBall(p, 0, 0)
			vx("freeze", [p, p.frozen]); n2 += 1
		if n2: popText("¡Congelados!" if n2 > 1 else "¡Congelado!", x, 2.6, z, "#bff3ff", 22); psfx("congelar")
		burst(x, .5, z, 0xdff7ff, 16, 6); psfx("hielo")
	elif k == "turbo":
		for p in fieldOf(team): p.star = 5 * S; burst(p.x, 1, p.z, 0xffe14d, 10, 5); vx("turbo", [p, 5 * S])
		popText("¡Turbo!", x, 2, z, "#ffe14d", 22); psfx("turbo"); sfx("power")
	elif k == "escudo":
		if not (shield[team] > 0): vx("shield", [team, 7 * S])
		shield[team] = 7 * S; var g = keeperOf(team); popText("¡Escudo!", g.x, 2.8, g.z, "#7fe8ff", 20); psfx("escudo"); sfx("power")
	elif k == "punetazo":
		var tgt = null; var bd: float = CARDS.punetazo.r * RS
		for p in opp:
			var dd := hypot(p.x - x, p.z - z)
			if dd < bd: bd = dd; tgt = p
		var tg0 = tgt if tgt else {"x": x, "z": z}; targetFx(tg0.x, tg0.z, 1.3, 0xff3b4e, .34)
		var gl = vx("glove", [x - dirOf(team) * 7, 9.0, z])
		effects.append(SObj.new({"type": "glove", "mesh": gl, "t": 0.0, "dur": .32, "team": team, "S": S, "tgt": tgt, "x": x, "z": z, "sx": x - dirOf(team) * 7, "sy": 9.0, "sz": z})); psfx("punetazo_sale")
	elif k == "tornado":
		var a := rand(0, 6.28)
		# v330: persigue al rival con balón (o al más cercano) con curvas; al atraparlo sigue de largo y luego se muere encogiéndose
		effects.append(SObj.new({"type": "tornado", "mesh": vx("tornado", [x, z]), "x": x, "z": z, "vx": cos(a) * 1.6, "vz": sin(a) * 1.6,
			"h": a, "sp": 4.0 + 1.4 * NT, "fase": 0, "caza": 6.0 + 3.0 * NT, "deriva": 3.5, "muere": 1.8, "ft": 0.0, "esc": 0.0, "tg": null, "sem": rand(0, 50),
			"life": 99.0, "team": team, "S": S, "r": CARDS.tornado.r * RS, "caught": {}}))
		psfx("tornado"); sfx("power"); popText("¡Tornado!", x, 3, z, "#dff4ff", 22)
	elif k == "meteorito":
		var d2_ := dirOf(team); var msx := x - d2_ * 16; var msz := z + rand(-6, 6)
		effects.append(SObj.new({"type": "meteor", "mesh": vx("meteor", [msx, 30.0, msz]), "warn": vx("meteor_warn", [x, z, CARDS.meteorito.r * RS]), "x": x, "z": z, "t": 0.0, "dur": 1.25, "team": team, "S": S, "RS": RS, "sx": msx, "sy": 30.0, "sz": msz}))
		psfx("meteorito_cae"); popText("¡Cuidado!", x, 2.5, z, "#ff7a4a", 20)
	elif k == "lodo":
		var r4: float = CARDS.lodo.r * RS; zones.append(SObj.new({"x": x, "z": z, "r": r4, "team": team, "life": 7 * S, "mesh": vx("mud", [x, z, r4]), "kind": "lodo"}))
		psfx("lodo"); sfx("slip"); popText("¡Lodazal!", x, 2, z, "#c08a5a", 20)
	elif k == "enredadera":
		var r5: float = CARDS.enredadera.r * RS
		zones.append(SObj.new({"x": x, "z": z, "r": r5, "team": team, "life": 8 * S, "mesh": vx("vines", [x, z, r5]), "kind": "enred", "caught": 0, "max": 2 + int(round(NT * 2)), "S": S}))
		psfx("enredadera"); sfx("slip"); popText("¡Enredadera!", x, 2.2, z, "#8fe36a", 20)
	elif k == "rafaga":
		var u = casterOf(team); var ox: float = u.x if u else x - dirOf(team) * 8; var oz: float = u.z if u else z
		var dx := x - ox; var dz := z - oz; var dl := hypot(dx, dz)
		if dl < 1: dx = dirOf(team); dz = 0; dl = 1
		dx /= dl; dz /= dl; var ln := maxf(10, dl + 5)
		effects.append(SObj.new({"type": "gust", "ox": ox, "oz": oz, "dx": dx, "dz": dz, "len": ln, "w": CARDS.rafaga.r * RS, "t": 0.0, "team": team, "S": S, "hit": [], "ballHit": false, "mesh": vx("gust", [ox, oz, dx, dz, ln, CARDS.rafaga.r * RS])}))
		psfx("rafaga"); sfx("power"); popText("¡Ráfaga!", x, 2.4, z, "#dff4ff", 20)
	elif k == "iman":
		effects.append(SObj.new({"type": "magnet", "team": team, "S": S, "life": 4 * S, "mesh": vx("magnet", [team]), "pulled": false})); psfx("iman"); sfx("power")
		var c = casterOf(team) if casterOf(team) else fieldOf(team)[0]
		if c: popText("¡Imán!", c.x, 2.8, c.z, "#ff6a7a", 22)
	elif k == "bolapicos":
		var u2 = casterOf(team); var ox2: float = u2.x if u2 else x - dirOf(team) * 10; var oz2: float = u2.z if u2 else z
		var dx2 := x - ox2; var dz2 := z - oz2; var dl2 := hypot(dx2, dz2)
		if dl2 < 1: dx2 = dirOf(team); dz2 = 0; dl2 = 1
		dx2 /= dl2; dz2 /= dl2; var sx := clampf_(ox2 + dx2 * 1.6, -L + 1, L - 1); var sz := clampf_(oz2 + dz2 * 1.6, -HW + 1, HW - 1)
		effects.append(SObj.new({"type": "spike", "x": sx, "z": sz, "vx": dx2 * (15 + 4 * NT), "vz": dz2 * (15 + 4 * NT), "r": CARDS.bolapicos.r * RS, "team": team, "S": S, "bounces": 0, "maxb": 2 + int(round(NT * 2)), "life": 7.0 + 2.0 * NT, "hit": [], "mesh": vx("spike", [sx, sz])}))
		psfx("bolapicos"); sfx("kick"); popText("¡Bola de picos!", sx, 2.6, sz, "#ffcc66", 20)
	elif k == "superbalon":
		if not superNext[team]: vx("super_aura", [team])
		superNext[team] = true; var c2 = ball.owner if ball.owner else fieldOf(team)[0]; popText("¡Súper balón listo!", c2.x, 2.8, c2.z, "#ffcc33", 18); psfx("superbalon_carga")
func updatePowers(dt: float) -> void:
	for e in effects:
		if e.type == "bombT":
			e.t += dt
			if e.t >= .92: e.done = true; explode(e.E)
			continue
		if e.type == "strike":
			e.t -= dt
			if e.t > 0: continue
			e.done = true; var p = e.p; var x: float = p.x if p else e.x; var z: float = p.z if p else e.z
			vx("bolt", [x, z]); shakeAmt = maxf(shakeAmt, .7); hitstop = maxf(hitstop, .05); psfx("rayo"); sfx("zap"); sfx("hit")
			if p and p.star <= 0:
				if p.gk:
					p.stun = 1.8
					if ball.gk == p: ball.gk = null; ball.vy = 4.0; ball.vx = rand(-4, 4); ball.vz = rand(-4, 4)
				else: p.stun = maxf(p.stun, 1.6 * e.S); p.act = null; p.vx = 0.0; p.vz = 0.0; loseBall(p, 0, 0); p.rayoT = 1   # v308: se electrocuta parado, no se cae (ver RAYO_TUMBA)
				p.elecT = maxf(or0(p.elecT), p.stun if not p.gk else 1.8); popText("¡Rayo!", p.x, 2.8, p.z, "#bff6ff", 22)
			continue
		if e.type == "glove":
			e.t += dt; var k := minf(1, e.t / e.dur); var tx: float = e.tgt.x if e.tgt else e.x; var tz: float = e.tgt.z if e.tgt else e.z
			_fx("vx_glove", [e, k, tx, tz])
			if k >= 1 and not e.hit:
				e.hit = true; var d := dirOf(e.team)
				if e.tgt:
					var pp = e.tgt
					if knock(pp, d, rand(-.4, .4), 17 * e.S, 1.6):
						if pp.gk: launch(pp, 6)
						else: volado(pp, d, rand(-.4, .4), "puno", .85 + .15 * e.S)
					burst(pp.x, 1.5, pp.z, 0xffe14d, 22, 9)
				ringFx(tx, tz, 3, 0xffe14d, .3); shakeAmt = maxf(shakeAmt, .8); hitstop = .09; psfx("punetazo"); sfx("hit")
			if e.hit:
				e.t2 = or0(e.t2) + dt; _fx("vx_glove_after", [e, dt])
				if e.t2 > .4: e.done = true; vxRemove(e.mesh)
		if e.type == "tornado":
			e.ft += dt
			# fases: 0 = persigue, 1 = sigue de largo (deriva), 2 = se muere encogiéndose
			if e.fase == 0 and e.ft > e.caza: e.fase = 1; e.ft = 0.0
			elif e.fase == 1 and e.ft > e.deriva: e.fase = 2; e.ft = 0.0
			e.esc = minf(1.0, e.esc + dt * 2.5) if e.fase < 2 else maxf(0.0, 1.0 - e.ft / e.muere)
			var tg = null
			if e.fase == 0:
				var due = ball.owner
				if due and due.team != e.team and not due.gk and not e.caught.has(due): tg = due
				else:
					var bd := 1e9
					for p in players:
						if p.team == e.team or p.gk or e.caught.has(p): continue
						var dd := hypot(p.x - e.x, p.z - e.z)
						if dd < bd: bd = dd; tg = p
			e.tg = tg
			# rumbo: gira hacia el objetivo con un límite de giro + bamboleo de viento (nunca va recto)
			var vien: float = sin(e.ft * 1.9 + e.sem) * 1.3 + sin(e.ft * 3.7 + e.sem * 2.0) * .6
			if tg:
				var quiere := atan2(tg.z - e.z, tg.x - e.x); var dif := wrapf(quiere - e.h, -PI, PI)
				e.h += clampf(dif, -2.4 * dt, 2.4 * dt)
			e.h += vien * dt
			var vel: float = e.sp * (1.0 if e.fase == 0 else (.75 if e.fase == 1 else .5 * e.esc + .2))
			e.vx = cos(e.h) * vel; e.vz = sin(e.h) * vel
			e.x = clampf_(e.x + e.vx * dt, -L + 3, L - 3); e.z = clampf_(e.z + e.vz * dt, -HW + 2, HW - 2)
			if absf(e.z) >= HW - 2.01: e.h = -e.h
			if absf(e.x) >= L - 3.01: e.h = PI - e.h
			_fx("vx_tornado", [e, dt])
			for p in players:
				if p.team == e.team or p.star > 0: continue
				var dx: float = p.x - e.x; var dz: float = p.z - e.z; var dd2 := hypot(dx, dz)
				if dd2 < e.r * maxf(e.esc, .01) and e.esc > .45 and not e.caught.has(p) and (not p.gk or dd2 < e.r * .6):
					if e.fase == 0 and p == e.tg: e.fase = 1; e.ft = 0.0
					e.caught[p] = 0.0; p.stun = maxf(p.stun, 1.4); p.act = null; loseBall(p, 0, 0); popText("¡Wiii!", p.x, 2.6, p.z, "#dff4ff", 16)
				if e.caught.has(p) and e.caught[p] >= 0:
					# v331: sube girando dentro del embudo, cada vez más rápido, y arriba sale disparado lejos
					var t2: float = e.caught[p] + dt; e.caught[p] = t2; var kk := minf(1.0, t2 / 1.3)
					var a := atan2(dz, dx) + dt * (6.0 + 12.0 * kk); var rr := lerpf(maxf(.6, dd2 * .9), 1.2 + kk * 1.6, minf(1, dt * 4))
					p.x = e.x + cos(a) * rr; p.z = e.z + sin(a) * rr; p.vx = 0.0; p.vz = 0.0; p.spinT = .2
					p.flyY = lerpf(or0(p.flyY), 6.0 * kk, minf(1, dt * 6)); p.flyVy = 0; p.stun = maxf(p.stun, .8)
					if t2 > 1.3:
						e.caught[p] = -99.0
						var ox := cos(a); var oz := sin(a); var tx := -sin(a); var tz := cos(a)   # hacia afuera + en el sentido del giro
						var lx := ox * .7 + tx * .7; var lz := oz * .7 + tz * .7; var l := hypot(lx, lz)
						knock(p, lx / l, lz / l, 6.5, 1.6); psfx("tornado_lanza")
						if p.gk: launch(p, 9); p.aireLibre = 1
						else: volado(p, lx, lz, "trapo", 1.1)
			if not ball.owner and not ball.gk and hypot(ball.x - e.x, ball.z - e.z) < e.r:
				var a2 := atan2(ball.z - e.z, ball.x - e.x) + 1.4; ball.vx = cos(a2) * 8; ball.vz = sin(a2) * 8; ball.vy = maxf(ball.vy, 4)
			if e.fase == 2 and e.esc <= 0.0:
				e.done = true; vxRemove(e.mesh)
				for p in e.caught:   # si alguien seguía girando adentro, cae
					if e.caught[p] >= 0:
						e.caught[p] = -99.0
						if p.gk or p.flyY < 3.0: launch(p, 3)
						else: volado(p, p.x - e.x, p.z - e.z, "trapo", .7)
		if e.type == "meteor":
			e.t += dt; var k2 := minf(1, e.t / e.dur)
			_fx("vx_meteor", [e, k2, dt])
			if k2 >= 1: e.done = true; vxRemove(e.mesh); vxRemove(e.warn); meteorImpact(e)
func meteorImpact(e) -> void:
	psfx("meteoro"); var r: float = CARDS.meteorito.r * float(e.RS if e.RS else 1.0); vx("blast", [e.x, e.z, r, 2])
	for p in players:
		if p.team == e.team: continue
		var dd := hypot(p.x - e.x, p.z - e.z)
		if dd > r: continue
		var l := dd if dd else 1.0
		if knock(p, (p.x - e.x) / l, (p.z - e.z) / l, (8 if p.gk else 16) * e.S, (2 if p.gk else 1.8) * e.S):
			if p.gk: launch(p, 7)
			else: explotado(p, p.x - e.x, p.z - e.z, dd / r, 1.0 + .15 * e.S)
	if not ball.owner and not ball.gk and hypot(ball.x - e.x, ball.z - e.z) < r:
		var dd2 := hypot(ball.x - e.x, ball.z - e.z); if dd2 == 0: dd2 = 1
		ball.vx = (ball.x - e.x) / dd2 * 15; ball.vz = (ball.z - e.z) / dd2 * 15; ball.vy = 10.0; ball.tried = [false, false]
	shakeAmt = 1.6; hitstop = .12; sfx("boom"); popText("¡Meteorito!", e.x, 3, e.z, "#ff8a2a", 30)
func updatePowers2(dt: float) -> void:
	for e in effects:
		if e.type == "gust":
			e.t += dt; var front: float = e.t * 34; _fx("vx_gust", [e, dt])
			for p in players:
				if p.team == e.team or e.hit.has(p) or p.star > 0: continue
				var rx: float = p.x - e.ox; var rz: float = p.z - e.oz; var along: float = rx * e.dx + rz * e.dz; var side := absf(-rx * e.dz + rz * e.dx)
				if along > 0 and along < minf(front, e.len) and side < e.w:
					e.hit.append(p)
					if p.frozen > 0: continue
					if knock(p, e.dx, e.dz, (7.0 if p.gk else 13.0) * e.S, .6 if p.gk else .9):
						if p.gk: launch(p, 2)
						else: volado(p, e.dx, e.dz, "soplo", 1.0 + .15 * e.S)
			if not e.ballHit and not ball.gk:
				var rx2: float = ball.x - e.ox; var rz2: float = ball.z - e.oz; var al2: float = rx2 * e.dx + rz2 * e.dz; var sd2 := absf(-rx2 * e.dz + rz2 * e.dx)
				if al2 > 0 and al2 < minf(front, e.len) and sd2 < e.w + .5:
					e.ballHit = true
					if ball.owner and ball.owner.team != e.team: loseBall(ball.owner, 0, 0)
					if not ball.owner: ball.vx = e.dx * 17; ball.vz = e.dz * 17; ball.vy = maxf(ball.vy, 2.5); ball.lastTeam = e.team; ball.tried = [false, false]
			if front > e.len + 4: e.done = true; vxRemove(e.mesh)
			continue
		if e.type == "magnet":
			e.life -= dt; var tgt = null; var bd := 1e9
			for p in fieldOf(e.team):
				if p.frozen > 0 or p.rooted > 0: continue
				var d := hypot(p.x - ball.x, p.z - ball.z)
				if d < bd: bd = d; tgt = p
			if ball.owner and ball.owner.team != e.team and not e.pulled and not (ball.owner.star > 0):
				e.pulled = true; var o = ball.owner; loseBall(o, 0, 0); popText("¡Se lo quitó el imán!", o.x, 2.6, o.z, "#ff6a7a", 16)
			if tgt and not ball.owner and not ball.gk:
				var dx: float = tgt.x - ball.x; var dz: float = tgt.z - ball.z; var dl := hypot(dx, dz); if dl == 0: dl = 1
				var want := minf(14, 4 + dl * 1.4)
				ball.vx += (dx / dl * want - ball.vx) * minf(1, dt * 5); ball.vz += (dz / dl * want - ball.vz) * minf(1, dt * 5)
				if ball.y > 1: ball.vy -= dt * 8
				ball.lastTeam = e.team
			_fx("vx_magnet", [e, tgt, dt])
			if e.life <= 0 or (ball.owner and ball.owner.team == e.team): e.done = true; vxRemove(e.mesh)
			continue
		if e.type == "spike":
			e.life -= dt; e.x += e.vx * dt; e.z += e.vz * dt; var bo := false
			if absf(e.x) > L - .9: e.x = sgn(e.x) * (L - .9); e.vx = -e.vx; bo = true
			if absf(e.z) > HW - .9: e.z = sgn(e.z) * (HW - .9); e.vz = -e.vz; bo = true
			if corner(e, .9, 1): bo = true
			if bo:
				e.bounces += 1; e.hit = []; shakeAmt = maxf(shakeAmt, .35); psfx("bolapicos_rebota")
			_fx("vx_spike", [e, dt])
			for p in players:
				if p.team == e.team or e.hit.has(p) or p.star > 0: continue
				if hypot(p.x - e.x, p.z - e.z) < e.r + .5:
					e.hit.append(p); var sp := hypot(e.vx, e.vz); if sp == 0: sp = 1
					if knock(p, e.vx / sp, e.vz / sp, (9.0 if p.gk else 15.0) * e.S, 1.4 if p.gk else 1.6):
						if p.gk: launch(p, 4)
						else: volado(p, e.vx, e.vz, "panza", .85 + .25 * e.S)
					burst(p.x, 1, p.z, 0xffcc66, 14, 7); popText("¡Ouch!", p.x, 2.6, p.z, "#ffcc66", 18); sfx("hit"); hitstop = maxf(hitstop, .04)
			if not ball.owner and not ball.gk and hypot(ball.x - e.x, ball.z - e.z) < e.r + .4 and ball.y < 1.6:
				var sp2 := hypot(e.vx, e.vz); if sp2 == 0: sp2 = 1
				ball.vx = e.vx / sp2 * 16; ball.vz = e.vz / sp2 * 16; ball.vy = 3.0; ball.lastTeam = e.team
			if e.bounces >= int(e.get("maxb") if e.get("maxb") else 2) or e.life <= 0: e.done = true; vxRemove(e.mesh); _fx("vx_spike_break", [e.x, e.z]); burst(e.x, 1, e.z, 0x8a8f9a, 24, 9); shakeAmt = maxf(shakeAmt, .5); sfx("boom")
			continue
func updateObstacles(dt: float) -> void:
	for w in walls:
		w.life -= dt
		if w.up < 1: w.up = minf(1, w.up + dt / .35)
		if w.life <= 0 and not w.gone: w.gone = true; vxRemove(w.mesh); sfx("boom")
	walls = walls.filter(func(w): return not w.gone)
func explode(e: Dictionary) -> void:
	psfx("bomba"); var r: float = CARDS.bomba.r * e.get("RS", 1.0); ringFx(e.x, e.z, r, 0xffb347, .4); vx("blast", [e.x, e.z, r, 1])
	for p in players:
		if p.team == e.team: continue
		var dd := hypot(p.x - e.x, p.z - e.z)
		if dd > r: continue
		var l := dd if dd else 1.0
		var fs: float = e.get("S", 1.0)   # nivel: empuja más fuerte y aturde más
		if knock(p, (p.x - e.x) / l, (p.z - e.z) / l, (6 if p.gk else 13) * fs, (1.5 if p.gk else 1.2) * fs):
			if p.gk: launch(p, 5)
			else: explotado(p, p.x - e.x, p.z - e.z, dd / r, .8 + .2 * fs)
	if not ball.owner and not ball.gk:
		var dd2 := hypot(ball.x - e.x, ball.z - e.z)
		if dd2 < r:
			var l2 := dd2 if dd2 else 1.0
			ball.vx = (ball.x - e.x) / l2 * 12; ball.vz = (ball.z - e.z) / l2 * 12; ball.vy = 7.0; ball.tried = [false, false]
	shakeAmt = 1.0; hitstop = .08; sfx("boom"); popText("¡Bomba!", e.x, 2.5, e.z, "#ffb347", 24)
# poderes de la IA
var aiT0 := 2.0
func aiCards(dt: float, t := 1) -> void:
	if t == 0:
		aiT0 -= dt
		if aiT0 > 0: return
		aiT0 = rand(1, 2.2) * D.think
	else:
		aiT -= dt
		if aiT > 0: return
		aiT = rand(1, 2.2) * D.think
	var d := dirOf(t); var myG := -d * L; var thG := d * L; var h: Array = hands[t]; var e: float = energy[t]
	var has := func(k): var i := h.find(k); return i if i >= 0 and CARDS[k].cost <= e else -1
	var c = ball.owner
	if c and c.team != t:
		var dg := hypot(c.x - myG, c.z)
		if dg < 16 and has.call("escudo") >= 0 and randf() < .5: playCard(t, has.call("escudo"), 0, 0); return
		if dg < 32:
			for k in shuffle(["rayo", "bomba", "hielo", "cascara", "punetazo", "tornado", "meteorito", "lodo", "enredadera", "rafaga", "bolapicos", "iman"]):
				var i = has.call(k)
				if i >= 0 and randf() < .5: playCard(t, i, c.x + c.vx * .45, c.z + c.vz * .45); return
	if not c and not ball.gk and has.call("iman") >= 0 and randf() < .35: playCard(t, has.call("iman"), 0, 0); return
	if c and c.team == t:
		var dg2 := hypot(c.x - thG, c.z)
		if dg2 < 24 and has.call("superbalon") >= 0 and randf() < .4: playCard(t, has.call("superbalon"), 0, 0); return
		if has.call("turbo") >= 0 and randf() < .25: playCard(t, has.call("turbo"), 0, 0); return
	if e >= 9.5:
		for i in h.size():
			if not CARDS[h[i]].target and CARDS[h[i]].cost <= e: playCard(t, i, 0, 0); return
