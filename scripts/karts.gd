class_name Karts
extends Piste
## TURBO TOUPIE : de vraies courses de karts. On tourne le volant, on dérape pour gagner un mini-turbo,
## on ramasse pièces et cadeaux, 8 pilotes, 22 circuits (kart_pistes.gd), en course libre ou en Grand Prix.
## Chaque kart vit dans le repère de la route : d (avancée), x (travers), cap (angle), h (hauteur en saut).

const PILOTES := [
	{"nom": "PIXO", "genre": "renard", "coup": "TOUPIE TURBO", "coup_mot": "Tourne comme une toupie : invincible, et tout ce qu'il touche valse.", "c": Color("FF7A3D"), "c2": Color("FFF1DC"), "tete": Color("FF8E4A"), "vit": 1.0, "acc": 1.0, "man": 1.0, "mot": "équilibré"},
	{"nom": "ZÉLIE", "genre": "lapin", "coup": "SAUT GÉANT", "coup_mot": "Un bond énorme. À l'atterrissage, les voisins partent en toupie.", "c": Color("FF6FB5"), "c2": Color("FFD3E8"), "tete": Color("FFF6FA"), "vit": 0.975, "acc": 1.25, "man": 1.08, "mot": "démarre en flèche"},
	{"nom": "BOULON", "genre": "robot", "coup": "BOUCLIER ÉLECTRIQUE", "coup_mot": "Six secondes sans rien craindre, et qui s'y frotte s'y pique.", "c": Color("3E8EF7"), "c2": Color("FFD23F"), "tete": Color("C9D6E8"), "vit": 1.025, "acc": 0.85, "man": 0.94, "mot": "très rapide, lent à relancer"},
	{"nom": "GASPARD", "genre": "grenouille", "coup": "LANGUE COLLANTE", "coup_mot": "Attrape le kart de devant, lui vole son objet et se catapulte.", "c": Color("2FBF71"), "c2": Color("1C7C4A"), "tete": Color("6EDC7E"), "vit": 0.985, "acc": 1.05, "man": 1.14, "mot": "roi du dérapage"},
	{"nom": "TONNEAU", "genre": "ours", "coup": "COLOSSE", "coup_mot": "Il double de taille et écrase tout sur son passage.", "c": Color("C0392B"), "c2": Color("F2D6B3"), "tete": Color("9A6236"), "vit": 1.03, "acc": 0.8, "man": 0.92, "mot": "lourd et puissant"},
	{"nom": "PLUMETTE", "genre": "hibou", "coup": "ENVOL", "coup_mot": "Il plane au-dessus de la course, hors de portée.", "c": Color("7B5BD6"), "c2": Color("D9C8FF"), "tete": Color("A58BEA"), "vit": 0.99, "acc": 1.1, "man": 1.06, "mot": "légère et précise"},
	{"nom": "BRAISE", "genre": "dragon", "coup": "SOUFFLE DE FEU", "coup_mot": "Trois secondes de flammes droit devant.", "c": Color("1FA7A0"), "c2": Color("FFB03A"), "tete": Color("38C9B8"), "vit": 1.015, "acc": 0.92, "man": 0.98, "mot": "fonce tout droit"},
	{"nom": "MINUIT", "genre": "chat", "coup": "CHAT FANTÔME", "coup_mot": "Il traverse les autres sans les toucher et leur chipe leur objet.", "c": Color("34365C"), "c2": Color("FFE066"), "tete": Color("4B4E80"), "vit": 1.0, "acc": 1.08, "man": 0.98, "mot": "malin"},
]
const PISTES := KartPistes.PISTES
const OBJETS := {
	"fusee": {"name": "FUSÉE", "color": Color("FF8A3D")},
	"fusees": {"name": "TROIS FUSÉES", "color": Color("FF8A3D")},
	"gelee": {"name": "GELÉE COLLANTE", "color": Color("5BE37D")},
	"ballon": {"name": "BALLON REBOND", "color": Color("FF5A5F")},
	"abeille": {"name": "ABEILLE CURIEUSE", "color": Color("FFC93C")},
	"bulle": {"name": "BULLE", "color": Color("7FD8FF")},
	"nuage": {"name": "NUAGE GRONDEUR", "color": Color("A9AEDD")},
	"comete": {"name": "COMÈTE", "color": Color("FFF08A")},
	"boomerang": {"name": "BOOMERANG", "color": Color("4FD6FF")},
	"aimant": {"name": "AIMANT À PIÈCES", "color": Color("FF4D6D")},
	"tarte": {"name": "TARTE À LA CRÈME", "color": Color("FFF3E0")},
	"retrecisseur": {"name": "RÉTRÉCISSEUR", "color": Color("C77DFF")},
	"klaxon": {"name": "MÉGA KLAXON", "color": Color("FFD23F")},
	"ballons": {"name": "TROIS BALLONS", "color": Color("FF5A5F")},
	"meteore": {"name": "MÉTÉORE", "color": Color("FF7A2F")},
}
## Chances selon la place : en tête, au milieu, derrière.
const CHANCES := [
	{"gelee": 30, "bulle": 20, "ballon": 18, "boomerang": 12, "klaxon": 12, "aimant": 8},
	{"fusee": 18, "abeille": 18, "boomerang": 14, "tarte": 10, "ballon": 8, "ballons": 8, "aimant": 8, "gelee": 6, "bulle": 6, "fusees": 4},
	{"fusees": 24, "comete": 14, "nuage": 12, "retrecisseur": 12, "abeille": 10, "meteore": 8, "tarte": 8, "fusee": 6, "klaxon": 6},
]
## Bagarre (ou option ARMES) : rien que de quoi toucher les autres, et de quoi se protéger.
const CHANCES_ARMES := {"ballon": 16, "ballons": 14, "boomerang": 17, "abeille": 17, "gelee": 9, "klaxon": 11, "meteore": 6, "bulle": 10}
const POINTS := [15, 12, 10, 8, 6, 4, 2, 1]
const VMAX := 45.0
const ROUTE := 9.0
const MUR := 18.5
const VITESSES := [0.8, 1.0, 1.22]
## Coup d'épaule : durée de la charge, attente avant la suivante.
const EPAULE := 0.3
const EPAULE_ATTENTE := 2.2
## Coup spécial : durée selon le pilote. La jauge (0 à 100) monte avec le temps, les dérapages, les pièces et les coups réussis.
const DUREES := {"renard": 2.6, "lapin": 2.5, "robot": 6.0, "grenouille": 0.5, "ours": 4.0, "hibou": 4.0, "dragon": 3.0, "chat": 5.0}
const EQUIPES := [{"nom": "ROUGES", "c": Color("FF3B4E")}, {"nom": "BLEUS", "c": Color("2F8CFF")}]
## Bagarre à la couronne : secondes à la garder pour gagner.
const COURONNE := 30.0
const PALIERS := [0.55, 1.15, 1.9]
const ELANS := [0.7, 1.2, 1.9]
## Vitesse de rotation du volant sans déraper (radians par seconde).
const VOLANT := 1.12
const ETINCELLES := [Color(0.35, 0.75, 1.0), Color(1.0, 0.65, 0.15), Color(1.0, 0.3, 0.9)]

var karts: Array = []
var moi: Dictionary
## Les karts conduits par des personnes sur cet appareil (moi est le premier).
var joueurs: Array = []
var vivant: KartVivant
## Couronne : qui la porte (null = posée sur la route, à couronne_d / couronne_x).
var porteur = null
var couronne_d := 0.0
var couronne_x := 0.0
var _couronne: Node3D
## Bagarre en équipes : numéro de l'équipe gagnante.
var gagnants := -1
var bob := 0.0
var auto := false
## Vue intérieure : on ne dessine pas la bulle autour de sa propre tête.
var dedans := false
## Grand Prix : numéro de la manche (-1 = course libre), et points de chaque pilote.
var manche := -1
var _k := PackedFloat32Array()
var _cadeaux: Array = []
var _pieces: Array = []
var _elans: Array = []
var _tremplins: Array = []
var _pieges: Array = []
var _tirs: Array = []
var _meteores: Array = []
var _betes: Array = []
var _mesh := {}
var _rang_t := 0.0
var _arrives := 0
var _rng := RandomNumberGenerator.new()
var _ev := {}
var _glace := false
var _pesanteur := 26.0
## Règles de la course : mode ("course", "elimination", "bagarre", "chrono"), tours, rivaux, vitesse, objets, ferocite, miroir, coeurs.
var regles := {}
var mode := "course"
var tours := 3
## Largeurs du circuit : bord de la route, puis mur.
var demi_route := ROUTE
var mur := MUR
## Rayon du tuyau ou de la gouttière (0 = route plate) ; complet = on peut en faire tout le tour.
var tube := 0.0
var complet := false
var special := false
## Distance de l'arrivée d'une descente (0 = on tourne en rond).
var sprint := 0.0
## Karts éliminés, du premier au dernier sorti.
var sortis: Array = []
var elim_t := 0.0
## Contre-la-montre : la meilleure course déjà faite, rejouée par un kart transparent, et celle en cours.
var fantome := PackedFloat32Array()
var trace_f := PackedFloat32Array()
var _fant: Node3D
var _boucles: Array = []
var monde: KartMonde
var sons: KartSons


func preparer(p_index: int, p_diff: int, pilote: int, p_manche: int, p_regles := {}) -> void:
	index = p_index
	diff = p_diff
	manche = p_manche
	def = PISTES[index]
	regles = {"mode": "course", "tours": 3, "rivaux": 7, "vitesse": 1, "objets": 1, "ferocite": 1, "miroir": false, "coeurs": 4, "style": 0, "pouvoirs": true, "humains": []}
	regles.merge(p_regles, true)
	mode = regles["mode"]
	en_reseau = regles.get("reseau", false)
	tours = regles["tours"]
	tube = def.get("tube", 0.0)
	complet = def.get("complet", false)
	special = def.has("aerien") or def.has("versant")
	demi_route = def.get("demi", ROUTE)
	mur = def.get("mur", MUR)
	elim_t = 26.0
	_glace = def.get("glace", false)
	_pesanteur = def.get("gravite", 26.0)
	_rng.seed = 40 + index
	_tracer()
	_route()
	_terrain()
	_objets()
	_places_tribunes()
	_decor()
	if regles["humains"].is_empty():
		regles["humains"] = [{"p": pilote, "look": {}}]
	_grille()
	vivant = KartVivant.new()
	add_child(vivant)
	vivant.construire(self)
	monde = KartMonde.new()
	add_child(monde)
	var detail: float = [0.4, 0.75, 1.0, 1.3][clampi(game.menus.graphics, 0, 3)] if game != null else 1.0
	monde.construire(self, minf(detail, 0.45) if OS.has_feature("quest") else detail)
	countdown = 4.0
	if fantome.size() >= 8:
		_fant = Node3D.new()
		add_child(_fant)
		Jouet.kart(_fant, PILOTES[pilote], pilote + 1, regles["humains"][0]["look"])
		for g in _fant.find_children("*", "GeometryInstance3D", true, false):
			g.transparency = 0.6
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ piste
func _tracer() -> void:
	var pts := _points()
	var m := pts.size()
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	for i in m + 1:
		var a: Vector3 = pts[i % m]
		var h: Vector3 = (pts[(i + 1) % m] - pts[(i - 1 + m) % m]) / 6.0
		curve.add_point(a, -h, h)
	length = curve.get_baked_length()
	_n = int(length / STEP)
	_step = length / _n
	if def.has("arrivee"):
		sprint = _longueur(curve, def["arrivee"])
		tours = 1
	for i in _n:
		_pos.append(curve.sample_baked(i * _step, true))
	for i in _n:
		_fwd.append((_pos[(i + 1) % _n] - _pos[(i - 1 + _n) % _n]).normalized())
	if def.has("aerien"):
		_orienter(curve)
		return
	for i in _n:
		var f := _fwd[i]
		_up.append((Vector3.UP - f * f.y).normalized())
	# Courbure lissée : positive quand la route tourne à droite.
	var brut := []
	for i in _n:
		var a := _fwd[i]
		var b := _fwd[(i + 1) % _n]
		brut.append(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)) / _step)
	_lisser_courbe(brut)


func _lisser_courbe(brut: Array) -> void:
	for i in _n:
		var s := 0.0
		for j in range(-4, 5):
			s += brut[(i + j + _n) % _n]
		_k.append(s / 9.0)


## Longueur du tracé jusqu'à un de ses points.
func _longueur(curve: Curve3D, point: int) -> float:
	var l := 0.0
	for i in point:
		var av := curve.sample(i, 0.0)
		for j in range(1, 25):
			var p := curve.sample(i, j / 24.0)
			l += p.distance_to(av)
			av = p
	return l


## Points du tracé ; ["boucle", rayon, décalage] glisse un looping à cet endroit.
func _points() -> Array:
	var r := []
	var brut: Array = def["pts"]
	for i in brut.size():
		var e: Array = brut[i]
		if e[0] is String:
			var a := _pt(brut[i - 1])
			var dir := _pt(brut[(i + 1) % brut.size()]) - a
			dir.y = 0.0
			dir = dir.normalized()
			var droite := dir.cross(Vector3.UP)
			var base := a + dir * 34.0
			_boucles.append(r.size())
			for j in 9:
				var phi := TAU * j / 8.0
				r.append(base + dir * sin(phi) * e[1] + Vector3.UP * (1.0 - cos(phi)) * e[1] + droite * e[2] * j / 8.0)
		else:
			r.append(_pt(e))
	if regles.get("miroir", false):
		return r.map(func(p): return Vector3(-p.x, p.y, p.z))
	return r


## Circuits en l'air : la route se penche dans les virages et garde les roues collées dans les loopings.
func _orienter(curve: Curve3D) -> void:
	var dans := PackedByteArray()
	dans.resize(_n)
	var l := 0.0
	for i in curve.point_count - 1:
		var debut := l
		var av := curve.sample(i, 0.0)
		for j in range(1, 25):
			var p := curve.sample(i, j / 24.0)
			l += p.distance_to(av)
			av = p
		for b in _boucles:
			if i >= b and i < b + 8:
				for q in range(int(debut / _step), int(l / _step) + 1):
					dans[q % _n] = 1
	var haut := []
	for i in _n:
		var f := _fwd[i]
		var u: Vector3 = haut[i - 1] if i > 0 and dans[i] == 1 else Vector3.UP
		haut.append((u - f * u.dot(f)).normalized())
	var brut := []
	for i in _n:
		brut.append((_fwd[(i + 1) % _n] - _fwd[i]).dot(_fwd[i].cross(haut[i])) / _step)
	_lisser_courbe(brut)
	var penche := []
	var dev: float = def.get("devers", 0.0)
	for i in _n:
		var u: Vector3 = haut[i]
		penche.append(u if dans[i] == 1 else u.rotated(_fwd[i], clampf(_k[i] * dev, -0.7, 0.7)))
	for i in _n:
		var s := Vector3.ZERO
		for j in range(-6, 7):
			s += penche[(i + j + _n) % _n]
		_up.append((s - _fwd[i] * s.dot(_fwd[i])).normalized())


static func _pt(p: Array) -> Vector3:
	return Vector3(p[0], p[2] * 1.5, p[1])


func courbe(d: float) -> float:
	return _k[int(fposmod(d, length) / _step) % _n]


## Une descente n'a de route qu'entre le départ et l'arrivée.
func _bati(d: float) -> bool:
	return sprint <= 0.0 or d < sprint + 110.0 or d > length - 80.0


## Profil des routes en l'air : une liste de bandes [point, point, travers, travers], vues du côté gauche de a vers b.
func _profil() -> Array:
	var r := []
	if tube > 0.0:
		var bord := PI * tube if complet else mur + 1.0
		var nb := 28 if complet else 16
		for i in nb:
			var x0 := -bord + 2.0 * bord * i / nb
			var x1 := -bord + 2.0 * bord * (i + 1) / nb
			var a := Vector2(sin(x0 / tube) * tube, tube - cos(x0 / tube) * tube)
			var b := Vector2(sin(x1 / tube) * tube, tube - cos(x1 / tube) * tube)
			r.append([a, b, x0, x1])
			var c := Vector2(0, tube)
			r.append([c + (b - c) * (1.0 + 0.7 / tube), c + (a - c) * (1.0 + 0.7 / tube), x1, x0])
			if not complet and i == 0:
				r.append([c + (a - c) * (1.0 + 0.7 / tube), a, -bord, -bord])
			if not complet and i == nb - 1:
				r.append([b, c + (b - c) * (1.0 + 0.7 / tube), bord, bord])
		return r
	var w := demi_route + 0.7
	for e in [[-w, 0, w, 0], [w, 0, w, 1.1], [w, 1.1, w + 0.7, 1.1], [w + 0.7, 1.1, w + 0.7, -1.2], [w + 0.7, -1.2, -w - 0.7, -1.2], [-w - 0.7, -1.2, -w - 0.7, 1.1], [-w - 0.7, 1.1, -w, 1.1], [-w, 1.1, -w, 0]]:
		var a := Vector2(e[0], e[1])
		var b := Vector2(e[2], e[3])
		r.append([a, b, a.x, b.x])
	return r


func _route_en_l_air(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ix := 0
	for e in _profil():
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var dir := (b - a).normalized()
		var nor := Vector2(-dir.y, dir.x)
		for q in _n + 1:
			var t := frame(q * _step)
			var nn := t.basis.x * nor.x + t.basis.y * nor.y
			for p in [[a, e[2]], [b, e[3]]]:
				st.set_normal(nn)
				st.set_uv(Vector2(p[1], q * _step))
				st.add_vertex(t.origin + t.basis.x * p[0].x + t.basis.y * p[0].y)
			if q < _n and _bati(q * _step):
				for o in [0, 2, 1, 1, 2, 3]:
					st.add_index(ix + q * 2 + o)
		ix += (_n + 1) * 2
	Jouet.pose(self, st.commit(), m, false)


func _piliers() -> void:
	var poses := []
	var d := 20.0
	while d < length:
		var t := frame(d)
		if t.basis.y.y > 0.75 and _bati(d):
			var libre := true
			for i in range(0, _n, 2):
				var p := _pos[i]
				if p.y < t.origin.y - 6.0 and Vector2(p.x - t.origin.x, p.z - t.origin.z).length() < 15.0:
					libre = false
					break
			var h := t.origin.y - 1.0 + 40.0
			if libre:
				poses.append(Transform3D(Basis.from_scale(Vector3(1, h, 1)), Vector3(t.origin.x, t.origin.y - 1.0 - h / 2.0, t.origin.z)))
		d += 38.0
	_multi(Jouet.forme([["cyl", Vector3.ZERO, Vector3(2.0, 1.0, 2.0), def["vib"][1]]]), poses)


func _route() -> void:
	var c: Array = def["vib"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kart_route.gdshader")
	_mat_route = m
	m.set_shader_parameter("route", def["route"])
	m.set_shader_parameter("vib_a", c[0])
	m.set_shader_parameter("vib_b", c[1])
	m.set_shader_parameter("bas", def["sol"][0])
	m.set_shader_parameter("bas2", def["sol"][1])
	m.set_shader_parameter("motif", float(def["motif"]))
	m.set_shader_parameter("lueur", def.get("lueur", 0.0))
	m.set_shader_parameter("large", 200.0 if complet else demi_route)
	if def.has("aerien") and tube <= 0.0:
		# Les rambardes prennent les couleurs du circuit.
		m.set_shader_parameter("bas", c[1])
		m.set_shader_parameter("bas2", c[1].darkened(0.15))
	m.set_shader_parameter("fenetres", 1.0 if complet else 0.0)
	if def.has("aerien"):
		_route_en_l_air(m)
		_piliers()
		return
	# Une bande unique : route au milieu, bas-côtés, puis un bord qui plonge sous le terrain.
	var prof := [Vector2(-25, -3), Vector2(-21, 0), Vector2(-9, 0), Vector2(9, 0), Vector2(21, 0), Vector2(25, -3)]
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for r in _n + 1:
		var t := frame(r * _step) if r < _n else frame(0.0)
		for p in prof:
			v.append(t.origin + t.basis.x * p.x + t.basis.y * p.y)
			nn.append(t.basis.y)
			uv.append(Vector2(p.x, r * _step))
	for r in _n:
		if not _bati(r * _step):
			continue
		for q in 5:
			var a := r * 6 + q
			ix.append_array([a, a + 6, a + 1, a + 1, a + 6, a + 7])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	Jouet.pose(self, am, m, false)


var _mat_route: ShaderMaterial
## Wifi : reflet = cet appareil affiche seulement la course calculée par l'hôte.
var reflet := false
var en_reseau := false
var _dernier_id := 0
var _reflets := [{}, {}, {}]
var _g0 := Vector2.ZERO
var _gn := Vector2i.ZERO
var _gh := PackedFloat32Array()
var _gd := PackedFloat32Array()
const MAILLE := 6.0


## Terrain : il colle à la route la plus proche, puis ondule en collines.
func _terrain() -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in _pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	lo -= Vector2(150, 150)
	hi += Vector2(150, 150)
	_g0 = lo
	_gn = Vector2i((hi - lo) / MAILLE) + Vector2i.ONE
	var nb := _gn.x * _gn.y
	_gh.resize(nb)
	_gd.resize(nb)
	_gd.fill(90.0)
	var ray := int(90.0 / MAILLE)
	for i in range(0, _n, 3):
		if not _bati(i * _step):
			continue
		var p := _pos[i]
		var cx := int((p.x - lo.x) / MAILLE)
		var cz := int((p.z - lo.y) / MAILLE)
		for z in range(maxi(cz - ray, 0), mini(cz + ray, _gn.y)):
			for x in range(maxi(cx - ray, 0), mini(cx + ray, _gn.x)):
				var dx := lo.x + x * MAILLE - p.x
				var dz := lo.y + z * MAILLE - p.z
				var d := sqrt(dx * dx + dz * dz)
				var g := z * _gn.x + x
				if d < _gd[g]:
					_gd[g] = d
					_gh[g] = p.y
	var bruit := FastNoiseLite.new()
	bruit.seed = index
	bruit.frequency = 0.012
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var nn := PackedVector3Array()
	var ix := PackedInt32Array()
	var fond: float = def["eau"]
	var versant: bool = def.has("versant")
	var p0 := _pos[0]
	var p1 := _pos[int(sprint / _step) % _n]
	if p0.z > p1.z:
		var ech := p0
		p0 = p1
		p1 = ech
	var z0 := p0.z
	var z1 := maxf(p1.z, z0 + 1.0)
	var haut: float = def.get("relief", 26.0)
	for z in _gn.y:
		for x in _gn.x:
			var g := z * _gn.x + x
			var d := _gd[g]
			var w := smoothstep(24.0, 80.0, d)
			var wx := lo.x + x * MAILLE
			var wz := lo.y + z * MAILLE
			var bord := minf(minf(x, _gn.x - 1 - x), minf(z, _gn.y - 1 - z)) * MAILLE
			var relief := bruit.get_noise_2d(wx, wz) * haut + 3.0
			if versant:
				# À flanc de montagne : le terrain descend avec la route.
				relief += remap(clampf(wz, z0, z1), z0, z1, p0.y, p1.y)
			var h := lerpf(_gh[g] - (1.6 if d < 24.0 else 0.4), relief, w)
			if def.has("aerien"):
				h = relief + def.get("sol_h", 0.0)
			h = lerpf(fond - 6.0, h, smoothstep(0.0, 60.0, bord))
			_gh[g] = h
			v.append(Vector3(wx, h, wz))
			var a: Color = def["sol"][0]
			c.append(a.lerp(def["sol"][1], clampf(w + bruit.get_noise_2d(wx * 5.0, wz * 5.0), 0.0, 1.0)))
	for z in _gn.y:
		for x in _gn.x:
			var gx := v[z * _gn.x + mini(x + 1, _gn.x - 1)] - v[z * _gn.x + maxi(x - 1, 0)]
			var gz := v[mini(z + 1, _gn.y - 1) * _gn.x + x] - v[maxi(z - 1, 0) * _gn.x + x]
			nn.append(gz.cross(gx).normalized())
	for z in _gn.y - 1:
		for x in _gn.x - 1:
			var a := z * _gn.x + x
			ix.append_array([a, a + 1, a + _gn.x, a + 1, a + _gn.x + 1, a + _gn.x])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sol := ShaderMaterial.new()
	sol.shader = preload("res://shaders/kart_sol.gdshader")
	sol.set_shader_parameter("style", float(def["style"]))
	sol.set_shader_parameter("niveau_eau", def["eau"])
	sol.set_shader_parameter("roche", def["roche"])
	Jouet.pose(self, am, sol, false)
	var eau := PlaneMesh.new()
	eau.size = Vector2(5000, 5000)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kart_eau.gdshader")
	m.set_shader_parameter("fond", def["eau_c"][0])
	m.set_shader_parameter("ecume", def["eau_c"][1])
	m.set_shader_parameter("lueur", def["eau_c"][2])
	m.set_shader_parameter("reflet", def["ciel"]["bas"])
	Jouet.pose(self, eau, m, false).position = Vector3((lo.x + hi.x) / 2.0, fond, (lo.y + hi.y) / 2.0)


func _multi(mesh: Mesh, poses: Array, m: Material = null, ombre := true) -> void:
	if poses.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m if m != null else Jouet.mat()
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Tribunes : [distance, côté]. Quatre autour du départ, une à l'extérieur du virage le plus serré.
var tribunes := []


func _places_tribunes() -> void:
	if def.has("arene"):
		for i in 8:
			var d := length * i / 8.0
			tribunes.append([d, -signf(courbe(d))])
		return
	if def.has("aerien"):
		return
	tribunes = [[-24.0, 1.0], [-24.0, -1.0], [22.0, 1.0], [22.0, -1.0]]
	var dm := 200.0
	for i in range(150, int(length) - 150, 8):
		if absf(courbe(i)) > absf(courbe(dm)):
			dm = i
	tribunes.append([dm, -signf(courbe(dm))])


func _decor() -> void:
	var gradins := tribunes.map(func(p): return _bord(p[0], p[1] * 28.0, 0.0).origin)
	for e in def["decor"]:
		var poses := []
		var essais := 0
		var gros: bool = e[1] <= 26
		while poses.size() < e[1] and essais < 4000:
			essais += 1
			var x := _rng.randi_range(4, _gn.x - 5)
			var z := _rng.randi_range(4, _gn.y - 5)
			var g := z * _gn.x + x
			if _gd[g] < (36.0 if gros else 25.5) or _gh[g] < def["eau"] + 0.8 or (_gd[g] > 48.0 and _rng.randf() < 0.88):
				continue
			var p := Vector3(_g0.x + x * MAILLE, _gh[g] - 0.2, _g0.y + z * MAILLE)
			if gradins.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < 21.0):
				continue
			poses.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.5)), p))
		_multi(Jouet.decor(e[0]), poses)
		if e.size() > 2:
			_multi(Jouet.decor(e[2]), poses, Jouet.mat_lueur(), false)
	# Pneus à l'extérieur des virages serrés, lanternes ou parasols le long des lignes droites.
	var pneus := []
	var d := length if def.has("aerien") else 0.0
	while d < length:
		var k := courbe(d)
		if absf(k) > 0.013 and _bati(d):
			var t := frame(d)
			pneus.append(Transform3D(t.basis, t.origin - t.basis.x * signf(k) * 20.3))
		d += 1.7
	_multi(Jouet.decor("pneus"), pneus)
	_portique(frame(2.0), def["name"])
	if sprint > 0.0:
		_portique(frame(sprint), "ARRIVÉE")


func _portique(t: Transform3D, texte: String) -> void:
	var arc := []
	var a: Color = def["vib"][0]
	for s in [-1.0, 1.0]:
		arc.append(["cyl", Vector3(s * 11.5, 4.0, 0), Vector3(1.1, 8.0, 1.1), a])
		arc.append(["boule", Vector3(s * 11.5, 8.4, 0), Vector3(1.8, 1.8, 1.8), Color("FFD23F")])
	arc.append(["boite", Vector3(0, 8.2, 0), Vector3(22, 2.4, 0.7), a])
	for i in 22:
		for j in 2:
			arc.append(["boite", Vector3(-10.5 + i, 6.6 + j * 0.5, 0), Vector3(1.0, 0.5, 0.75), Color.WHITE if (i + j) % 2 == 0 else Color("2B2233")])
	Jouet.pose(self, Jouet.forme(arc)).transform = t
	var l := Label3D.new()
	l.text = texte
	l.font_size = 128
	l.pixel_size = 0.011
	l.outline_size = 20
	l.transform = Transform3D(t.basis, t.origin + t.basis * Vector3(0, 8.2, 0.4))
	add_child(l)


# ------------------------------------------------------------------ cadeaux, pièces, tremplins
func _objets() -> void:
	for n in ["piece", "boite", "nuage", "creme", "cible"] + OBJETS.keys():
		_mesh[n] = Jouet.decor(n)
	var rangs: int = [0, 5, 10, 5][regles["objets"]]
	if mode == "bagarre":
		rangs = 5 if def.has("arene") else 10
	elif mode == "chrono":
		rangs = 0
	elif sprint > 0.0:
		rangs *= 2
	var xs := [-6.0, -2.0, 2.0, 6.0]
	if complet:
		xs = [-0.8, -0.53, -0.27, 0.0, 0.27, 0.53, 0.8].map(func(q): return q * PI * tube)
	elif demi_route > ROUTE:
		xs = [-0.8, -0.4, 0.0, 0.4, 0.8].map(func(q): return q * demi_route)
	for r in rangs:
		var d := length * (r + 0.6) / rangs
		if not _bati(d):
			continue
		for x in xs:
			_cadeaux.append(_poser(_mesh["boite"], d, x, 1.2))
	# Guirlandes de pièces à l'intérieur des virages, là où il faut passer.
	var d := 70.0
	var bout := sprint if sprint > 0.0 else length
	while d < bout - 60.0:
		var cote := clampf(courbe(d + 12.0) * 330.0, -6.5, 6.5)
		if absf(cote) < 1.0:
			cote = _rng.randf_range(-6.0, 6.0)
		for i in 5:
			# Dans le tuyau, les pièces montent en spirale sur les parois.
			_pieces.append(_poser(_mesh["piece"], d + i * 4.0, cote * 3.0 + i * 3.2 * signf(cote) if complet else cote, 0.9))
		d += _rng.randf_range(95.0, 150.0)
	# Flèches d'élan et tremplins sur les parties droites.
	var libre := []
	d = 60.0
	while d < bout - 80.0:
		if absf(frame(d).basis.z.y) < (0.35 if def.has("versant") else 0.2) and frame(d).basis.y.y > 0.8 and absf(courbe(d)) < 0.008 and absf(courbe(d + 25.0)) < 0.009 and absf(courbe(d + 45.0)) < 0.013:
			libre.append(d)
			d += 110.0
		else:
			d += 6.0
	var jaune := Color("FFE066")
	var rampe := Jouet.forme([["boite", Vector3(0, 0.35, 0), Vector3(9, 0.3, 6), def["vib"][0], Vector3(13, 0, 0)], ["boite", Vector3(0, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)],
		["boite", Vector3(-3, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)], ["boite", Vector3(3, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)]])
	var fl := []
	for i in 3:
		for s in [-1.0, 1.0]:
			fl.append(["boite", Vector3(s * 0.95, 0.08, 1.6 - i * 1.7), Vector3(2.5, 0.1, 0.6), Color("38F5C8"), Vector3(0, s * -35, 0)])
	var fleche := Jouet.forme(fl)
	for i in libre.size():
		var saute: bool = i % 2 == 0 and tube <= 0.0
		var x := 0.0 if saute else _rng.randf_range(-0.5, 0.5) * (PI * tube if complet else demi_route)
		var mi := Jouet.pose(self, rampe if saute else fleche, null if saute else Jouet.mat_lueur(), false)
		mi.transform = _sur(libre[i], x, 0.0)
		(_tremplins if saute else _elans).append({"d": libre[i], "x": x})

	_lacher(libre)


## Bêtes et objets qui traversent la route sur les circuits 5 à 14 : loin du départ, des cadeaux et des tremplins.
func _lacher(libre: Array) -> void:
	if not def.has("betes"):
		return
	var b: Array = def["betes"]
	var mesh := Jouet.decor(b[0])
	var gene := libre.map(func(q): return q + 12.0)
	for r in 5:
		gene.append(length * (r + 0.6) / 5.0)
	for i in b[1]:
		var d: float = 130.0 + (length - 190.0) * (i + 0.5) / b[1]
		for essai in 12:
			var ici := d + essai * 7.0 * (1.0 if essai % 2 == 0 else -1.0)
			if ici > 110.0 and ici < length - 50.0 and not gene.any(func(q): return absf(q - ici) < 24.0):
				d = ici
				break
		_betes.append({"n": Jouet.pose(self, mesh), "d": d, "x": 0.0, "ph": i * 2.4, "w": 0.42 + 0.1 * (i % 3), "fuite": 0.0, "mode": b[2]})


func _maj_betes(delta: float) -> void:
	for e in _betes:
		var a: float = bob * e["w"] + e["ph"]
		e["x"] = sin(a) * 8.0
		e["fuite"] = maxf(0.0, e["fuite"] - delta)
		for k in ([] if reflet else karts):
			if e["fuite"] <= 0.0 and k["h"] < 1.3 and absf(_ecart(k["d"], e["d"])) < 1.7 and absf(_dx(k["x"], e["x"])) < 1.7:
				# Elle s'envole en rouspétant et revient plus loin ; le kart part en toupie, sauf s'il est protégé.
				e["fuite"] = 2.2
				_toucher(k, null)
		if absf(_ecart(e["d"], dist)) > 260.0:
			continue
		var n: Node3D = e["n"]
		var sens := signf(cos(a))
		var f: float = e["fuite"] / 2.2
		var h := 0.0
		var tourne := Basis(Vector3.UP, -sens * PI / 2.0 * minf(1.0, absf(cos(a)) * 5.0))
		match e["mode"]:
			"marche":
				h = absf(sin(bob * 7.0 + e["ph"])) * 0.22
				tourne *= Basis(Vector3.BACK, sin(bob * 7.0 + e["ph"]) * 0.1)
			"roule":
				tourne = Basis(Vector3.BACK, -e["x"])
			"tourne":
				tourne = Basis(Vector3.BACK, 0.16) * Basis(Vector3.UP, bob * 14.0)
			"flotte":
				h = 0.35 + 0.3 * sin(bob * 2.4 + e["ph"])
		if f > 0.0:
			h += sin(f * PI) * 5.0
			tourne *= Basis(Vector3.UP, f * 22.0)
		var t := _sur(e["d"], e["x"], h)
		if e["mode"] == "roule":
			# Le modèle est posé sur y = 0 : on le fait tourner autour de son centre.
			t.origin += t.basis * (Vector3.UP - tourne * Vector3.UP)
		n.transform = Transform3D(t.basis * tourne, t.origin)


## Le même repère sans la courbure du tuyau (pour poser le décor autour).
func _bord(d: float, x: float, h: float) -> Transform3D:
	var t := frame(d)
	return Transform3D(t.basis, t.origin + t.basis.x * x + t.basis.y * h)


## Écart de travers entre deux choses ; dans un tuyau complet, on compte par le plus court.
func _dx(a: float, b: float) -> float:
	return wrapf(a - b, -PI * tube, PI * tube) if complet else a - b


## Distance de travers au milieu de la route, vue du dessus.
func _travers(x: float) -> float:
	return sin(x / tube) * tube if tube > 0.0 else x


func _sur(d: float, x: float, h: float) -> Transform3D:
	var t := frame(d)
	if tube > 0.0:
		var a := x / tube
		var n := t.basis.y * cos(a) - t.basis.x * sin(a)
		return Transform3D(Basis(t.basis.x * cos(a) + t.basis.y * sin(a), n, t.basis.z), t.origin + t.basis.y * tube - n * (tube - h))
	return Transform3D(t.basis, t.origin + t.basis.x * x + t.basis.y * h)


func _poser(mesh: Mesh, d: float, x: float, h: float) -> Dictionary:
	var mi := Jouet.pose(self, mesh, null, false)
	mi.transform = _sur(d, x, h)
	return {"d": d, "x": x, "n": mi, "b": mi.basis, "att": 0.0}


# ------------------------------------------------------------------ karts
func _grille() -> void:
	var humains: Array = regles["humains"]
	var pris := humains.map(func(h): return h["p"])
	var ordre: Array = regles.get("ordre", [])
	if ordre.is_empty():
		ordre = range(PILOTES.size()).filter(func(i): return not i in pris)
		ordre.shuffle()
		ordre.resize(clampi(0 if mode == "chrono" else regles["rivaux"], 0, PILOTES.size() - pris.size()))
		ordre.append_array(pris)
	for place in ordre.size():
		var h: Dictionary = humains[pris.find(ordre[place])] if ordre[place] in pris else {}
		var ici: bool = not h.is_empty() and h.get("ici", true)
		var p: Dictionary = PILOTES[ordre[place]]
		var n := Node3D.new()
		add_child(n)
		var m := Jouet.kart(n, p, ordre[place] + 1, h.get("look", {}))
		if game != null and not game.ciel._sun.shadow_enabled:
			# Sans ombres (téléphone, graphismes BAS) : un simple rond sombre pose le kart au sol.
			var rond := CylinderMesh.new()
			rond.top_radius = 1.0
			rond.bottom_radius = 1.0
			rond.height = 0.01
			var om := StandardMaterial3D.new()
			om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			om.albedo_color = Color(0, 0, 0, 0.32)
			var o := Jouet.pose(n, rond, om, false)
			o.position.y = 0.04
			o.scale = Vector3(1.15, 1.0, 1.75)
		var fum := _fumee()
		n.add_child(fum)
		var bulle := MeshInstance3D.new()
		bulle.mesh = Res.sphere(1.9)
		bulle.position.y = 1.0
		var bm := StandardMaterial3D.new()
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.6, 0.9, 1.0, 0.13)
		bm.rim_enabled = true
		bm.emission_enabled = true
		bm.emission = Color(0.05, 0.18, 0.3)
		bulle.material_override = bm
		bulle.visible = false
		n.add_child(bulle)
		var k := {"p": ordre[place], "nom": p["nom"], "n": n, "m": m, "fum": fum, "bulle": bulle, "moi": ici, "humain": not h.is_empty(), "id": h.get("id", 0), "joueur": 0, "ecran": ici and h.get("ecran", true), "look": h.get("look", {}), "ev": {},
			"d": -6.0 - place * 5.0, "x": -4.0 if place % 2 == 0 else 4.0, "cap": 0.0, "h": 0.0, "vh": 0.0, "v": 0.0, "der": 0.0, "charge": 0.0,
			"elan": 0.0, "force": 1.0, "vrille": 0.0, "colle": 0.0, "bul_t": 0.0, "com": 0.0, "pieces": 0, "obj": "", "obj_t": 0.0, "nb": 0, "fin": 0.0, "place": place + 1,
			"braq": 0.0, "vis": 0.0, "ligne": randf_range(-1.0, 1.0) * (PI * tube * 0.6 if complet else demi_route / 3.0), "niv": 1.0, "tick": randf() * TAU, "appui": false, "figure": 0.0, "repit": 0.0,
			"aim": 0.0, "vol_t": 0.0, "creme": 0.0, "petit": 0.0, "taille": 1.0, "porte": null, "porte_n": "", "orbite": [],
			"ep": 0.0, "ep_s": 0.0, "ep_t": 0.0, "pous": 0.0, "pous_de": null, "coeurs": regles["coeurs"], "touches": 0, "coeurs_n": [], "coeurs_p": null,
			"jauge": 0.0, "pouv": 0.0, "saut_g": false, "aura": null, "chute": 0.0, "vol": null, "butin": 0, "equipe": -1, "or": 0.0, "genre": p["genre"], "force_d": 1.0}
		# Les meilleurs rivaux partent devant ; la difficulté choisie joue sur leur vitesse.
		k["niv"] = 1.0 if k["humain"] else [0.88, 0.955, 1.0][diff] + 0.012 * (3 - place)
		if mode == "bagarre":
			if regles["style"] == 1:
				k["equipe"] = place % 2
				var c: Color = EQUIPES[k["equipe"]]["c"]
				var rond := Jouet.pose(n, Jouet.forme([["anneau", Vector3.ZERO, Vector3(3.6, 0.5, 3.6), c]]), Jouet.mat_lueur(), false)
				rond.position.y = 0.06
			if not k["ecran"] and regles["style"] != 2:
				var rouge: Color = EQUIPES[k["equipe"]]["c"] if k["equipe"] >= 0 else Color("FF3B5C")
				var coeur := Jouet.forme([["boule", Vector3(-0.13, 0.1, 0), Vector3(0.34, 0.34, 0.24), rouge], ["boule", Vector3(0.13, 0.1, 0), Vector3(0.34, 0.34, 0.24), rouge], ["boite", Vector3(0, -0.02, 0), Vector3(0.3, 0.3, 0.2), rouge, Vector3(0, 0, 45)]])
				var support := Node3D.new()
				support.top_level = true
				n.add_child(support)
				k["coeurs_p"] = support
				for i in k["coeurs"]:
					var c := Jouet.pose(support, coeur, Jouet.mat_lueur(), false)
					c.position = Vector3((i - (k["coeurs"] - 1) / 2.0) * 0.62, 0, 0)
					k["coeurs_n"].append(c)
		karts.append(k)
		if k["moi"]:
			joueurs.append(k)
	joueurs.sort_custom(func(a, b): return pris.find(a["p"]) < pris.find(b["p"]))
	for i in joueurs.size():
		joueurs[i]["joueur"] = i
	moi = joueurs[0]
	dist = moi["d"]
	if mode == "bagarre" and regles["style"] == 2:
		_couronne = Node3D.new()
		add_child(_couronne)
		Jouet.pose(_couronne, KartVivant.modele("couronne"), Jouet.mat_lueur(), false)
		couronne_d = length * 0.12


func _fumee() -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 26
	f.lifetime = 0.35
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.95, 0.05, 0.1)
	f.position = Vector3(0, 0.15, 1.1)
	f.direction = Vector3(0, 0.8, 1)
	f.spread = 35.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 6.0
	f.gravity = Vector3(0, -6, 0)
	# Petites bouffées rondes qui gonflent et s'effacent, à la couleur du mini-turbo.
	var b := SphereMesh.new()
	b.radius = 0.11
	b.height = 0.22
	b.radial_segments = 8
	b.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.material = m
	f.mesh = b
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	f.color_ramp = g
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.1
	var c := Curve.new()
	c.max_value = 1.6
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(1, 1.6))
	f.scale_amount_curve = c
	f.emitting = false
	return f


## Un pas de conduite. braq : -1 à 1 (droite), derape : bouton tenu, frein et gaz : 0 à 1.
func _conduire(k: Dictionary, delta: float, braq: float, derape: bool, frein: float, gaz := 1.0) -> void:
	var p: Dictionary = PILOTES[k["p"]]
	if k["chute"] > 0.0:
		vivant.tomber(k, delta)
		return
	if k["vol"] != null:
		vivant.voler(k, delta)
		return
	var kk := courbe(k["d"])
	var genre: String = p["genre"] if k["pouv"] > 0.0 else ""
	k["elan"] = maxf(0.0, k["elan"] - delta)
	k["colle"] = maxf(0.0, k["colle"] - delta)
	k["bul_t"] = maxf(0.0, k["bul_t"] - delta)
	k["figure"] = maxf(0.0, k["figure"] - delta)
	k["repit"] = maxf(0.0, k["repit"] - delta)
	k["creme"] = maxf(0.0, k["creme"] - delta)
	if k["petit"] > 0.0 and k["petit"] <= delta and k["moi"]:
		k["ev"]["grandit"] = true
	k["petit"] = maxf(0.0, k["petit"] - delta)
	k["aim"] = maxf(0.0, k["aim"] - delta)
	if k["aim"] > 0.0:
		_aimanter(k, delta)
	if k["com"] > 0.0:
		# Comète : pilotage automatique, invincible, au milieu de la route.
		k["com"] -= delta
		k["cap"] = clampf(-k["x"] * 0.08, -0.5, 0.5)
		k["der"] = 0.0
		braq = 0.0
		derape = false
	var sol: bool = k["h"] <= 0.0
	var herbe: bool = absf(k["x"]) > demi_route and sol and k["elan"] <= 0.0 and k["com"] <= 0.0
	var vm: float = VMAX * VITESSES[regles["vitesse"]] * p["vit"] * k["niv"] * (1.0 + 0.006 * mini(k["pieces"], 10))
	if herbe:
		vm *= 0.55
	if k["colle"] > 0.0:
		vm *= 0.6
	if k["der"] == 0.0:
		# Braquer à fond sans déraper fait perdre un peu de vitesse.
		vm *= 1.0 - 0.09 * absf(k["braq"])
	var humain: bool = k["moi"] and not auto and k["fin"] <= 0.0 and phase != "vitrine"
	if not humain:
		vm *= 1.0 - 0.65 * frein
	if def.has("pente"):
		# On prend de la vitesse en descendant, on en perd en montant.
		vm *= clampf(1.0 + frame(k["d"]).basis.z.y * def["pente"], 0.8, 1.35)
	if k["petit"] > 0.0:
		vm *= 0.8
	if k["creme"] > 0.0 and not k["moi"]:
		# De la crème plein les yeux : le rival zigzague et ralentit.
		vm *= 0.88
		braq = clampf(braq + sin(k["tick"] * 7.0) * 0.55, -1.0, 1.0)
	if k["aim"] > 0.0 and _devant(k) != null:
		vm *= 1.07
	var acc: float = 19.0 * p["acc"]
	if porteur != null and porteur["p"] == k["p"]:
		vm *= 0.93  # Une couronne, c'est lourd.
	if genre != "":
		vm *= {"renard": 1.22, "ours": 1.18, "hibou": 1.14, "dragon": 1.08, "chat": 1.1}.get(genre, 1.0)
		acc = maxf(acc, 32.0)
		if genre == "hibou" and k["vrille"] <= 0.0:
			# Il plane : ni saut ni chute tant que ça dure.
			k["h"] = lerpf(maxf(k["h"], 0.02), 3.3, clampf(delta * 4.0, 0.0, 1.0))
			k["vh"] = 0.01
	if k["elan"] > 0.0:
		vm *= 1.32
		acc = 60.0
	if k["com"] > 0.0:
		vm = VMAX * 1.6
		acc = 80.0
	if k["vrille"] > 0.0:
		k["vrille"] -= delta
		vm = 6.0
		braq = 0.0
		k["der"] = 0.0
		k["charge"] = 0.0
	var v: float = k["v"]
	if sprint > 0.0 and k["fin"] > 0.0 and k["d"] > sprint + 25.0:
		v = move_toward(v, 0.0, 32.0 * delta)
	elif humain and k["vrille"] <= 0.0 and k["com"] <= 0.0 and frein > 0.1:
		# Frein ; une fois arrêté, marche arrière.
		v = move_toward(v, 0.0, 46.0 * frein * delta) if v > 0.0 else move_toward(v, -11.0, 14.0 * delta)
	elif humain and k["vrille"] <= 0.0 and k["com"] <= 0.0 and k["elan"] <= 0.0 and v > vm * gaz:
		v = move_toward(v, vm * gaz, (38.0 if herbe else 11.0) * delta)
	elif humain and gaz < 0.05 and v < 0.0 and k["vrille"] <= 0.0:
		v = move_toward(v, 0.0, 11.0 * delta)
	elif humain and k["vrille"] <= 0.0 and k["com"] <= 0.0 and k["elan"] <= 0.0:
		v = minf(v + acc * (1.1 - v / vm) * delta, vm * gaz)
	else:
		v = minf(v + acc * (1.1 - v / vm) * delta, vm) if v < vm else move_toward(v, vm, (38.0 if herbe or frein > 0.0 or k["vrille"] > 0.0 else 14.0) * delta)
	k["v"] = v
	k["braq"] = lerpf(k["braq"], braq, clampf(delta * (4.5 if _glace else 9.0), 0.0, 1.0))
	braq = k["braq"]
	# Dérapage : on le lance en tournant, il serre le virage et charge un mini-turbo.
	if derape and k["der"] == 0.0 and sol and absf(braq) > 0.25 and v > 20.0 and not herbe:
		k["der"] = signf(braq)
		k["charge"] = 0.0
		k["vh"] = 2.6
		k["h"] = 0.01
		if k["moi"]:
			k["ev"]["derape"] = true
	elif k["der"] != 0.0 and (not derape or v < 15.0 or herbe):
		var n := palier(k)
		if n > 0 and not herbe:
			k["elan"] = ELANS[n - 1]
			_remplir(k, 5.0 * n)
			if k["moi"]:
				k["ev"]["turbo"] = n
		k["der"] = 0.0
		k["charge"] = 0.0
	var taux: float = braq * (VOLANT * p["man"]) * clampf(v / 14.0, -1.0, 1.0)
	if k["der"] != 0.0:
		var s: float = k["der"]
		taux = s * (1.3 + 0.95 * braq * s) * p["man"]
		if sol:
			var avant := palier(k)
			k["charge"] += delta * (1.3 if _glace else 1.0) * (0.75 + 0.75 * maxf(braq * s, 0.0))
			if k["moi"] and palier(k) > avant:
				k["ev"]["palier"] = palier(k)
	if not sol and genre != "hibou":
		taux *= 0.45
	var dd: float = v * cos(k["cap"]) / maxf(1.0 - _travers(k["x"]) * kk, 0.35) * delta
	k["cap"] = clampf(k["cap"] + taux * delta - kk * dd, -1.1, 1.1)
	if absf(braq) < 0.1 and k["der"] == 0.0:
		# Petite aide : le kart se remet doucement dans l'axe quand on lâche le volant.
		k["cap"] = lerpf(k["cap"], 0.0, clampf(delta * 0.9, 0.0, 1.0))
	k["x"] += v * sin(k["cap"]) * delta
	# Coup d'épaule : une charge brève sur le côté ; celui qui la reçoit est poussé.
	k["ep"] = maxf(0.0, k["ep"] - delta)
	k["ep_t"] = maxf(0.0, k["ep_t"] - delta)
	if k["ep"] > 0.0:
		k["x"] += k["ep_s"] * 14.0 * delta
	k["x"] += k["pous"] * delta
	k["pous"] = move_toward(k["pous"], 0.0, 22.0 * delta)
	if tube > 0.0 and k["h"] <= 0.0:
		# Sur les parois, il faut de la vitesse pour tenir.
		k["x"] -= sin(k["x"] / tube) * (1.5 + 14.0 * clampf(1.0 - absf(v) / 26.0, 0.0, 1.0)) * delta
	if complet:
		k["x"] = wrapf(k["x"], -PI * tube, PI * tube)
	elif absf(k["x"]) > mur:
		k["x"] = signf(k["x"]) * mur
		if absf(k["pous"]) > 6.0 and k["pous_de"] != null:
			# Envoyé dans le mur : c'est la toupie.
			_toucher(k, k["pous_de"])
		k["pous"] = 0.0
		if signf(k["cap"]) == signf(k["x"]) and absf(k["cap"]) > 0.08 and v > 0.0:
			k["v"] *= 0.8
			k["cap"] = -signf(k["x"]) * 0.18
			k["der"] = 0.0
			if k["moi"]:
				k["ev"]["mur"] = true
	var prev: float = k["d"]
	k["d"] += dd
	# Sauts.
	if k["h"] > 0.0 or k["vh"] > 0.0:
		if genre != "hibou":
			k["vh"] -= _pesanteur * delta
		k["h"] += k["vh"] * delta
		if k["h"] <= 0.0:
			if k["moi"] and k["vh"] < -5.0:
				k["ev"]["pose"] = true
			k["h"] = 0.0
			k["vh"] = 0.0
			if k["saut_g"]:
				k["saut_g"] = false
				k["pouv"] = 0.0
				_ondes.append(_onde(k))
				_ev.get_or_add("ondes", []).append(k["p"])
				_ev["impact_saut"] = (k["n"] as Node3D).global_position
				for q in karts.duplicate():
					if q["p"] != k["p"] and absf(_ecart(q["d"], k["d"])) < 13.0 and q["h"] < 2.5:
						_toucher(q, k)
			if k["figure"] > 0.0:
				k["figure"] = 0.0
				k["elan"] = maxf(k["elan"], 0.8)
				if k["moi"]:
					k["ev"]["figure"] = true
	_ramasser(k, prev)
	vivant.passer(k, prev)


## Donne un coup d'épaule du côté demandé ; sans côté, vers le voisin le plus proche.
func charger(k: Dictionary, cote: float) -> void:
	if k["ep_t"] > 0.0 or k["vrille"] > 0.0 or k["h"] > 0.6:
		return
	if absf(cote) < 0.25:
		var pres := 9.0
		cote = 1.0
		for q in karts:
			var e := _dx(q["x"], k["x"])
			if q["p"] != k["p"] and absf(_ecart(q["d"], k["d"])) < 6.0 and absf(e) < pres:
				pres = absf(e)
				cote = e
	k["ep"] = EPAULE
	k["ep_s"] = signf(cote)
	k["ep_t"] = EPAULE_ATTENTE
	if k["moi"]:
		k["ev"]["epaule"] = true


static func palier(k: Dictionary) -> int:
	var n := 0
	for s in PALIERS:
		if k["charge"] >= s:
			n += 1
	return n


func _ramasser(k: Dictionary, prev: float) -> void:
	var d: float = k["d"]
	var x: float = k["x"]
	for e in _elans:
		if _crossed(prev, d, e["d"]) and absf(_dx(x, e["x"])) < 2.6 and k["h"] < 0.5:
			k["elan"] = maxf(k["elan"], 1.0)
			if k["moi"]:
				k["ev"]["turbo"] = 2
	for e in _tremplins:
		if _crossed(prev, d, e["d"]) and absf(_dx(x, e["x"])) < 5.0 and k["h"] < 0.5 and k["v"] > 14.0:
			k["vh"] = 9.5
			k["h"] = 1.0
			k["der"] = 0.0
			if k["moi"]:
				k["ev"]["saut"] = true
	for e in _pieces:
		if e["att"] <= 0.0 and _crossed(prev - 0.8, d + 0.8, e["d"]) and absf(_dx(x, e["x"])) < 1.7 and k["h"] < 1.8:
			e["att"] = 12.0
			e["n"].visible = false
			k["pieces"] = mini(k["pieces"] + 1, 10)
			k["butin"] += 1
			_remplir(k, 2.0)
			if k["moi"]:
				k["ev"]["piece"] = true
	for e in _cadeaux:
		if e["att"] <= 0.0 and _crossed(prev - 0.8, d + 0.8, e["d"]) and absf(_dx(x, e["x"])) < 2.1 and k["h"] < 2.5:
			e["att"] = 3.0
			e["n"].visible = false
			if k["obj"] == "" and k["com"] <= 0.0:
				k["obj"] = _tirer(k["place"])
				k["nb"] = {"fusees": 3, "ballons": 3, "boomerang": 2}.get(k["obj"], 1)
				# En facile, les rivaux gardent plus longtemps leurs objets.
				k["obj_t"] = 1.1 if k["moi"] else randf_range(2.0, 6.0) * (2.2 if diff == 0 else 1.0) * [1.5, 1.0, 0.45][regles["ferocite"]]
				if k["moi"]:
					k["ev"]["cadeau"] = true


func _tirer(place: int) -> String:
	var c: Dictionary = CHANCES_ARMES if mode == "bagarre" or regles["objets"] == 3 else CHANCES[0 if place <= 2 else (1 if place <= 5 else 2)]
	var r := randi() % 100
	for n in c:
		r -= c[n]
		if r < 0:
			return n
	return "fusee"


# ------------------------------------------------------------------ objets
func _utiliser(k: Dictionary) -> void:
	var o: String = k["obj"]
	k["nb"] -= 1
	if k["nb"] <= 0:
		k["obj"] = ""
	if k["moi"]:
		k["ev"]["use"] = o
	if not k["ecran"] and (en_reseau or absf(_ecart(k["d"], dist)) < 75.0):
		_ev.get_or_add("autres", []).append([o, (k["n"] as Node3D).global_position, k["p"]])
	match o:
		"fusee", "fusees":
			k["elan"] = 1.5
		"bulle":
			k["bul_t"] = 8.0
		"comete":
			k["com"] = 5.0
			k["vrille"] = 0.0
		"gelee":
			var e := _poser(_mesh["gelee"], k["d"] - 3.5, k["x"], 0.0)
			e["de"] = k
			e["vie"] = 45.0
			_pieges.append(e)
		"ballon", "ballons", "abeille", "boomerang":
			var type := "ballon" if o == "ballons" else o
			var e := _poser(_mesh[type], k["d"] + 2.5, k["x"], 0.9)
			e.merge({"type": type, "de": k, "vx": sin(k["cap"]) * 60.0, "vie": {"ballon": 7.0, "abeille": 9.0, "boomerang": 8.0}[type], "cible": _devant(k), "t": 0.0, "reste": 0})
			if o == "boomerang":
				# Il revient dans la main : on peut le relancer s'il n'a pas été perdu.
				e["reste"] = k["nb"]
				k["obj"] = ""
			_tirs.append(e)
		"aimant":
			k["aim"] = 7.0
		"tarte":
			# Les trois karts juste devant reçoivent la tarte.
			var devant := karts.filter(func(q): return q["d"] > k["d"] + 1.0 and q["d"] < k["d"] + 260.0 and q["fin"] <= 0.0)
			devant.sort_custom(func(a, b): return a["d"] < b["d"])
			for q in devant.slice(0, 3):
				if _toucher(q, k, false):
					q["creme"] = 5.0
					var e := Jouet.pose(q["m"]["pilote"], _mesh["creme"], null, false)
					e.position = Vector3(0, 0.98, -0.42)
					get_tree().create_timer(5.0, false).timeout.connect(e.queue_free)
					if q["moi"]:
						q["ev"]["creme"] = k["nom"]
		"retrecisseur":
			for q in karts:
				if q["d"] > k["d"] and _toucher(q, k, false):
					q["petit"] = 6.0
					if q["moi"]:
						q["ev"]["retreci"] = k["nom"]
			_ev["rayon"] = true
		"klaxon":
			_ondes.append(_onde(k))
			_ev.get_or_add("ondes", []).append(k["p"])
			for q in karts:
				if q["p"] != k["p"] and absf(_ecart(q["d"], k["d"])) < 17.0:
					_toucher(q, k)
			for l in [_tirs, _pieges]:
				for e in l.duplicate():
					if e["de"]["p"] != k["p"] and absf(_ecart(e["d"], k["d"])) < 24.0:
						e["n"].queue_free()
						l.erase(e)
			if en_reseau or absf(_ecart(k["d"], dist)) < 80.0:
				_ev["klaxon"] = (k["n"] as Node3D).global_position
		"meteore":
			var c = null
			for q in karts:
				if q["p"] != k["p"] and q["fin"] <= 0.0 and (c == null or (q["d"] > c["d"] if mode != "bagarre" else q["coeurs"] > c["coeurs"])):
					c = q
			if c != null:
				var rond := Jouet.pose(self, _mesh["cible"], Jouet.mat_lueur(), false)
				var roc := Jouet.pose(self, _mesh["meteore"], null, false)
				_meteores.append({"de": k, "c": c, "t": 3.2, "d": c["d"], "x": c["x"], "rond": rond, "roc": roc})
				if c["moi"]:
					c["ev"]["alerte"] = k["nom"]
		"nuage":
			for q in karts:
				if q["d"] > k["d"] and _toucher(q, k, false):
					q["colle"] = 3.5
					var e := Jouet.pose(q["n"], _mesh["nuage"], null, false)
					e.position = Vector3(0, 3.5, 0)
					if q["moi"]:
						# Au-dessus du joueur : petit, pour ne pas cacher la route.
						e.scale = Vector3.ONE * 0.5
					get_tree().create_timer(3.5, false).timeout.connect(e.queue_free)
			_ev["nuage"] = k["nom"]


# ------------------------------------------------------------------ coups spéciaux
func _remplir(k: Dictionary, n: float) -> void:
	if regles["pouvoirs"] and mode != "chrono" and k["pouv"] <= 0.0:
		k["jauge"] = minf(k["jauge"] + n, 100.0)


func coup_special(k: Dictionary) -> void:
	if k["jauge"] < 100.0 or k["vrille"] > 0.0 or k["chute"] > 0.0 or k["vol"] != null or k["fin"] > 0.0:
		return
	k["jauge"] = 0.0
	k["pouv"] = DUREES[k["genre"]]
	_ev.get_or_add("speciaux", []).append([k["p"], (k["n"] as Node3D).global_position])
	if k["moi"]:
		k["ev"]["special"] = true
	match k["genre"]:
		"lapin":
			k["vh"] = 17.5
			k["h"] = 0.05
			k["der"] = 0.0
			k["saut_g"] = true
			k["elan"] = maxf(k["elan"], 1.3)
		"grenouille":
			var c = _devant(k)
			k["elan"] = 1.8
			if c != null and absf(_avance(c, k)) < 80.0 and c["chute"] <= 0.0 and c["vol"] == null:
				vivant.langue(k, c)
				_ev.get_or_add("langues", []).append([k["p"], c["p"]])
				c["v"] *= 0.55
				_voler_objet(k, c)
				if mode == "bagarre":
					_toucher(c, k)
				elif c["moi"]:
					c["ev"]["vole"] = k["nom"]


func _voler_objet(k: Dictionary, q: Dictionary) -> void:
	if k["obj"] == "" and q["obj"] != "":
		k["obj"] = q["obj"]
		k["nb"] = q["nb"]
		k["obj_t"] = 0.0 if k["moi"] else 1.0
		q["obj"] = ""
		if q["moi"]:
			q["ev"]["vole"] = k["nom"]


func _maj_pouvoirs(delta: float) -> void:
	for k in karts.duplicate():
		if k["pouv"] <= 0.0:
			var vite: float = 1.0 if k["humain"] else [0.45, 0.75, 1.1][regles["ferocite"]]
			_remplir(k, delta * 2.1 * vite * (1.0 + 0.05 * k["place"]))
			continue
		k["pouv"] = maxf(0.0, k["pouv"] - delta)
		var g: String = k["genre"]
		if k["pouv"] <= 0.0 and g == "hibou":
			k["vh"] = 0.0
		for q in karts.duplicate():
			if q["p"] == k["p"]:
				continue
			var dd := _ecart(q["d"], k["d"])
			var dx := _dx(q["x"], k["x"])
			var pres: bool = absf(dd) < 3.2 and absf(dx) < (3.4 if g == "ours" else 2.5) and absf(q["h"] - k["h"]) < 2.0
			if pres and g in ["renard", "ours", "robot"]:
				_toucher(q, k)
			elif pres and g == "chat":
				_voler_objet(k, q)
			elif g == "dragon" and dd > 1.0 and dd < 19.0 and absf(dx) < 1.8 + dd * 0.12 and q["h"] < 3.0:
				_toucher(q, k)


# ------------------------------------------------------------------ couronne
func _perdre_couronne(par: Variant) -> void:
	var k: Dictionary = porteur
	porteur = null
	couronne_d = k["d"] + 6.0
	couronne_x = clampf(k["x"], -demi_route + 2.0, demi_route - 2.0)
	if par != null and par["p"] != k["p"] and par in karts and absf(_ecart(par["d"], k["d"])) < 30.0:
		_prendre_couronne(par)


func _prendre_couronne(k: Dictionary) -> void:
	porteur = k
	k["repit"] = maxf(k["repit"], 1.5)
	_ev["couronne"] = [k["nom"], k["ecran"]]


func _maj_couronne(delta: float) -> void:
	if _couronne == null:
		return
	if porteur != null:
		if phase == "race" and not reflet:
			porteur["or"] += delta
		var n: Node3D = porteur["n"]
		_couronne.global_transform = Transform3D(n.global_basis.orthonormalized() * Basis(Vector3.UP, bob * 2.0), n.global_position + n.global_basis.y * (2.5 if not (porteur["ecran"] and dedans) else 3.4))
		return
	_couronne.transform = _sur(couronne_d, couronne_x, 1.0 + 0.25 * sin(bob * 3.0))
	_couronne.basis = _couronne.basis * Basis(Vector3.UP, bob * 2.0) * Basis.from_scale(Vector3.ONE * 1.6)
	for k in ([] if reflet else karts):
		if absf(_ecart(k["d"], couronne_d)) < 2.4 and absf(_dx(k["x"], couronne_x)) < 2.4 and k["vrille"] <= 0.0:
			_prendre_couronne(k)
			return


func _ecart(a: float, b: float) -> float:
	return wrapf(a - b, -length / 2.0, length / 2.0)


var _ondes: Array = []


## Anneau du klaxon : il grandit autour du kart et s'efface.
func _onde(k: Dictionary) -> Dictionary:
	var m := TorusMesh.new()
	m.inner_radius = 0.86
	m.outer_radius = 1.0
	m.rings = 40
	m.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.3, 0.8)
	return {"n": Jouet.pose(self, m, mat, false), "m": mat, "k": k, "t": 0.0}


## Aimant : les pièces proches filent vers le kart, et celles des voisins aussi.
func _aimanter(k: Dictionary, delta: float) -> void:
	for e in _pieces:
		if e["att"] <= 0.0 and absf(_ecart(e["d"], k["d"] + 9.0)) < 14.0:
			e["att"] = 12.0
			e["n"].visible = false
			k["pieces"] = mini(k["pieces"] + 1, 10)
			k["butin"] += 1
			_remplir(k, 2.0)
			if k["moi"]:
				k["ev"]["piece"] = true
	k["vol_t"] -= delta
	if k["vol_t"] <= 0.0:
		for q in karts:
			if q["p"] != k["p"] and q["pieces"] > 0 and absf(_ecart(q["d"], k["d"])) < 13.0:
				q["pieces"] -= 1
				k["pieces"] = mini(k["pieces"] + 1, 10)
				k["butin"] += 1
				_remplir(k, 2.0)
				k["vol_t"] = 0.5
				if k["moi"]:
					k["ev"]["piece"] = true
				return


## De combien q est devant k ; en bagarre les tours ne comptent pas, seulement la position.
func _avance(q: Dictionary, k: Dictionary) -> float:
	return fposmod(q["d"] - k["d"], length) if mode == "bagarre" else q["d"] - k["d"]


func _devant(k: Dictionary) -> Variant:
	var r = null
	if porteur != null and porteur["p"] != k["p"]:
		return porteur
	for q in karts:
		var e: float = _avance(q, k)
		if q["p"] != k["p"] and (k["equipe"] < 0 or q["equipe"] != k["equipe"]) and e > 1.0 and q["fin"] <= 0.0 and (r == null or e < _avance(r, k)):
			r = q
	return r


## Un kart est touché ; rend faux s'il est protégé. vrille = il part en toupie et perd des pièces.
func _toucher(k: Dictionary, par: Variant, vrille := true) -> bool:
	if reflet:
		return false
	if k["com"] > 0.0 or k["fin"] > 0.0 or (vrille and k["repit"] > 0.0) or k["chute"] > 0.0 or k["vol"] != null:
		return false
	if k["pouv"] > 0.0 and k["genre"] in ["renard", "robot", "ours", "chat", "hibou"]:
		return false
	if par != null and k["equipe"] >= 0 and par["equipe"] == k["equipe"] and par["p"] != k["p"]:
		return false
	if k["bul_t"] > 0.0:
		k["bul_t"] = 0.0
		if k["moi"]:
			k["ev"]["pare"] = true
		return false
	if vrille and k["obj"] == "ballons" and (not k["moi"] or k["obj_t"] <= 0.0):
		# Les ballons qui tournent autour du kart encaissent le coup.
		k["nb"] -= 1
		if k["nb"] <= 0:
			k["obj"] = ""
		k["repit"] = 0.6
		if k["moi"]:
			k["ev"]["pare"] = true
		return false
	if vrille:
		k["vrille"] = 1.0
		k["repit"] = 4.0 if mode != "bagarre" else 2.6
		k["pieces"] = maxi(k["pieces"] - 3, 0)
		if par != null and par["p"] != k["p"]:
			par["touches"] += 1
			_remplir(par, 18.0)
		if porteur != null and porteur["p"] == k["p"]:
			_perdre_couronne(par)
		if mode == "bagarre" and regles["style"] != 2:
			k["coeurs"] -= 1
			for i in k["coeurs_n"].size():
				k["coeurs_n"][i].visible = i < k["coeurs"]
	if k["moi"]:
		k["ev"]["touche"] = par["nom"] if par != null and par["p"] != k["p"] else ""
	if par != null and par["moi"] and par["p"] != k["p"]:
		par["ev"]["bravo"] = k["nom"]
	_ev.get_or_add("cris", []).append(["aie", k["p"], (k["n"] as Node3D).global_position])
	if par != null:
		_ev["cris"].append(["joie", par["p"], (par["n"] as Node3D).global_position])
	_ev.get_or_add("boum", []).append((k["n"] as Node3D).global_position + Vector3.UP)
	return true


func _pose_tir(type: String, d: float, x: float) -> Transform3D:
	var t := _sur(d, x, 1.0 + (absf(sin(bob * 9.0)) * 0.5 if type != "boomerang" else 0.3))
	if type != "abeille":
		t.basis = t.basis * (Basis(Vector3.UP, bob * 22.0) if type == "boomerang" else Basis(Vector3.RIGHT, -bob * 14.0))
	return t


func _pose_meteore(rond: Node3D, roc: Node3D, d: float, x: float, reste: float) -> void:
	rond.transform = _sur(d, x, 0.08)
	rond.scale = Vector3.ONE * (1.0 + 0.12 * sin(bob * 16.0))
	var t := _sur(d, x, 0.6)
	var h := clampf(reste / 1.1, 0.0, 1.0)
	roc.visible = reste < 1.1
	roc.transform = Transform3D(t.basis * Basis(Vector3(1, 0.4, 0).normalized(), bob * 7.0) * Basis.from_scale(Vector3.ONE * 2.2), t.origin + Vector3(26, 70, 18) * h)


func _maj_ondes(delta: float) -> void:
	for e in _ondes.duplicate():
		e["t"] += delta * 2.2
		e["n"].global_transform = Transform3D((e["k"]["n"] as Node3D).global_basis.orthonormalized() * Basis.from_scale(Vector3(1, 0.5, 1) * lerpf(1.5, 17.0, e["t"])), e["k"]["n"].global_position + Vector3.UP * 0.8)
		e["m"].albedo_color.a = 0.8 * (1.0 - e["t"])
		if e["t"] >= 1.0:
			e["n"].queue_free()
			_ondes.erase(e)


func _maj_objets(delta: float) -> void:
	bob += delta
	_maj_betes(delta)
	if phase != "vitrine":
		vivant.maj(delta, true)
	for l in [_cadeaux, _pieces]:
		for e in l:
			if e["att"] > 0.0:
				e["att"] -= delta
				if e["att"] <= 0.0:
					e["n"].visible = true
			elif absf(wrapf(e["d"] - dist, -length / 2.0, length / 2.0)) < 160.0:
				e["n"].basis = e["b"] * Basis(Vector3.UP, bob * 2.5 + e["d"])
	for e in _pieges.duplicate():
		e["vie"] -= delta
		var fini: bool = e["vie"] <= 0.0
		for k in karts:
			if not fini and not (k == e["de"] and e["vie"] > 43.5) and absf(wrapf(k["d"] - e["d"], -length / 2.0, length / 2.0)) < 1.9 and absf(_dx(k["x"], e["x"])) < 1.9 and k["h"] < 0.8:
				_toucher(k, e["de"])
				fini = true
		if fini:
			e["n"].queue_free()
			_pieges.erase(e)
	for e in _tirs.duplicate():
		e["vie"] -= delta
		var cible = e["cible"]
		if e["type"] == "boomerang":
			var de: Dictionary = e["de"]
			e["t"] += delta
			if e["t"] < 0.9:
				e["d"] += 92.0 * delta
				if cible != null:
					e["x"] = move_toward(e["x"], cible["x"], 9.0 * delta)
			else:
				# Retour : il rattrape la main qui l'a lancé.
				e["d"] = move_toward(e["d"] + de["v"] * delta, de["d"], 62.0 * delta)
				e["x"] = move_toward(e["x"], de["x"], 14.0 * delta)
				if absf(e["d"] - de["d"]) < 1.5:
					if e["reste"] > 0 and de["obj"] == "" and de["fin"] <= 0.0:
						de["obj"] = "boomerang"
						de["nb"] = e["reste"]
						de["obj_t"] = 0.8
					e["vie"] = 0.0
		elif e["type"] == "abeille":
			e["d"] += 74.0 * delta
			if cible != null:
				e["x"] = move_toward(e["x"], cible["x"], 16.0 * delta)
		else:
			e["d"] += 80.0 * delta
			e["vx"] -= courbe(e["d"]) * 80.0 * 80.0 * delta * 0.6
			e["x"] += e["vx"] * delta
			if complet:
				e["x"] = wrapf(e["x"], -PI * tube, PI * tube)
			elif absf(e["x"]) > mur:
				e["x"] = signf(e["x"]) * mur
				e["vx"] = -signf(e["x"]) * minf(absf(e["vx"]) * 0.8, 40.0)
		e["n"].transform = _pose_tir(e["type"], e["d"], e["x"])
		var fini: bool = e["vie"] <= 0.0
		for k in karts:
			if fini or (k == e["de"] and (e["type"] != "ballon" or e["vie"] > 6.0)) or (e["type"] == "abeille" and cible != null and k != cible):
				continue
			if absf(wrapf(k["d"] - e["d"], -length / 2.0, length / 2.0)) < 2.2 and absf(_dx(k["x"], e["x"])) < 2.0 and k["h"] < 2.5:
				_toucher(k, e["de"])
				# Le boomerang traverse et continue ; les autres s'arrêtent là.
				fini = e["type"] != "boomerang"
		if fini:
			e["n"].queue_free()
			_tirs.erase(e)
	_maj_ondes(delta)
	for e in _meteores.duplicate():
		if e["t"] > 2.55 and e["t"] - delta <= 2.55:
			_ev["siffle"] = _sur(e["d"], e["x"], 3.0).origin
		e["t"] -= delta
		var c: Dictionary = e["c"]
		if e["t"] > 0.75:
			# Il vise le premier, puis le point de chute se fige : freiner ou accélérer permet d'y échapper.
			e["d"] = c["d"] + c["v"] * 0.75
			e["x"] = c["x"]
		_pose_meteore(e["rond"], e["roc"], e["d"], e["x"], e["t"])
		if e["t"] <= 0.0:
			for k in karts:
				if absf(_ecart(k["d"], e["d"])) < 7.0 and absf(_dx(k["x"], e["x"])) < 7.0:
					_toucher(k, e["de"])
			_ev["impact"] = _sur(e["d"], e["x"], 0.6).origin
			e["rond"].queue_free()
			e["roc"].queue_free()
			_meteores.erase(e)


# ------------------------------------------------------------------ rivaux
func _ia(k: Dictionary, delta: float) -> void:
	k["tick"] += delta
	var v: float = k["v"]
	var k1 := courbe(k["d"] + v * 0.35)
	var k2 := courbe(k["d"] + v * 0.9)
	# La corde du virage à venir, sa ligne préférée en ligne droite.
	var but: float = clampf(k2 * 240.0, -5.5, 5.5) + k["ligne"] * (1.0 - minf(absf(k2) * 40.0, 0.8)) + sin(k["tick"] * 0.5) * 0.8
	var fer: int = regles["ferocite"]
	if fer > 0 and k["ep_t"] <= 0.0 and phase != "vitrine" and time > 4.0:
		# Les rivaux nerveux viennent au contact et donnent des coups d'épaule.
		for q in karts:
			if q["p"] == k["p"] or q["fin"] > 0.0:
				continue
			var ex := _dx(q["x"], k["x"])
			if absf(_ecart(q["d"], k["d"])) < 2.6 and absf(ex) < 4.4 and randf() < delta * [0.0, 0.5, 2.6][fer]:
				charger(k, ex)
				break
			if fer == 2 and absf(_ecart(q["d"], k["d"])) < 9.0 and absf(ex) < 8.0:
				but = lerpf(but, q["x"], 0.55)
	if porteur != null and porteur["p"] != k["p"] and absf(_ecart(porteur["d"], k["d"])) < 14.0:
		but = lerpf(but, porteur["x"], 0.6)
	elif _couronne != null and porteur == null and fposmod(couronne_d - k["d"], length) < 40.0:
		but = couronne_x
	if phase != "vitrine":
		but = vivant.eviter(k, but)
	if k["jauge"] >= 100.0 and k["repit"] <= 0.0 and randf() < delta * 0.9 and (k["genre"] in ["grenouille", "hibou", "chat"] or _voisin(k)):
		coup_special(k)
	for e in _pieges:
		var a := wrapf(e["d"] - k["d"], -length / 2.0, length / 2.0)
		if a > 0.0 and a < 28.0 and absf(e["x"] - k["x"]) < 3.0:
			but = e["x"] + (4.5 if k["x"] >= e["x"] else -4.5)
	for e in _betes:
		var a := _ecart(e["d"], k["d"])
		if a > 0.0 and a < 32.0:
			# On vise le côté qu'elle vient de quitter.
			var la := sin((bob + a / maxf(v, 12.0)) * float(e["w"]) + float(e["ph"])) * 8.0
			if absf(la - but) < 3.4:
				but = la + (4.2 if la < 0.0 else -4.2)
	if k["obj"] == "":
		for e in _cadeaux:
			var a := wrapf(e["d"] - k["d"], -length / 2.0, length / 2.0)
			if a > 4.0 and a < 40.0 and e["att"] <= 0.0 and absf(e["x"] - but) < 2.2:
				but = e["x"]
	if not complet:
		but = clampf(but, -demi_route + 1.5, demi_route - 1.5)
	var cap := clampf(_dx(but, k["x"]) / 15.0, -0.5, 0.5)
	var man: float = PILOTES[k["p"]]["man"]
	var voulu: float = k1 * v / clampf(1.0 - _travers(k["x"]) * k1, 0.6, 1.5) + (cap - k["cap"]) * 3.2
	var der: bool = k["der"] != 0.0
	if der:
		# En dérapage : on le tient tant que le virage dure, puis on relâche le mini-turbo.
		var s: float = k["der"]
		var b := clampf((voulu * s / man - 1.3) / 0.95, -1.0, 1.0) * s
		_conduire(k, delta, b, k2 * s > 0.009 and voulu * s > 0.2, 0.0)
	else:
		var lance: bool = absf(k1) > 0.013 and absf(k2) > 0.012 and signf(k1) == signf(k2) and k["niv"] > 0.93 \
			and v > 20.0 and k["h"] <= 0.0 and k["x"] * signf(k1) < 5.0 and absf(k["x"]) < demi_route and k["cap"] * signf(k1) < 0.3
		_conduire(k, delta, signf(k1) if lance else clampf(voulu / (VOLANT * man), -1.0, 1.0), lance, 1.0 if absf(voulu) > 2.1 else 0.0)
	if k["obj"] != "":
		k["obj_t"] -= delta
		if k["obj_t"] <= 0.0 and (not k["obj"] in ["fusee", "fusees"] or absf(k2) < 0.012) and (k["obj"] != "klaxon" or k["obj_t"] < -9.0 or _voisin(k)):
			k["obj_t"] = randf_range(1.2, 2.5)
			_utiliser(k)


func _voisin(k: Dictionary) -> bool:
	for q in karts:
		if q["p"] != k["p"] and absf(_ecart(q["d"], k["d"])) < 11.0:
			return true
	for e in _tirs:
		if e["de"]["p"] != k["p"] and absf(_ecart(e["d"], k["d"])) < 16.0:
			return true
	return false


# ------------------------------------------------------------------ déroulement
const RIEN := {"braq": 0.0, "derape": false, "frein": 0.0, "gaz": 0.0, "objet": false, "epaule": false, "special": false, "klaxon": false}


## ordres : pour chaque joueur de cet appareil, {braq, derape, frein, gaz, objet, epaule, special, klaxon} (voir RIEN).
## Rend les événements communs ; ceux de chaque joueur sont dans joueurs[i]["ev"].
func avancer(delta: float, ordres: Array) -> Dictionary:
	_ev = {}
	for k in joueurs:
		k["ev"] = {}
	for i in joueurs.size():
		if ordres[i]["klaxon"]:
			_ev.get_or_add("pouets", []).append([joueurs[i]["look"].get("klaxon", 0), (joueurs[i]["n"] as Node3D).global_position, joueurs[i]["p"]])
	if phase == "countdown":
		countdown -= delta
		var c := int(ceilf(countdown - 0.6))
		if c != _last_count and c >= 0 and c <= 3:
			_last_count = c
			_ev["count"] = c
		# Départ canon : appuyer sur le bouton de dérapage pile sur le « 1 ».
		for i in joueurs.size():
			var derape: bool = ordres[i]["derape"]
			if derape and not joueurs[i]["appui"] and countdown < 2.6:
				joueurs[i]["force"] = countdown
			joueurs[i]["appui"] = derape
		if countdown <= 0.6:
			phase = "race"
			_ev["go"] = true
			for k in joueurs:
				if k["force"] > 0.65 and k["force"] < 1.5 and k["force"] != 1.0:
					k["elan"] = 1.2
					k["ev"]["canon"] = true
		_maj_objets(delta)
		_afficher(delta)
		return _ev
	time += delta
	for k in karts:
		# Rattrapage discret : le peloton reste groupé autour du joueur.
		if k["moi"] and not auto and k["fin"] <= 0.0:
			var o: Dictionary = ordres[k["joueur"]]
			if k["obj"] != "":
				var av: float = k["obj_t"]
				k["obj_t"] -= delta
				if av > 0.0 and k["obj_t"] <= 0.0:
					k["ev"]["obtenu"] = true
				if o["objet"] and k["obj_t"] <= 0.0:
					_utiliser(k)
			if o["derape"] and not k["appui"] and k["h"] > 0.4 and k["figure"] <= 0.0 and k["der"] == 0.0:
				k["figure"] = 2.0
			k["appui"] = o["derape"]
			if o["epaule"]:
				charger(k, o["braq"])
			if o["special"]:
				coup_special(k)
			_conduire(k, delta, o["braq"], o["derape"], o["frein"], o["gaz"])
		else:
			var niv: float = k["niv"]
			if not k["humain"]:
				if mode == "bagarre":
					var but: Dictionary = porteur if porteur != null and porteur["p"] != k["p"] else moi
					k["niv"] = niv * clampf(1.0 + _ecart(but["d"], k["d"]) / 500.0, 0.78, 1.12)
				else:
					# À plusieurs, le peloton suit la moyenne des joueurs.
					var m := 0.0
					var nb := 0
					for q in karts:
						if q["humain"]:
							m += q["d"]
							nb += 1
					m = m / nb if nb > 0 else moi["d"]
					k["niv"] = niv * clampf(1.0 + (m - k["d"]) / 1900.0, 0.92, 1.05)
			_ia(k, delta)
			k["niv"] = niv
	_bousculer()
	_maj_pouvoirs(delta)
	_maj_objets(delta)
	_maj_couronne(delta)
	_classer()
	if mode == "bagarre" or mode == "elimination":
		_arbitrer(delta)
	else:
		for k in karts:
			if k["fin"] <= 0.0 and k["d"] >= ligne_arrivee():
				_arrives += 1
				k["fin"] = time
				k["place"] = _arrives
				if k["humain"]:
					_finir(k, _arrives)
	if mode == "chrono":
		_suivre_fantome()
	var tour := lap()
	if sprint > 0.0:
		if moi["fin"] > 0.0 and lap_times.is_empty():
			lap_times.append(moi["fin"])
			best_lap = moi["fin"]
	elif tour > lap_times.size() + 1 and moi["fin"] <= 0.0 and phase == "race":
		lap_times.append(time - lap_start)
		best_lap = lap_times.min()
		lap_start = time
		if mode == "course" or mode == "chrono":
			moi["ev"]["tour"] = tour
	elif moi["fin"] > 0.0 and (mode == "course" or mode == "chrono") and lap_times.size() < tours:
		lap_times.append(time - lap_start)
		best_lap = lap_times.min()
	for i in range(1, joueurs.size()):
		var q: Dictionary = joueurs[i]
		if mode == "course" and sprint <= 0.0 and q["fin"] <= 0.0 and lap(q) > q.get("tour_n", 1):
			q["tour_n"] = lap(q)
			q["ev"]["tour"] = lap(q)
	dist = moi["d"]
	speed = moi["v"]
	_afficher(delta)
	return _ev


## Wifi, sur les appareils qui n'hébergent pas : les positions sont déjà posées par KartReflet ; ici, tout ce qui s'anime.
func suivre(delta: float, commun: Dictionary, a_moi: Dictionary, braq: float) -> Dictionary:
	_ev = commun
	moi["ev"] = a_moi
	moi["braq"] = braq if moi["fin"] <= 0.0 else moi["braq"]
	for c in ["couronne", "sortie"]:
		if _ev.has(c):
			_ev[c][1] = _ev[c][0] == moi["nom"]
	if _ev.has("autres"):
		_ev["autres"] = _ev["autres"].filter(func(e): return e[2] != moi["p"])
	var qui := {}
	for k in karts + sortis:
		qui[k["p"]] = k
		for i in k["coeurs_n"].size():
			k["coeurs_n"][i].visible = i < k["coeurs"]
		# Tarte sur la figure, nuage au-dessus de la tête.
		for e in [["creme", "creme"], ["colle", "nuage"]]:
			var n = k.get("vu_" + e[0])
			if k[e[0]] > 0.0 and n == null:
				n = Jouet.pose(k["m"]["pilote"] if e[0] == "creme" else k["n"], _mesh[e[1]], null, false)
				n.position = Vector3(0, 0.98, -0.42) if e[0] == "creme" else Vector3(0, 3.5, 0)
				if e[0] == "colle" and k == moi:
					n.scale = Vector3.ONE * 0.5
				k["vu_" + e[0]] = n
			elif k[e[0]] <= 0.0 and n != null:
				n.queue_free()
				k["vu_" + e[0]] = null
	for p in _ev.get("ondes", []):
		if qui.has(p):
			_ondes.append(_onde(qui[p]))
	for e in _ev.get("langues", []):
		if qui.has(e[0]) and qui.has(e[1]):
			vivant.langue(qui[e[0]], qui[e[1]])
	_maj_betes(0.0)
	vivant.maj(delta, false)
	_maj_ondes(delta)
	_maj_couronne(delta)
	for l in [_cadeaux, _pieces]:
		for e in l:
			if e["att"] <= 0.0 and absf(_ecart(e["d"], dist)) < 160.0:
				e["n"].basis = e["b"] * Basis(Vector3.UP, bob * 2.5 + e["d"])
	if mode == "course":
		var finie: bool = moi["fin"] > 0.0 and lap_times.size() < tours
		if lap() > lap_times.size() + 1 or finie:
			lap_times.append((moi["fin"] if finie else time) - lap_start)
			best_lap = lap_times.min()
			lap_start = time
	if moi["fin"] > 0.0:
		finish_time = moi["fin"]
	place = moi["place"]
	dist = moi["d"]
	speed = moi["v"]
	_afficher(delta)
	return _ev


## Wifi : un joueur est parti, l'ordinateur prend son volant.
func rendre_a_l_ordi(id: int) -> void:
	for k in joueurs.duplicate():
		if k["id"] == id and k != moi:
			joueurs.erase(k)
			k["moi"] = false
			k["humain"] = false
	for i in joueurs.size():
		joueurs[i]["joueur"] = i
	if phase == "race" and not joueurs.any(func(q): return q["fin"] <= 0.0):
		phase = "finished"


## Distance à parcourir pour finir.
func ligne_arrivee() -> float:
	return sprint if sprint > 0.0 else tours * length


## Une personne a fini. La course s'arrête quand toutes ont fini.
func _finir(k: Dictionary, p: int) -> void:
	k["fin"] = maxf(time, 0.01)
	k["place"] = p
	if k["moi"]:
		k["ev"]["fin"] = p
	if k == moi:
		finish_time = time
		place = p
	if not karts.any(func(q): return q["humain"] and q["fin"] <= 0.0):
		phase = "finished"


## Bagarre et élimination : fait sortir ceux qui ont perdu, jusqu'au dernier en piste.
func _arbitrer(delta: float) -> void:
	if phase == "finished":
		return
	if mode == "bagarre" and regles["style"] == 2:
		if karts.any(func(k): return k["or"] >= COURONNE):
			_classer()
			for k in karts.duplicate():
				if k["humain"]:
					_finir(k, k["place"])
		return
	if mode == "elimination":
		var avant := elim_t
		elim_t -= delta
		if elim_t <= 5.0 and int(ceilf(avant)) != int(ceilf(elim_t)) and elim_t > 0.0:
			for k in joueurs:
				if k in karts:
					k["ev"]["alarme"] = k["place"] == karts.size()
		if elim_t <= 0.0 and karts.size() > 1:
			elim_t = 15.0
			for k in karts.duplicate():
				if k["place"] == karts.size():
					_sortir(k)
					break
	else:
		for k in karts.duplicate():
			if k["coeurs"] <= 0 and karts.size() > 1:
				_sortir(k)
	if mode == "bagarre" and regles["style"] == 1:
		var debout := [0, 1].filter(func(e): return karts.any(func(k): return k["equipe"] == e))
		if debout.size() == 1:
			# Toute l'équipe gagne, même ceux qui sont déjà sortis.
			gagnants = debout[0]
			for k in karts + sortis:
				if k["humain"]:
					_finir(k, 1 if k["equipe"] == gagnants else 2)
			phase = "finished"
		return
	if karts.size() == 1 and karts[0]["humain"]:
		_finir(karts[0], 1)


func _sortir(k: Dictionary) -> void:
	k["place"] = karts.size()
	karts.erase(k)
	sortis.append(k)
	k["fum"].emitting = false
	(k["n"] as Node3D).visible = false
	for e in _tirs:
		if e["cible"] != null and e["cible"]["p"] == k["p"]:
			e["cible"] = null
	for e in _meteores:
		if e["c"]["p"] == k["p"]:
			e["c"] = moi if k["p"] != moi["p"] else karts[0]
	_ev["sortie"] = [k["nom"], k["ecran"], (k["n"] as Node3D).global_position, karts.size()]
	if k["humain"] and k["equipe"] < 0:
		_finir(k, k["place"])
	elif k["humain"] and not karts.any(func(q): return q["humain"]):
		# Plus aucune personne en piste : l'autre équipe l'emporte.
		gagnants = 1 - k["equipe"]
		for q in sortis:
			if q["humain"]:
				_finir(q, 2)
		phase = "finished"


## Un point tous les dixièmes de seconde : distance, travers, cap, hauteur.
func _suivre_fantome() -> void:
	if phase == "race" and trace_f.size() / 4 <= int(time * 10.0):
		trace_f.append_array([moi["d"], moi["x"], moi["cap"] + moi["vis"], moi["h"]])
	if _fant == null:
		return
	var i := int(time * 10.0)
	if (i + 1) * 4 + 3 >= fantome.size():
		_fant.visible = false
		return
	var f := time * 10.0 - i
	var v := []
	for j in 4:
		v.append(lerpf(fantome[i * 4 + j], fantome[(i + 1) * 4 + j], f))
	if complet and absf(fantome[i * 4 + 1] - fantome[(i + 1) * 4 + 1]) > tube:
		v[1] = fantome[i * 4 + 1]
	var t := _sur(v[0], v[1], v[3])
	_fant.transform = Transform3D(t.basis * Basis(Vector3.UP, -v[2]), t.origin)
	_fant.visible = absf(v[0] - moi["d"]) > 3.0


func _classer() -> void:
	var en_piste := karts.filter(func(k): return k["fin"] <= 0.0)
	if mode == "bagarre" and regles["style"] == 2:
		en_piste.sort_custom(func(a, b): return a["or"] * 100.0 + a["touches"] > b["or"] * 100.0 + b["touches"])
	elif mode == "bagarre":
		en_piste.sort_custom(func(a, b): return a["coeurs"] * 100 + a["touches"] > b["coeurs"] * 100 + b["touches"])
	else:
		en_piste.sort_custom(func(a, b): return a["d"] > b["d"])
	for i in en_piste.size():
		en_piste[i]["place"] = _arrives + i + 1


func _bousculer() -> void:
	for i in karts.size():
		var a: Dictionary = karts[i]
		for j in range(i + 1, karts.size()):
			var b: Dictionary = karts[j]
			if a["vol"] != null or b["vol"] != null or a["chute"] > 0.0 or b["chute"] > 0.0 or (a["pouv"] > 0.0 and a["genre"] == "chat") or (b["pouv"] > 0.0 and b["genre"] == "chat"):
				continue
			var dd: float = wrapf(b["d"] - a["d"], -length / 2.0, length / 2.0)
			var dx: float = _dx(b["x"], a["x"])
			for w in [[a, b, 1.0], [b, a, -1.0]]:
				var q: Dictionary = w[1]
				if w[0]["ep"] > 0.0 and absf(dd) < 3.0 and absf(dx) < 2.6 and absf(a["h"] - b["h"]) < 1.4 and signf(dx * w[2]) == w[0]["ep_s"]:
					w[0]["ep"] = 0.0
					q["pous"] = w[0]["ep_s"] * 13.0
					q["pous_de"] = w[0]
					q["v"] *= 0.8
					q["der"] = 0.0
					if mode == "bagarre" and (q["equipe"] < 0 or q["equipe"] != w[0]["equipe"]):
						_toucher(q, w[0])
					elif q["pieces"] > 0:
						q["pieces"] -= 1
						w[0]["pieces"] = mini(w[0]["pieces"] + 1, 10)
					_ev.get_or_add("coups", []).append((q["n"] as Node3D).global_position)
					if w[0]["moi"]:
						w[0]["ev"]["choc_ep"] = q["nom"]
					if q["moi"]:
						q["ev"]["choc_ep"] = ""
			if absf(dd) < 2.7 and absf(dx) < 1.9 and absf(a["h"] - b["h"]) < 1.4:
				if a["com"] > 0.0 or b["com"] > 0.0:
					_toucher(b if a["com"] > 0.0 else a, a if a["com"] > 0.0 else b)
					continue
				if (a["petit"] > 0.0) != (b["petit"] > 0.0):
					# Un kart normal écrase un kart rétréci.
					_toucher(a if a["petit"] > 0.0 else b, b if a["petit"] > 0.0 else a)
				for w in [[a, b], [b, a]]:
					if w[0]["obj"] == "ballons" and w[0]["obj_t"] <= 0.0 and w[1]["repit"] <= 0.0 and _toucher(w[1], w[0]):
						w[0]["nb"] -= 1
						if w[0]["nb"] <= 0:
							w[0]["obj"] = ""
				var s := signf(dx) if absf(dx) > 0.05 else 1.0
				var e := (1.9 - absf(dx)) * 0.5
				a["x"] -= s * e
				b["x"] += s * e
				if absf(dx) < 1.0:
					var av: Dictionary = a if dd < 0.0 else b
					var ar: Dictionary = b if dd < 0.0 else a
					if ar["v"] > av["v"]:
						var m: float = (av["v"] + ar["v"]) * 0.5
						ar["v"] = m * 0.97
						av["v"] = m * 1.03
				for w in [a, b]:
					if w["moi"]:
						w["ev"]["choc"] = true


## Les cœurs font toujours face au joueur, et rapetissent de près pour ne pas boucher la vue.
func _tourner_coeurs(support: Node3D, t: Transform3D) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := t.origin + t.basis.y * 2.75
	var vers := cam.global_position - p
	var loin := vers.length()
	if loin < 0.5 or vers.cross(t.basis.y).length() < 0.05:
		return
	var b := Basis.looking_at(-vers, t.basis.y)
	support.global_transform = Transform3D(b.scaled(Vector3.ONE * clampf(loin / 14.0, 0.2, 1.0)), p)


func _afficher(delta: float) -> void:
	if monde != null:
		monde.maj(delta)
	if sons != null:
		sons.maj(delta)
	for k in karts:
		var n: Node3D = k["n"]
		var t := _sur(k["d"], k["x"], maxf(k["h"], 0.0))
		k["vis"] = lerpf(k["vis"], k["der"] * 0.42 + k["braq"] * 0.08, clampf(delta * 8.0, 0.0, 1.0))
		var toupie: float = k["vrille"] * TAU * 1.7 if k["vrille"] > 0.0 else 0.0
		var salto: float = (2.0 - k["figure"]) * TAU * 1.5 if k["figure"] > 1.33 else 0.0
		var b := t.basis * Basis(Vector3.UP, -k["cap"] - k["vis"] + toupie + salto)
		if k["pouv"] > 0.0 and k["genre"] == "renard":
			b = b * Basis(Vector3.UP, bob * 24.0)
		k["taille"] = lerpf(k["taille"], 0.5 if k["petit"] > 0.0 else (1.75 if k["pouv"] > 0.0 and k["genre"] == "ours" else 1.0), clampf(delta * 7.0, 0.0, 1.0))
		n.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * k["taille"]), t.origin)
		if k["vol"] != null:
			n.transform = vivant.en_vol(k)
		elif k["chute"] > 0.0:
			n.position -= t.basis.y * pow(1.5 - k["chute"], 2.0) * 14.0
		if phase != "vitrine":
			vivant.aura(k)
		_montrer_objet(k)
		if k["coeurs_p"] != null:
			_tourner_coeurs(k["coeurs_p"], t)
		var m: Dictionary = k["m"]
		var tr := sin(bob * 40.0 + k["tick"]) * 0.012 * float(k["v"] > 1.0)
		m["corps"].position.y = tr
		m["corps"].rotation.z = -k["ep_s"] * sin(k["ep"] / EPAULE * PI) * 0.5 - k["braq"] * 0.05 * clampf(k["v"] / 30.0, 0.0, 1.0)
		m["pilote"].rotation.z = -k["braq"] * 0.2
		if m["helice"] != null:
			m["helice"].rotation.y = bob * (4.0 + absf(k["v"]) * 0.6)
		m["volant"].rotation.y = -k["braq"] * 1.3
		var feu: bool = k["elan"] > 0.0 or k["com"] > 0.0
		m["flammes"].visible = feu
		if feu:
			m["flammes"].scale = Vector3(1, 1, 0.8 + 0.35 * absf(sin(bob * 37.0)))
		m["pilote"].rotation.y = -k["braq"] * 0.25
		for i in 4:
			var r: Node3D = m["roues"][i]
			r.basis = Basis(Vector3.UP, -k["braq"] * 0.4 if i < 2 else 0.0) * Basis(Vector3.RIGHT, -k["d"] / 0.33)
		k["bulle"].visible = (k["bul_t"] > 0.0 or k["com"] > 0.0) and not (k["ecran"] and dedans)
		var f: CPUParticles3D = k["fum"]
		var pa := palier(k)
		var herbe: bool = absf(k["x"]) > demi_route and k["v"] > 8.0
		f.emitting = (k["der"] != 0.0 or k["elan"] > 0.0 or herbe) and k["h"] < 0.4
		f.color = Color(1.0, 0.8, 0.25) if k["elan"] > 0.0 else (def["sol"][1] if herbe else (ETINCELLES[pa - 1] if pa > 0 else Color(0.9, 0.9, 0.95)))


## L'objet tenu se voit derrière chaque kart : on sait de qui se méfier. Les trois ballons tournent autour.
func _montrer_objet(k: Dictionary) -> void:
	var o: String = k["obj"] if k["obj_t"] <= 0.0 or not k["moi"] else ""
	var nb: int = k["nb"] if o == "ballons" else 0
	while k["orbite"].size() < nb:
		k["orbite"].append(Jouet.pose(k["n"], _mesh["ballon"], null, false))
	for i in k["orbite"].size():
		var a: float = bob * 4.0 + TAU * i / 3.0
		k["orbite"][i].visible = i < nb
		k["orbite"][i].position = Vector3(cos(a) * 2.1, 0.8, sin(a) * 2.1)
		k["orbite"][i].scale = Vector3.ONE * 0.75
	if o == "ballons" or not _mesh.has(o):
		o = ""
	if o != k["porte_n"]:
		k["porte_n"] = o
		if k["porte"] == null:
			k["porte"] = Jouet.pose(k["n"], null, null, false)
			k["porte"].position = Vector3(0, 0.95, 1.9)
			k["porte"].scale = Vector3.ONE * 0.55
		k["porte"].mesh = _mesh[o] if o != "" else null
	if o != "":
		k["porte"].rotation.y = bob * 2.0


func classement() -> Array:
	var r := karts + sortis
	r.sort_custom(func(a, b): return a["place"] < b["place"] if gagnants < 0 or a["equipe"] == b["equipe"] else a["equipe"] == gagnants)
	return r


func rank() -> int:
	return moi["place"]


func lap(k := moi) -> int:
	return clampi(int(floorf(k["d"] / length)) + 1, 1, tours if mode == "course" or mode == "chrono" else 99)


# ------------------------------------------------------------------ podium
## Fin du Grand Prix : les trois premiers sur un podium, à côté de la ligne de départ.
func podium(ordre: Array) -> Transform3D:
	if sons != null:
		sons.silence()
	phase = "podium"
	var t := _sur(30.0, 0.0, 0.0)
	var or_ := [Color("FFC93C"), Color("D5DBE8"), Color("D98E52")]
	for i in karts.size():
		karts[i]["n"].visible = false
	for i in 3:
		var x: float = [0.0, -3.6, 3.6][i]
		var h: float = [2.6, 1.8, 1.1][i]
		Jouet.pose(self, Jouet.forme([["cyl", Vector3(x, h / 2.0, 0), Vector3(3.5, h, 3.5), or_[i]], ["cyl", Vector3(x, h, 0), Vector3(3.7, 0.2, 3.7), Color.WHITE]])).transform = t
		for k in karts:
			if k["p"] == ordre[i]:
				k["n"].visible = true
				k["n"].transform = Transform3D(t.basis * Basis(Vector3.UP, PI * 0.85), t.origin + t.basis * Vector3(x, h + 0.1, 0))
				k["fum"].emitting = false
	return t
