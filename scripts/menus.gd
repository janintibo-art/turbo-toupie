class_name Menus
extends Node
## Les menus de Turbo Toupie, les réglages et les records.
## Clavier, souris, manette, ou manettes du casque.

const OPTIONS_PATH := "user://options.cfg"
const RECORDS_PATH := "user://records.cfg"
const DIFFS := ["FACILE", "NORMAL", "DIFFICILE"]
const VR_MODES := ["CONFORT", "EXTRÊME"]
const GFX := ["BAS", "NORMAL", "HAUT", "EXTRA"]
## Où chaque menu s'affiche (les autres : panneau au centre).
const DISPOSITION := {"accueil": "accueil", "coupes": "cote", "circuits": "cote", "reglages": "cote", "plusieurs": "cote", "garage": "cote", "salon": "cote", "recherche": "cote", "confort": "cote", "pilote": "cote", "options": "cote", "aide": "cote", "podium": "podium"}

var jeu: Node
var hud: Hud
var audio: GameAudio
var current := ""
var sel := 0

var music_vol := 8
var sfx_vol := 8
var difficulty := 1
var shake := true
var graphics := 1
var vr_mode := 0
var vr_hand := false
var view_inside := false
var kart_pilote := 0
var kart_coupe := 0
## {circuit ou coupe: {time, place, lap}}
var records := {}
var nouveau_record := false
## Ce qu'on est en train de choisir : "gp", "libre", "bagarre" ou "chrono".
var mode_jeu := "gp"
var circuit := 0
var auto_gaz := false
## Réglages d'une course.
var r_type := 0
var r_tours := 3
var r_rivaux := 7
var r_vitesse := 1
var r_objets := 1
var r_coeurs := 4
var r_miroir := false
var r_style := 0
var r_pouvoirs := true
var ferocite := 1
## Joueurs sur cet écran ; pilote du deuxième ; à qui de choisir (0 ou 1).
var nb_joueurs := 1
var pilote2 := 1
var tour_choix := 0
## Wifi : "" (non), "creer" ou "rejoindre", choisi avant le pilote.
var wifi := ""
var garage := Garage.new()
## Pièces gagnées à la dernière course.
var gain := 0
## Ce qu'on regarde au garage, rayon par rayon.
var _essai := {}
## Casque : l'horizon reste droit dans les loopings ; vibrations (0 aucune, 1 chocs, 2 tout) ; la question du début a été posée.
var horizon := false
var vibrations := 2
var confort_choisi := false
const STYLES := ["CHACUN POUR SOI", "ROUGES CONTRE BLEUS", "VOLE LA COURONNE"]
const VIBRATIONS := ["AUCUNE", "SEULEMENT LES CHOCS", "CHOCS ET ROUTE"]
const TYPES := ["COURSE", "ÉLIMINATION"]
const NOMS_VITESSE := ["TRANQUILLE", "NORMALE", "TURBO"]
const NOMS_OBJETS := ["AUCUN", "NORMAUX", "DEUX FOIS PLUS", "QUE DES ARMES"]
const NOMS_FEROCITE := ["GENTILS", "NERVEUX", "FÉROCES"]

var _vue_choisie := false
var _retour_options := "accueil"
var _pilote_avant := 0
var _image := -1
var _stick := 0.0
var _gachette_tenue := true
var _retour_tenu := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	garage.ecrire = jeu.capture_dir == ""
	garage.charger()
	_charger()
	appliquer_volumes()


# ------------------------------------------------------------------ sauvegardes
func _charger() -> void:
	var c := ConfigFile.new()
	if c.load(OPTIONS_PATH) == OK:
		music_vol = clampi(int(c.get_value("son", "musique", 8)), 0, 10)
		sfx_vol = clampi(int(c.get_value("son", "effets", 8)), 0, 10)
		difficulty = clampi(int(c.get_value("jeu", "difficulte", 1)), 0, DIFFS.size() - 1)
		kart_pilote = clampi(int(c.get_value("jeu", "pilote", 0)), 0, Karts.PILOTES.size() - 1)
		shake = bool(c.get_value("image", "secousses", true))
		graphics = clampi(int(c.get_value("image", "graphismes", 1)), 0, GFX.size() - 1)
		_vue_choisie = c.has_section_key("image", "interieur")
		view_inside = bool(c.get_value("image", "interieur", false))
		vr_mode = clampi(int(c.get_value("vr", "mode", 0)), 0, VR_MODES.size() - 1)
		vr_hand = bool(c.get_value("vr", "volant", false))
		auto_gaz = bool(c.get_value("jeu", "gaz_auto", false))
		r_type = clampi(int(c.get_value("course", "type", 0)), 0, 1)
		r_tours = clampi(int(c.get_value("course", "tours", 3)), 1, 7)
		r_rivaux = clampi(int(c.get_value("course", "rivaux", 7)), 1, 7)
		r_vitesse = clampi(int(c.get_value("course", "vitesse", 1)), 0, 2)
		r_objets = clampi(int(c.get_value("course", "objets", 1)), 0, 3)
		r_coeurs = clampi(int(c.get_value("course", "coeurs", 4)), 1, 6)
		r_miroir = bool(c.get_value("course", "miroir", false))
		ferocite = clampi(int(c.get_value("course", "ferocite", 1)), 0, 2)
		r_style = clampi(int(c.get_value("course", "style", 0)), 0, 2)
		r_pouvoirs = bool(c.get_value("course", "pouvoirs", true))
		horizon = bool(c.get_value("vr", "horizon", false))
		vibrations = clampi(int(c.get_value("vr", "vibrations", 2)), 0, 2)
		confort_choisi = bool(c.get_value("vr", "confort_choisi", false))
	var r := ConfigFile.new()
	if r.load(RECORDS_PATH) == OK:
		records = r.get_value("records", "liste", {})


## Dans le casque, on commence assis dans le kart (tant qu'aucune vue n'a été choisie).
func vue_par_defaut_vr() -> void:
	if not _vue_choisie:
		view_inside = true


func enregistrer() -> void:
	if jeu.capture_dir != "":
		return
	var c := ConfigFile.new()
	c.set_value("son", "musique", music_vol)
	c.set_value("son", "effets", sfx_vol)
	c.set_value("jeu", "difficulte", difficulty)
	c.set_value("jeu", "pilote", kart_pilote)
	c.set_value("jeu", "gaz_auto", auto_gaz)
	for e in [["type", r_type], ["tours", r_tours], ["rivaux", r_rivaux], ["vitesse", r_vitesse], ["objets", r_objets], ["coeurs", r_coeurs], ["miroir", r_miroir], ["ferocite", ferocite], ["style", r_style], ["pouvoirs", r_pouvoirs]]:
		c.set_value("course", e[0], e[1])
	c.set_value("image", "secousses", shake)
	c.set_value("image", "graphismes", graphics)
	if _vue_choisie:
		c.set_value("image", "interieur", view_inside)
	c.set_value("vr", "mode", vr_mode)
	c.set_value("vr", "horizon", horizon)
	c.set_value("vr", "vibrations", vibrations)
	c.set_value("vr", "confort_choisi", confort_choisi)
	c.set_value("vr", "volant", vr_hand)
	c.save(OPTIONS_PATH)


## Range un résultat ; rend vrai si c'est un nouveau record de temps. temps = 0 : une coupe, seule la place compte.
func ranger_resultat(id: String, temps: float, place: int, tour: float) -> bool:
	if jeu.capture_dir != "":
		return false
	var r: Dictionary = records.get(id, {})
	var mieux: bool = temps > 0.0 and (not r.has("time") or temps < float(r["time"]))
	if mieux:
		r["time"] = temps
	r["place"] = mini(place, int(r.get("place", 99)))
	if tour > 0.0:
		r["lap"] = minf(tour, float(r.get("lap", INF)))
	records[id] = r
	var c := ConfigFile.new()
	c.set_value("records", "liste", records)
	c.save(RECORDS_PATH)
	return mieux


## Les règles de la prochaine course, selon ce qui a été choisi.
func regles(piste: int, manche: int) -> Dictionary:
	var r := _regles(piste, manche)
	r["humains"] = [{"p": kart_pilote, "look": garage.porte.duplicate()}]
	if nb_joueurs == 2:
		r["humains"].append({"p": pilote2, "look": {}})
	return r


func _regles(piste: int, manche: int) -> Dictionary:
	if manche >= 0:
		return {"mode": "course", "ferocite": ferocite}
	if mode_jeu == "chrono":
		return {"mode": "chrono", "objets": 0}
	var r := {"mode": "course", "tours": r_tours, "rivaux": r_rivaux, "vitesse": r_vitesse, "objets": r_objets, "ferocite": ferocite, "miroir": r_miroir, "coeurs": r_coeurs, "style": r_style if mode_jeu == "bagarre" else 0, "pouvoirs": r_pouvoirs}
	if mode_jeu == "bagarre":
		r["mode"] = "bagarre"
	elif r_type == 1 and not Karts.PISTES[piste].has("arrivee"):
		r["mode"] = "elimination"
	return r


## Les records de temps ne comptent que pour les courses aux règles d'origine ; la bagarre et l'élimination gardent la meilleure place.
func ranger_course(k: Karts) -> bool:
	if nb_joueurs > 1 or jeu.reseau.actif:
		return false
	var id: String = k.def["id"]
	if k.mode == "chrono":
		var mieux := ranger_resultat(id + "_chrono", k.finish_time, 1, k.best_lap)
		if mieux:
			DirAccess.make_dir_recursive_absolute("user://fantomes")
			var f := FileAccess.open("user://fantomes/%s.dat" % id, FileAccess.WRITE)
			if f != null:
				f.store_var(k.trace_f)
		return mieux
	if k.mode != "course":
		return ranger_resultat(id + "_" + k.mode, 0.0, k.place, 0.0)
	var r := k.regles
	if r["rivaux"] == 7 and r["vitesse"] == 1 and r["objets"] == 1 and r["pouvoirs"] and not r["miroir"] and (r["tours"] == 3 or k.sprint > 0.0):
		return ranger_resultat(id, k.finish_time, k.place, k.best_lap)
	return false


func charger_fantome(id: String) -> PackedFloat32Array:
	var f := FileAccess.open("user://fantomes/%s.dat" % id, FileAccess.READ)
	if f != null:
		var v: Variant = f.get_var()
		if v is PackedFloat32Array:
			return v
	return PackedFloat32Array()


## Les circuits proposés : la descente ne tourne pas en rond, on ne peut pas s'y bagarrer.
func _pistes() -> Array:
	return _coupe()["pistes"].filter(func(i): return mode_jeu != "bagarre" or not Karts.PISTES[i].has("arrivee"))


func _nb_coupes() -> int:
	return KartPistes.COUPES.size() + (1 if mode_jeu == "bagarre" else 0)


func medaille(id: String) -> String:
	return {1: "OR", 2: "ARGENT", 3: "BRONZE"}.get(int(records.get(id, {}).get("place", 99)), "")


func appliquer_volumes() -> void:
	audio.volume_musique = -2.0 + linear_to_db(maxf(music_vol, 1) / 10.0)
	for b in [["Musique", -2.0, music_vol], ["Effets", 0.0, sfx_vol], ["Interface", -2.0, sfx_vol]]:
		var i := AudioServer.get_bus_index(b[0])
		AudioServer.set_bus_mute(i, b[2] <= 0)
		AudioServer.set_bus_volume_db(i, b[1] + linear_to_db(maxf(b[2], 1) / 10.0))


# ------------------------------------------------------------------ contenu
func open(id: String, choix: int = 0) -> void:
	if id == "options":
		_retour_options = current if current != "" else "accueil"
	if id == "accueil":
		nb_joueurs = 1
		tour_choix = 0
		wifi = ""
		jeu.reseau.quitter()
		if jeu.xr_active and not confort_choisi and jeu.capture_dir == "":
			id = "confort"
			choix = 1
	if id == "pilote":
		_pilote_avant = kart_pilote
		if tour_choix == 1 and pilote2 == kart_pilote:
			pilote2 = (kart_pilote + 1) % Karts.PILOTES.size()
		choix = kart_pilote if tour_choix == 0 else pilote2
		jeu.montrer_pilote(choix, garage.porte if tour_choix == 0 else {})
	if id == "garage":
		_essai = garage.porte.duplicate()
	current = id
	sel = choix
	_image = Engine.get_process_frames()
	_gachette_tenue = true
	_retour_tenu = true
	var aide := "Stick : choisir et régler     Gâchette : valider     Bouton B : retour" if jeu.xr_active \
		else "Flèches ou souris : choisir     Entrée / A : valider     Échap / B : retour"
	hud.ouvrir_menu(_titre(), aide, DISPOSITION.get(id, "centre") if jeu.race == null or id == "podium" else "centre")
	refresh()


func close() -> void:
	current = ""
	hud.fermer_menu()


func refresh() -> void:
	if current != "":
		sel = clampi(sel, 0, maxi(_lignes().size() - 1, 0))
		hud.remplir_menu(_lignes(), sel, _entete(), _desc(), _table())


func _coupe() -> Dictionary:
	return KartPistes.groupe(kart_coupe)


func _titre() -> String:
	match current:
		"coupes": return "GRAND PRIX"
		"circuits": return {"bagarre": "BAGARRE", "chrono": "CONTRE LA MONTRE"}.get(mode_jeu, "COURSE LIBRE")
		"reglages": return Karts.PISTES[circuit]["name"]
		"pilote": return "CHOISIS TON PILOTE" if nb_joueurs == 1 else "JOUEUR %d : TON PILOTE" % (tour_choix + 1)
		"plusieurs": return "À PLUSIEURS"
		"salon": return "PARTIE WIFI"
		"recherche": return "PARTIES WIFI"
		"garage": return "GARAGE"
		"confort": return "BIENVENUE !"
		"options": return "OPTIONS"
		"aide": return "COMMENT JOUER"
		"pause": return "PAUSE"
		"arrivee":
			if jeu.kart_manche >= 0:
				return "%s   %d / %d" % [_coupe()["nom"], jeu.kart_manche + 1, _coupe()["pistes"].size()]
			return Karts.PISTES[jeu.kart_index]["name"]
		"podium": return _coupe()["nom"]
	return ""


func _entete() -> String:
	match current:
		"coupes": return "Les courses s'enchaînent, les points s'additionnent"
		"circuits": return {"bagarre": "Chacun a ses cœurs : le dernier debout gagne", "chrono": "Seul en piste, contre ton meilleur temps"}.get(mode_jeu, "Choisis un circuit, puis tes règles")
		"reglages": return "BAGARRE" if mode_jeu == "bagarre" else "RÈGLES DE LA COURSE"
		"pilote": return {"gp": "GRAND PRIX", "libre": "COURSE LIBRE", "bagarre": "BAGARRE", "chrono": "CONTRE LA MONTRE"}[mode_jeu] if wifi == "" else "PARTIE WIFI"
		"plusieurs": return "Sur le même écran, ou chacun sur son appareil" if jeu.camera != null else "Chacun sur son appareil"
		"salon": return "%d JOUEUR%s" % [jeu.reseau.joueurs.size(), "S" if jeu.reseau.joueurs.size() > 1 else ""] if jeu.reseau.hote or not jeu.reseau.joueurs.is_empty() else jeu.reseau.note
		"recherche": return "Je cherche..." if jeu.reseau.trouvees.is_empty() else "Choisis une partie"
		"garage": return "TU AS  %d  PIÈCES" % garage.pieces
		"confort": return "Quelles sensations veux-tu dans le casque ?"
		"arrivee":
			if jeu.race == null:
				return ""
			if jeu.race.gagnants >= 0:
				return "LES %s GAGNENT !     DURÉE %s" % [Karts.EQUIPES[jeu.race.gagnants]["nom"], Piste.fmt_time(jeu.race.finish_time)]
			if jeu.race.mode == "bagarre" and jeu.race.regles["style"] == 2:
				return "%s     COURONNE GARDÉE %d SECONDES" % [Piste.texte_place(jeu.race.place), int(jeu.race.moi["or"])]
			if jeu.race.mode == "bagarre":
				return "%s     %d TOUCHÉS     DURÉE %s" % [Piste.texte_place(jeu.race.place), jeu.race.moi["touches"], Piste.fmt_time(jeu.race.finish_time)]
			if jeu.race.mode == "elimination":
				return "%s     EN PISTE PENDANT %s" % [Piste.texte_place(jeu.race.place), Piste.fmt_time(jeu.race.finish_time)]
			return "%s     TEMPS %s     MEILLEUR TOUR %s%s" % [Piste.texte_place(jeu.race.place), Piste.fmt_time(jeu.race.finish_time), Piste.fmt_time(jeu.race.best_lap), "\nNOUVEAU RECORD !" if nouveau_record else ""]
		"podium":
			var pl: int = jeu.general().find(kart_pilote) + 1
			return ["Tu gagnes la COUPE D'OR !", "Coupe d'argent : tu montes sur le podium !", "Coupe de bronze : tu montes sur le podium !"][pl - 1] if pl <= 3 else "Tu finis %de. La prochaine sera la bonne !" % pl
	return ""


func _l(nom: String, milieu: String = "", droite: String = "") -> Dictionary:
	return {"nom": nom, "milieu": milieu, "droite": droite}


func _choix(v: String) -> String:
	return "<  %s  >" % v


func _lignes() -> Array:
	match current:
		"accueil":
			var r := [_l("GRAND PRIX"), _l("COURSE LIBRE"), _l("BAGARRE"), _l("CONTRE LA MONTRE"), _l("À PLUSIEURS"), _l("GARAGE", "", "%d" % garage.pieces), _l("OPTIONS"), _l("COMMENT JOUER")]
			if not OS.has_feature("mobile"):
				r.append(_l("QUITTER"))
			return r
		"plusieurs":
			var r := []
			if jeu.camera != null:
				r = [_l("À DEUX : GRAND PRIX"), _l("À DEUX : COURSE LIBRE"), _l("À DEUX : BAGARRE")]
			return r + [_l("WIFI : CRÉER UNE PARTIE"), _l("WIFI : REJOINDRE UNE PARTIE"), _l("RETOUR")]
		"recherche":
			var r := []
			for a in jeu.reseau.trouvees:
				var e: Dictionary = jeu.reseau.trouvees[a]
				r.append(_l("PARTIE DE " + Karts.PILOTES[e["p"]]["nom"], a, "%d / %d" % [e["nb"], Reseau.MAX]))
			return r + [_l("RETOUR")]
		"salon":
			var r := []
			if jeu.reseau.hote:
				r = [_l("CHOISIR UNE COURSE"), _l("CHOISIR UNE BAGARRE")]
			for j in jeu.reseau.joueurs:
				r.append(_l(Karts.PILOTES[j["p"]]["nom"], "TOI" if j["id"] == jeu.multiplayer.get_unique_id() else ("L'HÔTE" if j["id"] == 1 else "EN LIGNE")))
			return r + [_l("QUITTER LA PARTIE")]
		"garage":
			var r := []
			for q in Garage.RAYONS:
				var i: int = _essai[q]
				var a: Dictionary = Garage.ARTICLES[q][i]
				var etat := "PORTÉ" if garage.porte[q] == i else ("À TOI" if garage.a_moi(q, i) else "%d PIÈCES" % a["prix"])
				r.append(_l({"couleur": "COULEUR", "chapeau": "CHAPEAU", "roues": "ROUES", "klaxon": "KLAXON"}[q], etat, _choix(a["nom"])))
			return r + [_l("RETOUR")]
		"confort":
			return [_l("TOUT DOUX"), _l("ÉQUILIBRÉ"), _l("SENSATIONS FORTES")]
		"coupes":
			var r := []
			for c in KartPistes.COUPES:
				r.append(_l(c["nom"], "%d COURSES" % c["pistes"].size(), medaille(c["id"])))
			return r + [_l("RETOUR")]
		"circuits":
			var r := [_l("COUPE", "", _choix(_coupe()["nom"].trim_prefix("COUPE ")))]
			for i in _pistes():
				var c: Dictionary = Karts.PISTES[i]
				var id: String = c["id"] + {"bagarre": "_bagarre", "chrono": "_chrono"}.get(mode_jeu, "")
				var m := medaille(id) if mode_jeu != "chrono" else ""
				r.append(_l(c["name"], "NIVEAU %d/5" % c["stars"], (m + "  " if m != "" else "") + (Piste.fmt_time(float(records.get(id, {}).get("time", 0.0))) if mode_jeu != "bagarre" else "")))
			return r + [_l("RETOUR")]
		"reglages":
			var r := []
			var sprint: bool = Karts.PISTES[circuit].has("arrivee")
			if mode_jeu == "bagarre":
				r.append(_l("STYLE", "", _choix(STYLES[r_style])))
				if r_style != 2:
					r.append(_l("CŒURS", "", _choix(str(r_coeurs))))
			else:
				if not sprint:
					r.append(_l("TYPE", "", _choix(TYPES[r_type])))
				if not sprint and r_type == 0:
					r.append(_l("TOURS", "", _choix(str(r_tours))))
			r += [_l("RIVAUX", "", _choix(str(r_rivaux))), _l("CARACTÈRE", "", _choix(NOMS_FEROCITE[ferocite])), _l("VITESSE", "", _choix(NOMS_VITESSE[r_vitesse]))]
			if mode_jeu != "bagarre":
				r.append(_l("OBJETS", "", _choix(NOMS_OBJETS[r_objets])))
			return r + [_l("COUPS SPÉCIAUX", "", _choix("OUI" if r_pouvoirs else "NON")), _l("CIRCUIT MIROIR", "", _choix("OUI" if r_miroir else "NON")), _l("C'EST PARTI !"), _l("RETOUR")]
		"pilote":
			return range(Karts.PILOTES.size()).map(func(i): return _l(Karts.PILOTES[i]["nom"], Karts.PILOTES[i]["mot"], "JOUEUR 1" if tour_choix == 1 and i == kart_pilote else ""))
		"options":
			var r := [_l("MUSIQUE", "", _choix("%d / 10" % music_vol)), _l("BRUITAGES", "", _choix("%d / 10" % sfx_vol)),
				_l("DIFFICULTÉ", "", _choix(DIFFS[difficulty])), _l("RIVAUX", "", _choix(NOMS_FEROCITE[ferocite])), _l("ACCÉLÉRATEUR", "", _choix("AUTOMATIQUE" if auto_gaz else "À MOI DE JOUER")), _l("GRAPHISMES", "", _choix(GFX[graphics])),
				_l("VUE", "", _choix("DANS LE KART" if view_inside else "DERRIÈRE LE KART")), _l("SECOUSSES", "", _choix("OUI" if shake else "NON"))]
			if jeu.xr_active:
				r += [_l("SENSATIONS VR", "", _choix(VR_MODES[vr_mode])), _l("HORIZON VR", "", _choix("TOUJOURS DROIT" if horizon else "SUIT LA PISTE")), _l("VIBRATIONS", "", _choix(VIBRATIONS[vibrations])), _l("CONDUITE VR", "", _choix("VOLANT À DEUX MAINS" if vr_hand else "STICK"))]
			return r + [_l("RETOUR")]
		"aide":
			return [_l("RETOUR")]
		"pause":
			if jeu.reseau.actif:
				return [_l("REPRENDRE"), _l("OPTIONS"), _l("RETOUR AU SALON" if jeu.reseau.hote else "QUITTER LA PARTIE")]
			return [_l("REPRENDRE"), _l("RECOMMENCER"), _l("OPTIONS"), _l("QUITTER LE GRAND PRIX" if jeu.kart_manche >= 0 else "QUITTER LA COURSE")]
		"arrivee":
			if jeu.kart_manche >= 0:
				return [_l("COURSE SUIVANTE" if jeu.kart_manche < _coupe()["pistes"].size() - 1 else "MONTER AU PODIUM"), _l("ABANDONNER LE GRAND PRIX")]
			if jeu.reseau.actif and not jeu.reseau.hote:
				return [_l("QUITTER LA PARTIE")]
			return [_l("REJOUER"), _l("CIRCUIT SUIVANT"), _l("CHANGER LES RÈGLES" if mode_jeu != "chrono" else "CHOIX DU CIRCUIT"), _l("RETOUR AU SALON" if jeu.reseau.hote else "MENU PRINCIPAL")]
		"podium":
			return [_l("REJOUER CETTE COUPE"), _l("AUTRE COUPE"), _l("MENU PRINCIPAL")]
	return []


## Classement après une course ou un Grand Prix.
func _table() -> Array:
	if current != "arrivee" and current != "podium":
		return []
	var gp: bool = jeu.kart_manche >= 0
	if not gp and mode_jeu == "chrono":
		return []
	var ordre: Array = jeu.general() if gp else jeu.kart_arrivee
	var pts: Dictionary = jeu.points()
	var r := []
	for i in ordre.size():
		var k: int = ordre[i]
		var moi: bool = k == (jeu.reseau.mon_pilote() if jeu.reseau.actif else kart_pilote)
		r.append(["%d.  %s%s%s" % [i + 1, Karts.PILOTES[k]["nom"], ("  (TOI)" if nb_joueurs == 1 else "  (JOUEUR 1)") if moi else ("  (JOUEUR 2)" if nb_joueurs == 2 and k == pilote2 else ""), "   %d pts" % pts[k] if gp else ""], Hud.JAUNE if moi else Hud.CREME, moi])
	return r


func _desc() -> String:
	match current:
		"coupes":
			if sel < KartPistes.COUPES.size():
				return KartPistes.COUPES[sel]["mot"] + "\n15 points au premier, 12 au deuxième, 10 au troisième."
		"circuits":
			var p := _pistes()
			if sel == 0:
				return "Gauche / droite pour changer.  " + _coupe()["mot"]
			if sel <= p.size():
				return Karts.PISTES[p[sel - 1]]["desc"]
		"reglages":
			return {"STYLE": ["Chacun défend ses cœurs.", "Deux équipes. On ne peut pas blesser les siens.", "Garde la couronne 30 secondes en tout. Un coup, et elle change de tête !"][r_style],
				"COUPS SPÉCIAUX": "Chaque pilote a le sien. La jauge en bas à droite se remplit en roulant.",
				"CŒURS": "Un coup reçu, un cœur perdu. Sans cœur, on est éliminé.",
				"TYPE": ["Le premier à la ligne gagne.", "Toutes les 15 secondes, le dernier explose. Il ne doit en rester qu'un."][r_type],
				"TOURS": "De 1 à 7 tours.", "RIVAUX": "De 1 à 7 rivaux.",
				"CARACTÈRE": ["Ils font leur course sans t'embêter.", "Ils se défendent et donnent des coups d'épaule.", "Ils te foncent dessus et tirent dès qu'ils peuvent."][ferocite],
				"VITESSE": "Turbo : tout le monde roule nettement plus vite.", "OBJETS": "Que des armes : ballons, abeilles, boomerangs, météores...",
				"CIRCUIT MIROIR": "La gauche devient la droite.", "C'EST PARTI !": Karts.PISTES[circuit]["desc"]}.get(_lignes()[sel]["nom"], "")
		"pilote":
			var p: Dictionary = Karts.PILOTES[sel]
			return "VITESSE  %s      DÉPART  %s      VIRAGES  %s" % [_barre(p["vit"], 0.96, 1.04), _barre(p["acc"], 0.7, 1.3), _barre(p["man"], 0.85, 1.17)] + "\nCOUP SPÉCIAL, %s : %s" % [p["coup"], p["coup_mot"]]
		"plusieurs":
			if sel >= _lignes().size() - 1:
				return ""
			if _lignes()[sel]["nom"].begins_with("WIFI"):
				return "Jusqu'à quatre appareils sur le même wifi : PC, PC avec casque, Quest 3. L'un crée la partie, les autres la rejoignent.\nSi Windows demande une autorisation, accepte pour les réseaux privés."
			var pads := Input.get_connected_joypads().size()
			return ["Aucune manette branchée.\nJOUEUR 1 : Z Q S D, dérape Espace, objet E, épaule F, spécial R\nJOUEUR 2 : flèches, puis 0, 1, 2 et 3 du pavé numérique", "Une manette branchée : le joueur 1 prend le clavier, le joueur 2 la manette.", "Deux manettes branchées : une chacun."][mini(pads, 2)]
		"recherche":
			return "Sur l'autre appareil : À PLUSIEURS, puis WIFI : CRÉER UNE PARTIE.\nLes deux doivent être sur le même wifi."
		"salon":
			if jeu.reseau.hote:
				return "Les autres joueurs font : À PLUSIEURS, WIFI : REJOINDRE UNE PARTIE.\nQuand tout le monde est là, choisis une course." if jeu.reseau.joueurs.size() < 2 else "Tout le monde est là ? Choisis une course !"
			return jeu.reseau.note
		"arrivee":
			if jeu.reseau.actif and not jeu.reseau.hote:
				return "+ %d pièces pour le garage\nL'autre joueur choisit la suite." % gain
			return "+ %d pièces pour le garage   (%d en tout)" % [gain, garage.pieces]
		"garage":
			return "Gauche / droite pour essayer, valide pour acheter ou mettre.\nChaque course rapporte des pièces : celles que tu ramasses, plus un bonus selon ta place."
		"confort":
			return ["L'horizon reste toujours droit, même dans les loopings. Idéal pour commencer.", "La vue se penche avec la piste, sans suivre les coups de volant.", "Tu tournes et tu te renverses avec le kart. Ça secoue !"][sel] + "\nTu pourras changer dans les Options."
		"options":
			return {"MUSIQUE": "M coupe la musique pendant la course.", "BRUITAGES": "Moteurs, klaxons et cris des pilotes.",
				"DIFFICULTÉ": "Facile : les rivaux roulent moins vite et gardent leurs objets plus longtemps.",
				"RIVAUX": "Gentils : pas de coups d'épaule. Féroces : ils te cherchent, même en Grand Prix.",
				"ACCÉLÉRATEUR": "Automatique : le kart avance tout seul. Sinon, tu dois appuyer pour accélérer.",
				"GRAPHISMES": "En dessous de NORMAL si ça saccade, au-dessus si ton PC est costaud.",
				"VUE": "Pendant la course : " + ("bouton B de la manette droite." if jeu.xr_active else "touche V, ou Select à la manette."),
				"SECOUSSES": "La caméra tremble pendant les chocs." + (" En VR, seulement avec EXTRÊME." if jeu.xr_active else ""),
				"SENSATIONS VR": "Confort : la tête suit la route sans tourner avec le kart. Extrême : tu tournes avec lui.",
				"HORIZON VR": "Toujours droit : dans les loopings et le tuyau, tu restes à l'endroit.",
				"VIBRATIONS": "Dans les mains : les chocs, l'herbe, les vibreurs et les dérapages.",
				"CONDUITE VR": "Volant : lève les mains comme sur un volant et penche-les pour tourner."}.get(_lignes()[sel]["nom"], "")
		"aide":
			var t := ""
			if jeu.xr_active:
				t = "TOURNER : stick, ou volant à deux mains (Options)\nACCÉLÉRER : gâchette droite     FREINER, RECULER : gâchette gauche\nDÉRAPER : garder la poignée droite     OBJET : poignée gauche, ou X\nCOUP D'ÉPAULE : Y     COUP SPÉCIAL : A     KLAXON : clic du stick gauche\nVUE : B     PAUSE : bouton menu\n\n"
			else:
				t = "TOURNER : flèches, Q et D, ou stick gauche\nACCÉLÉRER : flèche du haut ou Z, ou gâchette droite\nFREINER, RECULER : flèche du bas ou S, ou gâchette gauche\nDÉRAPER : garder Espace, ou A     OBJET : E, ou Y\nCOUP D'ÉPAULE : F, ou X     COUP SPÉCIAL : R, ou RB\nKLAXON : H, ou clic du stick gauche     VUE : V     PAUSE : Échap\n\n"
			return t + "Tiens un dérapage dans un virage, puis relâche : les étincelles donnent un mini-turbo, et plus tu tiens, plus il est fort.\nCoup d'épaule : tourne vers un rival et pousse-le dans le mur. En bagarre, chaque coup lui prend un cœur.\nAppuie sur le bouton de dérapage pile sur le « 1 » pour un départ canon.\nDes tonneaux-canons se cachent dans l'herbe : trouve-les !"
	return ""


static func _barre(v: float, lo: float, hi: float) -> String:
	return "%d/5" % clampi(1 + roundi((v - lo) / (hi - lo) * 4.0), 1, 5)


# ------------------------------------------------------------------ actions
func move(pas: int) -> void:
	choisir(wrapi(sel + pas, 0, _lignes().size()))


func choisir(i: int) -> void:
	if current == "" or i == sel or i >= _lignes().size():
		return
	sel = i
	if current == "pilote":
		jeu.montrer_pilote(sel, garage.porte if tour_choix == 0 else {})
	audio.play_ui("k_roulette", -8.0)
	refresh()


func click(i: int) -> void:
	if current == "" or i >= _lignes().size():
		return
	sel = i
	activate(0)


## dir = 0 : valider ; -1 / +1 : gauche / droite.
func activate(dir: int) -> void:
	if current == "options":
		_regler(dir)
		return
	if current == "reglages" and not _lignes()[sel]["nom"] in ["C'EST PARTI !", "RETOUR"]:
		_regler_course(1 if dir == 0 else dir)
		return
	if current == "garage" and sel < Garage.RAYONS.size():
		_acheter(dir)
		return
	if current == "circuits" and sel == 0:
		kart_coupe = wrapi(kart_coupe + (1 if dir == 0 else dir), 0, _nb_coupes())
		audio.play_ui("k_roulette", -5.0, 1.2)
		refresh()
		return
	if dir != 0:
		return
	audio.play_ui("k_pop", -7.0)
	match current:
		"accueil":
			match sel:
				0, 1, 2, 3:
					mode_jeu = ["gp", "libre", "bagarre", "chrono"][sel]
					if mode_jeu == "bagarre":
						kart_coupe = KartPistes.COUPES.size()
					elif kart_coupe >= KartPistes.COUPES.size():
						kart_coupe = 0
					open("pilote")
				4: open("plusieurs")
				5: open("garage")
				6: open("options")
				7: open("aide")
				8: get_tree().quit()
		"plusieurs":
			var nom: String = _lignes()[sel]["nom"]
			if nom.begins_with("À DEUX"):
				nb_joueurs = 2
				tour_choix = 0
				mode_jeu = ["gp", "libre", "bagarre"][sel]
				kart_coupe = KartPistes.COUPES.size() if mode_jeu == "bagarre" else mini(kart_coupe, KartPistes.COUPES.size() - 1)
				open("pilote")
			elif nom.begins_with("WIFI"):
				wifi = "creer" if nom.contains("CRÉER") else "rejoindre"
				open("pilote")
			else:
				back()
		"recherche":
			var l: Array = jeu.reseau.trouvees.keys()
			if sel >= l.size():
				back()
			elif jeu.reseau.rejoindre(l[sel]):
				open("salon")
		"salon":
			if sel == _lignes().size() - 1:
				back()
			elif jeu.reseau.hote and sel < 2:
				mode_jeu = ["libre", "bagarre"][sel]
				kart_coupe = KartPistes.COUPES.size() if sel == 1 else mini(kart_coupe, KartPistes.COUPES.size() - 1)
				open("circuits", 1)
		"garage":
			back()
		"confort":
			horizon = sel == 0
			vr_mode = 1 if sel == 2 else 0
			confort_choisi = true
			enregistrer()
			open("accueil")
		"coupes":
			if sel >= KartPistes.COUPES.size():
				back()
			else:
				kart_coupe = sel
				jeu.start_grand_prix()
		"circuits":
			var p := _pistes()
			if sel > p.size():
				back()
			else:
				circuit = p[sel - 1]
				if mode_jeu == "chrono":
					jeu.lancer(circuit)
				else:
					_ouvrir_regles()
		"reglages":
			if _lignes()[sel]["nom"] == "RETOUR":
				back()
			else:
				enregistrer()
				jeu.lancer(circuit)
		"pilote":
			if tour_choix == 1:
				if sel == kart_pilote:
					return
				pilote2 = sel
			else:
				kart_pilote = sel
				enregistrer()
			audio.play_ui("k_joie_%d" % sel, -2.0)
			if wifi == "creer":
				if jeu.reseau.heberger():
					open("salon")
				else:
					hud.message("", "Impossible de créer la partie : une autre est déjà ouverte sur cet appareil.", 4.0)
			elif wifi == "rejoindre":
				jeu.reseau.chercher()
				open("recherche")
			elif nb_joueurs == 2 and tour_choix == 0:
				tour_choix = 1
				open("pilote")
			elif mode_jeu == "gp":
				open("coupes", kart_coupe)
			else:
				open("circuits", 1)
		"aide":
			back()
		"pause":
			if jeu.reseau.actif:
				match sel:
					0: jeu.resume()
					1: open("options")
					2: _quitter_course()
				return
			match sel:
				0: jeu.resume()
				1: jeu.lancer(jeu.kart_index, jeu.kart_manche)
				2: open("options")
				3: jeu.retour_menu("coupes" if jeu.kart_manche >= 0 else "circuits")
		"arrivee":
			var p: Array = _coupe()["pistes"]
			if jeu.kart_manche >= 0:
				if sel == 1:
					jeu.retour_menu("coupes")
				elif jeu.kart_manche < p.size() - 1:
					jeu.lancer(p[jeu.kart_manche + 1], jeu.kart_manche + 1)
				else:
					jeu.podium()
				return
			if jeu.reseau.actif and (not jeu.reseau.hote or sel >= 2):
				_quitter_course()
				if sel == 2:
					open("circuits", 1)
				return
			match sel:
				0: jeu.lancer(jeu.kart_index)
				1:
					p = _pistes()
					circuit = p[(p.find(jeu.kart_index) + 1) % p.size()]
					jeu.lancer(circuit)
				2:
					jeu.retour_menu("circuits")
					if mode_jeu != "chrono":
						_ouvrir_regles()
				3: jeu.retour_menu("accueil")
		"podium":
			match sel:
				0: jeu.start_grand_prix()
				1: jeu.retour_menu("coupes")
				2: jeu.retour_menu("accueil")


## Wifi : l'hôte ramène tout le monde au salon ; les autres quittent la partie.
func _quitter_course() -> void:
	if jeu.reseau.hote:
		jeu.reseau.rappeler()
		jeu.retour_menu("salon")
	else:
		jeu.reseau.quitter()
		jeu.retour_menu("accueil")


## Garage : gauche / droite essaie, valider achète ou met.
func _acheter(dir: int) -> void:
	var q: String = Garage.RAYONS[sel]
	if dir != 0:
		_essai[q] = wrapi(_essai[q] + dir, 0, Garage.ARTICLES[q].size())
		if q == "klaxon":
			jeu.pouet(_essai[q])
		else:
			audio.play_ui("k_roulette", -5.0, 1.2)
	elif garage.prendre(q, _essai[q]):
		audio.play_ui("k_objet", -3.0)
	else:
		audio.play_ui("k_perdu", -12.0, 1.6)
	jeu.montrer_pilote(kart_pilote, _essai)
	refresh()


func _ouvrir_regles() -> void:
	open("reglages")
	sel = _lignes().size() - 2
	refresh()


func _regler_course(pas: int) -> void:
	match _lignes()[sel]["nom"]:
		"STYLE": r_style = wrapi(r_style + pas, 0, STYLES.size())
		"COUPS SPÉCIAUX": r_pouvoirs = not r_pouvoirs
		"CŒURS": r_coeurs = wrapi(r_coeurs + pas, 1, 7)
		"TYPE": r_type = wrapi(r_type + pas, 0, TYPES.size())
		"TOURS": r_tours = wrapi(r_tours + pas, 1, 8)
		"RIVAUX": r_rivaux = wrapi(r_rivaux + pas, 1, 8)
		"CARACTÈRE": ferocite = wrapi(ferocite + pas, 0, 3)
		"VITESSE": r_vitesse = wrapi(r_vitesse + pas, 0, 3)
		"OBJETS": r_objets = wrapi(r_objets + pas, 0, 4)
		"CIRCUIT MIROIR": r_miroir = not r_miroir
	enregistrer()
	audio.play_ui("k_roulette", -5.0, 1.2)
	refresh()


func _regler(dir: int) -> void:
	var pas := 1 if dir == 0 else dir
	match _lignes()[sel]["nom"]:
		"MUSIQUE": music_vol = wrapi(music_vol + 1, 0, 11) if dir == 0 else clampi(music_vol + dir, 0, 10)
		"BRUITAGES": sfx_vol = wrapi(sfx_vol + 1, 0, 11) if dir == 0 else clampi(sfx_vol + dir, 0, 10)
		"DIFFICULTÉ": difficulty = wrapi(difficulty + pas, 0, DIFFS.size())
		"RIVAUX": ferocite = wrapi(ferocite + pas, 0, 3)
		"ACCÉLÉRATEUR": auto_gaz = not auto_gaz
		"GRAPHISMES":
			graphics = wrapi(graphics + pas, 0, GFX.size())
			jeu.apply_graphics()
		"VUE": changer_vue()
		"SECOUSSES": shake = not shake
		"SENSATIONS VR": vr_mode = wrapi(vr_mode + pas, 0, VR_MODES.size())
		"HORIZON VR": horizon = not horizon
		"VIBRATIONS":
			vibrations = wrapi(vibrations + pas, 0, 3)
			jeu.rumble(0.6, 0.15)
		"CONDUITE VR": vr_hand = not vr_hand
		"RETOUR":
			if dir == 0:
				back()
			return
	appliquer_volumes()
	enregistrer()
	audio.play_ui("k_roulette", -5.0, 1.2)
	refresh()


func changer_vue() -> void:
	view_inside = not view_inside
	_vue_choisie = true
	enregistrer()


func back() -> void:
	match current:
		"options":
			open(_retour_options, (1 if jeu.reseau.actif else 2) if _retour_options == "pause" else 6)
		"pilote":
			if tour_choix == 1:
				tour_choix = 0
				open("pilote")
				return
			jeu.montrer_pilote(_pilote_avant, garage.porte)
			if wifi != "":
				wifi = ""
				open("plusieurs")
				return
			if nb_joueurs == 2:
				open("plusieurs", ["gp", "libre", "bagarre"].find(mode_jeu))
				return
			open("accueil", ["gp", "libre", "bagarre", "chrono"].find(mode_jeu))
		"coupes", "circuits": open("salon" if wifi != "" else "pilote")
		"recherche", "salon":
			jeu.reseau.quitter()
			open("pilote")
		"reglages": open("circuits", _pistes().find(circuit) + 1)
		"aide": open("accueil", 7)
		"plusieurs": open("accueil", 4)
		"garage":
			jeu.montrer_pilote(kart_pilote, garage.porte)
			open("accueil", 5)
		"confort": activate(0)
		"pause": jeu.resume()
		"arrivee", "podium":
			if jeu.reseau.actif:
				_quitter_course()
				return
			jeu.retour_menu("coupes" if jeu.kart_manche >= 0 else "circuits")


# ------------------------------------------------------------------ entrées
func _process(delta: float) -> void:
	if current == "" or Engine.get_process_frames() == _image or jeu.capture_dir != "":
		return
	if Input.is_action_just_pressed("move_up"):
		move(-1)
	elif Input.is_action_just_pressed("move_down"):
		move(1)
	elif Input.is_action_just_pressed("move_left"):
		activate(-1)
	elif Input.is_action_just_pressed("move_right"):
		activate(1)
	elif Input.is_action_just_pressed("valider"):
		activate(0)
	elif Input.is_action_just_pressed("retour"):
		back()
	if not jeu.xr_active or current == "":
		return
	# Casque : un cran par mouvement du stick, gâchette (ou A) pour valider, B pour revenir.
	var v: Vector2 = jeu.sticks_vr()
	_stick -= delta
	if v.length() < 0.35:
		_stick = 0.0
	elif _stick <= 0.0:
		_stick = 0.32
		if absf(v.y) > absf(v.x):
			move(-1 if v.y > 0.0 else 1)
		else:
			activate(1 if v.x > 0.0 else -1)
	var g: bool = jeu.bouton_vr("trigger") or jeu.bouton_vr("ax_button")
	var tenue := _gachette_tenue
	_gachette_tenue = g
	if g and not tenue:
		activate(0)
		return
	var r: bool = jeu.bouton_vr("by_button")
	tenue = _retour_tenu
	_retour_tenu = r
	if r and not tenue:
		back()
