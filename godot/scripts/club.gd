class_name Club extends RefCounted
# v363: estadio armado por código: tazón continuo de dos pisos que sigue la curva de la cancha, con butacas por secciones, pasillos, palcos
# encendidos, túneles al centro, letreros luminosos en la orilla, toldos, banderines, torres de reflectores y marcador grande.
# D trae los colores de la arena; ar.lugares_extra recibe los lugares del público. Medidas en metros.
var ar: Arena; var D: Dictionary; var mat: ShaderMaterial; var st: SurfaceTool; var hx: float; var hz: float; var R: float
const T_PINT := 0.0; const T_CONC := 1.0; const T_BUT := 2.0; const T_VENT := 3.0; const T_TOLDO := 4.0; const T_LETR := 5.0; const T_FOCO := 6.0; const T_PISO := 7.0; const T_BAND := 8.0
const TUNEL := 3.4                       # medio ancho del túnel
const F1 := 7; const F2 := 6             # filas de cada piso
func c(k: String) -> Color: return Color(D[k])

static func armar(a: Arena, d: Dictionary) -> void:
	var k := Club.new(); k.ar = a; k.D = d; k.hacer()

# ---- recorrido: rectángulo redondeado alrededor de la cancha; u = metros a lo largo (0 = centro del costado z+, hacia x+)
var tr: Array = []; var largo := 0.0
func ruta() -> void:
	hx = Sim.L + 5.4; hz = Sim.HW + 2.7; R = Sim.CR + 3.2; var ax := hx - R; var az := hz - R; var q := R * PI / 2.0
	tr = [["r", Vector3(0, 0, hz), Vector3(1, 0, 0), Vector3(0, 0, 1), ax], ["c", Vector3(ax, 0, az), PI / 2.0, -1.0, q], ["r", Vector3(hx, 0, az), Vector3(0, 0, -1), Vector3(1, 0, 0), az * 2.0], ["c", Vector3(ax, 0, -az), 0.0, -1.0, q],
		["r", Vector3(ax, 0, -hz), Vector3(-1, 0, 0), Vector3(0, 0, -1), ax * 2.0], ["c", Vector3(-ax, 0, -az), -PI / 2.0, -1.0, q], ["r", Vector3(-hx, 0, -az), Vector3(0, 0, 1), Vector3(-1, 0, 0), az * 2.0], ["c", Vector3(-ax, 0, az), -PI, -1.0, q],
		["r", Vector3(-ax, 0, hz), Vector3(1, 0, 0), Vector3(0, 0, 1), ax]]
	largo = 0.0
	for t in tr: largo += float(t[4])
func en(u: float, s: float) -> Array:   # [punto, hacia afuera]
	u = fposmod(u, largo)
	for t in tr:
		if u <= float(t[4]) + 1e-4:
			if t[0] == "r": return [t[1] + t[2] * u + t[3] * s, t[3]]
			var an: float = float(t[2]) - u / R; var n := Vector3(cos(an), 0, sin(an)); return [t[1] + n * (R + s), n]
		u -= float(t[4])
	return [Vector3.ZERO, Vector3.UP]

func quad(a: Vector3, b: Vector3, c2: Vector3, d2: Vector3, na: Vector3, nb: Vector3, col: Color, tipo: float, ua: Vector2, ub: Vector2, ao0 := 1.0, ao1 := 1.0, x2 := 0.0) -> void:
	# a,b = abajo (u0,u1); c2,d2 = arriba (u1,u0)
	for v in [[a, na, ua, ao0], [b, nb, Vector2(ub.x, ua.y), ao0], [c2, nb, ub, ao1], [a, na, ua, ao0], [c2, nb, ub, ao1], [d2, na, Vector2(ua.x, ub.y), ao1]]:
		st.set_color(Color(col.r, col.g, col.b, v[3])); st.set_normal(v[1]); st.set_uv(v[2]); st.set_uv2(Vector2(tipo, x2)); st.add_vertex(v[0])
# tira a lo largo del recorrido entre dos puntos del perfil (s, y)
func tira(u0: float, u1: float, p0: Vector2, p1: Vector2, col: Color, tipo: float, ao0 := 1.0, ao1 := 1.0, v0 := 0.0, v1 := -1.0, volteada := false) -> void:
	if u1 <= u0: return
	var n := maxi(1, int(ceil((u1 - u0) / 1.6))); var d := p1 - p0; var ln := d.length()
	if v1 < 0.0: v1 = v0 + ln
	for i in n:
		var a := lerpf(u0, u1, float(i) / n); var b := lerpf(u0, u1, float(i + 1) / n)
		var A := en(a, p0.x); var B := en(b, p0.x); var C := en(b, p1.x); var E := en(a, p1.x)
		var na: Vector3 = (-(A[1] as Vector3) * d.y + Vector3.UP * d.x).normalized(); var nb: Vector3 = (-(B[1] as Vector3) * d.y + Vector3.UP * d.x).normalized()
		if volteada: na = -na; nb = -nb
		var k0 := -1.0 if tipo == T_LETR else (R + p0.x) / R   # las butacas no se encogen en la curva
		quad(A[0] + Vector3.UP * p0.y, B[0] + Vector3.UP * p0.y, C[0] + Vector3.UP * p1.y, E[0] + Vector3.UP * p1.y, na, nb, col, tipo, Vector2(a * (k0 if tipo == T_BUT or tipo == T_LETR else 1.0), v0), Vector2(b * (k0 if tipo == T_BUT or tipo == T_LETR else 1.0), v1), ao0, ao1, p0.y * .37)
func caja(xf: Transform3D, s: Vector3, col: Color, tipo := T_PINT) -> void:
	for f in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.BACK]]:
		var n: Vector3 = f[0]; var up: Vector3 = f[1]; var r := up.cross(n); var h := s * .5; var w := absf(r.dot(s)); var hh := absf(up.dot(s))
		var ce := n * absf(n.dot(h)); var a := ce - r * w * .5 - up * hh * .5; var b := ce + r * w * .5 - up * hh * .5; var nn := (xf.basis * n).normalized()
		quad(xf * a, xf * b, xf * (b + up * hh), xf * (a + up * hh), nn, nn, col, tipo, Vector2.ZERO, Vector2(w, hh), .82 if n.y == 0 else 1.0, 1.0)
func cil(p: Vector3, r0: float, r1: float, h: float, col: Color, tipo := T_PINT, lados := 10) -> void:
	for i in lados:
		var a := TAU * i / lados; var b := TAU * (i + 1) / lados; var A := Vector3(cos(a), 0, sin(a)); var B := Vector3(cos(b), 0, sin(b))
		quad(p + A * r0, p + B * r0, p + B * r1 + Vector3.UP * h, p + A * r1 + Vector3.UP * h, A, B, col, tipo, Vector2(a * r0, 0), Vector2(b * r0, h), .8, 1.0)
		if r1 > .02: quad(p + Vector3.UP * h, p + Vector3.UP * h, p + B * r1 + Vector3.UP * h, p + A * r1 + Vector3.UP * h, Vector3.UP, Vector3.UP, col, tipo, Vector2.ZERO, Vector2.ONE)
func base(p: Vector3, fuera: Vector3) -> Transform3D:   # mira hacia la cancha: +z local = adentro
	return Transform3D(Basis(Vector3.UP.cross(-fuera).normalized(), Vector3.UP, -fuera), p)
func abre() -> void: st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
func cierra() -> void:
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(mi)

func fila1(i: int) -> Vector2: return Vector2(1.0 + i * .95, 1.35 + i * .52)    # donde pisa el público de esa fila (borde de adelante)
func fila2(i: int) -> Vector2: return Vector2(9.1 + i * .92, 7.6 + i * .66)

func gradas(u0: float, u1: float, piso: int, sec: float, color_de: Callable) -> void:
	var nf := F1 if piso == 1 else F2; var alto := .52 if piso == 1 else .66; var hondo := .95 if piso == 1 else .92; var con := c("concreto")
	var ns := maxi(1, roundi((u1 - u0) / sec)); var w := (u1 - u0) / ns; var pas := .62   # medio pasillo
	for k in ns:
		var a := u0 + w * k; var b := a + w; var col: Color = color_de.call(k)
		for i in nf:
			var f := fila1(i) if piso == 1 else fila2(i)
			tira(a, b, f, f + Vector2(hondo, 0), con, T_CONC, .95, .62)
			tira(a, b, f + Vector2(hondo, 0), f + Vector2(hondo, alto), con.darkened(.12), T_CONC, .55, .95)
			# butacas: asiento y respaldo; la primera y última fila en el color de filo
			var cc := col if i > 0 and i < nf - 1 else c("filo")
			tira(a + pas, b - pas, f + Vector2(.40, .34), f + Vector2(.82, .37), cc, T_BUT, 1.0, .8, 0.0, .5)
			tira(a + pas, b - pas, f + Vector2(.80, .30), f + Vector2(.95, .88), cc, T_BUT, .6, 1.0, 0.0, 1.0)
			# escalones del pasillo: franja clara
			for z in [a, b]:
				tira(z - (0.0 if z == a else pas), z + (pas if z == a else 0.0), f + Vector2(.45, .26), f + Vector2(hondo, .26), c("paso"), T_PINT, 1.0, .8)
				tira(z - (0.0 if z == a else pas), z + (pas if z == a else 0.0), f + Vector2(.45, 0), f + Vector2(.45, .26), c("paso").darkened(.35), T_PINT, .7, 1.0)
			var kr := (R + f.x) / R; var dentro := en((a + b) * .5, 0.0); var recto: bool = absf((en(a, 0.0)[1] as Vector3).dot(en(b, 0.0)[1])) > .999
			var pasou := .64 / (1.0 if recto else kr); var u := a + pas + .3
			while u < b - pas - .2:
				var P := en(u, f.x + .52); var q: Vector3 = P[0]; var nn: Vector3 = P[1]
				var gr := .5 + .5 * sin(u * .43 + i * .9 + piso * 2.0) * cos(u * .17 - i * .6)   # se juntan por grupos y dejan ver las butacas
				if ar_rng.randf() < lerpf(.46 if piso == 1 else .16, 1.0 if piso == 1 else .72, gr): ar.lugares_extra.append([q.x, f.y + .02, q.z, atan2(-nn.x, -nn.z), 1])
				u += pasou

func tapa(u: float, piso_y: float, perfil: Array, col: Color, lado: float) -> void:   # pared que cierra las gradas en el túnel
	var P := en(u, 0.0); var t := Vector3.UP.cross(P[1]) * lado
	for i in perfil.size() - 1:
		var a: Vector2 = perfil[i]; var b: Vector2 = perfil[i + 1]; var A: Vector3 = en(u, a.x)[0]; var B: Vector3 = en(u, b.x)[0]
		quad(A + Vector3.UP * piso_y, B + Vector3.UP * piso_y, B + Vector3.UP * b.y, A + Vector3.UP * a.y, t, t, col, T_CONC, Vector2(a.x, 0), Vector2(b.x, b.y), .7, 1.0)

func hacer() -> void:
	ar_rng.seed = 7; ruta(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/club.gdshader"); var P := ar.prof
	mat.set_shader_parameter("letrero", load(D.letrero)); mat.set_shader_parameter("hs", ar._c(P.hs)); mat.set_shader_parameter("hg", ar._c(P.hg)); mat.set_shader_parameter("hi", P.hem_i); mat.set_shader_parameter("sc", ar._c(P.sc)); mat.set_shader_parameter("si", P.sun_i)
	for k in ["luz", "rebote_k", "acento_k"]: if D.has(k): mat.set_shader_parameter(k, D[k])
	for k in ["rebote", "acento", "calido"]: if D.has(k): mat.set_shader_parameter(k, Color(D[k]))
	var con := c("concreto"); var pared := c("pared"); var filo := c("filo"); var pin := c("banda")
	var mid := largo * .5   # centro del otro costado (z-)
	abre()
	# ---- piso alrededor de la cancha y murete con letreros
	orilla()
	for tz in [[TUNEL, mid - TUNEL], [mid + TUNEL, largo - TUNEL]]:
		var a: float = tz[0]; var b: float = tz[1]
		tira(a, b, Vector2(.30, 0), Vector2(.30, .16), filo, T_PINT, .8, 1.0)
		tira(a, b, Vector2(.30, .16), Vector2(.36, 1.12), c("letra"), T_LETR, 1, 1, 0.0, 1.0)
		tira(a, b, Vector2(.36, 1.12), Vector2(.62, 1.20), filo, T_PINT)
		tira(a, b, Vector2(.62, 1.20), Vector2(1.0, 1.35), pared, T_PINT)
		var cols := [c("asiento"), c("asiento2"), c("asiento"), c("asiento3")]
		gradas(a, b, 1, 8.2, func(k): return cols[k % 4])
		var ult := fila1(F1)
		# ---- franja de en medio: barda, palcos encendidos y techo de palcos
		tira(a, b, ult, ult + Vector2(0, .55), pared, T_PINT, .6, 1.0)
		tira(a, b, ult + Vector2(0, .55), ult + Vector2(.08, .72), filo, T_PINT)
		tira(a, b, ult + Vector2(.08, .72), ult + Vector2(.22, 2.05), pin, T_VENT, 1, 1, 0.0, 1.0)
		tira(a, b, ult + Vector2(-.45, 2.05), ult + Vector2(.22, 2.05), pared.darkened(.3), T_PINT, 1, 1, 0.0, -1.0, true)
		tira(a, b, ult + Vector2(-.45, 2.05), ult + Vector2(-.45, 2.55), pin, T_PINT)
		tira(a, b, ult + Vector2(-.45, 2.38), ult + Vector2(-.46, 2.48), filo, T_FOCO)
		tira(a, b, ult + Vector2(-.45, 2.55), Vector2(9.1, 7.6), pared, T_PINT, 1.0, .7)
		# perfil para cerrar en el túnel
		var pf := [Vector2(.3, 1.12), Vector2(1.0, 1.35)]
		for i in F1: pf.append(fila1(i) + Vector2(.95, 0)); pf.append(fila1(i) + Vector2(.95, .52))
		pf.append(ult + Vector2(0, 2.5)); pf.append(Vector2(9.1, 7.6))
		tapa(a, 0.0, pf, pared, -1.0); tapa(b, 0.0, pf, pared, 1.0)
	# ---- segundo piso: corrido alrededor
	gradas(0, mid, 2, 9.6, func(k): return [c("asiento2"), c("asiento")][k % 2]); gradas(mid, largo, 2, 9.6, func(k): return [c("asiento2"), c("asiento")][k % 2])
	# ---- muro de atrás, cornisa con focos y cara de afuera
	var at := fila2(F2)
	tira(0, largo, at, at + Vector2(0, 1.5), pared, T_CONC, .5, 1.0)
	tira(0, largo, at + Vector2(0, 1.5), at + Vector2(0, 1.95), pin, T_PINT)
	tira(0, largo, at + Vector2(-.12, 1.95), at + Vector2(.9, 2.15), filo, T_PINT)
	tira(0, largo, at + Vector2(.9, 2.15), Vector2(at.x + 1.3, 0), pared, T_CONC, 1.0, .5, 0.0, -1.0, false)
	cierra(); abre()
	# ---- toldos a rayas sobre el muro, banderines y focos
	var nt := int(largo / 11.0); var pt := largo / nt
	for i in nt:
		var u := (i + .5) * pt; var co: Color = [c("toldo"), c("toldo2")][i % 2]; var a := u - 3.6; var b := u + 3.6
		var y := at.y + 3.9; var prev := Vector2(at.x + 1.0, y + .75)
		for k in 4:
			var t := (k + 1) / 4.0; var q := Vector2(lerpf(at.x + 1.0, at.x - 2.3, t), y + .75 - .95 * t * t); tira(a, b, q, prev, co, T_TOLDO, 1.0, 1.0); prev = q
		tira(a, b, prev + Vector2(.02, -.42), prev, co.darkened(.15), T_TOLDO)
		for uu in [a + .15, b - .15]: cil(en(uu, at.x - .1)[0] + Vector3.UP * at.y, .09, .09, 4.2, c("metal"))
		var B := en(u + pt * .5, at.x + .4); var p0: Vector3 = B[0]; cil(p0 + Vector3.UP * at.y, .08, .05, 6.4, c("metal"))
		var tg := Vector3.UP.cross(B[1]).normalized(); var yb := at.y + 6.2; var cb: Color = [c("filo"), c("letra")][i % 2]
		for z in 6:   # banderín en pico
			var x0 := z / 6.0; var x1 := (z + 1) / 6.0; var L := 2.3
			quad(p0 + tg * L * x0 + Vector3.UP * (yb - 1.2 + .6 * x0), p0 + tg * L * x1 + Vector3.UP * (yb - 1.2 + .6 * x1), p0 + tg * L * x1 + Vector3.UP * (yb - .6 * x1), p0 + tg * L * x0 + Vector3.UP * (yb - .6 * x0), B[1], B[1], cb, T_BAND, Vector2(x0, 0), Vector2(x1, 1), 1, 1, float(i))
		var F := en(u + pt * .5, at.x - .35); caja(base(F[0] + Vector3.UP * (at.y + 1.75), F[1]), Vector3(1.1, .5, .3), Color(1, .93, .78), T_FOCO); halo(F[0] + Vector3.UP * (at.y + 1.75), 2.6, .30)
	# ---- túneles
	for uc in [0.0, mid]:
		var Q := en(uc, 0.0); var X := base(Q[0], Q[1]); var w := TUNEL
		caja(X * Transform3D(Basis(), Vector3(0, 2.3, -8.6)), Vector3(w * 2, 4.6, .3), Color(.52, .33, .16), T_FOCO)
		caja(X * Transform3D(Basis(), Vector3(0, .02, -4.0)), Vector3(w * 2, .05, 9.6), c("alfombra"), T_PINT)
		for s in [-1, 1]:
			caja(X * Transform3D(Basis(), Vector3(s * (w - .35), 2.5, -.7)), Vector3(.9, 5.0, 1.1), con, T_CONC); caja(X * Transform3D(Basis(), Vector3(s * (w - .35), 5.15, -.7)), Vector3(1.15, .3, 1.35), filo)
			caja(X * Transform3D(Basis(), Vector3(s * (w - .35), 3.4, -.1)), Vector3(.34, .8, .14), Color(1, .85, .6), T_FOCO); halo(X * Vector3(s * (w - .35), 3.4, .1), 1.8, .35)
		caja(X * Transform3D(Basis(), Vector3(0, 5.5, -.7)), Vector3(w * 2 + .4, 1.0, .9), pin); caja(X * Transform3D(Basis(), Vector3(0, 6.1, -.7)), Vector3(w * 2 + .8, .22, 1.2), filo)
		var I := X * Transform3D(Basis(), Vector3(0, 5.5, -.22)); quad(I * Vector3(-w * .82, -.42, 0), I * Vector3(w * .82, -.42, 0), I * Vector3(w * .82, .42, 0), I * Vector3(-w * .82, .42, 0), -Q[1], -Q[1], c("letra"), T_LETR, Vector2(0, 0), Vector2(5.6, 1))
		caja(X * Transform3D(Basis(), Vector3(0, 5.6, -4.9)), Vector3(w * 2 + .1, .2, 8.4), pared, T_CONC)
		var pr := Vector2(-1.0, 6.25)   # lona a rayas que sube hacia el segundo piso, con filo y mástiles
		for k in 5:
			var t := (k + 1) / 5.0; var q := Vector2(lerpf(-1.0, -8.6, t), 6.25 + 1.5 * t + .5 * sin(t * PI)); var nn := (X.basis * Vector3(0, 1, (q.y - pr.y) * .3)).normalized()
			quad(X * Vector3(-w - .2, pr.y, pr.x), X * Vector3(w + .2, pr.y, pr.x), X * Vector3(w + .2, q.y, q.x), X * Vector3(-w - .2, q.y, q.x), nn, nn, c("toldo"), T_TOLDO, Vector2(.1, -pr.x), Vector2(.1 + w * 2 + .4, -q.x), 1.0 - k * .05, .95 - k * .05); pr = q
	# ---- orilla de entrenamiento: bancas techadas, conos, vallitas y canastas de balones
	for zs in [1, -1]:
		for xs in [-1, 1]:
			var X := base(Vector3(xs * 9.5, 0, zs * (Sim.HW + 2.2)), Vector3(0, 0, zs)); banca(X)
			for k in 4: cono(Vector3(xs * (15.0 + k * .8), 0, zs * (Sim.HW + 1.7)))
			canasta(Vector3(xs * 5.4, 0, zs * (Sim.HW + 1.9)))
			for k in 2: vallita(base(Vector3(xs * (19.8 + k * 1.5), 0, zs * (Sim.HW + 1.8)), Vector3(xs, 0, 0)))
	cierra(); abre()
	# ---- torres de reflectores en las esquinas y marcador grande detrás de la portería rival
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var n := Vector3(sx, 0, sz).normalized(); var p := Vector3(sx * (hx - R), 0, sz * (hz - R)) + n * (R + at.x + 2.6); torre(p, n)
	if ar.screen_vp == null: ar._screen_vp_solo()
	ar.screen_cam.cull_mask = 0xFFFFF ^ (1 << 9)   # el marcador no vuelve a dibujar al público (capa 10)
	marcador(base(Vector3(hx + at.x + 1.2, 0, 0), Vector3(1, 0, 0)), at.y + 2.0)
	cierra()

func orilla() -> void:   # losetas entre la línea de la cancha y el murete; franja clara pegada al pasto
	var n := int(largo / 1.2)
	for i in n:
		var a := largo * i / n; var b := largo * (i + 1) / n; var A: Vector3 = en(a, .35)[0]; var B: Vector3 = en(b, .35)[0]; var y := Vector3.UP * .014
		var bordes := func(P: Vector3, o: float) -> Vector3:   # punto más cercano de la línea, corrido o metros hacia afuera
			var ce := Vector3(clampf(P.x, -(Sim.L - Sim.CR), Sim.L - Sim.CR), 0, clampf(P.z, -(Sim.HW - Sim.CR), Sim.HW - Sim.CR)); return ce + (P - ce).normalized() * (Sim.CR + o)
		var a0: Vector3 = bordes.call(A, .30); var b0: Vector3 = bordes.call(B, .30); var a1: Vector3 = bordes.call(A, .72); var b1: Vector3 = bordes.call(B, .72); var da := a1.distance_to(A); var db := b1.distance_to(B)
		quad(a0 + y, b0 + y, b1 + y, a1 + y, Vector3.UP, Vector3.UP, c("canto"), T_CONC, Vector2(a, 0), Vector2(b, .4))
		quad(a1 + y, b1 + y, B + y, A + y, Vector3.UP, Vector3.UP, c("piso"), T_PISO, Vector2(a, 0), Vector2(b, (da + db) * .5), 1.0, .62)
func banca(X: Transform3D) -> void:
	var W := 5.0; caja(X * Transform3D(Basis(), Vector3(0, .1, 0)), Vector3(W + .3, .2, 1.5), c("concreto"), T_CONC); caja(X * Transform3D(Basis(), Vector3(0, .62, -.35)), Vector3(W - .3, .14, .5), c("filo")); caja(X * Transform3D(Basis(), Vector3(0, .98, -.62)), Vector3(W - .3, .5, .1), c("asiento2"))
	var pr := Vector2(-.72, .2)
	for k in 6:   # techo curvo de acrílico
		var t := (k + 1) / 6.0; var q := Vector2(-.72 + 1.45 * t * t, .2 + 1.95 * sin(t * PI * .5)); var A := X * Vector3(-W * .5, pr.y, pr.x); var B := X * Vector3(W * .5, pr.y, pr.x); var C := X * Vector3(W * .5, q.y, q.x); var E := X * Vector3(-W * .5, q.y, q.x)
		var n := (X.basis * Vector3(0, q.x - pr.x + .2, -(q.y - pr.y))).normalized(); quad(A, B, C, E, n, n, c("toldo2"), T_TOLDO, Vector2(0, pr.y), Vector2(W, q.y)); pr = q
func cono(p: Vector3) -> void: cil(p, .3, .3, .05, c("cono")); cil(p + Vector3.UP * .05, .2, .11, .28, c("cono")); cil(p + Vector3.UP * .33, .11, .08, .1, Color("#f4efe2")); cil(p + Vector3.UP * .43, .08, .04, .14, c("cono"))
func vallita(X: Transform3D) -> void:
	for s in [-1, 1]: caja(X * Transform3D(Basis(), Vector3(s * .5, .32, 0)), Vector3(.07, .64, .07), c("cono")); caja(X * Transform3D(Basis(), Vector3(s * .5, .03, .15)), Vector3(.07, .06, .5), c("cono"))
	caja(X * Transform3D(Basis(), Vector3(0, .62, 0)), Vector3(1.07, .1, .07), Color("#f4efe2"))
func canasta(p: Vector3) -> void:
	cil(p + Vector3.UP * .2, .5, .62, .7, c("metal").lightened(.25), T_PINT, 12)
	for q in [Vector3(-.25, 1.0, .1), Vector3(.24, 1.0, -.14), Vector3(.05, 1.0, .3), Vector3(0, 1.28, .02)]: bola(p + q, .27)
func bola(p: Vector3, r: float) -> void:
	for j in 5:
		for i in 9:
			var a0 := TAU * i / 9; var a1 := TAU * (i + 1) / 9; var b0 := PI * j / 5 - PI / 2; var b1 := PI * (j + 1) / 5 - PI / 2
			var V := func(a: float, b: float) -> Vector3: return Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
			var A: Vector3 = V.call(a0, b0); var B: Vector3 = V.call(a1, b0); var C: Vector3 = V.call(a1, b1); var E: Vector3 = V.call(a0, b1); var m := (A + C).normalized()
			quad(p + A * r, p + B * r, p + C * r, p + E * r, m, m, Color("#f4f0e6") if (i + j) % 3 else Color("#2a2c38"), T_PINT, Vector2.ZERO, Vector2.ONE)
func halo(p: Vector3, s: float, k: float) -> void:
	if tex == null: tex = ar._soft_tex()
	var h := Sprite3D.new(); h.texture = tex; h.billboard = BaseMaterial3D.BILLBOARD_ENABLED; h.pixel_size = s / 64.0; h.position = p; h.shaded = false; h.material_override = ar._add_mat(tex, Color(1.0, .86, .62, k)); ar.add_child(h)
var tex: Texture2D; var ar_rng := RandomNumberGenerator.new()
func torre(p: Vector3, n: Vector3) -> void:
	var m := c("metal"); cil(p, 1.5, 1.2, 1.2, c("concreto"), T_CONC, 8)
	for s in [[-.7, -.7], [.7, -.7], [.7, .7], [-.7, .7]]: cil(p + Vector3(s[0], 1.0, s[1]), .16, .13, 23.0, m, T_PINT, 6)
	for k in 9:
		for r in 2: caja(Transform3D(Basis(Vector3.UP, r * PI / 2) * Basis(Vector3.BACK, .75 * (1 if k % 2 else -1)), p + Vector3(0, 2.5 + k * 2.5, 0)), Vector3(.1, 2.1, 1.5), m)
	var X := base(p + Vector3.UP * 25.6, n) * Transform3D(Basis(Vector3.RIGHT, .42), Vector3.ZERO); caja(X, Vector3(7.4, 4.4, .5), m.darkened(.25)); caja(X * Transform3D(Basis(), Vector3(0, 2.35, .1)), Vector3(7.8, .3, .8), c("filo"))
	for i in 5:
		for j in 3: caja(X * Transform3D(Basis(), Vector3((i - 2) * 1.4, (j - 1) * 1.35, .34)), Vector3(1.1, 1.05, .2), Color(1.0, .95, .84), T_FOCO)
	halo(X * Vector3(0, 0, 1.0), 16.0, .55); halo(X * Vector3(0, 0, 1.0), 34.0, .16)
func marcador(X: Transform3D, y0: float) -> void:
	var W := 17.0; var H := W * .5625; var m := c("metal")
	for s in [-1, 1]: caja(X * Transform3D(Basis(), Vector3(s * W * .36, y0 + 1.0, -.6)), Vector3(1.2, 4.0, 1.2), m)
	var ce := Vector3(0, y0 + 2.6 + H * .5, 0); caja(X * Transform3D(Basis(), ce), Vector3(W + 1.6, H + 1.6, 1.0), c("pared")); caja(X * Transform3D(Basis(), ce + Vector3(0, H * .5 + .95, 0)), Vector3(W + 2.2, .45, 1.4), c("filo")); caja(X * Transform3D(Basis(), ce - Vector3(0, H * .5 + .95, 0)), Vector3(W + 2.2, .45, 1.4), c("filo"))
	var L := X * Transform3D(Basis(), ce + Vector3(0, H * .5 + 2.2, .1)); caja(L, Vector3(W * .72, 2.0, .7), c("banda")); quad(L * Vector3(-W * .34, -.75, .4), L * Vector3(W * .34, -.75, .4), L * Vector3(W * .34, .75, .4), L * Vector3(-W * .34, .75, .4), X.basis.z, X.basis.z, c("letra"), T_LETR, Vector2(0, 0), Vector2(6.5, 1))
	for k in 12:
		for s in [-1, 1]: caja(X * Transform3D(Basis(), ce + Vector3((k - 5.5) * 1.45, s * (H * .5 + .45), .55)), Vector3(.34, .34, .2), Color(1, .8, .45), T_FOCO)
	var sm := StandardMaterial3D.new(); sm.albedo_texture = ar.screen_vp.get_texture(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.disable_fog = true; sm.albedo_color = Color(1.1, 1.1, 1.1)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(W, H); q.mesh = qm; q.material_override = sm; q.transform = X * Transform3D(Basis(), ce + Vector3(0, 0, .56)); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ar.add_child(q)
