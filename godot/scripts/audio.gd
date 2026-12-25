# Sonido del partido (v319): mezcla por canales, ambiente de estadio, sonido en 3D y golpes en capas.
#  - Canales: Efectos (compresor + eco de estadio), Público, Música y Maestro (limitador: nada truena)
#  - Los efectos suenan desde donde pasan: a la izquierda/derecha y más bajito y apagado si es lejos
#  - Golpes en capas: el sonido de siempre + un "tump" grave que crece con la fuerza y el tamaño
#  - Barrida: arrastre de pasto que dura lo que dura el deslizamiento
#  - En golpes fuertes y goles la música baja un instante para dejar lugar (el público siempre parejo)
# Las grabaciones se limpiaron (sin saturar, sin graves sucios); los originales están en /home/claude/audio_original.
class_name GameAudio
extends Node

# [archivo, volumen, espera mínima, capa grave (0 = sin), tono]
const FXREC := {"hit": ["fx_body", .85, .06, .9, 1.0], "slide": ["fx_slide", .7, 0.0, 0.0, 1.0], "pass": ["fx_kick", .62, .05, .15, 1.05],
	"kick": ["fx_kick", .75, .05, .35, 1.0], "kickHard": ["fx_shot", .9, .05, .8, 1.0], "catch": ["fx_catch", .85, .08, .4, 1.0],
	"post": ["fx_post", .9, .05, .5, 1.0], "steal": ["fx_steal", .7, .1, .3, 1.0], "knock": ["fx_knock", .7, .25, .7, 1.0],
	"wall": ["fx_post", .45, .12, .25, 1.0], "punch": ["fx_punch", .8, .1, .55, 1.0], "net": ["fx_net", .8, .2, 0.0, 1.0],
	"cross": ["fx_kick", .7, .05, .25, .95], "touch": ["fx_kick", .28, .08, 0.0, 1.15], 
	"perfect": ["fx_shot", 1.0, .05, 1.0, .95], "super": ["super_carga", .85, .2, 0.0, 1.0], "zap": ["pw_electro", .75, .2, 0.0, 1.0],
	"bounce": ["fx_post", .3, .12, .15, 1.15]}
const ECO := {"castillo": .34, "mansion": .3, "pueblo": .24, "leyendas": .3, "volcan": .22, "tundra": .26, "bosque": .2, "campo": .18, "playa": .12, "desierto": .14}
var banks := {}          # prefijo -> [AudioStream]
var last := {}           # prefijo -> tiempo del último
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var music: AudioStreamPlayer
var crowd: AudioStreamPlayer
var oido: AudioListener3D
var t := 0.0
var duck := 0.0          # 0..1 cuánto bajan público y música ahora
var arrastres := {}      # jugador -> AudioStreamPlayer3D (bucle de barrida)
var vol_crowd := .45; var vol_music := .35
var B_SFX := 0; var B_PUB := 0; var B_MUS := 0

func _ready() -> void:
	_buses()
	var d := DirAccess.open("res://audio")
	for f in d.get_files():
		var fn := f.trim_suffix(".import").trim_suffix(".remap")
		if not fn.ends_with(".ogg"): continue
		var base := fn.trim_suffix(".ogg"); var pre := base.rstrip("0123456789")
		var st = load("res://audio/" + fn)
		if st == null: continue
		if not banks.has(pre): banks[pre] = []
		if not banks[pre].has(st): banks[pre].append(st)
	for i in 10:
		var p := AudioStreamPlayer.new(); p.bus = "Efectos"; add_child(p); pool.append(p)
	for i in 20:
		var q := AudioStreamPlayer3D.new(); q.bus = "Efectos"; _conf3(q); add_child(q); pool3.append(q)
	music = AudioStreamPlayer.new(); music.bus = "Musica"; add_child(music)
	crowd = AudioStreamPlayer.new(); crowd.bus = "Publico"; add_child(crowd)
	oido = AudioListener3D.new(); add_child(oido); oido.make_current()

func _conf3(q: AudioStreamPlayer3D) -> void:
	q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	q.unit_size = 16.0; q.max_db = 2.0; q.max_distance = 140.0
	q.attenuation_filter_cutoff_hz = 7000.0; q.attenuation_filter_db = -14.0   # lejos = más apagado
	q.panning_strength = 0.7

func _buses() -> void:
	if AudioServer.get_bus_index("Efectos") >= 0:
		B_SFX = AudioServer.get_bus_index("Efectos"); B_PUB = AudioServer.get_bus_index("Publico"); B_MUS = AudioServer.get_bus_index("Musica"); return
	# maestro: limitador al final
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -1.0; lim.pre_gain_db = 2.5
	AudioServer.add_bus_effect(0, lim)
	for n in ["Efectos", "Publico", "Musica"]:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "Master")
	B_SFX = AudioServer.get_bus_index("Efectos"); B_PUB = AudioServer.get_bus_index("Publico"); B_MUS = AudioServer.get_bus_index("Musica")
	# efectos: compresor (pega los golpes) + eco de estadio
	var comp := AudioEffectCompressor.new(); comp.threshold = -14.0; comp.ratio = 3.0; comp.attack_us = 3000.0; comp.release_ms = 120.0; comp.gain = 2.0
	AudioServer.add_bus_effect(B_SFX, comp)
	var rv := AudioEffectReverb.new(); rv.room_size = .75; rv.damping = .55; rv.spread = .9; rv.hipass = .25; rv.dry = 1.0; rv.wet = .22; rv.predelay_msec = 35.0
	AudioServer.add_bus_effect(B_SFX, rv)
	# público: un poco de eco también y sin graves que tapen los golpes
	var hp := AudioEffectHighPassFilter.new(); hp.cutoff_hz = 120.0
	AudioServer.add_bus_effect(B_PUB, hp)

func set_arena(nombre: String) -> void:
	var rv = AudioServer.get_bus_effect(B_SFX, 1)
	if rv is AudioEffectReverb:
		rv.wet = ECO.get(nombre, .2); rv.room_size = clampf(.55 + ECO.get(nombre, .2), .6, .92)

# el oído va donde mira la cámara (a media altura), orientado como la cámara
func oido_en(pos: Vector3, basis: Basis) -> void:
	if oido: oido.global_transform = Transform3D(basis, pos)

func _process(dt: float) -> void:
	t += dt
	duck = maxf(0.0, duck - dt * 1.6)
	var dv := linear_to_db(1.0 - .55 * duck)
	AudioServer.set_bus_volume_db(B_MUS, dv)   # el público no baja: siempre parejo

func agachar(cuanto: float) -> void: duck = clampf(maxf(duck, cuanto), 0.0, 1.0)

func _stream(pre: String) -> AudioStream:
	if not banks.has(pre): return null
	var b: Array = banks[pre]; return b[randi() % b.size()]

func play_file(pre: String, vol := 1.0, gap := 0.0, pitch := 1.0, pos = null) -> bool:
	if not banks.has(pre): return false
	if gap > 0 and t - last.get(pre, -99.0) < gap: return false
	last[pre] = t
	var st := _stream(pre)
	if pos is Vector3:
		for q in pool3:
			if not q.playing:
				q.stream = st; q.global_position = pos; q.volume_db = linear_to_db(maxf(vol, .001)); q.pitch_scale = pitch * randf_range(.95, 1.05); q.play(); return true
		return false
	for p in pool:
		if not p.playing:
			p.stream = st; p.volume_db = linear_to_db(maxf(vol, .001)); p.pitch_scale = pitch * randf_range(.96, 1.04); p.play(); return true
	return false

# fuerza: 0..1.5 (qué tan fuerte fue). peso: 0.7 pequeño .. 1.4 grande
func sfx(n: String, pos = null, fuerza := 1.0, peso := 1.0) -> void:
	var R = FXREC.get(n)
	if not R: return
	var f := clampf(fuerza, .3, 1.6)
	var tono: float = R[4] / sqrt(peso) * lerpf(1.06, .94, clampf(f - .5, 0, 1))
	if not play_file(R[0], R[1] * lerpf(.75, 1.1, clampf(f, 0, 1)), R[2], tono, pos): return
	if R[3] > 0.0:   # capa grave
		var tp := "fx_tump" if f < 1.0 else "fx_tump"
		play_file(tp, R[3] * clampf(f, .4, 1.3) * clampf(peso, .8, 1.3), 0.0, .9 / sqrt(peso), pos)
	if n in ["kickHard", "perfect"]: agachar(.45 * f)
	elif n == "hit" and f > .8: agachar(.35)

func psfx(n: String, pos = null) -> void: play_file("pw_" + n, .85, .1, 1.0, pos)

func caida(pos: Vector3, peso := 1.0, fuerza := 1.0) -> void:
	play_file("fx_caida", clampf(.55 + .35 * fuerza, .5, 1.0) * clampf(peso, .8, 1.25), .05, .95 / sqrt(peso), pos)

# barrida: el arrastre suena mientras se desliza (vel en m/s). Llamar cada cuadro; vel 0 lo apaga.
func arrastre(id, pos: Vector3, vel: float) -> void:
	var q: AudioStreamPlayer3D = arrastres.get(id)
	if vel < 1.5:
		if q and q.playing:
			q.volume_db -= 70.0 * get_process_delta_time() * 4.0
			if q.volume_db < -40: q.stop()
		return
	if q == null:
		q = AudioStreamPlayer3D.new(); q.bus = "Efectos"; _conf3(q); add_child(q); arrastres[id] = q
		var st := _stream("fx_arrastre")
		if st is AudioStreamOggVorbis: st.loop = true
		q.stream = st
	q.global_position = pos
	var v := linear_to_db(clampf(vel / 14.0, .15, .85))
	if not q.playing: q.volume_db = v; q.play(randf() * 1.0)
	q.volume_db = lerpf(q.volume_db, v, .35); q.pitch_scale = clampf(.8 + vel / 30.0, .8, 1.3)

func start_music(name := "partido", vol := .35) -> void:
	var st = load("res://audio/%s.ogg" % name)
	if st is AudioStreamOggVorbis: st.loop = true
	vol_music = vol; music.stream = st; music.volume_db = linear_to_db(vol); music.play()

func start_crowd(vol := .45) -> void:
	var b: Array = banks.get("amb", [])
	if b.is_empty(): return
	var st: AudioStream = b[randi() % b.size()]
	if st is AudioStreamOggVorbis: st.loop = true
	vol_crowd = vol; crowd.stream = st; crowd.volume_db = linear_to_db(vol); crowd.play()

func goal() -> void:
	# v320: bocina tipo hockey + red (sin grito del público: siempre parejo)
	agachar(.8); play_file("fx_horn", 1.0); play_file("fx_net", .9)
# v319b: sin lamentos ni reacciones del público (pedido): el público suena siempre parejo
