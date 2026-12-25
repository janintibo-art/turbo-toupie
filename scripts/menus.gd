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
const DISPOSITION := {"accueil": "accueil", "coupes": "cote", "circuits": "cote", "pilote": "cote", "options": "cote", "aide": "cote", "podium": "cote"}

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

var _vue_choisie := false
var _retour_options := "accueil"
var _pilote_avant := 0
var _image := -1
var _stick := 0.0
var _gachette_tenue := true
var _retour_tenu := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	c.set_value("image", "secousses", shake)
	c.set_value("image", "graphismes", graphics)
	if _vue_choisie:
		c.set_value("image", "interieur", view_inside)
	c.set_value("vr", "mode", vr_mode)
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
	if id == "pilote":
		_pilote_avant = kart_pilote
		choix = kart_pilote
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
		hud.remplir_menu(_lignes(), sel, _entete(), _desc(), _table())


func _coupe() -> Dictionary:
	return KartPistes.COUPES[kart_coupe]


func _titre() -> String:
	match current:
		"coupes": return "GRAND PRIX"
		"circuits": return "COURSE LIBRE"
		"pilote": return "CHOISIS TON PILOTE"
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
		"circuits": return "%d tours contre 7 rivaux  -  %s" % [Karts.TOURS, DIFFS[difficulty]]
		"arrivee":
			if jeu.race == null:
				return ""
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
			var r := [_l("GRAND PRIX"), _l("COURSE LIBRE"), _l("PILOTE", "", Karts.PILOTES[kart_pilote]["nom"]), _l("OPTIONS"), _l("COMMENT JOUER")]
			if not OS.has_feature("mobile"):
				r.append(_l("QUITTER"))
			return r
		"coupes":
			var r := []
			for c in KartPistes.COUPES:
				r.append(_l(c["nom"], "%d COURSES" % c["pistes"].size(), medaille(c["id"])))
			return r + [_l("RETOUR")]
		"circuits":
			var r := [_l("COUPE", "", _choix(_coupe()["nom"].trim_prefix("COUPE ")))]
			for i in _coupe()["pistes"]:
				var c: Dictionary = Karts.PISTES[i]
				var m := medaille(c["id"])
				r.append(_l(c["name"], "NIVEAU %d/5" % c["stars"], (m + "  " if m != "" else "") + Piste.fmt_time(float(records.get(c["id"], {}).get("time", 0.0)))))
			return r + [_l("RETOUR")]
		"pilote":
			return Karts.PILOTES.map(func(p): return _l(p["nom"], p["mot"]))
		"options":
			var r := [_l("MUSIQUE", "", _choix("%d / 10" % music_vol)), _l("BRUITAGES", "", _choix("%d / 10" % sfx_vol)),
				_l("DIFFICULTÉ", "", _choix(DIFFS[difficulty])), _l("GRAPHISMES", "", _choix(GFX[graphics])),
				_l("VUE", "", _choix("DANS LE KART" if view_inside else "DERRIÈRE LE KART")), _l("SECOUSSES", "", _choix("OUI" if shake else "NON"))]
			if jeu.xr_active:
				r += [_l("SENSATIONS VR", "", _choix(VR_MODES[vr_mode])), _l("CONDUITE VR", "", _choix("VOLANT À DEUX MAINS" if vr_hand else "STICK"))]
			return r + [_l("RETOUR")]
		"aide":
			return [_l("RETOUR")]
		"pause":
			return [_l("REPRENDRE"), _l("RECOMMENCER"), _l("OPTIONS"), _l("QUITTER LE GRAND PRIX" if jeu.kart_manche >= 0 else "QUITTER LA COURSE")]
		"arrivee":
			if jeu.kart_manche >= 0:
				return [_l("COURSE SUIVANTE" if jeu.kart_manche < _coupe()["pistes"].size() - 1 else "MONTER AU PODIUM"), _l("ABANDONNER LE GRAND PRIX")]
			return [_l("REJOUER"), _l("CIRCUIT SUIVANT"), _l("CHOIX DU CIRCUIT"), _l("MENU PRINCIPAL")]
		"podium":
			return [_l("REJOUER CETTE COUPE"), _l("AUTRE COUPE"), _l("MENU PRINCIPAL")]
	return []


## Classement après une course ou un Grand Prix.
func _table() -> Array:
	if current != "arrivee" and current != "podium":
		return []
	var gp: bool = jeu.kart_manche >= 0
	var ordre: Array = jeu.general() if gp else jeu.kart_arrivee
	var pts: Dictionary = jeu.points()
	var r := []
	for i in ordre.size():
		var k: int = ordre[i]
		var moi := k == kart_pilote
		r.append(["%d.  %s%s%s" % [i + 1, Karts.PILOTES[k]["nom"], "  (TOI)" if moi else "", "   %d pts" % pts[k] if gp else ""], Hud.JAUNE if moi else Hud.CREME, moi])
	return r


func _desc() -> String:
	match current:
		"coupes":
			if sel < KartPistes.COUPES.size():
				return KartPistes.COUPES[sel]["mot"] + "\n15 points au premier, 12 au deuxième, 10 au troisième."
		"circuits":
			var p: Array = _coupe()["pistes"]
			if sel == 0:
				return "Gauche / droite pour changer.  " + _coupe()["mot"]
			if sel <= p.size():
				return Karts.PISTES[p[sel - 1]]["desc"]
		"pilote":
			var p: Dictionary = Karts.PILOTES[sel]
			return "VITESSE  %s      DÉPART  %s      VIRAGES  %s" % [_barre(p["vit"], 0.96, 1.04), _barre(p["acc"], 0.7, 1.3), _barre(p["man"], 0.85, 1.17)]
		"options":
			return ["M coupe la musique pendant la course.", "Moteurs, klaxons et cris des pilotes.",
				"Facile : les rivaux roulent moins vite et gardent leurs objets plus longtemps.",
				"En dessous de NORMAL si ça saccade, au-dessus si ton PC est costaud.",
				"Pendant la course : " + ("bouton B de la manette droite." if jeu.xr_active else "touche V, ou Select à la manette."),
				"La caméra tremble pendant les chocs." + (" En VR, seulement avec EXTRÊME." if jeu.xr_active else ""),
				"Confort : la tête suit la route sans tourner avec le kart. Extrême : tu tournes avec lui.",
				"Volant : lève les mains comme sur un volant et penche-les pour tourner."][sel] if _lignes()[sel]["nom"] != "RETOUR" else ""
		"aide":
			var t := ""
			if jeu.xr_active:
				t = "TOURNER : stick, ou volant à deux mains (Options)\nDÉRAPER : garder la gâchette droite\nOBJET : gâchette gauche\nFREINER : stick vers le bas\nVUE : bouton B     PAUSE : bouton menu\n\n"
			else:
				t = "TOURNER : flèches, Q et D, ou stick gauche\nDÉRAPER : garder Espace, ou A à la manette\nOBJET : E, ou Y à la manette\nFREINER : flèche du bas, ou B à la manette\nVUE : V     PAUSE : Échap\n\n"
			return t + "Tiens un dérapage dans un virage, puis relâche : les étincelles donnent un mini-turbo, et plus tu tiens, plus il est fort.\nDérape en plein saut pour faire une figure.\nAppuie sur le bouton de dérapage pile sur le « 1 » pour un départ canon."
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
		jeu.montrer_pilote(sel)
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
	if current == "circuits" and sel == 0:
		kart_coupe = wrapi(kart_coupe + (1 if dir == 0 else dir), 0, KartPistes.COUPES.size())
		audio.play_ui("k_roulette", -5.0, 1.2)
		refresh()
		return
	if dir != 0:
		return
	audio.play_ui("k_pop", -7.0)
	match current:
		"accueil":
			match sel:
				0: open("coupes", kart_coupe)
				1: open("circuits", 1)
				2: open("pilote")
				3: open("options")
				4: open("aide")
				5: get_tree().quit()
		"coupes":
			if sel >= KartPistes.COUPES.size():
				back()
			else:
				kart_coupe = sel
				jeu.start_grand_prix()
		"circuits":
			var p: Array = _coupe()["pistes"]
			if sel > p.size():
				back()
			else:
				jeu.lancer(p[sel - 1])
		"pilote":
			kart_pilote = sel
			enregistrer()
			audio.play_ui("k_joie_%d" % sel, -2.0)
			open("accueil", 2)
		"aide":
			back()
		"pause":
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
			match sel:
				0: jeu.lancer(jeu.kart_index)
				1: jeu.lancer(p[(p.find(jeu.kart_index) + 1) % p.size()])
				2: jeu.retour_menu("circuits")
				3: jeu.retour_menu("accueil")
		"podium":
			match sel:
				0: jeu.start_grand_prix()
				1: jeu.retour_menu("coupes")
				2: jeu.retour_menu("accueil")


func _regler(dir: int) -> void:
	var pas := 1 if dir == 0 else dir
	match _lignes()[sel]["nom"]:
		"MUSIQUE": music_vol = wrapi(music_vol + 1, 0, 11) if dir == 0 else clampi(music_vol + dir, 0, 10)
		"BRUITAGES": sfx_vol = wrapi(sfx_vol + 1, 0, 11) if dir == 0 else clampi(sfx_vol + dir, 0, 10)
		"DIFFICULTÉ": difficulty = wrapi(difficulty + pas, 0, DIFFS.size())
		"GRAPHISMES":
			graphics = wrapi(graphics + pas, 0, GFX.size())
			jeu.apply_graphics()
		"VUE": changer_vue()
		"SECOUSSES": shake = not shake
		"SENSATIONS VR": vr_mode = wrapi(vr_mode + pas, 0, VR_MODES.size())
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
			open(_retour_options, 2 if _retour_options == "pause" else 3)
		"pilote":
			jeu.montrer_pilote(_pilote_avant)
			open("accueil", 2)
		"coupes": open("accueil", 0)
		"circuits": open("accueil", 1)
		"aide": open("accueil", 4)
		"pause": jeu.resume()
		"arrivee", "podium":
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
