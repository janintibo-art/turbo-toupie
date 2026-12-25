class_name Vitrine
extends Karts
## Le décor des menus : un vrai circuit, où les rivaux tournent sans fin, et le pilote choisi sur un plateau qui tourne.
## La caméra (ou le casque) ne bouge pas : confortable en VR.

const D := 13.0
const X := -15.2
var _plateau: MeshInstance3D
var _vu := []
var _entree := 0.0


func installer(p_index: int, pilote: int, look := {}) -> void:
	phase = "vitrine"
	preparer(p_index, 1, pilote, -1, {"humains": [{"p": pilote, "look": look}]})
	auto = true
	for k in karts:
		if not k["moi"]:
			k["d"] = -20.0 - 22.0 * k["place"]
			k["v"] = 30.0
	(moi["n"] as Node3D).queue_free()
	karts.erase(moi)
	# Le plateau est une grosse toupie posée sur l'herbe.
	var p := []
	p.append(["cyl", Vector3(0, 0.3, 0), Vector3(4.7, 0.5, 4.7), Color("FF7A3D")])
	p.append(["cyl", Vector3(0, 0.56, 0), Vector3(4.9, 0.12, 4.9), Color("FFF6E3")])
	p.append(["cyl", Vector3(0, 0.6, 0), Vector3(4.3, 0.12, 4.3), Color("2FC4C0")])
	for i in 12:
		var a := TAU * i / 12.0
		p.append(["boule", Vector3(cos(a) * 2.38, 0.3, sin(a) * 2.38), Vector3(0.32, 0.32, 0.32), Color("FFD23F") if i % 2 == 0 else Color.WHITE])
	_plateau = Jouet.pose(self, Jouet.forme(p))
	_plateau.transform = _sur(D, X, 0.0)
	montrer(pilote, regles["humains"][0]["look"])
	dist = D


func montrer(pilote: int, look := {}) -> void:
	if _vu == [pilote, look]:
		return
	_vu = [pilote, look.duplicate()]
	var n := Node3D.new()
	add_child(n)
	var m := Jouet.kart(n, PILOTES[pilote], pilote + 1, look)
	if moi.has("n") and is_instance_valid(moi["n"]):
		(moi["n"] as Node3D).queue_free()
	moi = {"n": n, "m": m, "p": pilote, "d": D, "v": 0.0}
	_entree = 1.0
	_poser_pilote()


func _poser_pilote() -> void:
	var t := _sur(D, X, 0.68 + sin(_entree * PI) * 0.9)
	(moi["n"] as Node3D).transform = Transform3D(t.basis * Basis(Vector3.UP, -0.45 + sin(bob * 0.5) * 0.75 + _entree * TAU) * Basis.from_scale(Vector3.ONE * 1.3), t.origin)
	_plateau.transform = Transform3D(_sur(D, X, 0.0).basis * Basis(Vector3.UP, bob * 0.45), _sur(D, X, 0.0).origin)


func tourner(delta: float) -> void:
	_ev = {}
	_entree = move_toward(_entree, 0.0, delta * 1.6)
	for k in karts:
		_ia(k, delta)
		# Sorti du champ derrière la caméra : il revient de loin, il y a toujours du passage.
		if k["d"] > 75.0:
			k["d"] -= 290.0
	_bousculer()
	_maj_objets(delta)
	_classer()
	_afficher(delta)
	if moi["m"]["helice"] != null:
		moi["m"]["helice"].rotation.y = bob * 9.0
	_poser_pilote()


## Où se tient le spectateur : sur l'herbe, face au portique de départ.
func poste() -> Transform3D:
	var o := _sur(D + 8.6, X + 2.9, 0.0).origin
	var but := _sur(D - 3.0, X + 3.3, 0.0).origin
	return Transform3D(Basis.looking_at(Vector3(but.x - o.x, 0, but.z - o.z), Vector3.UP), o)
