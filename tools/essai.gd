extends SceneTree
## Essai automatique : joue un Grand Prix entier par les menus, du choix de la coupe au podium.
## godot --headless --fixed-fps 60 --path . --script tools/essai.gd -- --capture=x --coupe=0 [--vr-sim]

func _initialize() -> void:
	_jouer.call_deferred()


func _attendre(j: Node, id: String, max_s: float) -> bool:
	for i in int(max_s * 60.0):
		await process_frame
		if j.menus.current == id:
			return true
	printerr("ESSAI ÉCHOUÉ : menu « %s » attendu, « %s » affiché" % [id, j.menus.current])
	return false


func _jouer() -> void:
	var coupe := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--coupe="):
			coupe = int(a.get_slice("=", 1))
	var j: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(j)
	j._cap_i = 99
	await process_frame
	for id in ["pilote", "options", "aide", "circuits", "reglages", "garage", "plusieurs"]:
		j.menus.open(id)
		for i in j.menus._lignes().size():
			j.menus.move(1)
			await process_frame
		j.menus.back()
	for a in OS.get_cmdline_user_args():
		if a == "--conduite":
			await _conduite(j)
			return
		if a.begins_with("--courses="):
			if OS.get_cmdline_user_args().has("--joueurs=2"):
				j.menus.nb_joueurs = 2
			await _courses(j, a.get_slice("=", 1))
			return
	j.menus.open("coupes", coupe)
	j.menus.activate(0)
	var n: int = KartPistes.COUPES[coupe]["pistes"].size()
	for m in n:
		for i in 300:
			await process_frame
		j.pause()
		if j.menus.current != "pause" or not paused:
			printerr("ESSAI ÉCHOUÉ : pause")
		j.menus.open("options")
		j.menus.back()
		await process_frame
		j.menus.activate(0) if j.menus.sel == 0 else j.resume()
		if not await _attendre(j, "arrivee", 400.0):
			quit(1)
			return
		print("%s : %s, %s, tours %s" % [j.race.def["name"], Piste.texte_place(j.race.place), Piste.fmt_time(j.race.finish_time), j.race.lap_times.map(Piste.fmt_time)])
		j.menus.activate(0)
	if not await _attendre(j, "podium", 20.0):
		quit(1)
		return
	print("podium : ", j.general().map(func(p): return Karts.PILOTES[p]["nom"]), " ", j.points())
	j.menus.click(2)
	for i in 120:
		await process_frame
	print("ESSAI RÉUSSI, retour au menu : ", j.menus.current)
	quit(0 if j.menus.current == "accueil" else 1)


## --courses=mode:circuit:style,... : joue des courses libres (libre, elimination, bagarre, chrono ; style de bagarre 0, 1 ou 2). --joueurs=2 : écran partagé.
func _courses(j: Node, liste: String) -> void:
	var nb: int = j.menus.nb_joueurs if OS.get_cmdline_user_args().has("--joueurs=2") else 1
	for c in liste.split(","):
		j.menus.nb_joueurs = nb
		var m := c.get_slice(":", 0)
		j.menus.mode_jeu = "libre" if m == "elimination" else m
		j.menus.r_type = 1 if m == "elimination" else 0
		j.menus.r_style = int(c.get_slice(":", 2)) if c.get_slice_count(":") > 2 else 0
		j.menus.kart_coupe = KartPistes.coupe_de(int(c.get_slice(":", 1)))
		j.lancer(int(c.get_slice(":", 1)))
		if not await _attendre(j, "arrivee", 420.0):
			quit(1)
			return
		var r: Karts = j.race
		print("%s %s (%d m) : %s, %s, ordre %s, touches %s, or %s, joueurs %d, gain %d" % [m, r.def["name"], r.length, Piste.texte_place(r.place), Piste.fmt_time(r.finish_time), r.classement().map(func(k): return k["nom"]), r.classement().map(func(k): return k["touches"]), r.classement().map(func(k): return int(k["or"])), r.joueurs.size(), j.menus.gain])
		j.menus.click(3)
		await process_frame
	print("ESSAI RÉUSSI")
	quit(0)


var _rates := 0


func _verifier(ok: bool, quoi: String) -> void:
	print("  ", "ok     " if ok else "RATÉ   ", quoi)
	if not ok:
		_rates += 1


func _duree(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame


## --conduite : joue comme une personne, avec les vraies commandes : menus, accélérateur, frein, marche arrière, coup d'épaule.
func _conduite(j: Node) -> void:
	var m: Node = j.menus
	m.auto_gaz = false
	m.open("accueil")
	m.click(1)
	_verifier(m.current == "pilote", "course libre : on choisit d'abord son pilote")
	m.click(3)
	_verifier(m.current == "circuits" and m.kart_pilote == 3, "puis le circuit")
	m.click(1)
	_verifier(m.current == "reglages", "puis les règles")
	for t in 2:
		m.r_type = t
		for i in m._lignes().size() - 2:
			m.sel = i
			m.activate(1)
			m.activate(-1)
	m.r_type = 0
	m.r_tours = 2
	m.r_rivaux = 3
	m._ouvrir_regles()
	m.activate(0)
	await _duree(0.5)
	var r: Karts = j.race
	r.auto = false
	_verifier(r.moi["p"] == 3 and r.karts.size() == 4 and r.tours == 2, "la course suit les règles choisies")
	await _duree(5.0)
	_verifier(r.phase == "race" and absf(r.moi["v"]) < 0.5, "sans accélérer, le kart reste sur place")
	Input.action_press("gaz", 1.0)
	await _duree(3.0)
	var v: float = r.moi["v"]
	_verifier(v > 30.0, "accélérateur : %.0f km/h" % (v * 3.6))
	Input.action_press("gaz", 0.5)
	await _duree(3.0)
	_verifier(r.moi["v"] < v * 0.7 and r.moi["v"] > 12.0, "à moitié enfoncé : %.0f km/h" % (r.moi["v"] * 3.6))
	Input.action_release("gaz")
	Input.action_press("frein", 1.0)
	await _duree(1.2)
	_verifier(r.moi["v"] < 1.0, "frein : arrêté")
	var d: float = r.moi["d"]
	await _duree(2.0)
	_verifier(r.moi["d"] < d - 5.0, "marche arrière : %.0f m" % (d - r.moi["d"]))
	r.moi["d"] = 6.0
	await _duree(2.0)
	_verifier(r.moi["d"] < 0.0 and r.lap_times.is_empty(), "reculer sur la ligne ne compte pas de tour")
	Input.action_release("frein")
	var q: Dictionary = r.karts.filter(func(k): return not k["moi"])[0]
	q["d"] = r.moi["d"]
	q["x"] = r.moi["x"] + 3.4
	q["v"] = r.moi["v"]
	q["pieces"] = 5
	# Rien ne doit protéger le rival : ni saut, ni coup spécial, ni objet.
	q.merge({"h": 0.0, "vh": 0.0, "pouv": 0.0, "jauge": 0.0, "com": 0.0, "chute": 0.0, "vol": null, "vrille": 0.0, "obj": ""}, true)
	r.moi.merge({"h": 0.0, "vh": 0.0, "vrille": 0.0, "ep_t": 0.0, "pouv": 0.0}, true)
	j._demandes["epaule"] = true
	var x: float = q["x"]
	await _duree(0.5)
	_verifier(q["x"] > x + 1.0 or q["pous"] != 0.0 or q["pieces"] == 4, "coup d'épaule : le rival est poussé de %.1f m" % (q["x"] - x))
	m.auto_gaz = true
	r.moi["d"] = 30.0
	await _duree(3.0)
	_verifier(r.moi["v"] > 25.0, "accélérateur automatique")
	# Coups spéciaux : chacun des huit pilotes déclenche le sien.
	for i in Karts.PILOTES.size():
		m.kart_pilote = i
		j.lancer(3)
		await _duree(0.2)
		r = j.race
		r.auto = false
		await _duree(6.0)
		r.moi["jauge"] = 100.0
		r.moi["repit"] = 0.0
		j._demandes["special"] = true
		await _duree(0.3)
		_verifier(r.moi["jauge"] < 100.0, "coup spécial : %s" % Karts.PILOTES[i]["coup"])
		await _duree(3.0)
	# Tonneau-canon secret, puis pont écroulé.
	m.kart_pilote = 0
	j.lancer(1)
	await _duree(6.0)
	r = j.race
	_verifier(not r.vivant.canons.is_empty(), "un tonneau-canon est caché sur le circuit")
	if not r.vivant.canons.is_empty():
		var c: Dictionary = r.vivant.canons[0]
		r.moi["d"] = c["d"] - 1.0
		r.moi["x"] = c["x"]
		r.moi["v"] = 25.0
		await _duree(0.3)
		_verifier(r.moi["vol"] != null, "le canon tire")
		await _duree(6.0)
		_verifier(r.moi["vol"] == null and r.moi["d"] > c["d"] + c["l"], "on retombe %d m plus loin" % c["l"])
	j.lancer(20)
	await _duree(6.0)
	r = j.race
	r.vivant.ouvrir(0, 2)
	var e: Dictionary = r.vivant.trous[0]
	r.moi["d"] = e["d1"] + 5.0
	r.moi["x"] = -5.0
	r.moi["h"] = 0.0
	await _duree(0.1)
	_verifier(r.moi["chute"] > 0.0, "pont : on tombe dans le trou")
	await _duree(2.0)
	_verifier(r.moi["chute"] <= 0.0 and r.moi["d"] > e["d2"], "pont : on est reposé après le trou")
	# Garage.
	m.garage.ecrire = false
	m.garage.achats.clear()
	m.garage.porte = {"couleur": 0, "chapeau": 0, "roues": 0, "klaxon": 0}
	m.garage.pieces = 45
	m.open("garage")
	m.sel = 0
	m.activate(1)
	m.activate(0)
	_verifier(m.garage.pieces == 15 and m.garage.porte["couleur"] == 1, "garage : couleur achetée et mise")
	m.sel = 1
	m.activate(1)
	m.activate(0)
	_verifier(m.garage.pieces == 15 and m.garage.porte["chapeau"] == 0, "garage : pas assez de pièces, rien n'est pris")
	# Écran partagé, par les menus.
	m.open("accueil")
	m.open("plusieurs")
	m.click(1)
	m.click(2)
	_verifier(m.current == "pilote" and m.tour_choix == 1, "à deux : le deuxième joueur choisit")
	m.click(2)
	_verifier(m.tour_choix == 1 and m.current == "pilote", "à deux : pas deux fois le même pilote")
	m.click(5)
	_verifier(m.current == "circuits", "à deux : puis le circuit")
	m.r_tours = 1
	j.lancer(2)
	await _duree(5.0)
	_verifier(j.vues.size() == 2 and j.race.joueurs.size() == 2 and j.race.joueurs[1]["p"] == 5, "à deux : deux vues, deux pilotes")
	print("ESSAI RÉUSSI" if _rates == 0 else "ESSAI ÉCHOUÉ : %d raté(s)" % _rates)
	quit(_rates)
