# Objeto con propiedades libres como en JavaScript (jugadores, balón, zonas...).
# Las propiedades que nadie ha puesto valen 0 (en JS serían undefined: falsas y 0 en las cuentas).
class_name SObj
extends RefCounted

var x = 0.0; var y = 0.0; var z = 0.0; var vx = 0.0; var vy = 0.0; var vz = 0.0
var team = 0; var gk = false; var face = 0.0; var stun = 0.0; var act = null; var owner = null
# propiedades que a veces valen null (en Godot _get no puede devolver null)
var _mark = null; var _r = null; var _th = null; var _turnFrom = null; var aim = null; var aimFace0 = null; var arc = null; var card = null; var crossSpot = null; var cv = null; var distrib = null; var gest = null; var gestAt = null; var gkArc = null; var id = null; var intent = null; var paseo = null; var kickF0 = null; var over = null; var passTo = null; var plan = null; var qteRes = null; var queue = null; var react = null; var remK = null; var slot = null; var swipeTgt = null; var target = null; var turnK = null; var wantFace = null; var windK = null
var mov = null; var tgt = null; var p = null; var E = null; var mesh = null; var warn = null; var caught = null
var _d := {}

func _init(init := {}) -> void:
	for k in init: set(k, init[k])

func _get(p: StringName):
	return _d.get(p, 0)

func _set(p: StringName, v) -> bool:
	_d[p] = v
	return true

func has(p: String) -> bool:
	return _d.has(p) or p in ["x","y","z","vx","vy","vz","team","gk","face","stun","act","owner"]
