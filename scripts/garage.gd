class_name Garage
extends RefCounted
## Les pièces gagnées et tout ce qu'elles débloquent : couleurs, chapeaux, roues et klaxons.

const CHEMIN := "user://garage.cfg"
const RAYONS := ["couleur", "chapeau", "roues", "klaxon"]
const ARTICLES := {
	"couleur": [
		{"nom": "D'ORIGINE", "prix": 0},
		{"nom": "TOMATE", "prix": 30, "c": Color("E8283C"), "c2": Color("FFF1DC")},
		{"nom": "CIEL", "prix": 30, "c": Color("38B6FF"), "c2": Color("FFFFFF")},
		{"nom": "CITRON", "prix": 40, "c": Color("FFD91F"), "c2": Color("2B2A38")},
		{"nom": "MENTHE", "prix": 40, "c": Color("39D9A4"), "c2": Color("FFF6E3")},
		{"nom": "CHEWING-GUM", "prix": 60, "c": Color("FF7AC6"), "c2": Color("8CF0FF")},
		{"nom": "NUIT", "prix": 80, "c": Color("23233A"), "c2": Color("FF3BD4")},
		{"nom": "TOUT EN OR", "prix": 300, "c": Color("FFB81F"), "c2": Color("FFF0A8")},
	],
	"chapeau": [
		{"nom": "AUCUN", "prix": 0}, {"nom": "CASQUETTE", "prix": 40}, {"nom": "CÔNE DE CHANTIER", "prix": 50}, {"nom": "HAUT-DE-FORME", "prix": 80},
		{"nom": "TOQUE DE CHEF", "prix": 80}, {"nom": "HÉLICE", "prix": 120}, {"nom": "SORCIER", "prix": 150}, {"nom": "COURONNE", "prix": 400},
	],
	"roues": [
		{"nom": "NORMALES", "prix": 0}, {"nom": "BONBONS", "prix": 60}, {"nom": "TOUT-TERRAIN", "prix": 80}, {"nom": "BISCUITS", "prix": 100}, {"nom": "NÉONS", "prix": 180},
	],
	"klaxon": [
		{"nom": "POUET", "prix": 0, "notes": [["k_klaxon", 1.0, 0.0]]},
		{"nom": "CAMION", "prix": 30, "notes": [["k_klaxon", 0.5, 0.0], ["k_klaxon", 0.5, 0.35]]},
		{"nom": "MOUSTIQUE", "prix": 30, "notes": [["k_klaxon", 2.1, 0.0], ["k_klaxon", 2.4, 0.12]]},
		{"nom": "BULLES", "prix": 50, "notes": [["k_pop", 0.8, 0.0], ["k_pop", 1.1, 0.1], ["k_pop", 1.5, 0.2], ["k_pop", 2.0, 0.3]]},
		{"nom": "FANFARE", "prix": 120, "notes": [["k_klaxon", 1.0, 0.0], ["k_klaxon", 1.26, 0.16], ["k_klaxon", 1.5, 0.32], ["k_klaxon", 2.0, 0.48]]},
		{"nom": "PUBLIC EN DÉLIRE", "prix": 150, "notes": [["k_acclame", 1.0, 0.0]]},
	],
}
const GAINS := [20, 14, 10, 7, 5, 4, 3, 2]

var pieces := 0
var achats := {}
## {rayon: numéro porté}
var porte := {"couleur": 0, "chapeau": 0, "roues": 0, "klaxon": 0}
var ecrire := true


func charger() -> void:
	var c := ConfigFile.new()
	if c.load(CHEMIN) != OK:
		return
	pieces = maxi(int(c.get_value("garage", "pieces", 0)), 0)
	for r in RAYONS:
		var l: Variant = c.get_value("garage", "achats_" + r, [])
		achats[r] = (l as Array).filter(func(i): return i is int and i > 0 and i < ARTICLES[r].size()) if l is Array else []
		var n := int(c.get_value("garage", r, 0))
		porte[r] = n if a_moi(r, n) else 0


func enregistrer() -> void:
	if not ecrire:
		return
	var c := ConfigFile.new()
	c.set_value("garage", "pieces", pieces)
	for r in RAYONS:
		c.set_value("garage", "achats_" + r, achats.get(r, []))
		c.set_value("garage", r, porte[r])
	c.save(CHEMIN)


func a_moi(rayon: String, i: int) -> bool:
	return i == 0 or i in achats.get(rayon, [])


## Achète si besoin, puis met l'article. Faux s'il manque des pièces.
func prendre(rayon: String, i: int) -> bool:
	if not a_moi(rayon, i):
		var prix: int = ARTICLES[rayon][i]["prix"]
		if pieces < prix:
			return false
		pieces -= prix
		achats.get_or_add(rayon, []).append(i)
	porte[rayon] = i
	enregistrer()
	return true


func gagner(n: int) -> void:
	pieces += n
	enregistrer()


## Ce qui vient d'un autre appareil n'est jamais cru sur parole.
static func verifier(l: Variant) -> Dictionary:
	var r := {}
	for q in RAYONS:
		var i := int(l[q]) if l is Dictionary and l.get(q) is int else 0
		r[q] = clampi(i, 0, ARTICLES[q].size() - 1)
	return r


# ------------------------------------------------------------------ modèles
static func chapeau(i: int) -> Mesh:
	var o := Vector3(0, 1.3, 0)
	var r := []
	match i:
		1: r = [["boule", o + Vector3(0, 0.02, 0), Vector3(0.8, 0.5, 0.78), Color("E8283C")], ["boule", o + Vector3(0, -0.02, -0.45), Vector3(0.6, 0.08, 0.6), Color("C01F32")], ["boule", o + Vector3(0, 0.27, 0), Vector3(0.1, 0.08, 0.1), Color.WHITE]]
		2: r = [["boite", o, Vector3(0.75, 0.07, 0.75), Color("FF6A1F")], ["cone", o + Vector3(0, 0.42, 0), Vector3(0.56, 0.85, 0.56), Color("FF6A1F")], ["cyl", o + Vector3(0, 0.32, 0), Vector3(0.4, 0.14, 0.4), Color.WHITE]]
		3: r = [["cyl", o, Vector3(0.95, 0.06, 0.95), Color("23233A")], ["cyl", o + Vector3(0, 0.35, 0), Vector3(0.6, 0.68, 0.6), Color("23233A")], ["cyl", o + Vector3(0, 0.12, 0), Vector3(0.63, 0.13, 0.63), Color("E8283C")]]
		4: r = [["cyl", o + Vector3(0, 0.1, 0), Vector3(0.6, 0.32, 0.6), Color.WHITE], ["boule", o + Vector3(-0.2, 0.42, 0), Vector3(0.5, 0.45, 0.5), Color.WHITE], ["boule", o + Vector3(0.2, 0.42, 0.05), Vector3(0.5, 0.45, 0.5), Color("F6F2EA")], ["boule", o + Vector3(0, 0.5, -0.1), Vector3(0.5, 0.45, 0.5), Color.WHITE]]
		5: r = [["boule", o, Vector3(0.8, 0.42, 0.78), Color("3E8EF7")], ["boule", o + Vector3(0, 0.03, 0), Vector3(0.3, 0.44, 0.8), Color("FFD23F")], ["cyl", o + Vector3(0, 0.32, 0), Vector3(0.05, 0.3, 0.05), Color("5B6078")]]
		6: r = [["cyl", o, Vector3(1.05, 0.06, 1.05), Color("5B3BB5")], ["cone", o + Vector3(0, 0.5, 0), Vector3(0.6, 1.05, 0.6), Color("5B3BB5"), Vector3(8, 0, 6)], ["cyl", o + Vector3(0, 0.1, 0), Vector3(0.62, 0.12, 0.62), Color("FFD23F")], ["boule", o + Vector3(0.12, 0.45, -0.2), Vector3(0.12, 0.12, 0.08), Color("FFD23F")]]
		7:
			r = [["anneau", o, Vector3(0.75, 1.1, 0.75), Color("FFC21F")]]
			for j in 6:
				var a := TAU * j / 6.0
				r.append(["cone", o + Vector3(cos(a) * 0.32, 0.25, sin(a) * 0.32), Vector3(0.18, 0.42, 0.18), Color("FFD94A")])
				r.append(["boule", o + Vector3(cos(a) * 0.32, 0.47, sin(a) * 0.32), Vector3(0.11, 0.11, 0.11), Color("FF4D6D") if j % 2 == 0 else Color("4FD6FF")])
	return Jouet.forme(r) if not r.is_empty() else null


static func helice() -> Mesh:
	return Jouet.forme([["boule", Vector3.ZERO, Vector3(0.12, 0.12, 0.12), Color("E8283C")], ["boule", Vector3(0.24, 0, 0), Vector3(0.44, 0.03, 0.13), Color("E8283C"), Vector3(18, 0, 0)], ["boule", Vector3(-0.24, 0, 0), Vector3(0.44, 0.03, 0.13), Color("FFD23F"), Vector3(-18, 0, 0)]])


## Une roue ; l'axe est X. null = la roue normale du kart.
static func roue(i: int) -> Mesh:
	var r := []
	var z := Vector3.ZERO
	var c90 := Vector3(0, 0, 90)
	match i:
		1:
			r = [["cyl", z, Vector3(0.68, 0.38, 0.68), Color.WHITE, c90], ["boule", z, Vector3(0.46, 0.2, 0.2), Color("FF4D8D")]]
			for j in 6:
				var a := TAU * j / 6.0
				r.append(["boite", Vector3(0, cos(a) * 0.19, sin(a) * 0.19), Vector3(0.41, 0.26, 0.11), Color("FF4D8D"), Vector3(rad_to_deg(a) + 22, 0, 0)])
		2:
			r = [["cyl", z, Vector3(0.74, 0.46, 0.74), Color("23231F"), c90], ["cyl", z, Vector3(0.36, 0.5, 0.36), Color("FF8A2A"), c90]]
			for j in 10:
				var a := TAU * j / 10.0
				r.append(["boite", Vector3(0, cos(a) * 0.38, sin(a) * 0.38), Vector3(0.48, 0.1, 0.13), Color("33332C"), Vector3(rad_to_deg(a), 0, 0)])
		3:
			r = [["cyl", z, Vector3(0.7, 0.36, 0.7), Color("C98A4B"), c90]]
			for j in 7:
				var a := TAU * j / 7.0
				r.append(["boule", Vector3(0, cos(a) * 0.21, sin(a) * 0.21), Vector3(0.4, 0.1, 0.1), Color("5A3420")])
			r.append(["boule", z, Vector3(0.4, 0.12, 0.12), Color("5A3420")])
		4:
			r = [["cyl", z, Vector3(0.68, 0.34, 0.68), Color("1A1A2B"), c90]]
			for s in [-0.18, 0.18]:
				r.append(["anneau", Vector3(s, 0, 0), Vector3(0.62, 0.4, 0.62), Color("29F0FF"), c90])
				r.append(["anneau", Vector3(s, 0, 0), Vector3(0.3, 0.3, 0.3), Color("FF3BD4"), c90])
	return Jouet.forme(r) if not r.is_empty() else null
