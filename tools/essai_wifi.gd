extends SceneTree
## Essai du jeu en wifi, avec plusieurs copies du jeu sur ce PC (en temps réel) :
## godot --headless --max-fps 60 --path . --script tools/essai_wifi.gd -- --capture=x --role=hote --nb=2 --courses=libre:0:0,bagarre:21:0
## godot --headless --max-fps 60 --path . --script tools/essai_wifi.gd -- --capture=y --role=invite --pilote=0 [--part=20]

var j: Node
var _rates := 0
var _ecart_max := 0.0
var _sauts := 0
var _avant := {}


func _initialize() -> void:
	_jouer.call_deferred()


func _verifier(ok: bool, quoi: String) -> void:
	print("  ", "ok     " if ok else "RATÉ   ", quoi)
	if not ok:
		_rates += 1


func _arg(nom: String, defaut: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nom):
			return a.get_slice("=", 1)
	return defaut


## Attend une condition, en conduisant.
func _quand(c: Callable, max_s: float) -> bool:
	var fin := Time.get_ticks_msec() + max_s * 1000.0
	while Time.get_ticks_msec() < fin:
		await process_frame
		_conduire()
		if c.call():
			return true
	return false


## Un conducteur tout simple : il suit le milieu de la route et se sert de tous les boutons.
func _conduire() -> void:
	var k: Karts = j.race
	if k == null or k.phase != "race":
		return
	var m: Dictionary = k.moi
	var b := clampf(k.courbe(m["d"] + 8.0) * 28.0 - m["cap"] * 2.2 - (m["x"] - 2.0) * 0.06, -1.0, 1.0)
	Input.action_release("move_left")
	Input.action_release("move_right")
	if b != 0.0:
		Input.action_press("move_right" if b > 0.0 else "move_left", absf(b))
	if Engine.get_process_frames() % 90 == 0:
		j._demandes = {"objet": true, "epaule": true, "special": true, "klaxon": randf() < 0.3}
	# La course affichée avance sans à-coups.
	for q in k.karts:
		if _avant.has(q["p"]) and q["vol"] == null and q["chute"] <= 0.0:
			var saut: float = absf(q["d"] - _avant[q["p"]])
			if saut > 5.0 and saut < 14.0:
				_sauts += 1
		_avant[q["p"]] = q["d"]


func _jouer() -> void:
	j = load("res://scenes/main.tscn").instantiate()
	root.add_child(j)
	j._cap_i = 99
	await process_frame
	var m: Node = j.menus
	m.auto_gaz = true
	m.garage.ecrire = false
	var hote := _arg("role", "hote") == "hote"
	m.open("plusieurs")
	var ici: int = m._lignes().map(func(l): return l["nom"]).find("WIFI : CRÉER UNE PARTIE" if hote else "WIFI : REJOINDRE UNE PARTIE")
	m.click(ici)
	m.click(int(_arg("pilote", "0")))
	if hote:
		_verifier(m.current == "salon" and j.reseau.hote, "la partie est créée")
		var nb := int(_arg("nb", "2"))
		_verifier(await _quand(func(): return j.reseau.joueurs.size() == nb, 25.0), "%d joueurs au salon" % nb)
		var pil: Array = j.reseau.joueurs.map(func(q): return q["p"])
		_verifier(range(pil.size()).all(func(i): return pil.count(pil[i]) == 1), "chacun son pilote : %s" % [pil])
		for c in _arg("courses", "libre:0:0").split(","):
			m.click(1 if c.begins_with("bagarre") else 0)
			_verifier(m.current == "circuits", "choix du circuit")
			m.circuit = int(c.get_slice(":", 1))
			m.kart_coupe = KartPistes.coupe_de(m.circuit)
			m.r_type = 1 if c.begins_with("elimination") else 0
			m.r_tours = 1
			m.r_coeurs = 2
			m.r_style = int(c.get_slice(":", 2))
			m._ouvrir_regles()
			m.activate(0)
			_verifier(await _quand(func(): return m.current == "arrivee", 170.0), "course finie : %s" % c)
			print("HOTE %s ordre %s temps %s" % [c, j.kart_arrivee, j.race.joueurs.map(func(q): return "%.1f" % q["fin"])])
			await _quand(func(): return false, 3.0)
			m.back()
			_verifier(m.current == "salon", "retour au salon")
			await _quand(func(): return false, 2.0)
		m.back()
	else:
		_verifier(await _quand(func(): return not j.reseau.trouvees.is_empty(), 20.0), "partie trouvée toute seule : %s" % [j.reseau.trouvees])
		m.click(0)
		_verifier(await _quand(func(): return j.reseau.joueurs.size() >= 2, 10.0), "entré au salon : %s" % [j.reseau.joueurs])
		var part := float(_arg("part", "0"))
		while j.reseau.actif:
			if not await _quand(func(): return not j.reseau.actif or (j.race != null and j.race.phase == "race"), 60.0) or not j.reseau.actif:
				break
			var d0: float = j.race.moi["d"]
			_sauts = 0
			_avant.clear()
			if part > 0.0:
				await _quand(func(): return false, part)
				print("je pars en pleine course")
				quit(0)
				return
			await _quand(func(): return not j.reseau.actif or j.race == null or j.race.time > 12.0, 30.0)
			if DisplayServer.get_name() != "headless":
				# Avec une fenêtre : une photo de ce que voit l'invité.
				DirAccess.make_dir_recursive_absolute(j.capture_dir)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(j.capture_dir.path_join("invite_%s.png" % _arg("pilote", "0")))
			if j.race != null:
				_verifier(j.race.moi["d"] > d0 + 60.0 or j.race.moi in j.race.sortis, "mes commandes conduisent mon kart : %.0f m" % (j.race.moi["d"] - d0))
				_verifier(j.race.reflet and j.race.moi["p"] == j.reseau.mon_pilote(), "je suis dans mon kart")
			_verifier(await _quand(func(): return m.current == "arrivee" or not j.reseau.actif, 170.0), "arrivée affichée")
			if j.race != null:
				print("INVITE ordre %s, mon temps %.1f, tours %s, à-coups %d, gain %d" % [j.kart_arrivee, j.race.moi["fin"], j.race.lap_times, _sauts, m.gain])
			_verifier(await _quand(func(): return m.current == "salon" or not j.reseau.actif, 30.0), "ramené au salon")
		_verifier(m.current == "accueil", "l'hôte est parti : retour à l'accueil")
	await _quand(func(): return false, 1.0)
	print("ESSAI RÉUSSI" if _rates == 0 else "ESSAI ÉCHOUÉ : %d raté(s)" % _rates)
	quit(_rates)
