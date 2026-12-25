class_name KartVivant
extends Node3D
## Ce qui bouge et surprend sur les circuits : pièges mécaniques, vague, pont qui s'écroule, canons secrets,
## et les effets visibles des coups spéciaux.
## def["vivant"] = [["marteau", où, phase], ["barre", où, travers], ["pistons", où], ["vague", où, longueur], ["trou", où, longueur, x1, x2, quand]]
## « où » = part du tour (0 à 1) ; quand = "dernier" (dernier tour) ou "milieu" (à partir du deuxième).

const PERIODE_VAGUE := 13.0
const CHUTE := 1.5

var k: Karts
## [{type, d, ...}]
var mecas: Array = []
var trous: Array = []
var vagues: Array = []
var canons: Array = []
var _langues: Array = []
var _planches: Array = []
static var _mesh := {}


func construire(p_k: Karts) -> void:
	k = p_k
	if k.phase == "vitrine":
		return
	for e in k.def.get("vivant", []):
		var d: float = e[1] * (k.sprint if k.sprint > 0.0 else k.length)
		match e[0]:
			"marteau": _marteau(d, e[2])
			"barre": _barre(d, e[2])
			"pistons": _pistons(d)
			"vague": _vague(d, e[2])
			"trou": _trou(d, e)
	_canons()


# ------------------------------------------------------------------ construction
static func modele(nom: String) -> Mesh:
	if not _mesh.has(nom):
		var r := []
		var acier := Color("8B93A8")
		var noir := Color("2B2A38")
		match nom:
			"couronne":
				r.append(["anneau", Vector3.ZERO, Vector3(1.1, 1.4, 1.1), Color("FFC21F")])
				for i in 7:
					var a := TAU * i / 7.0
					r.append(["cone", Vector3(cos(a) * 0.47, 0.35, sin(a) * 0.47), Vector3(0.26, 0.6, 0.26), Color("FFD94A")])
					r.append(["boule", Vector3(cos(a) * 0.47, 0.68, sin(a) * 0.47), Vector3(0.17, 0.17, 0.17), [Color("FF4D6D"), Color("4FD6FF"), Color("5BE37D")][i % 3]])
			"marteau":
				r.append(["cyl", Vector3(0, -5.0, 0), Vector3(0.5, 10.0, 0.5), acier])
				r.append(["cyl", Vector3(0, -10.4, 0), Vector3(2.6, 3.6, 2.6), Color("E8453C"), Vector3(0, 0, 90)])
				for s in [-1.0, 1.0]:
					r.append(["cyl", Vector3(s * 1.75, -10.4, 0), Vector3(2.8, 0.5, 2.8), Color("FFD23F"), Vector3(0, 0, 90)])
			"barre":
				r.append(["cyl", Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.6), noir])
				r.append(["boule", Vector3(0, 1.25, 0), Vector3(1.3, 0.9, 1.3), Color("FFD23F")])
				for i in 12:
					r.append(["cyl", Vector3(-5.5 + i, 0.75, 0), Vector3(0.75, 1.0, 0.75), Color("E8453C") if i % 2 == 0 else Color.WHITE, Vector3(0, 0, 90)])
			"piston":
				r.append(["cyl", Vector3(0, -1.2, 0), Vector3(1.3, 2.4, 1.3), acier])
				r.append(["cyl", Vector3(0, 0.05, 0), Vector3(3.0, 0.5, 3.0), Color("FF8A2A")])
				r.append(["cyl", Vector3(0, 0.32, 0), Vector3(2.3, 0.1, 2.3), Color("FFD23F")])
			"canon":
				var bois := Color("9A5B2E")
				r.append(["cyl", Vector3(0, 1.3, 0), Vector3(2.7, 3.2, 2.7), bois, Vector3(-38, 0, 0)])
				for h in [-1.1, 0.0, 1.1]:
					r.append(["cyl", Vector3(0, 1.3, 0) + Basis.from_euler(Vector3(deg_to_rad(-38), 0, 0)) * Vector3(0, h, 0), Vector3(2.85, 0.24, 2.85), acier, Vector3(-38, 0, 0)])
				r.append(["cyl", Vector3(0, 1.3, 0) + Basis.from_euler(Vector3(deg_to_rad(-38), 0, 0)) * Vector3(0, 1.61, 0), Vector3(2.2, 0.06, 2.2), noir, Vector3(-38, 0, 0)])
				for s in [-1.0, 1.0]:
					r.append(["cyl", Vector3(s * 1.45, 0.75, 0.2), Vector3(1.5, 0.3, 1.5), noir, Vector3(0, 0, 90)])
			"langue":
				r.append(["cyl", Vector3(0, 0, -0.5), Vector3(0.32, 1.0, 0.32), Color("FF6F9C"), Vector3(90, 0, 0)])
			"aile":
				for i in 4:
					r.append(["boule", Vector3(0.7 + i * 0.5, 0.06 * i, 0.15 * i), Vector3(1.3, 0.42 - i * 0.06, 0.95 - i * 0.1), Color("D9C8FF") if i % 2 == 0 else Color("F6F0FF"), Vector3(0, -12 * i, 6 * i)])
			"feu":
				for i in 7:
					var f := i / 6.0
					r.append(["cone", Vector3(sin(i * 2.4) * f * 1.3, 0.8 + cos(i * 1.7) * 0.25, -2.6 - i * 2.2), Vector3(0.9 + f * 2.2, 3.4, 0.9 + f * 1.2), [Color("FFF3A0"), Color("FFB02E"), Color("FF6A1F")][mini(i / 2, 2)], Vector3(90, 0, 0)])
			"tourbillon":
				for i in 3:
					r.append(["anneau", Vector3(0, 0.4 + i * 0.7, 0), Vector3(3.6 + i * 0.7, 0.35, 3.6 + i * 0.7), [Color("FF7A3D"), Color("FFD23F"), Color("2FC4C0")][i], Vector3(6 * (i - 1), 0, 5)])
			"planche":
				r.append(["boite", Vector3.ZERO, Vector3(2.8, 0.22, 0.95), Color("8A5A33")])
		_mesh[nom] = Jouet.forme(r)
	return _mesh[nom]


func _marteau(d: float, phase: float) -> void:
	var t := k.frame(d)
	var l := maxf(k.mur, 11.0) + 1.0
	var c: Color = k.def["vib"][0]
	Jouet.pose(self, Jouet.forme([["cyl", Vector3(-l, 7.0, 0), Vector3(1.1, 18.0, 1.1), c], ["cyl", Vector3(l, 7.0, 0), Vector3(1.1, 18.0, 1.1), c], ["boite", Vector3(0, 14.6, 0), Vector3(l * 2.0 + 2.0, 1.4, 1.4), c]])).transform = t
	mecas.append({"type": "marteau", "d": d, "ph": phase, "n": Jouet.pose(self, modele("marteau")), "t": t, "x": 0.0})


func _barre(d: float, x: float) -> void:
	mecas.append({"type": "barre", "d": d, "x": x, "n": Jouet.pose(self, modele("barre")), "t": k._sur(d, x, 0.0)})


func _pistons(d: float) -> void:
	for i in 4:
		var x: float = (-0.75 + 0.5 * i) * k.demi_route
		mecas.append({"type": "piston", "d": d, "x": x, "ph": i * TAU / 4.0, "n": Jouet.pose(self, modele("piston")), "t": k._sur(d, x, 0.0), "haut": 0.0})


func _vague(d: float, l: float) -> void:
	# On la pose sur la partie la plus droite, juste après l'endroit demandé.
	var mieux := d
	for i in 24:
		var q := d + i * 6.0
		if absf(k.courbe(q)) + absf(k.courbe(q + l * 0.4)) + absf(k.courbe(q - l * 0.4)) < absf(k.courbe(mieux)) + absf(k.courbe(mieux + l * 0.4)) + absf(k.courbe(mieux - l * 0.4)):
			mieux = q
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.15
	var c: Color = k.def["eau_c"][0]
	var e: Color = k.def["eau_c"][1]
	var r := [["boule", Vector3(0, 0, 0), Vector3(13.0, 8.0, l), Color(c, 0.72)], ["boule", Vector3(-2.2, 1.6, 0), Vector3(6.0, 5.4, l * 0.95), Color(c.lightened(0.25), 0.7)]]
	for i in 11:
		var z := (i / 10.0 - 0.5) * l * 0.86
		var h := 3.7 * sqrt(maxf(0.0, 1.0 - pow(z / (l * 0.5), 2.0)))
		r.append(["bille", Vector3(-2.6, h + 0.5, z), Vector3(3.2, 1.6, l * 0.12), Color(e, 0.95)])
	var n := Jouet.pose(self, Jouet.forme(r), m, false)
	n.visible = false
	vagues.append({"d": mieux, "l": l, "n": n, "x": 99.0, "t": k.frame(mieux)})


func _trou(d: float, e: Array) -> void:
	trous.append({"d1": d, "d2": d + e[2], "x1": e[3], "x2": e[4], "quand": e[5], "etat": 0, "t": 0.0})
	_dire_trous()


func _dire_trous() -> void:
	var z := PackedVector4Array()
	var s := PackedFloat32Array()
	for i in 4:
		z.append(Vector4(trous[i]["d1"], trous[i]["d2"], trous[i]["x1"], trous[i]["x2"]) if i < trous.size() else Vector4.ZERO)
		s.append(float(trous[i]["etat"]) if i < trous.size() else 0.0)
	k._mat_route.set_shader_parameter("trous", z)
	k._mat_route.set_shader_parameter("etats", s)


## Tonneaux-canons : cachés dans l'herbe, ils font passer par-dessus un virage. Placés là où l'on gagne le plus.
func _canons() -> void:
	if k.def.has("aerien") or k.mode == "bagarre":
		return
	var fin := (k.sprint if k.sprint > 0.0 else k.length) - 60.0
	var mieux := 25.0
	var c := {}
	var d := 90.0
	while d < fin - 130.0:
		if absf(k.courbe(d)) < 0.012 and not k.tribunes.any(func(q): return absf(k._ecart(q[0], d)) < 20.0):
			for l in range(130, 290, 16):
				if d + l > fin or absf(k.courbe(d + l)) > 0.01 or absf(k.courbe(d + l + 25.0)) > 0.014:
					continue
				var a := k.frame(d)
				var b := k.frame(d + l)
				var corde := a.origin.distance_to(b.origin)
				# Il faut tomber à peu près dans le sens de la route.
				if corde > 45.0 and l - corde * 1.1 > mieux and (b.origin - a.origin).normalized().dot(-b.basis.z) > 0.1:
					mieux = l - corde * 1.1
					c = {"d": d, "l": float(l), "corde": corde}
		d += 9.0
	if c.is_empty():
		return
	var t := k.frame(c["d"])
	var vers := (k.frame(c["d"] + c["l"]).origin - t.origin).normalized()
	var cote := signf(vers.dot(t.basis.x))
	c["x"] = cote * 13.2
	var p := k._sur(c["d"], c["x"], 0.0)
	var plat := Vector3(vers.x, 0.0, vers.z).normalized()
	Jouet.pose(self, modele("canon")).transform = Transform3D(Basis.looking_at(plat, Vector3.UP), p.origin)
	canons.append(c)


# ------------------------------------------------------------------ à chaque image
func _process(delta: float) -> void:
	if k == null or k.phase in ["vitrine", "podium"]:
		return
	for e in _langues.duplicate():
		e["t"] -= delta
		if e["t"] <= 0.0:
			e["n"].queue_free()
			_langues.erase(e)
			continue
		var a: Vector3 = (e["a"]["n"] as Node3D).global_position + (e["a"]["n"] as Node3D).global_basis.y * 1.45
		var b: Vector3 = (e["b"]["n"] as Node3D).global_position + (e["b"]["n"] as Node3D).global_basis.y * 1.0
		var l := a.distance_to(b)
		if l > 0.6 and absf((b - a).normalized().y) < 0.98:
			e["n"].global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP) * Basis.from_scale(Vector3(1, 1, l * sin(e["t"] / 0.55 * PI))), a)
	for e in _planches.duplicate():
		e["t"] += delta
		var n: Node3D = e["n"]
		if e["t"] > 3.0:
			n.queue_free()
			_planches.erase(e)
		elif e["t"] > 0.0:
			e["v"] += Vector3.DOWN * 22.0 * delta
			n.position += e["v"] * delta
			n.rotate(e["axe"], delta * 4.0)


## Position des pièges à l'instant bob : le même calcul partout, pour jouer à plusieurs sans décalage.
func maj(delta: float, touche: bool) -> void:
	var b := k.bob
	for e in mecas:
		var n: Node3D = e["n"]
		var t: Transform3D = e["t"]
		match e["type"]:
			"marteau":
				var a := sin(b * 1.5 + e["ph"]) * 0.95
				e["x"] = sin(a) * 10.4
				n.transform = t * Transform3D(Basis(Vector3.BACK, a), Vector3(0, 13.4, 0))
			"barre":
				n.transform = Transform3D(t.basis * Basis(Vector3.UP, b * 1.25), t.origin)
			"piston":
				e["haut"] = clampf(sin(b * 1.7 + e["ph"]) * 3.0, 0.0, 1.0)
				n.transform = Transform3D(t.basis, t.origin + t.basis.y * (e["haut"] * 2.3 - 0.25))
		if touche:
			_frapper(e)
	for e in vagues:
		var f := fposmod(b + e["d"] * 0.1, PERIODE_VAGUE) / 5.0
		var n: Node3D = e["n"]
		n.visible = f < 1.0
		e["x"] = lerpf(42.0, -42.0, f) if f < 1.0 else 99.0
		if f < 1.0:
			var t: Transform3D = e["t"]
			var h := sin(f * PI)
			n.transform = Transform3D(t.basis * Basis.from_scale(Vector3(1, 0.25 + 0.75 * h, 1)), t.origin + t.basis.x * e["x"] + t.basis.y * (h - 1.0) * 1.5)
			for q in k.karts:
				var pres: bool = absf(k._ecart(q["d"], e["d"])) < e["l"] * 0.45 and absf(q["x"] - e["x"]) < 5.0 and q["h"] < 2.4
				if pres and q["com"] <= 0.0 and q["vol"] == null and not q.get("loin", false):
					q["pous"] = minf(q["pous"], -11.0)
					q["pous_de"] = null
					q["v"] = maxf(q["v"] - 30.0 * delta, 10.0)
					if q["moi"]:
						q["ev"]["mouille"] = true
	if touche:
		_maj_trous(delta)


func _frapper(e: Dictionary) -> void:
	for q in k.karts.duplicate():
		var dd := k._ecart(q["d"], e["d"])
		if absf(dd) > 7.0 or q["repit"] > 0.0:
			continue
		var dx := k._dx(q["x"], e["x"])
		var touche := false
		match e["type"]:
			"marteau": touche = absf(dd) < 1.9 and absf(dx) < 2.6 and q["h"] < 3.0
			"piston": touche = e["haut"] > 0.35 and absf(dd) < 2.0 and absf(dx) < 2.0 and q["h"] < 2.4
			"barre":
				var a := k.bob * 1.25
				# Dans le repère de la barre : x le long, d vers l'avant (-z).
				var le_long := dx * cos(a) + dd * sin(a)
				var ecart := -dx * sin(a) + dd * cos(a)
				touche = absf(le_long) < 6.6 and absf(ecart) < 1.5 and q["h"] < 1.3
		if touche:
			k._toucher(q, null)
			# Le temps de repartir : un piège ne s'acharne pas.
			q["repit"] = maxf(q["repit"], 5.0)


# ------------------------------------------------------------------ pont
func _maj_trous(delta: float) -> void:
	var tour := 1
	for q in k.karts:
		tour = maxi(tour, k.lap(q))
	for e in trous:
		if e["etat"] == 0:
			var pret: bool = tour >= (maxi(k.tours, 2) if e["quand"] == "dernier" else 2)
			if k.mode in ["bagarre", "elimination"]:
				pret = k.time > (60.0 if e["quand"] == "dernier" else 30.0)
			if pret:
				ouvrir(trous.find(e), 1)
				e["t"] = 3.0
		elif e["etat"] == 1:
			e["t"] -= delta
			if e["t"] <= 0.0:
				ouvrir(trous.find(e), 2)


## etat : 1 = ça craque, 2 = c'est tombé.
func ouvrir(i: int, etat: int) -> void:
	var e: Dictionary = trous[i]
	if e["etat"] == etat:
		return
	e["etat"] = etat
	_dire_trous()
	k._ev["pont"] = [etat, k._sur((e["d1"] + e["d2"]) / 2.0, (e["x1"] + e["x2"]) / 2.0, 0.0).origin, i]
	if etat != 2:
		return
	var d: float = e["d1"] + 0.5
	while d < e["d2"]:
		var x: float = e["x1"] + 1.4
		while x < e["x2"]:
			var n := Jouet.pose(self, modele("planche"), null, false)
			n.transform = k._sur(d, x, -0.1)
			_planches.append({"n": n, "v": Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), "axe": Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)).normalized(), "t": -randf() * 0.8})
			x += 2.9
		d += 2.2


func passer(q: Dictionary, prev: float) -> void:
	for e in trous:
		if e["etat"] == 2 and q["h"] <= 0.0 and q["com"] <= 0.0 and q["x"] > e["x1"] and q["x"] < e["x2"]:
			var d := fposmod(q["d"], k.length)
			if d > e["d1"] and d < e["d2"]:
				q["chute"] = CHUTE
				q["trou"] = q["d"] + e["d2"] - d + 5.0
				# Il repart du côté le plus large du pont.
				q["trou_x"] = (e["x2"] + k.demi_route) / 2.0 if k.demi_route - e["x2"] > e["x1"] + k.demi_route else (e["x1"] - k.demi_route) / 2.0
				q["der"] = 0.0
				q["charge"] = 0.0
				q["elan"] = 0.0
				if porte_couronne(q):
					k._perdre_couronne(null)
				if q["moi"]:
					q["ev"]["tombe"] = true
				return
	for c in canons:
		if k._crossed(prev - 1.0, q["d"] + 1.0, c["d"]) and absf(q["x"] - c["x"]) < 2.3 and q["h"] < 1.5 and q["v"] > 5.0:
			var a := k._sur(q["d"], q["x"], 0.5)
			q["vol"] = {"d1": q["d"], "d2": q["d"] + c["l"], "x1": q["x"], "t": 0.0, "duree": c["corde"] / 46.0, "p1": a.origin, "p2": k._sur(q["d"] + c["l"], 0.0, 0.0).origin}
			q["der"] = 0.0
			q["charge"] = 0.0
			k._ev["canon_tire"] = a.origin
			if q["moi"]:
				q["ev"]["secret"] = true
			return


func porte_couronne(q: Dictionary) -> bool:
	return k.porteur != null and k.porteur["p"] == q["p"]


func tomber(q: Dictionary, delta: float) -> void:
	q["chute"] = maxf(0.0, q["chute"] - delta)
	q["v"] = 0.0
	if q["chute"] <= 0.0:
		q["d"] = q["trou"]
		q["x"] = q["trou_x"]
		q["cap"] = 0.0
		q["v"] = 14.0
		q["repit"] = 2.0
		q["pieces"] = maxi(q["pieces"] - 2, 0)


func voler(q: Dictionary, delta: float) -> void:
	var v: Dictionary = q["vol"]
	v["t"] += delta
	var f: float = clampf(v["t"] / v["duree"], 0.0, 1.0)
	q["d"] = lerpf(v["d1"], v["d2"], f)
	q["x"] = lerpf(v["x1"], 0.0, f)
	q["h"] = 6.0
	q["vh"] = 0.0
	q["v"] = 46.0
	q["cap"] = 0.0
	if f >= 1.0:
		q["vol"] = null
		q["h"] = 0.0
		q["elan"] = 1.0
		if q["moi"]:
			q["ev"]["pose"] = true


func en_vol(q: Dictionary) -> Transform3D:
	var v: Dictionary = q["vol"]
	var f: float = clampf(v["t"] / v["duree"], 0.0, 1.0)
	var a: Vector3 = v["p1"]
	var b: Vector3 = v["p2"]
	var haut := 9.0 + a.distance_to(b) * 0.09
	var p := a.lerp(b, f) + Vector3.UP * haut * 4.0 * f * (1.0 - f)
	var dir := (b - a) + Vector3.UP * haut * 4.0 * (1.0 - 2.0 * f)
	return Transform3D(Basis.looking_at(dir, Vector3.UP), p)


## Les rivaux regardent où ils mettent les roues.
func eviter(q: Dictionary, but: float) -> float:
	var v: float = maxf(q["v"], 12.0)
	for e in mecas:
		var a := k._ecart(e["d"], q["d"])
		if a < 0.0 or a > 32.0:
			continue
		var quand := k.bob + a / v
		match e["type"]:
			"marteau":
				var x := sin(sin(quand * 1.5 + e["ph"]) * 0.95) * 10.4
				if absf(x - but) < 4.0:
					but = x + (5.0 if x < 0.0 else -5.0)
			"barre":
				if absf(but - e["x"]) < 7.5:
					but = e["x"] + 8.5 * (1.0 if e["x"] <= 0.0 else -1.0)
			"piston":
				if absf(but - e["x"]) < 2.4 and sin(quand * 1.7 + e["ph"]) > 0.0:
					but = e["x"] + k.demi_route * 0.5 * (1.0 if e["x"] < 0.0 else -1.0)
	var d := fposmod(q["d"], k.length)
	for e in trous:
		if e["etat"] >= 1 and d > e["d1"] - 60.0 and d < e["d2"]:
			but = (e["x2"] + k.demi_route) / 2.0 if k.demi_route - e["x2"] > e["x1"] + k.demi_route else (e["x1"] - k.demi_route) / 2.0
	return but


# ------------------------------------------------------------------ effets des coups spéciaux
func langue(a: Dictionary, b: Dictionary) -> void:
	_langues.append({"n": Jouet.pose(self, modele("langue"), null, false), "a": a, "b": b, "t": 0.55})


func aura(q: Dictionary) -> void:
	var actif: bool = q["pouv"] > 0.0
	if not actif and q["aura"] == null:
		return
	var g: String = q["genre"]
	if q["aura"] == null:
		var a := Node3D.new()
		(q["n"] as Node3D).add_child(a)
		q["aura"] = a
		match g:
			"renard": Jouet.pose(a, modele("tourbillon"), Jouet.mat_lueur(), false)
			"dragon": Jouet.pose(a, modele("feu"), Jouet.mat_lueur(), false)
			"hibou":
				for s in [-1.0, 1.0]:
					var n := Jouet.pose(a, modele("aile"), null, false)
					n.position = Vector3(s * 0.6, 1.0, 0.4)
	var a: Node3D = q["aura"]
	var avant := a.visible
	a.visible = actif
	match g:
		"dragon": a.scale = Vector3(0.9 + 0.15 * sin(k.bob * 40.0), 1.0, minf(1.0, (3.0 - q["pouv"]) * 4.0) * (0.93 + 0.07 * sin(k.bob * 33.0)))
		"hibou":
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				(a.get_child(i) as Node3D).basis = Basis(Vector3.BACK, s * (0.12 + 0.5 * sin(k.bob * 11.0))) * Basis.from_scale(Vector3(s * 1.35, 1, 1))
		"robot":
			q["bulle"].visible = actif or q["bul_t"] > 0.0
			if actif:
				q["bulle"].scale = Vector3.ONE * (1.0 + 0.06 * sin(k.bob * 30.0))
			(q["bulle"].material_override as StandardMaterial3D).emission = Color(0.55, 0.42, 0.05) if actif else Color(0.05, 0.18, 0.3)
		"chat":
			if avant != actif or a.get_child_count() == 0:
				a.add_child(Node.new())
				for n in (q["n"] as Node3D).find_children("*", "GeometryInstance3D", true, false):
					if n != q["bulle"] and not n is CPUParticles3D:
						(n as GeometryInstance3D).transparency = 0.6 if actif else 0.0
