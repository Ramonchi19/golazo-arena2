extends SceneTree
# v361: cuánto cuesta _munecas por titán y cuadro
var n := 0; var t: Titan
func _init(): t = Titan.new(); root.add_child(t)
func _process(_d):
	n += 1
	if n == 1: t.setup("leon"); return false
	t.goA("sprint", {"fade": 0.0}, 0.0)
	for i in 30: t.step(.033)
	var a := Time.get_ticks_usec()
	for i in 1000: t.step(.016)
	var b := Time.get_ticks_usec()
	for i in 1000: t._munecas(.016)
	var c := Time.get_ticks_usec(); print("COSTO paso completo ", (b - a) / 1000.0, " us, munecas ", (c - b) / 1000.0, " us"); return true
