extends SceneTree
# v361: qué huesos de mano/dedos trae cada titán y cuántos vértices mueven
var n := 0; var ts := {}
func _init():
	for id in OS.get_environment("IDS").split(","): var t := Titan.new(); root.add_child(t); ts[id] = t
func _process(_d):
	n += 1
	if n == 1:
		for id in ts: ts[id].setup(id)
		return false
	for id in ts:
		var t: Titan = ts[id]; var c := {}; var h := t.skel.find_bone("LeftHand"); var hijos := []
		for i in t.skel.get_bone_count():
			if t.skel.get_bone_name(i).contains("LeftHand") and i != h: hijos.append(t.skel.get_bone_name(i))
		var nm := []
		for m in t.find_children("*", "MeshInstance3D", true, false):
			if m.mesh: nm.append("%s:%d" % [m.name, m.mesh.get_surface_count()])
		print("ESQ ", id, " mano=", h, " padre=", t.skel.get_bone_name(t.skel.get_bone_parent(h)) if h >= 0 else "-", " dedos=", hijos, " mallas=", nm)
	return true
